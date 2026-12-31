#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Portable target-identity checks for boot-common.sh and rendered preinst.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
R="$T/root"
mkdir -p "$R/proc/device-tree" "$R/boot/dtb/sophgo" "$R/etc/corbian" \
  "$R/sys/devices/platform/mock/mmcblk9/mmcblk9p1" \
  "$R/sys/devices/platform/mock/mmcblk9/mmcblk9p2" \
  "$R/sys/class/block/mmcblk9/device" "$T/bin" "$T/art" "$T/mods/updates/dkms" "$T/pool"
printf 'Milk-V Duo S\000' > "$R/proc/device-tree/model"
printf 'root=UUID=11111111-1111-1111-1111-111111111111 rootwait\n' > "$R/proc/cmdline"
printf '8GTF4R' > "$R/sys/class/block/mmcblk9/device/name"
: > "$R/sys/devices/platform/mock/mmcblk9/mmcblk9p1/partition"
: > "$R/sys/devices/platform/mock/mmcblk9/mmcblk9p2/partition"
ln -s ../../../devices/platform/mock/mmcblk9/mmcblk9p1 "$R/sys/class/block/mmcblk9p1"
ln -s ../../../devices/platform/mock/mmcblk9/mmcblk9p2 "$R/sys/class/block/mmcblk9p2"
printf 'boot\n' > "$R/boot/boot.scr"
printf 'initrd\n' > "$R/boot/uInitrd"
printf 'image\n' > "$R/boot/Image"
printf 'dtb\n' > "$R/boot/dtb/sophgo/sg2000-milkv-duo-s.dtb"
mkdir -p "$R/lib/firmware"

cat > "$T/bin/findmnt" <<'EOS'
#!/usr/bin/env bash
last="${!#}"
field=""
prev=""
for a in "$@"; do
  if [ "$prev" = "-no" ] || [ "$prev" = "-n" ] || [ "$prev" = "-o" ]; then :; fi
  prev="$a"
done
case " $* " in *" FSTYPE "*) field=fstype ;; *" SOURCE "*) field=source ;; *) field=source ;; esac
if [ "$field" = fstype ]; then
  if [ "$last" = "/boot" ]; then echo "${MOCK_BOOT_FSTYPE:-vfat}"; else echo "${MOCK_ROOT_FSTYPE:-ext4}"; fi
else
  if [ "$last" = "/boot" ]; then echo "${MOCK_BOOT_DEV:-/dev/mmcblk9p1}"; else echo "${MOCK_ROOT_DEV:-/dev/mmcblk9p2}"; fi
fi
EOS
cat > "$T/bin/blkid" <<'EOS'
#!/usr/bin/env bash
dev="${!#}"
if [ "$dev" = "${MOCK_BOOT_DEV:-/dev/mmcblk9p1}" ]; then echo "${MOCK_BOOT_UUID:-ABCD-1234}"; else echo "${MOCK_ROOT_UUID:-11111111-1111-1111-1111-111111111111}"; fi
EOS
cat > "$T/bin/df" <<'EOS'
#!/usr/bin/env bash
printf 'Filesystem 1024-blocks Used Available Capacity Mounted on\n'
printf '/dev/mock 1000000 1000 %s 1%% /boot\n' "${MOCK_DF_AVAIL:-200000}"
EOS
chmod +x "$T/bin/findmnt" "$T/bin/blkid" "$T/bin/df"

