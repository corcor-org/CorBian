#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
# Test package build + maintainer scripts (backup/install/upgrade/rollback) for
# both kernel channels with dummy artifacts in isolated test roots (no real
# root/board changes).
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CLEANUP=()
trap 'for d in "${CLEANUP[@]}"; do rm -rf "$d"; done' EXIT

run_channel() {
  local KVER="$1" PKGVER="$2" CHANNEL="$3"
  local T
  T="$(mktemp -d "${TMPDIR:-/tmp}/corbian-kpkgtest.XXXXXX")"
  CLEANUP+=("$T")
  mkdir -p "$T/art" "$T/mods/updates/dkms" "$T/pool" "$T/root/boot/dtb/sophgo" \
    "$T/root/boot/overlay-user" "$T/root/lib/modules" "$T/root/proc/device-tree" \
    "$T/root/proc/sys/kernel/random" "$T/root/lib/firmware" "$T/root/usr/lib/systemd/system"
  printf 'base\n' > "$T/root/boot/armbianEnv.txt"
  printf 'initrd\n' > "$T/root/boot/uInitrd"
  printf 'firmware\n' > "$T/root/lib/firmware/aic8800.bin"
  printf 'test-kernel\n' > "$T/root/proc/sys/kernel/osrelease"
  printf 'boot-before\n' > "$T/root/proc/sys/kernel/random/boot_id"
  for f in Image System.map config; do echo "dummy-$f" > "$T/art/$f"; done
  echo dummy-dtb > "$T/art/sg2000-milkv-duo-s.dtb"
  echo dummy-cmdqu > "$T/mods/updates/dkms/cvitek_rtos_cmdqu.ko.zst"
  echo stock-image > "$T/root/boot/Image"
  echo stock-dtb > "$T/root/boot/dtb/sophgo/sg2000-milkv-duo-s.dtb"
  mkdir -p "$T/root/lib/modules/$KVER"; echo old > "$T/root/lib/modules/$KVER/old.ko"

  CORBIAN_KERNEL_KVER="$KVER" CORBIAN_KERNEL_PKGVER="$PKGVER" \
  CORBIAN_POOL_DIR="$T/pool" CORBIAN_KERNEL_ARTIFACTS="$T/art" \
  CORBIAN_KERNEL_MODULES="$T/mods" bash "$ROOT/packaging/build-kernel-packages.sh" >/dev/null
  local IMG_DEB="$T/pool/main/c/corbian-linux-image-$KVER/corbian-linux-image-${KVER}_${PKGVER}_riscv64.deb"
  local DTB_DEB="$T/pool/main/c/corbian-linux-dtb-$KVER/corbian-linux-dtb-${KVER}_${PKGVER}_riscv64.deb"
  [ -f "$IMG_DEB" ] && [ -f "$DTB_DEB" ] || { echo "$CHANNEL: packages missing" >&2; exit 1; }
  dpkg-deb -I "$IMG_DEB" > "$T/ctrl-info.txt"
  dpkg-deb -I "$DTB_DEB" > "$T/ctrl-dtb-info.txt"
  dpkg-deb -c "$IMG_DEB" > "$T/contents.txt"
  dpkg-deb -f "$IMG_DEB" Package Provides Depends Conflicts > "$T/fields.txt"
  grep -q "^Package: corbian-linux-image-$KVER$" "$T/fields.txt"
  grep -q "^Provides: linux-image-$KVER$" "$T/fields.txt"
  grep -q "Version: $PKGVER$" "$T/ctrl-info.txt"
  grep -q "lib/modules/$KVER/updates/dkms/cvitek_rtos_cmdqu.ko.zst" "$T/contents.txt"
  ! grep -q "lib/modules/$KVER/build" "$T/contents.txt"
  [ "$(dpkg-deb -f "$DTB_DEB" Package)" = "corbian-linux-dtb-$KVER" ]
  grep -q "Version: $PKGVER$" "$T/ctrl-dtb-info.txt"
  grep -q "corbian-linux-image-$KVER (= $PKGVER)" <(dpkg-deb -f "$DTB_DEB" Depends)
  if [ "$CHANNEL" = "stable" ]; then
    grep -qi "stable channel" "$T/ctrl-info.txt"
    grep -qi "stable channel" "$T/ctrl-dtb-info.txt"
    grep -q "corbian-linux-image-7.3.10-corevo-xtheadvector-exp" <(dpkg-deb -f "$IMG_DEB" Conflicts)
    grep -q "corbian-linux-dtb-7.3.10-corevo-xtheadvector-exp" <(dpkg-deb -f "$DTB_DEB" Conflicts)
  else
    grep -qi "XTheadVector" "$T/ctrl-info.txt"
    grep -qi "XTheadVector" "$T/ctrl-dtb-info.txt"
    [ -z "$(dpkg-deb -f "$IMG_DEB" Conflicts)" ] || { echo "$CHANNEL: unexpected Conflicts" >&2; exit 1; }
  fi
  dpkg-deb -e "$IMG_DEB" "$T/ctrl-img"; dpkg-deb -e "$DTB_DEB" "$T/ctrl-dtb"
  for s in preinst postinst postrm; do sh -n "$T/ctrl-img/$s"; done

  CORBIAN_TEST_ROOT="$T/root" CORBIAN_SKIP_HW_CHECK=1 sh "$T/ctrl-img/preinst" install
  dpkg-deb -x "$IMG_DEB" "$T/root"; dpkg-deb -x "$DTB_DEB" "$T/root"
  grep -qF "CORBIAN_KVER=\"\${CORBIAN_KVER:-$KVER}\"" "$T/root/usr/lib/corbian/boot-common.sh"
  grep -qF "CORBIAN_KVER=\"\${CORBIAN_KVER:-$KVER}\"" "$T/root/usr/lib/corbian/dtb-boot-common.sh"
  CORBIAN_TEST_ROOT="$T/root" CORBIAN_SKIP_HW_CHECK=1 sh "$T/ctrl-img/postinst" configure
  CORBIAN_TEST_ROOT="$T/root" CORBIAN_SKIP_HW_CHECK=1 sh "$T/ctrl-dtb/postinst" configure
  [ "$(cat "$T/root/boot/Image")" = "dummy-Image" ] || { echo "$CHANNEL: Image not replaced" >&2; exit 1; }
  [ "$(cat "$T/root/boot/dtb/sophgo/sg2000-milkv-duo-s.dtb")" = "dummy-dtb" ] || { echo "$CHANNEL: DTB not replaced" >&2; exit 1; }
  # Fresh-root regression: /boot/dtb/sophgo may not exist before DTB postinst.
  rm -rf "$T/root/boot/dtb"
  CORBIAN_TEST_ROOT="$T/root" CORBIAN_SKIP_HW_CHECK=1 sh "$T/ctrl-dtb/postinst" configure
  [ "$(cat "$T/root/boot/dtb/sophgo/sg2000-milkv-duo-s.dtb")" = "dummy-dtb" ] || { echo "$CHANNEL: fresh-root DTB install failed" >&2; exit 1; }
  CORBIAN_TEST_ROOT="$T/root" CORBIAN_SKIP_HW_CHECK=1 CORBIAN_IMAGE_BUILD=1 SOURCE_DATE_EPOCH=1798374600 sh "$T/ctrl-dtb/postinst" configure
  grep -q '^boot_id_before=image-build$' "$T/root/var/lib/corbian/boot-pending" || { echo "$CHANNEL: image-build pending marker missing" >&2; exit 1; }
  grep -q '^activated_utc=2026-12-27T12:30:00Z$' "$T/root/var/lib/corbian/boot-pending" || { echo "$CHANNEL: deterministic activated_utc missing" >&2; exit 1; }
  [ -f "$T/root/boot/corbian-stock-backup/stock-original/Image" ] || { echo "$CHANNEL: backup missing" >&2; exit 1; }
  grep -q '/boot/Image' "$T/root/boot/corbian-stock-backup/stock-original/MANIFEST"
  ls -d "$T/root/lib/modules/$KVER".corbian-prev-* >/dev/null || { echo "$CHANNEL: previous module backup missing" >&2; exit 1; }

  # Mirror real dpkg state: dpkg creates var/lib/dpkg/info/<pkg>.list on install,
  # so the upgrade preinst sees the package as already installed.
  mkdir -p "$T/root/var/lib/dpkg/info"
  printf '/.\n/lib\n/lib/modules\n/lib/modules/%s\n' "$KVER" \
    > "$T/root/var/lib/dpkg/info/corbian-linux-image-$KVER.list"
  printf '/.\n/boot\n/boot/dtb\n/boot/dtb/sophgo\n' \
    > "$T/root/var/lib/dpkg/info/corbian-linux-dtb-$KVER.list"

  # Negative test: wrong device (without skip) must abort
  if CORBIAN_TEST_ROOT="$T/root" sh "$T/ctrl-img/postinst" configure >/dev/null 2>&1; then
    echo "$CHANNEL: hardware check is not fail-closed" >&2; exit 1
  fi

  CORBIAN_TEST_ROOT="$T/root" sh "$T/root/usr/sbin/corbian-stock-rollback" >/dev/null
  [ "$(cat "$T/root/boot/Image")" = "stock-image" ] || { echo "$CHANNEL: Image rollback failed" >&2; exit 1; }
  [ "$(cat "$T/root/boot/dtb/sophgo/sg2000-milkv-duo-s.dtb")" = "stock-dtb" ] || { echo "$CHANNEL: DTB rollback failed" >&2; exit 1; }
  [ -f "$T/root/lib/modules/$KVER/old.ko" ] || { echo "$CHANNEL: module rollback failed" >&2; exit 1; }
  # Upgrade preinst must clear old vfat /boot package copies before unpack
  CORBIAN_TEST_ROOT="$T/root" CORBIAN_SKIP_HW_CHECK=1 sh "$T/ctrl-img/preinst" upgrade
  [ ! -e "$T/root/boot/corbian/$KVER/Image" ] || { echo "$CHANNEL: preinst upgrade did not clear vfat canonical Image" >&2; exit 1; }
  [ ! -e "$T/root/boot/corbian/$KVER/System.map" ] || { echo "$CHANNEL: preinst upgrade did not clear vfat canonical System.map" >&2; exit 1; }
}

run_channel 7.3.10-corevo-xtheadvector-exp 1.0.0~exp2 experimental
run_channel 7.3.10-corevo 1.0.0 stable
echo "test-kernel-packages: OK (experimental + stable)"
