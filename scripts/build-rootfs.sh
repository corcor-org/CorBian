#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Build a reproducible Debian 13 (trixie) riscv64 CorBian rootfs from the
# pinned snapshot.debian.org archive plus local CorBian packages.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT=""
POOL="${CORBIAN_POOL_DIR:-$ROOT/apt/pool}"
KVER="${CORBIAN_KERNEL_KVER:-7.3.10-corevo-xtheadvector-exp}"
PKGVER="${CORBIAN_KERNEL_PKGVER:-1.0.0~exp2}"
while [ $# -gt 0 ]; do
  case "$1" in
    --out) OUT="$2"; shift 2 ;;
    --pool) POOL="$2"; shift 2 ;;
    *) echo "usage: $0 --out ROOTFS.tar [--pool APT_POOL]" >&2; exit 2 ;;
  esac
done
[ -n "$OUT" ] || { echo "--out required" >&2; exit 2; }
# Installation media promise an initial root password (expired, forced change
# on first login). Building without the secret leaves root locked (known
# 0.3.0 image defect), so require it unless explicitly opted out for a
# non-shipping build.
if [ -z "${CORBIAN_ROOT_PASSWORD_FILE:-}" ] || [ ! -s "${CORBIAN_ROOT_PASSWORD_FILE:-}" ]; then
  if [ "${CORBIAN_ALLOW_LOCKED_ROOT:-0}" = "1" ]; then
    echo "build-rootfs: WARNING: CORBIAN_ALLOW_LOCKED_ROOT=1, root password stays locked" >&2
  else
    echo "build-rootfs: CORBIAN_ROOT_PASSWORD_FILE is required for the initial root password; set CORBIAN_ALLOW_LOCKED_ROOT=1 only for non-shipping builds" >&2
    exit 2
  fi
fi
export CORBIAN_ALLOW_LOCKED_ROOT="${CORBIAN_ALLOW_LOCKED_ROOT:-0}"
export SOURCE_DATE_EPOCH="${SOURCE_DATE_EPOCH:-$(tr -d '[:space:]' < "$ROOT/packaging/SOURCE_DATE_EPOCH")}"
export LC_ALL=C TZ=UTC
# mmdebstrap passes a "cat >&N" progress hook to apt; apt runs hooks with
# $SHELL, and dash cannot redirect multi-digit fds, so use bash when present.
if [ -x /bin/bash ]; then export SHELL=/bin/bash; fi
label="${CORBIAN_BUILD_LABEL:-test}"
export CORBIAN_REPO_ROOT="$ROOT" CORBIAN_KERNEL_KVER="$KVER" CORBIAN_BUILD_LABEL="$label"

find_deb() {
  local pattern="$1"
  local found
  found="$(find "$POOL/main" -type f -name "$pattern" | LC_ALL=C sort | tail -n1)"
  [ -n "$found" ] || { echo "missing package in pool: $pattern" >&2; exit 1; }
  printf '%s\n' "$found"
}
KEYRING_DEB="$(find_deb 'corbian-keyring_*_all.deb')"
REPO_DEB="$(find_deb 'corbian-repo_*_all.deb')"
PLATFORM_DEB="$(find_deb 'corbian-platform_*_all.deb')"
FW_DEB="$(find_deb 'corbian-firmware-aic8800_*_all.deb')"
FIP_DEB="$(find_deb 'corbian-firmware-fip_*_all.deb')"
C906L_DEB="$(find_deb 'corbian-c906l_*_riscv64.deb')"
BT_DEB="$(find_deb 'corbian-bluetooth_*_all.deb')"
export CORBIAN_KERNEL_IMAGE_DEB="$(find_deb "corbian-linux-image-${KVER}_${PKGVER}_riscv64.deb")"
export CORBIAN_KERNEL_DTB_DEB="$(find_deb "corbian-linux-dtb-${KVER}_${PKGVER}_riscv64.deb")"

work="$(mktemp -d "${TMPDIR:-/tmp}/rootfs-build.XXXXXX")"
stage="$(mktemp -d "${TMPDIR:-/tmp}/rootfs-stage.XXXXXX")"
chmod 0755 "$stage"
trap 'rm -rf "$work" "$stage"' EXIT
raw="$work/rootfs.tar"

# Stage all local inputs in a world-readable location so the unshared
# mmdebstrap user namespace and its chroot can read/copy them safely.
mkdir -p "$stage/debs" "$stage/repo/boot/overlays" "$stage/repo/scripts" "$stage/repo/boot/initramfs" "$stage/secrets"
chmod 0755 "$stage" "$stage/debs" "$stage/repo" "$stage/repo/boot" "$stage/repo/boot/overlays" "$stage/repo/scripts" "$stage/secrets"
for deb in "$KEYRING_DEB" "$REPO_DEB" "$PLATFORM_DEB" "$FW_DEB" "$FIP_DEB" "$C906L_DEB" "$BT_DEB" "$CORBIAN_KERNEL_IMAGE_DEB" "$CORBIAN_KERNEL_DTB_DEB"; do
  cp "$deb" "$stage/debs/"; chmod 0644 "$stage/debs/$(basename "$deb")"
