#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
# Verify the published CorBian APT repository:
#   1) HTTPS fetch of InRelease, Release.gpg, Release, Packages(.gz), key, .deb
#   2) gpgv signature check (InRelease + Release.gpg)
#   3) hash comparison Release <-> Packages, Packages <-> .deb
#   4) isolated apt test (riscv64 architecture, private directories,
#      host apt configuration untouched): update, policy, download
#   5) dpkg installation in a temp root + file modes/md5sums
#   6) negative test: modified InRelease must be rejected by gpgv
#   7) pin effect with offline fixture repos (CorBian 900, foreign -1)
# No writes to the board or host apt configuration.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPO_URL="${CORBIAN_REPO_URL:-https://corbian.corcor.org/apt}"
SUITE="trixie"
ARCH="riscv64"
KEYRING="$ROOT/packaging/corbian-keyring/corbian-archive-keyring.gpg"
export LC_ALL=C

log() { printf '\n### %s\n' "$*"; }
fail() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

[ -r "$KEYRING" ] || fail "keyring missing: $KEYRING"

tmp="$(mktemp -d "${TMPDIR:-/tmp}/corbian-verify.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT

log "1) HTTPS-Abruf"
mkdir -p "$tmp/http"
curl -fsS --proto '=https' -D "$tmp/http/headers.txt" -o "$tmp/http/InRelease" \
  "$REPO_URL/dists/$SUITE/InRelease"
curl -fsS --proto '=https' -o "$tmp/http/Release"        "$REPO_URL/dists/$SUITE/Release"
curl -fsS --proto '=https' -o "$tmp/http/Release.gpg"    "$REPO_URL/dists/$SUITE/Release.gpg"
curl -fsS --proto '=https' -o "$tmp/http/Packages"       "$REPO_URL/dists/$SUITE/main/binary-$ARCH/Packages"
curl -fsS --proto '=https' -o "$tmp/http/Packages.gz"    "$REPO_URL/dists/$SUITE/main/binary-$ARCH/Packages.gz"
curl -fsS --proto '=https' -o "$tmp/http/corbian-archive-keyring.gpg" "$REPO_URL/corbian-archive-keyring.gpg"
sha256sum "$tmp/http/InRelease" "$tmp/http/Release" "$tmp/http/Release.gpg" \
  "$tmp/http/Packages" "$tmp/http/Packages.gz" "$tmp/http/corbian-archive-keyring.gpg"
cmp -s "$tmp/http/corbian-archive-keyring.gpg" "$KEYRING" \
  || fail "published keyring differs from packaging/corbian-keyring"
echo "-- published keyring matches packaging/corbian-keyring: OK"
grep -iE '^(HTTP/|content-type|content-length|last-modified)' "$tmp/http/headers.txt" || true

log "2) gpgv signature verification"
gpgv --keyring "$KEYRING" "$tmp/http/InRelease" 2>&1
gpgv --keyring "$KEYRING" "$tmp/http/Release.gpg" "$tmp/http/Release" 2>&1

log "3) hash check Release <-> index"
rel_sha_pkgs="$(awk '/^SHA256:/{s=1;next} /^[A-Za-z0-9-]+:/{s=0} s && $3=="main/binary-'"$ARCH"'/Packages"{print $1}' "$tmp/http/Release")"
rel_sha_pkgsgz="$(awk '/^SHA256:/{s=1;next} /^[A-Za-z0-9-]+:/{s=0} s && $3=="main/binary-'"$ARCH"'/Packages.gz"{print $1}' "$tmp/http/Release")"
act_pkgs="$(sha256sum "$tmp/http/Packages" | cut -d' ' -f1)"
act_pkgsgz="$(sha256sum "$tmp/http/Packages.gz" | cut -d' ' -f1)"
[ "$rel_sha_pkgs" = "$act_pkgs" ] || fail "Packages: SHA256 differs from Release"
echo "Packages: SHA256 OK ($act_pkgs)"
[ "$rel_sha_pkgsgz" = "$act_pkgsgz" ] || fail "Packages.gz: SHA256 differs from Release"
echo "Packages.gz: SHA256 OK ($act_pkgsgz)"

