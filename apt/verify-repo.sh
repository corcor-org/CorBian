#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Verify the CorBian APT repository:
#   1) fetch of InRelease, Release.gpg, Release, Packages(.gz) (main +
#      experimental), key, .deb (HTTPS live URL or local staging directory)
#   2) gpgv signature check (InRelease + Release.gpg)
#   3) hash comparison Release <-> Packages, Packages <-> .deb
#   4) isolated apt test (riscv64 architecture, private directories,
#      host apt configuration untouched): update, policy, download, channel
#      separation (experimental pin -10: no auto install/upgrade or
#      dependency pull-in; explicit opt-in requires package=version)
#   5) dpkg installation in a temp root + file modes/md5sums
#   6) negative test: modified InRelease must be rejected by gpgv
#   7) pin effect with offline fixture repos (CorBian 900, foreign -1)
# No writes to the board or host apt configuration.
#
# Usage: apt/verify-repo.sh [REPO_DIR|REPO_URL]
#   default: CORBIAN_REPO_URL (https://corbian.corcor.org/apt) or
#   CORBIAN_REPO_DIR=/path/to/staging-repo for local verification.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPO_URL="${CORBIAN_REPO_URL:-https://corbian.corcor.org/apt}"
REPO_DIR="${CORBIAN_REPO_DIR:-}"
SUITE="trixie"
ARCH="riscv64"
REQUIRED_COMPONENTS="main experimental"
KEYRING="$ROOT/packaging/corbian-keyring/corbian-archive-keyring.gpg"
export LC_ALL=C

log() { printf '\n### %s\n' "$*"; }
fail() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

[ -r "$KEYRING" ] || fail "keyring missing: $KEYRING"

if [ "$#" -gt 0 ]; then
  case "$1" in
    http://*|https://*) REPO_URL="${1%/}"; REPO_DIR="" ;;
    *) [ -d "$1" ] || fail "repository directory not found: $1"; REPO_DIR="$1" ;;
  esac
fi
if [ "$#" -gt 1 ]; then fail "usage: verify-repo.sh [REPO_DIR|REPO_URL]"; fi

MODE="https"
if [ -n "$REPO_DIR" ]; then
  MODE="local"
  [ -f "$REPO_DIR/dists/$SUITE/InRelease" ] || fail "missing $REPO_DIR/dists/$SUITE/InRelease"
fi

fetch_rel() { # <path relative to repo root> <output file>
  if [ "$MODE" = "local" ]; then
    [ -f "$REPO_DIR/$1" ] || fail "missing local repository file: $1"
    cp -- "$REPO_DIR/$1" "$2"
  else
    curl -fsS --proto '=https' -o "$2" "$REPO_URL/$1"
  fi
}

tmp="$(mktemp -d "${TMPDIR:-/tmp}/corbian-verify.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT

log "1) repository fetch ($MODE: ${REPO_DIR:-$REPO_URL})"
mkdir -p "$tmp/http"
if [ "$MODE" = "local" ]; then
  fetch_rel "dists/$SUITE/InRelease" "$tmp/http/InRelease"
else
  curl -fsS --proto '=https' -D "$tmp/http/headers.txt" -o "$tmp/http/InRelease" \
    "$REPO_URL/dists/$SUITE/InRelease"
fi
fetch_rel "dists/$SUITE/Release"     "$tmp/http/Release"
fetch_rel "dists/$SUITE/Release.gpg" "$tmp/http/Release.gpg"
fetch_rel "corbian-archive-keyring.gpg" "$tmp/http/corbian-archive-keyring.gpg"
sha256sum "$tmp/http/InRelease" "$tmp/http/Release" "$tmp/http/Release.gpg" \
  "$tmp/http/corbian-archive-keyring.gpg"
cmp -s "$tmp/http/corbian-archive-keyring.gpg" "$KEYRING" \
  || fail "published keyring differs from packaging/corbian-keyring"
echo "-- published keyring matches packaging/corbian-keyring: OK"
[ "$MODE" = "local" ] || grep -iE '^(HTTP/|content-type|content-length|last-modified)' "$tmp/http/headers.txt" || true

release_components="$(sed -n 's/^Components: //p' "$tmp/http/Release" | head -n1)"
[ "$release_components" = "$REQUIRED_COMPONENTS" ] \
  || fail "Release Components is '$release_components' (expected '$REQUIRED_COMPONENTS')"
