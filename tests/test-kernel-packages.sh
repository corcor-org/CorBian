#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
# Test package build + maintainer scripts (backup/install/rollback) with dummy artifacts
# in an isolated test root (no real root/board changes).
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
T="$(mktemp -d "${TMPDIR:-/tmp}/corbian-kpkgtest.XXXXXX")"
trap 'rm -rf "$T"' EXIT
KVER=7.3.10-corevo-xtheadvector-exp
mkdir -p "$T/art" "$T/mods/updates/dkms" "$T/pool" "$T/root/boot/dtb/sophgo" "$T/root/lib/modules" "$T/root/proc/device-tree"
for f in Image System.map config; do echo "dummy-$f" > "$T/art/$f"; done
echo dummy-dtb > "$T/art/sg2000-milkv-duo-s.dtb"
echo dummy-cmdqu > "$T/mods/updates/dkms/cvitek_rtos_cmdqu.ko.zst"
echo stock-image > "$T/root/boot/Image"
echo stock-dtb > "$T/root/boot/dtb/sophgo/sg2000-milkv-duo-s.dtb"
mkdir -p "$T/root/lib/modules/$KVER"; echo old > "$T/root/lib/modules/$KVER/old.ko"

CORBIAN_POOL_DIR="$T/pool" CORBIAN_KERNEL_ARTIFACTS="$T/art" \
CORBIAN_KERNEL_MODULES="$T/mods" bash "$ROOT/packaging/build-kernel-packages.sh" >/dev/null
IMG_DEB="$T/pool/main/c/corbian-linux-image-$KVER/corbian-linux-image-${KVER}_1.0.0~exp2_riscv64.deb"
DTB_DEB="$T/pool/main/c/corbian-linux-dtb-$KVER/corbian-linux-dtb-${KVER}_1.0.0~exp2_riscv64.deb"
[ -f "$IMG_DEB" ] && [ -f "$DTB_DEB" ] || { echo "packages missing" >&2; exit 1; }
dpkg-deb -I "$IMG_DEB" > "$T/ctrl-info.txt"
dpkg-deb -c "$IMG_DEB" > "$T/contents.txt"
grep -q "Version: 1.0.0~exp2" "$T/ctrl-info.txt"
grep -q "lib/modules/$KVER/updates/dkms/cvitek_rtos_cmdqu.ko.zst" "$T/contents.txt"
! grep -q "lib/modules/$KVER/build" "$T/contents.txt"
dpkg-deb -e "$IMG_DEB" "$T/ctrl-img"; dpkg-deb -e "$DTB_DEB" "$T/ctrl-dtb"
for s in preinst postinst postrm; do sh -n "$T/ctrl-img/$s"; done

CORBIAN_TEST_ROOT="$T/root" CORBIAN_SKIP_HW_CHECK=1 sh "$T/ctrl-img/preinst" install
dpkg-deb -x "$IMG_DEB" "$T/root"; dpkg-deb -x "$DTB_DEB" "$T/root"
CORBIAN_TEST_ROOT="$T/root" CORBIAN_SKIP_HW_CHECK=1 sh "$T/ctrl-img/postinst" configure
CORBIAN_TEST_ROOT="$T/root" CORBIAN_SKIP_HW_CHECK=1 sh "$T/ctrl-dtb/postinst" configure
[ "$(cat "$T/root/boot/Image")" = "dummy-Image" ] || { echo "Image not replaced" >&2; exit 1; }
[ "$(cat "$T/root/boot/dtb/sophgo/sg2000-milkv-duo-s.dtb")" = "dummy-dtb" ] || { echo "DTB not replaced" >&2; exit 1; }
[ -f "$T/root/boot/corbian-stock-backup/stock-original/Image" ] || { echo "backup missing" >&2; exit 1; }
grep -q '/boot/Image' "$T/root/boot/corbian-stock-backup/stock-original/MANIFEST"
ls -d "$T/root/lib/modules/$KVER".corbian-prev-* >/dev/null || { echo "previous module backup missing" >&2; exit 1; }

# Mirror real dpkg state: dpkg creates var/lib/dpkg/info/<pkg>.list on install,
# so the upgrade preinst sees the package as already installed.
mkdir -p "$T/root/var/lib/dpkg/info"
printf '/.\n/lib\n/lib/modules\n/lib/modules/%s\n' "$KVER" \
  > "$T/root/var/lib/dpkg/info/corbian-linux-image-$KVER.list"
printf '/.\n/boot\n/boot/dtb\n/boot/dtb/sophgo\n' \
  > "$T/root/var/lib/dpkg/info/corbian-linux-dtb-$KVER.list"

# Negative test: wrong device (without skip) must abort
if CORBIAN_TEST_ROOT="$T/root" sh "$T/ctrl-img/postinst" configure >/dev/null 2>&1; then
  echo "hardware check is not fail-closed" >&2; exit 1
fi

CORBIAN_TEST_ROOT="$T/root" sh "$T/root/usr/sbin/corbian-stock-rollback" >/dev/null
[ "$(cat "$T/root/boot/Image")" = "stock-image" ] || { echo "Image rollback failed" >&2; exit 1; }
[ "$(cat "$T/root/boot/dtb/sophgo/sg2000-milkv-duo-s.dtb")" = "stock-dtb" ] || { echo "DTB rollback failed" >&2; exit 1; }
[ -f "$T/root/lib/modules/$KVER/old.ko" ] || { echo "module rollback failed" >&2; exit 1; }
# Upgrade preinst must clear old vfat /boot package copies before unpack
CORBIAN_TEST_ROOT="$T/root" sh "$T/ctrl-img/preinst" upgrade
[ ! -e "$T/root/boot/corbian/$KVER/Image" ] || { echo "preinst upgrade did not clear vfat canonical Image" >&2; exit 1; }
[ ! -e "$T/root/boot/corbian/$KVER/System.map" ] || { echo "preinst upgrade did not clear vfat canonical System.map" >&2; exit 1; }
echo "test-kernel-packages: OK"
