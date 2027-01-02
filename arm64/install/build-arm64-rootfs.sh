#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Build a Debian 13 (trixie) arm64 CorBian 0.3.1 full-install rootfs from the
# pinned snapshot.debian.org archive, the signed ARM64 CorBian APT repo and
# ARM64 kernel/DTB/C906L/TPU/AIC packages.
#
# Parity with the RISC-V 0.3.1 rootfs pipeline (systemd, SSH, network, CorBian
# packages) but ARM64-specific: no corbian-firmware-fip, no corbian-hw-detect,
# ARM64 camera modules/DTB, AIC8800 modules/firmware and C906L mailbox v2 FIP.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT=""
POOL="${CORBIAN_POOL_DIR:-$ROOT/apt/pool}"
REPO_DIR="${CORBIAN_REPO_DIR:-$ROOT/repo}"
KVER=7.3.10
PKGVER="1.0.0~arm64lab1"
SNAPSHOT="20261130T210532Z"
while [ $# -gt 0 ]; do
  case "$1" in
    --out) OUT="$2"; shift 2 ;;
    --pool) POOL="$2"; shift 2 ;;
    --repo-dir) REPO_DIR="$2"; shift 2 ;;
    *) echo "usage: $0 --out ROOTFS.tar[.gz] [--pool APT_POOL] [--repo-dir SIGNED_REPO]" >&2; exit 2 ;;
  esac
done
[ -n "$OUT" ] || { echo "--out required" >&2; exit 2; }

if [ -z "${CORBIAN_ROOT_PASSWORD_FILE:-}" ] || [ ! -s "${CORBIAN_ROOT_PASSWORD_FILE:-}" ]; then
  if [ "${CORBIAN_ALLOW_LOCKED_ROOT:-0}" = "1" ]; then
    echo "build-arm64-rootfs: WARNING: CORBIAN_ALLOW_LOCKED_ROOT=1, root password stays locked" >&2
  else
    echo "build-arm64-rootfs: CORBIAN_ROOT_PASSWORD_FILE is required for the initial root password; set CORBIAN_ALLOW_LOCKED_ROOT=1 only for non-shipping test builds" >&2
    exit 2
  fi
fi
export CORBIAN_ALLOW_LOCKED_ROOT="${CORBIAN_ALLOW_LOCKED_ROOT:-0}"
export SOURCE_DATE_EPOCH="${SOURCE_DATE_EPOCH:-$(tr -d '[:space:]' < "$ROOT/packaging/SOURCE_DATE_EPOCH")}"
export LC_ALL=C TZ=UTC
export SHELL=/bin/bash
label="${CORBIAN_BUILD_LABEL:-arm64-full}"
export CORBIAN_BUILD_LABEL="$label"

die() { echo "build-arm64-rootfs: $*" >&2; exit 1; }

find_deb() {
  local pattern="$1" found
  found="$(find "$POOL/main" -type f -name "$pattern" | LC_ALL=C sort | tail -n1)"
  [ -n "$found" ] || die "missing package in pool: $pattern"
  printf '%s\n' "$found"
}
KEYRING_DEB="$(find_deb 'corbian-keyring_*_all.deb')"
REPO_DEB="$(find_deb 'corbian-repo_*_all.deb')"
PLATFORM_DEB="$(find_deb 'corbian-platform_*_arm64.deb')"
FW_DEB="$(find_deb 'corbian-firmware-aic8800_*_all.deb')"
C906L_DEB="$(find_deb 'corbian-c906l_*_arm64.deb')"
BT_DEB="$(find_deb 'corbian-bluetooth_*_all.deb')"
TPU_DEB="$(find_deb 'corbian-tpu-userspace_*_arm64.deb')"
TPU_RUNTIME_DEB="$(find_deb 'corbian-tpu-runtime_*_arm64.deb')"
export CORBIAN_KERNEL_IMAGE_DEB="$(find_deb "corbian-linux-image-${KVER}-corevo-arm64_${PKGVER}_arm64.deb")"
export CORBIAN_KERNEL_DTB_DEB="$(find_deb "corbian-linux-dtb-${KVER}-corevo-arm64_${PKGVER}_arm64.deb")"

for f in "$REPO_DIR/dists/trixie/InRelease" "$REPO_DIR/dists/trixie/Release.gpg"; do
  [ -s "$f" ] || die "signed ARM64 repo missing: $f (run apt/build-repo.sh first)"
