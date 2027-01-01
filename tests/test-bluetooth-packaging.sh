#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Structure/control checks and offline packaging build checks for
# corbian-bluetooth (meta package) and the corbian-platform Bluetooth files
# (no board, no network).
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PKG="$ROOT/packaging/corbian-bluetooth"
PLATFORM="$ROOT/packaging/corbian-platform"

tmp="$(mktemp -d "${TMPDIR:-/tmp}/corbian-bluetooth-test.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT

fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
pass() { printf 'OK: %s\n' "$*"; }

for f in debian/control debian/copyright debian/changelog debian/install README.md; do
  [ -s "$PKG/$f" ] || fail "missing/empty packaging/corbian-bluetooth/$f"
done
pass "package skeleton files present"

ctrl="$PKG/debian/control"
for field in Package Architecture Maintainer Section Priority Depends Description; do
  grep -q "^$field: " "$ctrl" || fail "control: missing field $field"
done
grep -qx 'Package: corbian-bluetooth' "$ctrl" || fail "control: wrong package name"
grep -qx 'Architecture: all' "$ctrl" || fail "control: Architecture must be all"
depends="$(grep '^Depends: ' "$ctrl")"
printf '%s' "$depends" | grep -q 'bluez' || fail "control: bluez dependency missing"
printf '%s' "$depends" | grep -q 'rfkill' || fail "control: rfkill dependency missing"
if grep -qE '^(Version|Installed-Size): ' "$ctrl"; then
  fail "source control must not contain Version/Installed-Size (builder adds them)"
fi
pass "control fields and dependencies"

top="$(sed -n '1s/^[^ ]* (\([^)]*\)).*/\1/p' "$PKG/debian/changelog")"
[ -n "$top" ] || fail "changelog: cannot parse version"
head -n1 "$PKG/debian/changelog" | grep -q '^corbian-bluetooth (' \
  || fail "changelog: first line must name corbian-bluetooth"
grep -q '^Architecture:' "$ctrl" && grep -q '^Package:' "$ctrl"
pass "changelog version $top parses like the builder expects"

# debian/install must be comment-only for a meta package (builder reads it).
while read -r src _rest; do
  case "$src" in ''|'#'*) continue ;; esac
  fail "meta package install list must not reference files: $src"
done < "$PKG/debian/install"
pass "meta package carries no payload files"

grep -q 'SPDX-License-Identifier: LicenseRef-CPUL-1.1' "$PKG/README.md" \
  || fail "README.md missing SPDX notice"
grep -q 'PACKAGES' "$PKG/README.md" \
  || fail "README.md must document that the package is in PACKAGES"
grep -q '2026-12-31' "$PKG/README.md" \
  || fail "README.md must document the 2026-12-31 board verification"
grep -q 'CPUL-1.1' "$PKG/debian/copyright" || fail "copyright: CPUL-1.1 missing"
pass "README/copyright notices and board verification note"

# Platform side: BT attach script/unit shipped, BT module listed.
grep -q 'usr/lib/corbian/btattach' "$PLATFORM/debian/install" \
  || fail "platform install missing btattach"
grep -q 'usr/lib/systemd/system/corbian-btattach.service' "$PLATFORM/debian/install" \
  || fail "platform install missing corbian-btattach.service"
[ -x "$PLATFORM/files/usr/lib/corbian/btattach" ] \
  || fail "btattach script not executable"
head -n1 "$PLATFORM/files/usr/lib/corbian/btattach" | grep -q '^#!/bin/sh$' \
  || fail "btattach must be POSIX sh"
grep -q 'SPDX-License-Identifier: LicenseRef-CPUL-1.1' \
  "$PLATFORM/files/usr/lib/corbian/btattach" || fail "btattach missing SPDX"
grep -q 'SPDX-License-Identifier: LicenseRef-CPUL-1.1' \
  "$PLATFORM/files/usr/lib/systemd/system/corbian-btattach.service" \
  || fail "unit missing SPDX"
grep -q '^aic8800_btlpm$' "$PLATFORM/files/etc/modules-load.d/corbian.conf" \
  || fail "platform modules-load missing aic8800_btlpm"
pass "platform package ships btattach script, unit and module"

# Release wiring must be present (build, image packages, required units).
grep '^PACKAGES=' "$ROOT/packaging/build-packages.sh" \
  | grep -q '"corbian-platform" "corbian-bluetooth"' \
  || fail "corbian-bluetooth not in build-packages.sh PACKAGES after corbian-platform"