echo "-- Release Components: $release_components"
for comp in $REQUIRED_COMPONENTS; do
  fetch_rel "dists/$SUITE/$comp/binary-$ARCH/Packages" "$tmp/http/$comp.Packages"
  fetch_rel "dists/$SUITE/$comp/binary-$ARCH/Packages.gz" "$tmp/http/$comp.Packages.gz"
  sha256sum "$tmp/http/$comp.Packages" "$tmp/http/$comp.Packages.gz"
done

log "2) gpgv signature verification"
gpgv --keyring "$KEYRING" "$tmp/http/InRelease" 2>&1
gpgv --keyring "$KEYRING" "$tmp/http/Release.gpg" "$tmp/http/Release" 2>&1

log "3) hash check Release <-> index"
for comp in $REQUIRED_COMPONENTS; do
  rel_sha_pkgs="$(awk '/^SHA256:/{s=1;next} /^[A-Za-z0-9-]+:/{s=0} s && $3=="'"$comp"'/binary-'"$ARCH"'/Packages"{print $1}' "$tmp/http/Release")"
  rel_sha_pkgsgz="$(awk '/^SHA256:/{s=1;next} /^[A-Za-z0-9-]+:/{s=0} s && $3=="'"$comp"'/binary-'"$ARCH"'/Packages.gz"{print $1}' "$tmp/http/Release")"
  act_pkgs="$(sha256sum "$tmp/http/$comp.Packages" | cut -d' ' -f1)"
  act_pkgsgz="$(sha256sum "$tmp/http/$comp.Packages.gz" | cut -d' ' -f1)"
  [ "$rel_sha_pkgs" = "$act_pkgs" ] || fail "$comp/Packages: SHA256 differs from Release"
  echo "$comp/Packages: SHA256 OK ($act_pkgs)"
  [ "$rel_sha_pkgsgz" = "$act_pkgsgz" ] || fail "$comp/Packages.gz: SHA256 differs from Release"
  echo "$comp/Packages.gz: SHA256 OK ($act_pkgsgz)"
done

log "4) package download + SHA256 against Packages"
mkdir -p "$tmp/debs"
: > "$tmp/http/main.list"
: > "$tmp/http/experimental.list"
for comp in $REQUIRED_COMPONENTS; do
  : > "$tmp/http/$comp.list"
  while IFS=$'\t' read -r fname sha pkg; do
    out="$tmp/debs/$(basename "$fname")"
    fetch_rel "$fname" "$out"
    act="$(sha256sum "$out" | cut -d' ' -f1)"
    if [ "$act" = "$sha" ]; then
      echo "$comp: $pkg $fname SHA256 OK"
    else
      fail "$comp: $pkg $fname SHA256 differs from Packages"
    fi
    printf '%s\n' "$pkg" >> "$tmp/http/$comp.list"
  done < <(awk 'BEGIN{RS="";FS="\n"} {f="";s="";p=""; for(i=1;i<=NF;i++){ if($i ~ /^Filename: /) f=substr($i,11); if($i ~ /^SHA256: /) s=substr($i,9); if($i ~ /^Package: /) p=substr($i,10)} if(f!="") print f "\t" s "\t" p}' "$tmp/http/$comp.Packages")
done
# Channel separation cross-check: experimental packages only in experimental,
# stable packages only in main.
if grep -q 'xtheadvector-exp' "$tmp/http/main.list"; then
  fail "experimental package found in main component"
fi
if grep -qE '^corbian-(keyring|repo|hw-detect)$' "$tmp/http/experimental.list"; then
  fail "stable package found in experimental component"
fi
if [ -n "$(comm -12 <(sort -u "$tmp/http/main.list") <(sort -u "$tmp/http/experimental.list"))" ]; then
  fail "package published in both main and experimental"
fi
echo "OK: channel separation (main stable, experimental opt-in channel)"

log "5) isolated apt test (apt-get update, policy, download)"
iso="$tmp/apt"
mkdir -p "$iso"/etc/{sources.list.d,preferences.d,apt.conf.d,trusted.gpg.d} \
         "$iso"/state/lists/partial "$iso"/cache/archives/partial "$iso"/log "$iso"/tmp "$iso"/work