log "4) package download + SHA256 against Packages"
mkdir -p "$tmp/debs"
while IFS=$'\t' read -r fname sha pkg; do
  url="$REPO_URL/$fname"
  out="$tmp/debs/$(basename "$fname")"
  curl -fsS --proto '=https' -o "$out" "$url"
  act="$(sha256sum "$out" | cut -d' ' -f1)"
  if [ "$act" = "$sha" ]; then
    echo "$pkg $fname SHA256 OK"
  else
    fail "$pkg $fname SHA256 differs from Packages"
  fi
done < <(awk 'BEGIN{RS="";FS="\n"} {f="";s="";p=""; for(i=1;i<=NF;i++){ if($i ~ /^Filename: /) f=substr($i,11); if($i ~ /^SHA256: /) s=substr($i,9); if($i ~ /^Package: /) p=substr($i,10)} if(f!="") print f "\t" s "\t" p}' "$tmp/http/Packages")

log "5) isolated apt test (apt-get update, policy, download)"
iso="$tmp/apt"
mkdir -p "$iso"/etc/{sources.list.d,preferences.d,apt.conf.d,trusted.gpg.d} \
         "$iso"/state/lists/partial "$iso"/cache/archives/partial "$iso"/log "$iso"/tmp "$iso"/work
: > "$iso/state/status"

kr_deb="$(find "$tmp/debs" -maxdepth 1 -name 'corbian-keyring_*_all.deb' -print -quit)"
rp_deb="$(find "$tmp/debs" -maxdepth 1 -name 'corbian-repo_*_all.deb' -print -quit)"
if [ -z "$kr_deb" ] || [ -z "$rp_deb" ]; then
  fail "packages corbian-keyring/corbian-repo not downloaded"
fi
dpkg-deb -x "$kr_deb" "$iso/root"
dpkg-deb -x "$rp_deb" "$iso/root"
cp "$iso/root/usr/share/keyrings/corbian-archive-keyring.gpg" "$iso/corbian-keyring.gpg"
cp "$iso/root/etc/apt/preferences.d/corbian" "$iso/etc/preferences.d/corbian"

# Source from the corbian-repo package (Signed-By pointed at the extracted keyring)
sed "s|Signed-By: .*|Signed-By: $iso/corbian-keyring.gpg|" \
  "$iso/root/etc/apt/sources.list.d/corbian.sources" > "$iso/etc/sources.list.d/corbian.sources"
: > "$iso/etc/sources.list"

cat > "$iso/apt.conf" <<EOF
Dir "$iso/";
Dir::Etc "$iso/etc/";
Dir::Etc::sourcelist "$iso/etc/sources.list";
Dir::Etc::sourceparts "$iso/etc/sources.list.d";
Dir::Etc::preferences "$iso/etc/preferences";
Dir::Etc::preferencesparts "$iso/etc/preferences.d";
Dir::Etc::trusted "$iso/etc/trusted.gpg";
Dir::Etc::trustedparts "$iso/etc/trusted.gpg.d";
Dir::State "$iso/state/";
Dir::State::status "$iso/state/status";
Dir::Cache "$iso/cache/";
Dir::Log "$iso/log/";
APT::Architecture "$ARCH";
APT::Architectures { "$ARCH"; };
EOF

echo "-- apt-get update (isolated)"
apt-get -c "$iso/apt.conf" -o Acquire::Retries=2 update 2>&1
kernel_pkgs="$(awk 'BEGIN{RS="";FS="\n"} {p="";for(i=1;i<=NF;i++) if($i ~ /^Package: corbian-linux-/) {p=substr($i,10)} if(p!="") print p}' "$tmp/http/Packages")"
echo "-- apt-cache policy"
apt-cache -c "$iso/apt.conf" policy corbian-keyring corbian-repo $kernel_pkgs 2>&1
echo "-- apt-get download"
( cd "$iso/work" && apt-get -c "$iso/apt.conf" download corbian-keyring corbian-repo $kernel_pkgs 2>&1 )
ls -la "$iso/work"
[ -s "$iso/work/$(basename "$kr_deb")" ] || fail "download of corbian-keyring failed"
[ -s "$iso/work/$(basename "$rp_deb")" ] || fail "download of corbian-repo failed"
for kp in $kernel_pkgs; do
  ls "$iso/work/${kp}"_*_riscv64.deb >/dev/null 2>&1 || fail "download of $kp failed"
done