done
[ -x "$ROOT/arm64-customize.sh" ] || die "missing customize hook: $ROOT/arm64-customize.sh"
for f in "$ROOT/assets/fip/fip-arm64-sd-hybrid-handoff-ca53-v2.bin" \
         "$ROOT/assets/camera/sg2000-milkv-duo-s-arm64-cam-c906l.dtb" \
         "$ROOT/assets/camera/bin/cam_diag" "$ROOT/assets/camera/bin/corbian-camera" \
         "$ROOT/boot/boot.cmd" "$ROOT/boot/corbian.env.template"; do
  [ -s "$f" ] || die "missing build asset: $f"
done

work="$(mktemp -d "${TMPDIR:-/tmp}/arm64-rootfs-build.XXXXXX")"
stage="$(mktemp -d "${TMPDIR:-/tmp}/arm64-rootfs-stage.XXXXXX")"
chmod 0755 "$stage"
trap 'rm -rf "$work" "$stage"' EXIT
raw="$work/rootfs.tar"

# Stage all inputs world-readable for the unshared mmdebstrap namespace.
mkdir -p "$stage/debs" "$stage/boot" "$stage/assets" "$stage/corbian-repo" "$stage/secrets"
chmod 0755 "$stage" "$stage/debs" "$stage/boot" "$stage/assets" "$stage/corbian-repo" "$stage/secrets"
for deb in "$KEYRING_DEB" "$REPO_DEB" "$PLATFORM_DEB" "$FW_DEB" "$C906L_DEB" "$BT_DEB" "$TPU_DEB" \
           "$TPU_RUNTIME_DEB" "$CORBIAN_KERNEL_IMAGE_DEB" "$CORBIAN_KERNEL_DTB_DEB"; do
  cp "$deb" "$stage/debs/"; chmod 0644 "$stage/debs/$(basename "$deb")"
done
cp -a "$ROOT/assets/." "$stage/assets/"
find "$stage/assets" -type d -exec chmod 0755 {} +
find "$stage/assets" -type f -exec chmod 0644 {} +
chmod 0755 "$stage/assets/camera/bin/cam_diag" "$stage/assets/camera/bin/cam_capture" \
  "$stage/assets/camera/bin/corbian-camera" "$stage/assets/camera/corbian-camera-load.sh"
cp -a "$REPO_DIR/." "$stage/corbian-repo/"
find "$stage/corbian-repo" -type d -exec chmod 0755 {} +
find "$stage/corbian-repo" -type f -exec chmod 0644 {} +
cp "$ROOT/boot/boot.cmd" "$ROOT/boot/corbian.env.template" "$ROOT/boot/initramfs-init" "$stage/boot/"
chmod 0644 "$stage/boot/"*
# Mixed licensing: CorBian license/notice + third-party/license notes (no
# CPUL claim over GPL/vendor/third-party parts). Source: CorBian project tree.
PROJECT_DIR="${CORBIAN_PROJECT_DIR:-$(cd "$ROOT/../.." && /bin/pwd)}"
mkdir -p "$stage/license/docs"
for f in LICENSE NOTICE; do
  [ -s "$PROJECT_DIR/$f" ] || die "missing license input $PROJECT_DIR/$f"
  cp "$PROJECT_DIR/$f" "$stage/license/"
done
cp -a "$PROJECT_DIR/LICENSES" "$stage/license/LICENSES"
for f in LICENSES.md OPEN-LICENSE-QUESTIONS.md; do
  [ -s "$PROJECT_DIR/docs/$f" ] || die "missing license input $PROJECT_DIR/docs/$f"
  cp "$PROJECT_DIR/docs/$f" "$stage/license/docs/"
done
cp "$ROOT/packaging/arm64-image-licenses.md" "$stage/license/docs/ARM64-IMAGE-LICENSES.md"
find "$stage/license" -type d -exec chmod 0755 {} +
find "$stage/license" -type f -exec chmod 0644 {} +
cp "$ROOT/arm64-customize.sh" "$stage/arm64-customize.sh"; chmod 0755 "$stage/arm64-customize.sh"
cp "$PROJECT_DIR/scripts/rootfs-check-shadow.sh" "$stage/check-shadow.sh"
chmod 0755 "$stage/check-shadow.sh"
sed -e 's/-A riscv -O linux/-A arm64 -O linux/' \
  "$PROJECT_DIR/scripts/build-initramfs.sh" > "$stage/build-initramfs-riscv.sh"
grep -q -- '-A arm64 -O linux' "$stage/build-initramfs-riscv.sh" || die "initramfs builder adaptation failed"
chmod 0755 "$stage/build-initramfs-riscv.sh"