: > "$iso/state/status"

kr_deb="$(find "$tmp/debs" -maxdepth 1 -name 'corbian-keyring_*_all.deb' | sort -V | tail -n1)"
rp_deb="$(find "$tmp/debs" -maxdepth 1 -name 'corbian-repo_*_all.deb' | sort -V | tail -n1)"
if [ -z "$kr_deb" ] || [ -z "$rp_deb" ]; then
  fail "packages corbian-keyring/corbian-repo not downloaded"
fi
dpkg-deb -x "$kr_deb" "$iso/root"
dpkg-deb -x "$rp_deb" "$iso/root"
cp "$iso/root/usr/share/keyrings/corbian-archive-keyring.gpg" "$iso/corbian-keyring.gpg"
cp "$iso/root/etc/apt/preferences.d/corbian" "$iso/etc/preferences.d/corbian"

# Package source (corbian-repo package); Signed-By points at the extracted
# keyring and, in local/staging mode, URIs point at the local repository.
if [ "$MODE" = "local" ]; then
  sed -e "s|Signed-By: .*|Signed-By: $iso/corbian-keyring.gpg|" \
      -e "s|^URIs: .*|URIs: file:$REPO_DIR|" \
    "$iso/root/etc/apt/sources.list.d/corbian.sources" > "$iso/etc/sources.list.d/corbian.sources"
else
  sed -e "s|Signed-By: .*|Signed-By: $iso/corbian-keyring.gpg|" \
    "$iso/root/etc/apt/sources.list.d/corbian.sources" > "$iso/etc/sources.list.d/corbian.sources"
fi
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
stable_pkgs="$(tr '\n' ' ' < "$tmp/http/main.list")"
kernel_pkgs="$(awk 'BEGIN{RS="";FS="\n"} {p="";for(i=1;i<=NF;i++) if($i ~ /^Package: corbian-linux-/) {p=substr($i,10)} if(p!="") print p}' "$tmp/http/experimental.Packages")"
exp_img_pkg=""
for kp in $kernel_pkgs; do
  case "$kp" in corbian-linux-image-*xtheadvector-exp) exp_img_pkg="$kp" ;; esac
done
[ -n "$exp_img_pkg" ] || fail "no experimental kernel image package found in experimental component"
echo "-- apt-cache policy (stable + experimental)"
apt-cache -c "$iso/apt.conf" policy $stable_pkgs $kernel_pkgs 2>&1
echo "-- apt-get download (stable from main, experimental with explicit version)"
( cd "$iso/work" && apt-get -c "$iso/apt.conf" download $stable_pkgs 2>&1 )
exp_specs="$(awk 'BEGIN{RS="";FS="\n"} {p="";v=""; for(i=1;i<=NF;i++){ if($i ~ /^Package: /) p=substr($i,10); if($i ~ /^Version: /) v=substr($i,10)} if(p!="") print p "=" v}' "$tmp/http/experimental.Packages")"
( cd "$iso/work" && apt-get -c "$iso/apt.conf" download $exp_specs 2>&1 )
ls -la "$iso/work"
[ -s "$iso/work/$(basename "$kr_deb")" ] || fail "download of corbian-keyring failed"
[ -s "$iso/work/$(basename "$rp_deb")" ] || fail "download of corbian-repo failed"
for kp in $kernel_pkgs; do
  ls "$iso/work/${kp}"_*_riscv64.deb >/dev/null 2>&1 || fail "download of $kp failed"
done

log "5b) channel policy (experimental opt-in only; never automatic)"
sim="$tmp/sim"
mkdir -p "$sim"
# Minimal stub status entries for Debian base dependencies (simulation only).
mk_stub_status() { # <outfile> [< extra entries on stdin]
  local out="$1" pkg ver
  : > "$out"
  while read -r pkg ver; do
    [ -n "$pkg" ] || continue
    printf 'Package: %s\nStatus: install ok installed\nPriority: optional\nSection: misc\nInstalled-Size: 1\nMaintainer: Test <test@example.invalid>\nArchitecture: %s\nVersion: %s\nDescription: test stub\n\n' \
      "$pkg" "$ARCH" "$ver" >> "$out"
  done <<'EOF'
bash 5.2
coreutils 9.1
apt 3.0.4
gpgv 2.4
tar 1.35
curl 8.0
kmod 30
EOF
  cat >> "$out"
}
simapt() { # <status-file> <apt-get args...>
  local status="$1"; shift
  apt-get -c "$iso/apt.conf" -o "Dir::State::status=$status" "$@"
}