log "6) dpkg installation in isolated temp root + file checks"
root="$iso/dpkgroot"
mkdir -p "$root/var/lib/dpkg/updates" "$root/var/lib/dpkg/info" "$root/var/log"
: > "$root/var/lib/dpkg/status"
PATH="/usr/sbin:/sbin:$PATH" dpkg --root="$root" --admindir="$root/var/lib/dpkg" \
  --force-not-root --force-depends -i "$iso/work"/corbian-keyring_*_all.deb \
  "$iso/work"/corbian-repo_*_all.deb 2>&1
[ -f "$root/usr/share/keyrings/corbian-archive-keyring.gpg" ] || fail "keyring not installed"
[ -f "$root/etc/apt/sources.list.d/corbian.sources" ] || fail "sources.list.d/corbian.sources missing"
[ -f "$root/etc/apt/preferences.d/corbian" ] || fail "preferences.d/corbian missing"
[ -x "$root/usr/bin/corbian-update" ] || fail "corbian-update not executable"
cmp -s "$root/usr/share/keyrings/corbian-archive-keyring.gpg" "$KEYRING" \
  || fail "keyring in package differs from packaging/corbian-keyring"
modes="$(stat -c '%a %n' "$root/usr/share/keyrings/corbian-archive-keyring.gpg" \
  "$root/usr/bin/corbian-update" "$root/etc/apt/sources.list.d/corbian.sources" \
  "$root/etc/apt/preferences.d/corbian")"
printf '%s\n' "$modes"
[ "$(stat -c '%a' "$root/usr/share/keyrings/corbian-archive-keyring.gpg")" = 644 ] || fail "keyring mode != 644"
[ "$(stat -c '%a' "$root/usr/bin/corbian-update")" = 755 ] || fail "corbian-update mode != 755"
[ "$(stat -c '%a' "$root/etc/apt/sources.list.d/corbian.sources")" = 644 ] || fail "sources mode != 644"
[ "$(stat -c '%a' "$root/etc/apt/preferences.d/corbian")" = 644 ] || fail "preferences mode != 644"
for pkg in corbian-keyring corbian-repo; do
  ( cd "$root" && md5sum -c "var/lib/dpkg/info/$pkg.md5sums" >/dev/null ) \
    || fail "md5sums check failed: $pkg"
done
echo "OK: modes 644/755 and md5sums of both packages verified"

