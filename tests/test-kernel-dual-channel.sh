#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Host-side checks for both kernel channels: package identity, metadata,
# explicit channel conflict, dpkg conflict enforcement and kernel-select mapping.
# Uses dummy artifacts in isolated temp directories; no real root/board writes.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
T="$(mktemp -d "${TMPDIR:-/tmp}/corbian-dualchannel.XXXXXX")"
trap 'rm -rf "$T"' EXIT

EXP_KVER=7.3.10-corevo-xtheadvector-exp
STABLE_KVER=7.3.10-corevo
mkdir -p "$T/art" "$T/pool"
for f in Image System.map config; do echo "dummy-$f" > "$T/art/$f"; done
echo dummy-dtb > "$T/art/sg2000-milkv-duo-s.dtb"

build_channel() {
  local kver="$1" pkgver="$2"
  mkdir -p "$T/mods-$kver/updates/dkms"
  echo dummy-cmdqu > "$T/mods-$kver/updates/dkms/cvitek_rtos_cmdqu.ko.zst"
  CORBIAN_KERNEL_KVER="$kver" CORBIAN_KERNEL_PKGVER="$pkgver" \
  CORBIAN_POOL_DIR="$T/pool" CORBIAN_KERNEL_ARTIFACTS="$T/art" \
  CORBIAN_KERNEL_MODULES="$T/mods-$kver" \
    bash "$ROOT/packaging/build-kernel-packages.sh" >/dev/null
}
build_channel "$EXP_KVER" 1.0.0~exp2
build_channel "$STABLE_KVER" 1.0.0

EXP_IMG="$T/pool/main/c/corbian-linux-image-$EXP_KVER/corbian-linux-image-${EXP_KVER}_1.0.0~exp2_riscv64.deb"
EXP_DTB="$T/pool/main/c/corbian-linux-dtb-$EXP_KVER/corbian-linux-dtb-${EXP_KVER}_1.0.0~exp2_riscv64.deb"
ST_IMG="$T/pool/main/c/corbian-linux-image-$STABLE_KVER/corbian-linux-image-${STABLE_KVER}_1.0.0_riscv64.deb"
ST_DTB="$T/pool/main/c/corbian-linux-dtb-$STABLE_KVER/corbian-linux-dtb-${STABLE_KVER}_1.0.0_riscv64.deb"
for d in "$EXP_IMG" "$EXP_DTB" "$ST_IMG" "$ST_DTB"; do
  [ -f "$d" ] || { echo "missing package: $d" >&2; exit 1; }
done

# Unique package names and versions
[ "$(dpkg-deb -f "$ST_IMG" Package)" = "corbian-linux-image-$STABLE_KVER" ]
[ "$(dpkg-deb -f "$ST_DTB" Package)" = "corbian-linux-dtb-$STABLE_KVER" ]
[ "$(dpkg-deb -f "$EXP_IMG" Package)" = "corbian-linux-image-$EXP_KVER" ]
[ "$(dpkg-deb -f "$ST_IMG" Version)" = "1.0.0" ]
[ "$(dpkg-deb -f "$EXP_IMG" Version)" = "1.0.0~exp2" ]

# Explicit channel conflicts on the stable channel only (experimental control untouched)
grep -q "corbian-linux-image-$EXP_KVER" <(dpkg-deb -f "$ST_IMG" Conflicts)
grep -q "corbian-linux-dtb-$EXP_KVER" <(dpkg-deb -f "$ST_IMG" Conflicts)
grep -q "corbian-linux-image-$EXP_KVER" <(dpkg-deb -f "$ST_DTB" Conflicts)
grep -q "corbian-linux-dtb-$EXP_KVER" <(dpkg-deb -f "$ST_DTB" Conflicts)
[ -z "$(dpkg-deb -f "$EXP_IMG" Conflicts)" ] || { echo "experimental image gained Conflicts" >&2; exit 1; }
[ -z "$(dpkg-deb -f "$EXP_DTB" Conflicts)" ] || { echo "experimental dtb gained Conflicts" >&2; exit 1; }

# ABI/vermagic/module tree paths stay distinct per channel
paths_of() { dpkg-deb -c "$1" | awk '{print $6}' | sort -u; }
paths_of "$ST_IMG" > "$T/st-img.files"; paths_of "$EXP_IMG" > "$T/exp-img.files"
paths_of "$ST_DTB" > "$T/st-dtb.files"; paths_of "$EXP_DTB" > "$T/exp-dtb.files"
grep -q "^./lib/modules/$STABLE_KVER/updates/dkms/" "$T/st-img.files"
! grep -q "$EXP_KVER" "$T/st-img.files"
! grep -q "lib/modules/$STABLE_KVER/" "$T/exp-img.files"
# shared helper paths are identical and allowed only via the explicit conflict
common_img="$(comm -12 "$T/st-img.files" "$T/exp-img.files" | grep -v '/$' | tr '\n' ' ')"
case "$common_img" in
  "./usr/lib/corbian/boot-common.sh ./usr/lib/systemd/system/corbian-boot-confirm.service ./usr/sbin/corbian-boot-confirm ./usr/sbin/corbian-stock-rollback "*|\
  "./usr/lib/corbian/boot-common.sh ./usr/lib/systemd/system/corbian-boot-confirm.service ./usr/sbin/corbian-boot-confirm ./usr/sbin/corbian-stock-rollback")
    : ;;
  *) echo "unexpected shared image files: $common_img" >&2; exit 1 ;;