exp_img_ver="$(dpkg-deb -f "$(find "$tmp/debs" -maxdepth 1 -name "${exp_img_pkg}_*_riscv64.deb" -print -quit)" Version)"
[ -n "$exp_img_ver" ] || fail "cannot determine version of $exp_img_pkg"

# (a) pin priority: experimental version shows priority -10 and no candidate
for kp in $kernel_pkgs; do
  kp_pol="$(apt-cache -c "$iso/apt.conf" policy "$kp" 2>&1)"
  printf '%s\n' "$kp_pol"
  kp_ver0="$(dpkg-deb -f "$(find "$tmp/debs" -maxdepth 1 -name "${kp}_*_riscv64.deb" -print -quit)" Version)"
  [ -n "$kp_ver0" ] || fail "cannot determine version of $kp"
  printf '%s\n' "$kp_pol" | grep -q 'trixie/experimental' || fail "experimental source not listed in policy for $kp"
  printf '%s\n' "$kp_pol" | grep -Eq "^ +$kp_ver0 +-10\$" || fail "experimental pin priority is not -10 for $kp"
  printf '%s\n' "$kp_pol" | grep -q '^  Candidate: (none)$' || fail "experimental package has a candidate without opt-in: $kp"
done
echo "OK: experimental pin priority -10, candidate (none) for: $(tr '\n' ' ' < "$tmp/http/experimental.list")"

# (b) stable package install is resolvable
mk_stub_status "$sim/status-fresh" </dev/null
simapt "$sim/status-fresh" -s install corbian-hw-detect > "$sim/install-stable.txt" 2>&1 \
  || fail "simulated install of stable corbian-hw-detect failed"
grep -q '^Inst corbian-hw-detect ' "$sim/install-stable.txt" || fail "stable package not selected for install"
echo "OK: stable install candidate works (corbian-hw-detect)"

# (c) apt-get upgrade: stable updates only, no experimental package
mk_stub_status "$sim/status-upgrade" <<'EOF'
Package: corbian-keyring
Status: install ok installed
Priority: optional
Section: misc
Installed-Size: 1
Maintainer: Test <test@example.invalid>
Architecture: all
Version: 0.1.0
Description: old stub

Package: corbian-repo
Status: install ok installed
Priority: optional
Section: misc
Installed-Size: 1
Maintainer: Test <test@example.invalid>
Architecture: all
Version: 0.1.1
Description: old stub

Package: corbian-hw-detect
Status: install ok installed
Priority: optional
Section: misc
Installed-Size: 1
Maintainer: Test <test@example.invalid>
Architecture: all
Version: 0.0.9
Description: old stub

EOF
simapt "$sim/status-upgrade" -s upgrade > "$sim/upgrade.txt" 2>&1 \
  || fail "simulated apt-get upgrade failed"
grep -q '^Inst corbian-repo ' "$sim/upgrade.txt" || fail "stable update corbian-repo missing in apt upgrade"
while IFS= read -r ep; do
  [ -n "$ep" ] || continue
  if grep -qE "^Inst $ep " "$sim/upgrade.txt"; then
    fail "apt-get upgrade selects experimental package: $ep"
  fi
done < <(sort -u "$tmp/http/experimental.list")
echo "OK: apt-get upgrade upgrades stable only, no experimental package"

# (d) apt-get upgrade with an older experimental package installed:
#     experimental version must stay kept back (no automatic upgrade)
mk_stub_status "$sim/status-exp-installed" <<'EOF'
Package: corbian-linux-image-7.3.10-corevo-xtheadvector-exp
Status: install ok installed
Priority: optional
Section: kernel
Installed-Size: 1
Maintainer: Test <test@example.invalid>
Architecture: riscv64
Version: 1.0.0~exp1
Description: old experimental stub

Package: corbian-linux-dtb-7.3.10-corevo-xtheadvector-exp
Status: install ok installed
Priority: optional
Section: kernel
Installed-Size: 1
Maintainer: Test <test@example.invalid>
Architecture: riscv64
Version: 1.0.0~exp1
Description: old experimental stub