if [ -n "$kernel_pkgs" ]; then
  log "6b) kernel/DTB package check (contents, modes, maintainer scripts in fake root)"
  kroot="$tmp/kernel-fakeroot"
  mkdir -p "$kroot/boot/dtb/sophgo" "$kroot/lib/modules" "$kroot/var/lib/dpkg/info"
  echo stock-image > "$kroot/boot/Image"
  echo stock-dtb > "$kroot/boot/dtb/sophgo/sg2000-milkv-duo-s.dtb"
  for deb in "$iso/work"/corbian-linux-*.deb; do
    [ -f "$deb" ] || fail "kernel deb missing: $deb"
    content="$(dpkg-deb -c "$deb")"
    printf '%s\n' "$content" | grep -Eq '^[d-][rwx-]{9} root/root' || fail "non root/root content in $(basename "$deb")"
    if printf '%s\n' "$content" | grep -Eq ' -> |^l'; then fail "symlink in kernel/DTB package: $(basename "$deb")"; fi
    paths="$(printf '%s\n' "$content" | awk '{print $6}')"
    if printf '%s\n' "$paths" | grep -Eq '^\./(boot/(Image|uInitrd|boot\.scr|boot\.cmd|armbianEnv\.txt)|etc/|var/)'; then
      fail "package would directly write a protected boot file or /etc//var: $(basename "$deb")"
    fi
    if printf '%s\n' "$paths" | grep -Eq 'lib/modules/.*/(build|source)$'; then fail "build/source entry in module tree"; fi
    dpkg-deb -e "$deb" "$tmp/ctrl-$(basename "$deb" .deb)"
    for sc in "$tmp/ctrl-$(basename "$deb" .deb)"/{preinst,postinst,postrm}; do
      [ -e "$sc" ] || continue
      sh -n "$sc" || fail "syntax error in $sc"
    done
    dpkg-deb -x "$deb" "$kroot"
  done
  imgdeb="$(ls "$iso/work"/corbian-linux-image-*.deb)"
  dtbdeb="$(ls "$iso/work"/corbian-linux-dtb-*.deb)"
  kver="$(dpkg-deb -f "$imgdeb" Package | sed 's/^corbian-linux-image-//')"
  content_img="$(dpkg-deb -c "$imgdeb")"
  printf '%s\n' "$content_img" | grep -q "boot/corbian/$kver/Image" || fail "canonical Image missing from package"
  printf '%s\n' "$content_img" | grep -q "lib/modules/$kver/updates/dkms/cvitek_rtos_cmdqu.ko" || fail "cvitek_rtos_cmdqu missing from package"
  printf '%s\n' "$content_img" | grep -q "cv181x_tpu.ko" || fail "cv181x_tpu missing from package"
  modcount="$(printf '%s\n' "$content_img" | grep -c "lib/modules/$kver/.*\.ko")"
  [ "$modcount" -ge 100 ] || fail "too few modules in image package: $modcount"
  [ -f "$kroot/boot/corbian/$kver/dtb/sg2000-milkv-duo-s.dtb" ] || fail "canonical DTB missing"
  echo "OK: kernel packages structurally verified (modules: $modcount)"
  # Run maintainer scripts in the fake root (hardware check skipped, test only)
  for sc in preinst postinst; do
    CORBIAN_TEST_ROOT="$kroot" CORBIAN_SKIP_HW_CHECK=1 sh "$tmp/ctrl-$(basename "$imgdeb" .deb)/$sc" install 2>/dev/null || true
  done
  CORBIAN_TEST_ROOT="$kroot" CORBIAN_SKIP_HW_CHECK=1 sh "$tmp/ctrl-$(basename "$imgdeb" .deb)/postinst" configure 2>&1 | sed 's/^/  /'
  [ "$(cat "$kroot/boot/Image")" = "$(cat "$kroot/boot/corbian/$kver/Image")" ] || fail "fake-root installation of Image failed"
  [ -f "$kroot/boot/corbian-stock-backup/stock-original/Image" ] || fail "stock Image backup missing"
  CORBIAN_TEST_ROOT="$kroot" CORBIAN_SKIP_HW_CHECK=1 sh "$tmp/ctrl-$(basename "$dtbdeb" .deb)/postinst" configure 2>&1 | sed 's/^/  /'
  [ "$(cat "$kroot/boot/dtb/sophgo/sg2000-milkv-duo-s.dtb")" = "$(cat "$kroot/boot/corbian/$kver/dtb/sg2000-milkv-duo-s.dtb")" ] || fail "fake-root installation of DTB failed"
  CORBIAN_TEST_ROOT="$kroot" sh "$kroot/usr/sbin/corbian-stock-rollback" >/dev/null
  [ "$(cat "$kroot/boot/Image")" = "stock-image" ] || fail "fake-root rollback of Image failed"
  [ "$(cat "$kroot/boot/dtb/sophgo/sg2000-milkv-duo-s.dtb")" = "stock-dtb" ] || fail "fake-root rollback of DTB failed"
  echo "OK: maintainer scripts (install/backup/rollback) verified in fake root"
fi
dpkg --root="$root" --admindir="$root/var/lib/dpkg" -l 2>&1 | grep -E 'corbian-(keyring|repo)'

log "7) negative signature test (modified InRelease)"
cp "$tmp/http/InRelease" "$tmp/tampered.InRelease"
python3 - "$tmp/tampered.InRelease" <<'PY'
import sys
p = sys.argv[1]
data = open(p, 'rb').read()
marker = b'Suite: trixie'
idx = data.find(marker)
assert idx != -1
data = data[:idx] + b'Suite: trixie\nX-Tampered: yes' + data[idx+len(marker):]
open(p, 'wb').write(data)
PY
if gpgv --keyring "$KEYRING" "$tmp/tampered.InRelease" >/dev/null 2>&1; then
  fail "gpgv accepted modified InRelease"
fi
echo "OK: modified InRelease rejected by gpgv"

log "8) pin effect with offline fixture repos"
fix="$tmp/pins"
mkdir -p "$fix"/{corbian,debian}/pool "$fix/apt"/etc/{sources.list.d,preferences.d,apt.conf.d,trusted.gpg.d} \
         "$fix/apt"/state/lists/partial "$fix/apt"/cache/archives/partial "$fix/apt"/log "$fix/apt"/tmp
