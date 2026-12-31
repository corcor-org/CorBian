#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Build the kernel/DTB test packages from an existing kernel build.
# Reproducible package build (SOURCE_DATE_EPOCH, umask 022, --root-owner-group);
# The package content matches the provided build artifacts exactly (hashes
# are recorded in evidence).
set -euo pipefail
umask 022
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
POOL="${CORBIAN_POOL_DIR:-$ROOT/apt/pool}"
KVER="${CORBIAN_KERNEL_KVER:-7.3.10-corevo-xtheadvector-exp}"
PKGVER="${CORBIAN_KERNEL_PKGVER:-1.0.0~exp2}"
case "$KVER" in
  *-xtheadvector-exp)
    CHANNEL="experimental"
    ;;
  *)
    CHANNEL="stable"
    ;;
esac
ART="${CORBIAN_KERNEL_ARTIFACTS:-$ROOT/build/artifacts}"
MODSRC="${CORBIAN_KERNEL_MODULES:-$ROOT/build/modules/lib/modules/$KVER}"

if [ -z "${SOURCE_DATE_EPOCH:-}" ]; then
  if [ -s "$ROOT/packaging/SOURCE_DATE_EPOCH" ]; then
    SOURCE_DATE_EPOCH="$(tr -d '[:space:]' < "$ROOT/packaging/SOURCE_DATE_EPOCH")"
  else
    SOURCE_DATE_EPOCH="$(git -C "$ROOT" log -1 --format=%ct)"
  fi
fi
export SOURCE_DATE_EPOCH LC_ALL=C

log() { printf '== %s\n' "$*" >&2; }
die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

[ -f "$ART/Image" ] || die "missing: $ART/Image"
[ -f "$ART/System.map" ] || die "missing: $ART/System.map"
[ -f "$ART/config" ] || die "missing: $ART/config"
DTB="$ART/sg2000-milkv-duo-s.dtb"
[ -f "$DTB" ] || die "missing: $DTB"
[ -d "$MODSRC" ] || die "missing: $MODSRC"
[ -f "$MODSRC/cvitek_rtos_cmdqu.ko.zst" ] || \
  [ -n "$(find "$MODSRC" -name 'cvitek_rtos_cmdqu.ko*' -print -quit)" ] || die "cvitek_rtos_cmdqu missing"
symout="$(find "$MODSRC" -type l ! -name build ! -name source -print -quit)"
[ -z "$symout" ] || die "unexpected symlinks in module tree: $symout"

render_script() {
  local src="$1" helper="$2" out="$3"
  {
    head -n 1 "$src"
    sed -e "s/@KVER@/$KVER/g" "$helper"
    tail -n +2 "$src" | grep -v '^[.] .*boot-common\.sh"$' || true
  } > "$out"
  chmod 0755 "$out"
}

finish_pkg() {
  local pkg="$1" srcdir="$2" stage="$3" outdir outfile installed_size
  install -d -m 0755 "$stage/usr/share/doc/$pkg"
  install -m 0644 "$ROOT/packaging/$srcdir/debian/copyright" "$stage/usr/share/doc/$pkg/copyright"
  changelog="$ROOT/packaging/$srcdir/debian/changelog"
  if [ "$CHANNEL" = "stable" ] && [ -f "$changelog.stable" ]; then
    changelog="$changelog.stable"
  fi
  gzip -9n -c "$changelog" > "$stage/usr/share/doc/$pkg/changelog.Debian.gz"
  chmod 0644 "$stage/usr/share/doc/$pkg/changelog.Debian.gz"
  ( cd "$stage" && find . -path ./DEBIAN -prune -o -type f -print | sed 's|^\./||' | sort \
      | xargs -r md5sum > DEBIAN/md5sums )
  chmod 0644 "$stage/DEBIAN/md5sums"
  installed_size="$(du -sk --exclude=DEBIAN "$stage" | awk '{print $1}')"
  {
    control="$ROOT/packaging/$srcdir/debian/control"
    if [ "$CHANNEL" = "stable" ] && [ -f "$control.stable" ]; then
      control="$control.stable"
    fi
    awk -v v="$PKGVER" 'NR==1 { print; print "Version: " v; next } { print }' \
      "$control" | sed -e "s/\${CORBIAN_KVER_PKG_VERSION}/$PKGVER/g" \
                        -e "s/@KVER@/$KVER/g"
    printf 'Installed-Size: %s\n' "$installed_size"
  } > "$stage/DEBIAN/control"
  chmod 0644 "$stage/DEBIAN/control"
  outdir="$POOL/main/${pkg:0:1}/$pkg"
  install -d -m 0755 "$POOL" "$POOL/main" "$POOL/main/${pkg:0:1}" "$outdir"
  chmod 0755 "$POOL" "$POOL/main" "$POOL/main/${pkg:0:1}" "$outdir"
  outfile="$outdir/${pkg}_${PKGVER}_riscv64.deb"
  rm -f -- "$outfile"
  dpkg-deb --root-owner-group -Zxz --build "$stage" "$outfile" >/dev/null
  log "built: ${outfile#"$ROOT"/}"
  sha256sum "$outfile" | sed "s|$ROOT/||"
}