Package: corbian-repo
Status: install ok installed
Priority: optional
Section: misc
Installed-Size: 1
Maintainer: Test <test@example.invalid>
Architecture: all
Version: 0.1.2
Description: stub

Package: corbian-keyring
Status: install ok installed
Priority: optional
Section: misc
Installed-Size: 1
Maintainer: Test <test@example.invalid>
Architecture: all
Version: 0.1.1
Description: stub

EOF
simapt "$sim/status-exp-installed" -s upgrade > "$sim/upgrade-exp-installed.txt" 2>&1 \
  || fail "simulated apt-get upgrade with installed experimental package failed"
while IFS= read -r ep; do
  [ -n "$ep" ] || continue
  if grep -qE "^Inst $ep " "$sim/upgrade-exp-installed.txt"; then
    fail "apt-get upgrade upgrades installed experimental package: $ep"
  fi
done < <(sort -u "$tmp/http/experimental.list")
echo "OK: installed experimental packages are not upgraded by apt-get upgrade"

# (e) experimental install without opt-in must be rejected (all experimental
#     kernel packages, including a stable kernel published to experimental
#     ahead of promotion)
for kp in $kernel_pkgs; do
  if simapt "$sim/status-fresh" -s install "$kp" > "$sim/exp-no-optin-$kp.txt" 2>&1; then
    fail "experimental package installable without explicit opt-in: $kp"
  fi
  if grep -qE "^Inst $kp " "$sim/exp-no-optin-$kp.txt"; then
    fail "experimental package selected without explicit opt-in: $kp"
  fi
done
echo "OK: experimental install without opt-in rejected for: $(tr '\n' ' ' < "$tmp/http/experimental.list")"