make_fixture_deb() {
  local out="$1" pkg="$2" ver="$3" d
  d="$(mktemp -d)"
  mkdir -p "$d/DEBIAN" "$d/usr/share/doc/$pkg"
  printf 'Package: %s\nVersion: %s\nArchitecture: all\nMaintainer: Test <test@example.invalid>\nDescription: fixture\n' \
    "$pkg" "$ver" > "$d/DEBIAN/control"
  printf 'fixture\n' > "$d/usr/share/doc/$pkg/README"
  dpkg-deb --root-owner-group --build "$d" "$out" >/dev/null
  rm -rf "$d"
}
make_fixture_deb "$fix/corbian/pool/linux-image-fixture_1.0_all.deb" linux-image-fixture 1.0
make_fixture_deb "$fix/corbian/pool/corbian-fixture_1.0_all.deb" corbian-fixture 1.0
make_fixture_deb "$fix/debian/pool/linux-image-fixture_2.0_all.deb" linux-image-fixture 2.0
( cd "$fix/corbian" && apt-ftparchive packages pool > Packages )
( cd "$fix/debian" && apt-ftparchive packages pool > Packages )
write_fixture_release() {
  local dir="$1" origin="$2"
  {
    printf 'Origin: %s\nLabel: %s\nSuite: fixture\nCodename: fixture\nDate: Sun, 27 Dec 2026 12:00:00 UTC\nArchitectures: riscv64 all\nComponents: main\n' "$origin" "$origin"
    printf 'SHA256:\n %s %s Packages\n' "$(sha256sum "$dir/Packages" | cut -d' ' -f1)" "$(stat -c '%s' "$dir/Packages")"
  } > "$dir/Release"
}
write_fixture_release "$fix/corbian" CorBian
write_fixture_release "$fix/debian" Debian
cat > "$fix/apt/etc/sources.list" <<EOF
deb [trusted=yes] file:$fix/corbian ./
deb [trusted=yes] file:$fix/debian ./
EOF
: > "$fix/apt/etc/trusted.gpg"
cp "$iso/etc/preferences.d/corbian" "$fix/apt/etc/preferences.d/corbian"
: > "$fix/apt/state/status"
cat > "$fix/apt/apt.conf" <<EOF
Dir "$fix/apt/";
Dir::Etc "$fix/apt/etc/";
Dir::Etc::sourcelist "$fix/apt/etc/sources.list";
Dir::Etc::sourceparts "$fix/apt/etc/sources.list.d";
Dir::Etc::preferences "$fix/apt/etc/preferences";
Dir::Etc::preferencesparts "$fix/apt/etc/preferences.d";
Dir::Etc::trusted "$fix/apt/etc/trusted.gpg";
Dir::Etc::trustedparts "$fix/apt/etc/trusted.gpg.d";
Dir::State "$fix/apt/state/";
Dir::State::status "$fix/apt/state/status";
Dir::Cache "$fix/apt/cache/";
Dir::Log "$fix/apt/log/";
APT::Architecture "$ARCH";
APT::Architectures { "$ARCH"; };
EOF
apt-get -c "$fix/apt/apt.conf" -o Acquire::Retries=0 update 2>&1 | sed 's/^/pin-fixture: /'
pol="$(apt-cache -c "$fix/apt/apt.conf" policy linux-image-fixture corbian-fixture 2>&1)"
printf '%s\n' "$pol"
printf '%s\n' "$pol" | awk '
  /^linux-image-fixture:/ { pkg="linux-image-fixture"; next }
  /^corbian-fixture:/ { pkg="corbian-fixture"; next }
  pkg=="linux-image-fixture" && /LOCALIZED_Candidate:|Candidate:/ { cand=$2 }
  pkg=="linux-image-fixture" && $1=="2.0" { deb_prio=$2 }
  pkg=="linux-image-fixture" && $1=="1.0" { cor_prio=$2 }
  pkg=="corbian-fixture" && $1=="1.0" { corfix_prio=$2 }
  END {
    if (cand != "1.0") { print "ERROR: candidate for linux-image-fixture is " cand " instead of 1.0"; exit 1 }
    if (deb_prio != "-1") { print "ERROR: priority for foreign linux-image-fixture is " deb_prio " instead of -1"; exit 1 }
    if (corfix_prio != "900") { print "ERROR: priority for corbian-fixture is " corfix_prio " instead of 900"; exit 1 }
    print "OK: pins effective (CorBian 900, foreign linux-image -1, candidate " cand ")"
  }'

echo
echo "VERIFICATION OK (suite $SUITE, architecture $ARCH)"