done
cp "$ROOT/scripts/rootfs-customize.sh" "$stage/customize.sh"; chmod 0755 "$stage/customize.sh"
cp "$ROOT/scripts/rootfs-check-shadow.sh" "$stage/check-shadow.sh"; chmod 0755 "$stage/check-shadow.sh"
export CORBIAN_CHECK_SHADOW="$stage/check-shadow.sh"
cp "$ROOT/scripts/build-initramfs.sh" "$stage/repo/scripts/build-initramfs.sh"; chmod 0755 "$stage/repo/scripts/build-initramfs.sh"
cp -a "$ROOT/boot/boot.cmd" "$ROOT/boot/corbian.env.template" "$ROOT/boot/initramfs-init" "$stage/repo/boot/"
cp -a "$ROOT/boot/overlays/corbian-c906l.dts" "$ROOT/boot/overlays/usb-device.dts" "$stage/repo/boot/overlays/"
find "$stage/repo" -type d -exec chmod 0755 {} +; find "$stage/repo" -type f -exec chmod 0644 {} +; chmod 0755 "$stage/repo/scripts/build-initramfs.sh"
KEYRING_DEB="$stage/debs/$(basename "$KEYRING_DEB")"
REPO_DEB="$stage/debs/$(basename "$REPO_DEB")"
PLATFORM_DEB="$stage/debs/$(basename "$PLATFORM_DEB")"
FW_DEB="$stage/debs/$(basename "$FW_DEB")"
FIP_DEB="$stage/debs/$(basename "$FIP_DEB")"
C906L_DEB="$stage/debs/$(basename "$C906L_DEB")"
BT_DEB="$stage/debs/$(basename "$BT_DEB")"
stage_img_deb="$stage/debs/$(basename "$CORBIAN_KERNEL_IMAGE_DEB")"
stage_dtb_deb="$stage/debs/$(basename "$CORBIAN_KERNEL_DTB_DEB")"
export CORBIAN_KERNEL_IMAGE_DEB="$stage_img_deb" CORBIAN_KERNEL_DTB_DEB="$stage_dtb_deb"
export CORBIAN_REPO_ROOT="$stage/repo"
if [ -n "${CORBIAN_WIFI_CONF:-}" ] && [ -s "$CORBIAN_WIFI_CONF" ]; then
  cp "$CORBIAN_WIFI_CONF" "$stage/secrets/wifi.conf"; chmod 0644 "$stage/secrets/wifi.conf"
  export CORBIAN_WIFI_CONF="$stage/secrets/wifi.conf"
fi
if [ -n "${CORBIAN_SSH_AUTHORIZED_KEY_FILE:-}" ] && [ -s "$CORBIAN_SSH_AUTHORIZED_KEY_FILE" ]; then
  cp "$CORBIAN_SSH_AUTHORIZED_KEY_FILE" "$stage/secrets/authorized_key.pub"; chmod 0644 "$stage/secrets/authorized_key.pub"
  export CORBIAN_SSH_AUTHORIZED_KEY_FILE="$stage/secrets/authorized_key.pub"
fi
if [ -n "${CORBIAN_ROOT_PASSWORD_FILE:-}" ] && [ -s "$CORBIAN_ROOT_PASSWORD_FILE" ]; then
  cp "$CORBIAN_ROOT_PASSWORD_FILE" "$stage/secrets/root-password"; chmod 0644 "$stage/secrets/root-password"
  export CORBIAN_ROOT_PASSWORD_FILE="$stage/secrets/root-password"
fi

pkg_list="systemd-sysv,udev,dosfstools,openssh-server,sudo,wpasupplicant,systemd-resolved,systemd-timesyncd,busybox-static,kmod,zstd,xz-utils,e2fsprogs,util-linux,iproute2,ca-certificates,curl,gpgv,tar,gzip,fake-hwclock,procps,passwd,iputils-ping,file,bluez,rfkill"
mmdebstrap \
  --mode=unshare --arch=riscv64 --variant=minbase \
  --keyring=/usr/share/keyrings/debian-archive-keyring.gpg \
  --aptopt='Acquire::Check-Valid-Until "false"' \
  --components=main \
  --hook-dir=/usr/share/mmdebstrap/hooks/file-mirror-automount \
  --include="$pkg_list" \
  --include="$KEYRING_DEB" --include="$REPO_DEB" --include="$PLATFORM_DEB" --include="$FW_DEB" --include="$FIP_DEB" --include="$C906L_DEB" --include="$BT_DEB" \
  --customize-hook="$stage/customize.sh" \
  trixie "$raw" http://snapshot.debian.org/archive/debian/20261130T210532Z/

[ -s "$raw" ] || { echo "rootfs tar missing: $raw" >&2; exit 1; }
mkdir -p "$(dirname "$OUT")"
if [ "${OUT##*.}" = "gz" ]; then
  gzip -n -9 -c "$raw" > "$OUT"
else
  cp "$raw" "$OUT"
fi
echo "built: $OUT"
sha256sum "$OUT"