# (f) explicit opt-in: exact version (apt-cache madison lists versions)
for kp in $kernel_pkgs; do
  kp_ver="$(dpkg-deb -f "$(find "$tmp/debs" -maxdepth 1 -name "${kp}_*_riscv64.deb" -print -quit)" Version)"
  [ -n "$kp_ver" ] || fail "cannot determine version of $kp"
  madison="$(apt-cache -c "$iso/apt.conf" madison "$kp" 2>&1)"
  printf '%s\n' "$madison"
  printf '%s\n' "$madison" | grep -q "$kp_ver" || fail "apt-cache madison does not list experimental version of $kp"
  specs="$kp=$kp_ver"
  case "$kp" in
    corbian-linux-dtb-*)
      # The DTB depends on exactly matching image from the same experimental
      # channel; dependencies are not pulled from experimental automatically.
      imgp="corbian-linux-image-${kp#corbian-linux-dtb-}"
      imgv="$(dpkg-deb -f "$(find "$tmp/debs" -maxdepth 1 -name "${imgp}_*_riscv64.deb" -print -quit)" Version)"
      [ -n "$imgv" ] || fail "cannot determine version of $imgp"
      specs="$specs $imgp=$imgv"
      ;;
  esac
  simapt "$sim/status-fresh" -s install $specs > "$sim/exp-optin-$kp.txt" 2>&1 \
    || { cat "$sim/exp-optin-$kp.txt" >&2; fail "experimental install with explicit version failed: $kp"; }
  grep -q "^Inst $kp " "$sim/exp-optin-$kp.txt" || fail "explicit version did not select experimental package: $kp"
  echo "OK: opt-in via 'apt-get install $specs'"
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
  kcheck="$tmp/kernel-check"
  mkdir -p "$kcheck"
  for deb in "$iso/work"/corbian-linux-*.deb; do
    [ -f "$deb" ] || fail "kernel deb missing: $deb"
    content="$(dpkg-deb -c "$deb")"
    grep -Eq '^[d-][rwx-]{9} root/root' <<<"$content" || fail "non root/root content in $(basename "$deb")"
    if grep -Eq ' -> |^l' <<<"$content"; then fail "symlink in kernel/DTB package: $(basename "$deb")"; fi
    paths="$(printf '%s\n' "$content" | awk '{print $6}')"
    if grep -Eq '^\./(boot/(Image|uInitrd|boot\.scr|boot\.cmd|armbianEnv\.txt)|etc/|var/)' <<<"$paths"; then
      fail "package would directly write a protected boot file or /etc//var: $(basename "$deb")"
    fi
    if grep -Eq 'lib/modules/.*/(build|source)$' <<<"$paths"; then fail "build/source entry in module tree"; fi
    dpkg-deb -e "$deb" "$tmp/ctrl-$(basename "$deb" .deb)"
    for sc in "$tmp/ctrl-$(basename "$deb" .deb)"/{preinst,postinst,postrm}; do
      [ -e "$sc" ] || continue
      sh -n "$sc" || fail "syntax error in $sc"
    done
    dpkg-deb -x "$deb" "$kcheck"
  done
  for imgdeb in "$iso/work"/corbian-linux-image-*.deb; do
    [ -f "$imgdeb" ] || fail "no kernel image package downloaded"
    kver="$(dpkg-deb -f "$imgdeb" Package | sed 's/^corbian-linux-image-//')"
    dtbdeb="$(find "$iso/work" -maxdepth 1 -name "corbian-linux-dtb-${kver}_*.deb" -print -quit)"
    [ -f "$dtbdeb" ] || fail "matching DTB package missing for $kver"
    content_img="$(dpkg-deb -c "$imgdeb")"
    grep -q "boot/corbian/$kver/Image" <<<"$content_img" || fail "canonical Image missing from package $kver"
    grep -q "lib/modules/$kver/updates/dkms/cvitek_rtos_cmdqu.ko" <<<"$content_img" || fail "cvitek_rtos_cmdqu missing from package $kver"
    grep -q "cv181x_tpu.ko" <<<"$content_img" || fail "cv181x_tpu missing from package $kver"
    modcount="$(printf '%s\n' "$content_img" | grep -c "lib/modules/$kver/.*\.ko")"
    [ "$modcount" -ge 100 ] || fail "too few modules in image package $kver: $modcount"
    echo "OK: kernel package $kver structurally verified (modules: $modcount)"
    kroot="$tmp/kernel-fakeroot-$kver"
    mkdir -p "$kroot/boot/dtb/sophgo" "$kroot/lib/modules" "$kroot/var/lib/dpkg/info"
    echo stock-image > "$kroot/boot/Image"
    echo stock-dtb > "$kroot/boot/dtb/sophgo/sg2000-milkv-duo-s.dtb"
    dpkg-deb -x "$imgdeb" "$kroot"
    dpkg-deb -x "$dtbdeb" "$kroot"
    CORBIAN_TEST_ROOT="$kroot" CORBIAN_SKIP_HW_CHECK=1 sh "$tmp/ctrl-$(basename "$imgdeb" .deb)/preinst" install
    CORBIAN_TEST_ROOT="$kroot" CORBIAN_SKIP_HW_CHECK=1 sh "$tmp/ctrl-$(basename "$imgdeb" .deb)/postinst" configure 2>&1 | sed 's/^/  /'
    [ "$(cat "$kroot/boot/Image")" = "$(cat "$kroot/boot/corbian/$kver/Image")" ] || fail "fake-root installation of Image failed ($kver)"
    [ -f "$kroot/boot/corbian-stock-backup/stock-original/Image" ] || fail "stock Image backup missing ($kver)"
    CORBIAN_TEST_ROOT="$kroot" CORBIAN_SKIP_HW_CHECK=1 sh "$tmp/ctrl-$(basename "$dtbdeb" .deb)/postinst" configure 2>&1 | sed 's/^/  /'
    [ "$(cat "$kroot/boot/dtb/sophgo/sg2000-milkv-duo-s.dtb")" = "$(cat "$kroot/boot/corbian/$kver/dtb/sg2000-milkv-duo-s.dtb")" ] || fail "fake-root installation of DTB failed ($kver)"
    CORBIAN_TEST_ROOT="$kroot" sh "$kroot/usr/sbin/corbian-stock-rollback" >/dev/null
    [ "$(cat "$kroot/boot/Image")" = "stock-image" ] || fail "fake-root rollback of Image failed ($kver)"
    [ "$(cat "$kroot/boot/dtb/sophgo/sg2000-milkv-duo-s.dtb")" = "stock-dtb" ] || fail "fake-root rollback of DTB failed ($kver)"
  done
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