esac
common_dtb="$(comm -12 "$T/st-dtb.files" "$T/exp-dtb.files" | grep -v '/$' | tr '\n' ' ' | sed 's/ *$//')"
[ "$common_dtb" = "./usr/lib/corbian/dtb-boot-common.sh" ] || {
  echo "unexpected shared dtb files: $common_dtb" >&2; exit 1
}
echo "OK: package identity, metadata and file layout verified for both channels"

# kernel-select maps the stable channel to the stable package names
ks="$ROOT/packaging/corbian-hw-detect/files/usr/bin/corbian-kernel-select"
grep -q "STABLE_KVER=\"$STABLE_KVER\"" "$ks"
grep -q "STABLE_IMAGE=\"corbian-linux-image-$STABLE_KVER\"" "$ks"
grep -q "STABLE_DTB=\"corbian-linux-dtb-$STABLE_KVER\"" "$ks"
grep -q "EXP_KVER=\"$EXP_KVER\"" "$ks"
grep -q "EXP_IMAGE=\"corbian-linux-image-$EXP_KVER\"" "$ks"
# default invocation on unsupported host data yields stable mapping
ks_json="$(bash "$ks" --json 2>/dev/null || true)"
printf '%s' "$ks_json" | grep -q "\"kernel_kver\": \"$STABLE_KVER\"" || {
  echo "kernel-select default does not map to stable: $ks_json" >&2; exit 1
}
echo "OK: kernel-select default maps to stable package names"

# Real dpkg conflict check in an isolated root (--force-not-root, no host writes)
D="$T/dpkgroot"
mkdir -p "$D/var/lib/dpkg/info" "$D/var/lib/dpkg/updates" "$D/var/lib/dpkg/triggers" \
  "$D/boot/dtb/sophgo" "$D/lib/modules"
: > "$D/var/lib/dpkg/status"
export PATH="/usr/sbin:/sbin:$PATH"
dpkgroot() {
  CORBIAN_TEST_ROOT="$D" CORBIAN_SKIP_HW_CHECK=1 \
  dpkg --instdir="$D" --admindir="$D/var/lib/dpkg" --force-not-root \
    --force-script-chrootless --force-architecture --log="$T/dpkg.log" "$@"
}
if ! dpkgroot --unpack "$EXP_IMG" > "$T/exp-unpack.txt" 2>&1; then cat "$T/exp-unpack.txt" >&2; echo "exp image unpack failed" >&2; exit 1; fi
if ! dpkgroot --unpack "$EXP_DTB" > "$T/exp-dtb-unpack.txt" 2>&1; then cat "$T/exp-dtb-unpack.txt" >&2; echo "exp dtb unpack failed" >&2; exit 1; fi
if dpkgroot --unpack "$ST_IMG" > "$T/conflict.txt" 2>&1; then
  echo "stable image unpacked despite exp channel installed" >&2; exit 1
fi
grep -qiE 'kollidierende|conflict' "$T/conflict.txt" || {
  echo "stable image failed for unexpected reason:" >&2; cat "$T/conflict.txt" >&2; exit 1
}
if dpkgroot --unpack "$ST_DTB" > "$T/conflict-dtb.txt" 2>&1; then
  echo "stable dtb unpacked despite exp channel installed" >&2; exit 1
fi
echo "OK: dpkg enforces channel conflict (stable not co-installable with experimental)"

# Kernel-switch sequence: remove experimental channel packages, then stable unpacks
if ! dpkgroot --remove "corbian-linux-dtb-$EXP_KVER" > "$T/rm-dtb.txt" 2>&1; then cat "$T/rm-dtb.txt" >&2; fi
if ! dpkgroot --remove "corbian-linux-image-$EXP_KVER" > "$T/rm-img.txt" 2>&1; then cat "$T/rm-img.txt" >&2; fi
if ! dpkgroot --unpack "$ST_IMG" > "$T/st-img-unpack.txt" 2>&1; then cat "$T/st-img-unpack.txt" >&2; echo "stable image unpack failed after exp removal" >&2; exit 1; fi
if ! dpkgroot --unpack "$ST_DTB" > "$T/st-dtb-unpack.txt" 2>&1; then cat "$T/st-dtb-unpack.txt" >&2; echo "stable dtb unpack failed after exp removal" >&2; exit 1; fi
echo "OK: channel switch after removing the other channel works"

echo "test-kernel-dual-channel: OK"