COMMON="$ROOT/packaging/corbian-linux-image/files/usr/lib/corbian/boot-common.sh"
check_ok() {
  if ! ( export CORBIAN_TEST_ROOT="$R" PATH="$T/bin:$PATH"; . "$COMMON"; corbian_hw_check ) >/dev/null 2>"$T/err"; then
    cat "$T/err" >&2
    return 1
  fi
}
expect_fail() {
  local name="$1"; shift
  if ( export CORBIAN_TEST_ROOT="$R" PATH="$T/bin:$PATH" "$@"; . "$COMMON"; corbian_hw_check ) >/dev/null 2>"$T/err"; then
    echo "FAIL: expected reject ($name)" >&2; exit 1
  fi
  grep -qi 'corbian: ERROR' "$T/err" || { echo "FAIL: no error message ($name)" >&2; cat "$T/err" >&2; exit 1; }
  echo "OK: rejected $name"
}
check_ok && echo "OK: portable hardware check passes"
( export CORBIAN_TEST_ROOT="$R" PATH="$T/bin:$PATH"; . "$COMMON"; corbian_hw_check >/dev/null 2>&1; corbian_save_profile >/dev/null 2>&1 )
[ -s "$R/etc/corbian/install-profile" ] || { echo "FAIL: profile not written" >&2; exit 1; }
grep -q '^model=Milk-V Duo S$' "$R/etc/corbian/install-profile"
check_ok && echo "OK: local installation profile matches"
printf 'Milk-V Duo 64M\000' > "$R/proc/device-tree/model"
expect_fail "wrong board model"
printf 'Milk-V Duo S\000' > "$R/proc/device-tree/model"
printf 'root=UUID=22222222-2222-2222-2222-222222222222 rootwait\n' > "$R/proc/cmdline"
expect_fail "cmdline UUID mismatch"
printf 'root=UUID=11111111-1111-1111-1111-111111111111 rootwait\n' > "$R/proc/cmdline"
MOCK_BOOT_DEV=/dev/mmcblk8p1 MOCK_BOOT_UUID=EFGH-5678 expect_fail "mixed root/boot devices"
mv "$R/boot" "$R/boot.missing"
expect_fail "missing /boot"
mv "$R/boot.missing" "$R/boot"
MOCK_DF_AVAIL=100 expect_fail "insufficient /boot space"
MOCK_ROOT_UUID=33333333-3333-3333-3333-333333333333 expect_fail "profile UUID mismatch" \
  bash -c 'printf "root=UUID=33333333-3333-3333-3333-333333333333 rootwait\n" > "$1/proc/cmdline"' _ "$R"

# Rendered preinst must abort before touching package copies/module directory.
KVER=7.3.10-corevo-xtheadvector-exp
printf 'x\n' > "$T/art/Image"; printf 'x\n' > "$T/art/System.map"; printf 'x\n' > "$T/art/config"
printf 'x\n' > "$T/art/sg2000-milkv-duo-s.dtb"
printf 'x\n' > "$T/mods/updates/dkms/cvitek_rtos_cmdqu.ko.zst"
CORBIAN_KERNEL_KVER="$KVER" CORBIAN_KERNEL_PKGVER=1.0.0~exp2 CORBIAN_POOL_DIR="$T/pool" \
  CORBIAN_KERNEL_ARTIFACTS="$T/art" CORBIAN_KERNEL_MODULES="$T/mods" \
  bash "$ROOT/packaging/build-kernel-packages.sh" >/dev/null
IMG_DEB="$T/pool/main/c/corbian-linux-image-$KVER/corbian-linux-image-${KVER}_1.0.0~exp2_riscv64.deb"
dpkg-deb -e "$IMG_DEB" "$T/ctrl"
mkdir -p "$R/lib/modules/$KVER" "$R/boot/corbian/$KVER" "$R/var/lib/dpkg/info"
printf 'old-keep\n' > "$R/lib/modules/$KVER/old.ko"
printf 'old-image\n' > "$R/boot/corbian/$KVER/Image"
printf 'old-map\n' > "$R/boot/corbian/$KVER/System.map"
printf '/.\n' > "$R/var/lib/dpkg/info/corbian-linux-image-$KVER.list"
if ( export CORBIAN_TEST_ROOT="$R" CORBIAN_SKIP_HW_CHECK=0 PATH="$T/bin:$PATH" MOCK_DF_AVAIL=100; sh "$T/ctrl/preinst" upgrade ) >/dev/null 2>"$T/preinst.err"; then
  echo "FAIL: preinst did not reject low space" >&2; exit 1
fi
[ -f "$R/lib/modules/$KVER/old.ko" ] && [ -f "$R/boot/corbian/$KVER/Image" ] && [ -f "$R/boot/corbian/$KVER/System.map" ] || {
  echo "FAIL: preinst mutated files before check failed" >&2; exit 1; }
echo "OK: rendered preinst aborts before mutations"
echo "test-hardware-profile: OK"