# --- image ---
pkg="corbian-linux-image-$KVER"
stage="$(mktemp -d)"; trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/DEBIAN" "$stage/boot/corbian/$KVER" "$stage/usr/lib/corbian" \
  "$stage/usr/sbin" "$stage/lib/modules/$KVER" \
  "$stage/usr/lib/systemd/system"
chmod 0755 "$stage"
install -m 0644 "$ART/Image" "$stage/boot/corbian/$KVER/Image"
install -m 0644 "$ART/System.map" "$stage/boot/corbian/$KVER/System.map"
install -m 0644 "$ART/config" "$stage/boot/corbian/$KVER/config"
sed -e "s/@KVER@/$KVER/g" \
  "$ROOT/packaging/corbian-linux-image/files/usr/lib/corbian/boot-common.sh" \
  > "$stage/usr/lib/corbian/boot-common.sh"
chmod 0755 "$stage/usr/lib/corbian/boot-common.sh"
install -m 0755 "$ROOT/packaging/corbian-linux-image/files/usr/sbin/corbian-stock-rollback" \
  "$stage/usr/sbin/corbian-stock-rollback"
install -m 0755 "$ROOT/packaging/corbian-linux-image/files/usr/sbin/corbian-boot-confirm" \
  "$stage/usr/sbin/corbian-boot-confirm"
install -d -m 0755 "$stage/usr/share/man/man8"
gzip -9 -n -c "$ROOT/packaging/corbian-linux-image/man/corbian-boot-confirm.8" > "$stage/usr/share/man/man8/corbian-boot-confirm.8.gz"
gzip -9 -n -c "$ROOT/packaging/corbian-linux-image/man/corbian-stock-rollback.8" > "$stage/usr/share/man/man8/corbian-stock-rollback.8.gz"
chmod 0644 "$stage/usr/share/man/man8/corbian-boot-confirm.8.gz" "$stage/usr/share/man/man8/corbian-stock-rollback.8.gz"
install -m 0644 "$ROOT/packaging/corbian-linux-image/files/usr/lib/systemd/system/corbian-boot-confirm.service" \
  "$stage/usr/lib/systemd/system/corbian-boot-confirm.service"
# Copy modules without build/source references to the build host
cp -a "$MODSRC/." "$stage/lib/modules/$KVER/"
rm -f "$stage/lib/modules/$KVER/build" "$stage/lib/modules/$KVER/source"
find "$stage/lib/modules/$KVER" -type d -exec chmod 0755 {} +
find "$stage/lib/modules/$KVER" -type f -exec chmod 0644 {} +
for s in preinst postinst postrm; do
  sed -e "s/@KVER@/$KVER/g" -e "s/@VERSION@/$PKGVER/g" -e "s/@PKG@/$pkg/g" \
    "$ROOT/packaging/corbian-linux-image/scripts/$s" > "$stage/DEBIAN/$s"
  render_script "$stage/DEBIAN/$s" \
    "$ROOT/packaging/corbian-linux-image/files/usr/lib/corbian/boot-common.sh" \
    "$stage/DEBIAN/$s.rendered"
  mv "$stage/DEBIAN/$s.rendered" "$stage/DEBIAN/$s"
done
finish_pkg "$pkg" "corbian-linux-image" "$stage"
rm -rf "$stage"; trap - EXIT

# --- dtb ---
pkg="corbian-linux-dtb-$KVER"
stage="$(mktemp -d)"; trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/DEBIAN" "$stage/boot/corbian/$KVER/dtb" "$stage/usr/lib/corbian"
chmod 0755 "$stage"
install -m 0644 "$DTB" "$stage/boot/corbian/$KVER/dtb/sg2000-milkv-duo-s.dtb"
sed -e "s/@KVER@/$KVER/g" \
  "$ROOT/packaging/corbian-linux-image/files/usr/lib/corbian/boot-common.sh" \
  > "$stage/usr/lib/corbian/dtb-boot-common.sh"
chmod 0755 "$stage/usr/lib/corbian/dtb-boot-common.sh"
for s in preinst postinst postrm; do
  sed -e "s/@KVER@/$KVER/g" -e "s/@VERSION@/$PKGVER/g" -e "s/@PKG@/$pkg/g" \
    "$ROOT/packaging/corbian-linux-dtb/scripts/$s" > "$stage/DEBIAN/$s"
  render_script "$stage/DEBIAN/$s" \
    "$ROOT/packaging/corbian-linux-image/files/usr/lib/corbian/boot-common.sh" \
    "$stage/DEBIAN/$s.rendered"
  mv "$stage/DEBIAN/$s.rendered" "$stage/DEBIAN/$s"
done
finish_pkg "$pkg" "corbian-linux-dtb" "$stage"
rm -rf "$stage"; trap - EXIT
