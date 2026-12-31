#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Real dpkg/dpkg-deb test of corbian-update package rollback in an isolated root.
set -euo pipefail
export PATH="/usr/sbin:/sbin:$PATH"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPT="$ROOT/packaging/corbian-repo/files/corbian-update"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
isroot=0; [ "$(id -u)" -eq 0 ] && isroot=1
if [ "$isroot" -eq 0 ]; then export CORBIAN_DPKG_FORCE_NOT_ROOT=1; fi

mkpkg() {
  local ver="$1" out="$2" change="$3" extra="$4" remove="$5"
  local d="$tmp/pkg-$ver"
  rm -rf "$d"; mkdir -p "$d/DEBIAN" "$d/usr/share/rollback-demo"
  cat > "$d/DEBIAN/control" <<EOF
Package: rollback-demo
Version: $ver
Architecture: all
Maintainer: CorBian Test <test@corbian.invalid>
Description: CorBian rollback test package
EOF
  printf 'same\n' > "$d/usr/share/rollback-demo/keep.txt"
  printf '%s\n' "$change" > "$d/usr/share/rollback-demo/change.txt"
  printf '%s\n' "$remove" > "$d/usr/share/rollback-demo/remove.txt"
  if [ "$extra" = 1 ]; then printf 'added-v2\n' > "$d/usr/share/rollback-demo/added.txt"; fi
  dpkg-deb --root-owner-group --build "$d" "$out" >/dev/null
}
mkpkg 1.0 "$tmp/v1.deb" v1-value 0 v1-only
mkpkg 2.0 "$tmp/v2.deb" v2-value 1 v1-only

root="$tmp/root"
mkdir -p "$root/var/lib/dpkg"/{info,updates,triggers} \
  "$root/var/lib/apt/lists/partial" "$root/var/cache/apt/archives/partial" \
  "$root/etc/apt" "$root/boot" "$root/lib/modules/$(uname -r)" \
  "$root/usr/share/doc"
: > "$root/var/lib/dpkg/status"
: > "$root/var/lib/dpkg/extended_states"
: > "$root/var/lib/apt/extended_states"
printf 'boot-v1\n' > "$root/boot/Image"
printf 'mod-v1\n' > "$root/lib/modules/$(uname -r)/modules.dep"
dpkg_cmd_test() { if [ "$isroot" -eq 1 ]; then dpkg --root="$root" "$@"; else dpkg --root="$root" --force-not-root --force-script-chrootless "$@"; fi; }
dpkg_cmd_test -i "$tmp/v1.deb" >/dev/null
[ "$(cat "$root/usr/share/rollback-demo/change.txt")" = v1-value ]

bak="$tmp/backup"
mkdir -p "$bak/packages"
tar -C "$root" -czf "$bak/boot.tar.gz" boot
tar -C "$root" -czf "$bak/lib-modules.tar.gz" "lib/modules"
cp -a "$root/var/lib/dpkg/status" "$bak/dpkg-status"
cp -a "$root/var/lib/dpkg/extended_states" "$bak/dpkg-extended_states"
cp -a "$root/var/lib/apt/extended_states" "$bak/apt-extended_states"
cp -a "$tmp/v1.deb" "$bak/packages/rollback-demo_1.0_all.deb"
printf 'rollback-demo\t1.0\n' > "$bak/package-plan.txt"
(cd "$bak" && { find . -maxdepth 1 -type f ! -name manifest.sha256 -printf '%f\n' | sort | xargs sha256sum; sha256sum packages/*.deb; } > manifest.sha256)
# Install v2 over v1: new/changed/deleted file state.
dpkg_cmd_test -i "$tmp/v2.deb" >/dev/null
printf 'boot-v2\n' > "$root/boot/Image"
[ -f "$root/usr/share/rollback-demo/added.txt" ]
[ -f "$root/usr/share/rollback-demo/change.txt" ]
[ "$(cat "$root/usr/share/rollback-demo/change.txt")" = v2-value ]

# shellcheck disable=SC1090
source "$SCRIPT"
CORBIAN_ROOT="$root"
BACKUP_DIR="$bak"
rollback_from_backup >/tmp/rollback.out 2>&1
[ "$(cat "$root/usr/share/rollback-demo/change.txt")" = v1-value ]
[ -f "$root/usr/share/rollback-demo/remove.txt" ]
[ ! -e "$root/usr/share/rollback-demo/added.txt" ]
[ "$(cat "$root/boot/Image")" = boot-v1 ]
ver="$(dpkg-query --admindir="$root/var/lib/dpkg" -W -f='${Version}' rollback-demo)"
[ "$ver" = 1.0 ]
[ -z "$(dpkg_cmd_test --audit 2>&1)" ]
apt-get -o "Dir::State=$root/var/lib/apt" -o "Dir::Cache=$root/var/cache/apt" \
  -o "Dir::Etc=$root/etc/apt" -o "Dir::State::status=$root/var/lib/dpkg/status" \
  check >/dev/null 2>&1
echo "OK: real dpkg rollback restores package files, version, boot files and passes dpkg --audit/apt-get check"

# Missing manifest must fail explicitly.
cp -a "$bak" "$tmp/no-manifest"
rm -f "$tmp/no-manifest/manifest.sha256"
BACKUP_DIR="$tmp/no-manifest"
if rollback_from_backup >/dev/null 2>&1; then echo "FAIL: missing manifest accepted" >&2; exit 1; fi
echo "OK: missing manifest rejected"

# Empty manifest must fail explicitly.
cp -a "$bak" "$tmp/empty-manifest"
: > "$tmp/empty-manifest/manifest.sha256"
BACKUP_DIR="$tmp/empty-manifest"
if rollback_from_backup >/dev/null 2>&1; then echo "FAIL: empty manifest accepted" >&2; exit 1; fi
echo "OK: empty manifest rejected"

# Missing package archive must fail explicitly.
cp -a "$bak" "$tmp/no-deb"
rm -f "$tmp/no-deb/packages/rollback-demo_1.0_all.deb"
(cd "$tmp/no-deb" && { find . -maxdepth 1 -type f ! -name manifest.sha256 -printf '%f\n' | sort | xargs sha256sum; for f in packages/*.deb; do if [ -f "$f" ]; then sha256sum "$f"; fi; done; } > manifest.sha256)
BACKUP_DIR="$tmp/no-deb"
if rollback_from_backup >/dev/null 2>&1; then echo "FAIL: missing package archive accepted" >&2; exit 1; fi
echo "OK: missing package archive rejected"

# Package version/file absent from packages must fail explicitly.
cp -a "$bak" "$tmp/wrong-plan"
rm -f "$tmp/wrong-plan/packages/rollback-demo_1.0_all.deb"
printf 'rollback-demo\t9.9\n' > "$tmp/wrong-plan/package-plan.txt"
(cd "$tmp/wrong-plan" && { find . -maxdepth 1 -type f ! -name manifest.sha256 -printf '%f\n' | sort | xargs sha256sum; for f in packages/*.deb; do if [ -f "$f" ]; then sha256sum "$f"; fi; done; } > manifest.sha256)
BACKUP_DIR="$tmp/wrong-plan"
if rollback_from_backup >/dev/null 2>&1; then echo "FAIL: missing planned version accepted" >&2; exit 1; fi
echo "OK: missing planned package version rejected"
echo "test-package-rollback: OK"
