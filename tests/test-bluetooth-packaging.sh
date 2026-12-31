#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Structure/control checks for the optional corbian-bluetooth meta package
# skeleton and the corbian-platform Bluetooth files (no build, no board).
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PKG="$ROOT/packaging/corbian-bluetooth"
PLATFORM="$ROOT/packaging/corbian-platform"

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
grep -qi 'next build' "$PKG/README.md" \
  || fail "README.md must state that the package needs the next build"
grep -q 'CPUL-1.1' "$PKG/debian/copyright" || fail "copyright: CPUL-1.1 missing"
pass "README/copyright notices and build-status hint"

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

# Offline draft must not be wired into the build/image yet (feature freeze).
grep -q '"corbian-bluetooth"' "$ROOT/packaging/build-packages.sh" \
  && fail "corbian-bluetooth unexpectedly added to build-packages.sh"
grep -q 'corbian-bluetooth' "$ROOT/scripts/build-rootfs.sh" \
  && fail "corbian-bluetooth unexpectedly wired into build-rootfs.sh"
pass "no release wiring yet (draft only)"

# Offline build check of the meta package via explicit builder argument.
if command -v dpkg-deb >/dev/null 2>&1; then
  d1="$(mktemp -d)"; d2="$(mktemp -d)"
  trap 'rm -rf "$d1" "$d2"' EXIT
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
else
  echo "SKIP: dpkg-deb not available for corbian-bluetooth build check"
fi

echo "test-bluetooth-packaging: OK"