KEYRING_DEB="$stage/debs/$(basename "$KEYRING_DEB")"
REPO_DEB="$stage/debs/$(basename "$REPO_DEB")"
PLATFORM_DEB="$stage/debs/$(basename "$PLATFORM_DEB")"
FW_DEB="$stage/debs/$(basename "$FW_DEB")"
C906L_DEB="$stage/debs/$(basename "$C906L_DEB")"
BT_DEB="$stage/debs/$(basename "$BT_DEB")"
TPU_DEB="$stage/debs/$(basename "$TPU_DEB")"
TPU_RUNTIME_DEB="$stage/debs/$(basename "$TPU_RUNTIME_DEB")"
export CORBIAN_KERNEL_IMAGE_DEB="$stage/debs/$(basename "$CORBIAN_KERNEL_IMAGE_DEB")"
export CORBIAN_KERNEL_DTB_DEB="$stage/debs/$(basename "$CORBIAN_KERNEL_DTB_DEB")"
export CORBIAN_ARM64_STAGE="$stage"
export CORBIAN_CHECK_SHADOW="$stage/check-shadow.sh"

# apt 3.0 executes mmdebstrap's Pre-Install-Pkgs hook ("cat >&N") with
# /bin/sh (dash), which cannot redirect multi-digit fds. A locally patched
# mmdebstrap copy (tools/mmdebstrap-arm64-aptfix, not committed; see README)
# runs a bash helper instead; otherwise a system mmdebstrap is used.
cat > "$stage/apt-preinstall-hook.sh" <<'HLP'
#!/bin/bash
exec cat >&"${1:?}"
HLP
chmod 0755 "$stage/apt-preinstall-hook.sh"
export MMDEBSTRAP_HOOK_HELPER="$stage/apt-preinstall-hook.sh"
MMDEBSTRAP_BIN="${CORBIAN_MMDEBSTRAP_BIN:-$ROOT/tools/mmdebstrap-arm64-aptfix}"
if [ ! -f "$MMDEBSTRAP_BIN" ]; then
  MMDEBSTRAP_BIN="$(command -v mmdebstrap || true)"
fi
[ -n "$MMDEBSTRAP_BIN" ] && [ -x "$MMDEBSTRAP_BIN" ] || die "missing mmdebstrap (set CORBIAN_MMDEBSTRAP_BIN to a patched copy)"

for var in CORBIAN_WIFI_CONF CORBIAN_SSH_AUTHORIZED_KEY_FILE CORBIAN_ROOT_PASSWORD_FILE; do
  val="${!var:-}"
  if [ -n "$val" ] && [ -s "$val" ]; then
    cp "$val" "$stage/secrets/$(basename "$var")"; chmod 0644 "$stage/secrets/$(basename "$var")"
    export "$var=$stage/secrets/$(basename "$var")"
  fi
done

pkg_list="systemd-sysv,udev,dosfstools,openssh-server,sudo,wpasupplicant,systemd-resolved,systemd-timesyncd,busybox-static,kmod,zstd,xz-utils,e2fsprogs,util-linux,iproute2,ca-certificates,curl,gpgv,tar,gzip,fake-hwclock,procps,passwd,iputils-ping,file,bluez,rfkill"
perl "$MMDEBSTRAP_BIN" \
  --mode=unshare --arch=arm64 --variant=minbase \
  --keyring=/usr/share/keyrings/debian-archive-keyring.gpg \
  --aptopt='Acquire::Check-Valid-Until "false"' \
  --components=main \
  --hook-dir=/usr/share/mmdebstrap/hooks/file-mirror-automount \
  --include="$pkg_list" \
  --include="$KEYRING_DEB" --include="$REPO_DEB" --include="$PLATFORM_DEB" --include="$FW_DEB" \
  --include="$C906L_DEB" --include="$BT_DEB" --include="$TPU_DEB" --include="$TPU_RUNTIME_DEB" \
  --customize-hook="$stage/arm64-customize.sh" \
  trixie "$raw" "http://snapshot.debian.org/archive/debian/$SNAPSHOT/"

[ -s "$raw" ] || die "rootfs tar missing: $raw"
mkdir -p "$(dirname "$OUT")"
if [ "${OUT##*.}" = "gz" ]; then
  gzip -n -9 -c "$raw" > "$OUT"
else
  cp "$raw" "$OUT"
fi
echo "built: $OUT"
sha256sum "$OUT"