grep '^pkg_list=' "$ROOT/scripts/build-rootfs.sh" | grep -q 'bluez' \
  || fail "bluez missing in build-rootfs.sh pkg_list"
grep -Fq -- '--include="$C906L_DEB" --include="$BT_DEB"' "$ROOT/scripts/build-rootfs.sh" \
  || fail "corbian-bluetooth deb not included in build-rootfs.sh"
grep '^pkg_list=' "$ROOT/scripts/build-rootfs.sh" | grep -q 'rfkill' \
  || fail "rfkill missing in build-rootfs.sh pkg_list"
grep '^required_units=' "$ROOT/scripts/rootfs-customize.sh" \
  | grep -q 'corbian-btattach.service' \
  || fail "corbian-btattach.service missing in rootfs-customize.sh required_units"
pass "release wiring present (build, pkg_list, required_units)"

if command -v dpkg-deb >/dev/null 2>&1; then
  # Offline build check of the meta package via explicit builder argument.
  d1="$tmp/pool1"; d2="$tmp/pool2"
  mkdir -p "$d1" "$d2"
  CORBIAN_POOL_DIR="$d1" bash "$ROOT/packaging/build-packages.sh" corbian-bluetooth >/dev/null 2>&1 \
    || fail "explicit build of corbian-bluetooth failed"
  CORBIAN_POOL_DIR="$d2" bash "$ROOT/packaging/build-packages.sh" corbian-bluetooth >/dev/null 2>&1 \
    || fail "second explicit build of corbian-bluetooth failed"
  deb1="$(ls "$d1"/main/*/corbian-bluetooth/*.deb 2>/dev/null | head -n1)"
  deb2="$(ls "$d2"/main/*/corbian-bluetooth/*.deb 2>/dev/null | head -n1)"
  [ -n "$deb1" ] && [ -n "$deb2" ] || fail "built .deb not found"
  h1="$(sha256sum "$deb1" | awk '{print $1}')"
  h2="$(sha256sum "$deb2" | awk '{print $1}')"
  [ "$h1" = "$h2" ] || fail "corbian-bluetooth .deb build is not reproducible"
  dpkg-deb --field "$deb1" Package | grep -qx 'corbian-bluetooth' || fail "deb Package field wrong"
  dpkg-deb --field "$deb1" Architecture | grep -qx 'all' || fail "deb Architecture wrong"
  dpkg-deb --field "$deb1" Depends | grep -q 'bluez' || fail "deb Depends missing bluez"
  dpkg-deb --field "$deb1" Depends | grep -q 'rfkill' || fail "deb Depends missing rfkill"
  dpkg-deb --contents "$deb1" | grep -q 'usr/share/doc/corbian-bluetooth/README.md' \
    || fail "deb missing README"
  pass "explicit offline .deb build reproducible ($h1)"

  # Offline build check of corbian-platform: BT prepare script (executable),
  # unit, modules-load and modprobe.d must be packaged, without secrets.
  pdir="$tmp/platform-pool"
  mkdir -p "$pdir"
  CORBIAN_POOL_DIR="$pdir" bash "$ROOT/packaging/build-packages.sh" corbian-platform >/dev/null 2>&1 \
    || fail "explicit build of corbian-platform failed"
  pdeb="$(ls "$pdir"/main/*/corbian-platform/*.deb 2>/dev/null | head -n1)"
  [ -n "$pdeb" ] || fail "built corbian-platform .deb not found"
  pext="$tmp/platform-ext"
  dpkg-deb -x "$pdeb" "$pext"
  for f in usr/lib/corbian/btattach \
           usr/lib/systemd/system/corbian-btattach.service \
           etc/modules-load.d/corbian.conf \
           etc/modprobe.d/corbian-aic8800.conf; do
    [ -f "$pext/$f" ] || fail "corbian-platform deb missing $f"
  done
  [ -x "$pext/usr/lib/corbian/btattach" ] \
    || fail "corbian-platform deb btattach not executable"
  if find "$pext" -type f \( -name '*.key' -o -name '*.pem' \) | grep -q .; then
    fail "corbian-platform deb contains key files"
  fi
  if grep -rIq 'PRIVATE KEY' "$pext"; then
    fail "corbian-platform deb payload contains a private key marker"
  fi
  pass "corbian-platform .deb contains BT files and no secrets"
else
  echo "SKIP: dpkg-deb not available for package build checks"
fi

echo "test-bluetooth-packaging: OK"
