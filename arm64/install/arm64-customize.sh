#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# mmdebstrap customize hook for the ARM64 CorBian 0.3.1 full-install rootfs.
# Installs kernel/DTB, camera/mailbox/AIC components, branding, network, SSH,
# expired-root provisioning and fails closed on missing or mismatching parts.
set -euo pipefail
root="$1"
SDE="${SOURCE_DATE_EPOCH:?}"
stage="${CORBIAN_ARM64_STAGE:?}"
label="${CORBIAN_BUILD_LABEL:-arm64-full}"
KVER=7.3.10
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
die() { echo "arm64-customize: $*" >&2; exit 1; }
log() { echo "arm64-customize: $*" >&2; }

BOOT="$stage/boot"
ASSETS="$stage/assets"
CHROOT_ENV=(/usr/bin/env -i PATH=/usr/sbin:/usr/bin:/sbin:/bin)

# Resolve usr-merged /lib path inside the rootfs.
LIBDIR="$root/lib"
[ -L "$LIBDIR" ] && LIBDIR="$(cd "$root" && readlink -f lib)"
MODDIR="$LIBDIR/modules/$KVER"

mkdir -p "$root/boot/overlay-user" "$root/boot/corbian-debs" "$root/etc/corbian" \
  "$root/usr/lib/systemd/system/multi-user.target.wants" "$MODDIR/extra" \
  "$root/etc/modules-load.d" "$root/usr/bin" "$root/usr/lib/corbian" \
  "$root/opt/corbian/mailbox" "$root/usr/share/corbian/apt-repo"

# --- boot script, environment and initramfs --------------------------------
cp "$BOOT/boot.cmd" "$root/boot/boot.cmd"
sed -e "s|^rootdev=UUID=.*|rootdev=UUID=00000000-0000-4000-8000-000000000000|" \
  "$BOOT/corbian.env.template" > "$root/boot/corbian.env"
mkimage -q -C none -A arm64 -T script -d "$root/boot/boot.cmd" "$root/boot/boot.scr"
"$stage/build-initramfs-riscv.sh" --busybox "$root/bin/busybox" \
  --init "$BOOT/initramfs-init" --out-uinitrd "$root/boot/uInitrd"

# Ensure /lib/firmware is non-empty before kernel package postinst check.
mkdir -p "$root/usr/lib/firmware"
cp -a "$ASSETS/aic8800/firmware/." "$root/usr/lib/firmware/"
if [ -d "$root/lib" ] && [ ! -L "$root/lib" ]; then
  mkdir -p "$root/lib/firmware"
  cp -a "$ASSETS/aic8800/firmware/." "$root/lib/firmware/"
fi
[ -s "$root/usr/lib/firmware/aic8800/SDIO/aic8800D80/fmacfw_8800d80_u02.bin" ] \
  || die "AIC8800 D80 firmware missing"

# --- kernel/DTB packages (image-build flags, no hardware check) ------------
for deb in "$CORBIAN_KERNEL_IMAGE_DEB" "$CORBIAN_KERNEL_DTB_DEB"; do
  cp "$deb" "$root/boot/corbian-debs/"
done
imgdeb="$(basename "$CORBIAN_KERNEL_IMAGE_DEB")"
dtbdeb="$(basename "$CORBIAN_KERNEL_DTB_DEB")"
chroot "$root" "${CHROOT_ENV[@]}" \
  DEBIAN_FRONTEND=noninteractive CORBIAN_SKIP_HW_CHECK=1 CORBIAN_IMAGE_BUILD=1 \
  CORBIAN_RUN_DEPMOD=1 SOURCE_DATE_EPOCH="$SDE" /bin/sh -c \
  "cd /boot/corbian-debs && dpkg -i './$imgdeb' './$dtbdeb'" >"$tmp/dpkg.log" 2>&1 \
  || { cat "$tmp/dpkg.log" >&2; die "kernel/DTB package install failed"; }
rm -rf "$root/boot/corbian-debs"

# Camera DTB (fix-20270101: OV5647 + CSI2 + ISP GIC_SPI 8 + C906L overlay).
CAM_DTB="$ASSETS/camera/sg2000-milkv-duo-s-arm64-cam-c906l.dtb"
install -o 0 -g 0 -m 0644 "$CAM_DTB" \
  "$root/boot/corbian/$KVER/dtb/sg2000-milkv-duo-s.dtb"
mkdir -p "$root/boot/dtb/sophgo"
install -o 0 -g 0 -m 0644 "$CAM_DTB" \
  "$root/boot/dtb/sophgo/sg2000-milkv-duo-s.dtb"
install -o 0 -g 0 -m 0644 "$ASSETS/camera/corbian-c906l-arm64.dtbo" \
  "$root/boot/overlay-user/corbian-c906l-arm64.dtbo"
[ -s "$root/boot/corbian/$KVER/Image" ] || die "kernel Image missing after install"
install -o 0 -g 0 -m 0644 "$root/boot/corbian/$KVER/Image" "$root/boot/Image"

# --- camera modules and tools ----------------------------------------------
mkdir -p "$MODDIR/extra/camera"
for ko in "$ASSETS"/camera/mods/*.ko; do
  install -o 0 -g 0 -m 0644 "$ko" "$MODDIR/extra/camera/$(basename "$ko")"
done
[ "$(find "$MODDIR/extra/camera" -name '*.ko' | wc -l)" = 13 ] || die "expected 13 camera modules"
cat > "$root/etc/modules-load.d/corbian-camera.conf" <<'EOF'
# CorBian ARM64 camera stack (OV5647 + SG2000 CSI2/ISP, kernel 7.3.10)
# Load order: dependencies first; modprobe resolves modules.dep as fallback.
mc
videodev
v4l2-dv-timings
v4l2-async
v4l2-cci
v4l2-fwnode
videobuf2-common
videobuf2-memops
videobuf2-dma-contig
videobuf2-v4l2
ov5647
sophgo-sg2000-csi2
sophgo-sg2000-isp
EOF
install -o 0 -g 0 -m 0755 "$ASSETS/camera/bin/cam_diag" "$root/usr/bin/cam_diag"
install -o 0 -g 0 -m 0755 "$ASSETS/camera/bin/cam_capture" "$root/usr/bin/cam_capture"
install -o 0 -g 0 -m 0755 "$ASSETS/camera/bin/corbian-camera" "$root/usr/bin/corbian-camera"
cat > "$root/usr/lib/corbian/corbian-camera-load.sh" <<'EOF'
#!/bin/sh
# CorBian ARM64 camera loader: OV5647 + SG2000 CSI2/ISP (kernel 7.3.10)
set -u
rc=0
for m in mc videodev v4l2-dv-timings v4l2-async v4l2-cci v4l2-fwnode \
         videobuf2-common videobuf2-memops videobuf2-dma-contig videobuf2-v4l2 \
         ov5647 sophgo-sg2000-csi2 sophgo-sg2000-isp; do
    modprobe "$m" || { echo "CAM_MODLOAD_FAIL $m" >&2; rc=1; }
done
exit "$rc"
EOF
chmod 0755 "$root/usr/lib/corbian/corbian-camera-load.sh"

# --- mailbox (C906L CMDQU v2) ----------------------------------------------
CMDQU="$MODDIR/extra/cvitek_rtos_cmdqu.ko"
[ -f "$CMDQU" ] || die "cvitek_rtos_cmdqu.ko missing"
cmdqu_sha="$(sha256sum "$CMDQU" | awk '{print $1}')"
[ "$cmdqu_sha" = "03aa2a2a5b1817c8fc11aa972febb5d2fe2862047d846c8c6b69ccebdfb0a624" ] \
  || die "unexpected cvitek_rtos_cmdqu.ko sha256: $cmdqu_sha"
install -o 0 -g 0 -m 0644 "$ASSETS/fip/fip-arm64-sd-hybrid-handoff-ca53-v2.bin" "$root/boot/fip.bin"
install -o 0 -g 0 -m 0644 "$ASSETS/mailbox/corbian_cmdqu_diag.ko" "$root/opt/corbian/mailbox/"
install -o 0 -g 0 -m 0644 "$ASSETS/mailbox/corbian_cmdqu_handoff.ko" "$root/opt/corbian/mailbox/"
install -o 0 -g 0 -m 0644 "$ASSETS/mailbox/cvitek_rtos_cmdqu-original.ko" "$root/opt/corbian/mailbox/"
install -o 0 -g 0 -m 0644 "$ASSETS/mailbox/cvitek_rtos_cmdqu-cpu1.ko" "$root/opt/corbian/mailbox/"
install -o 0 -g 0 -m 0755 "$ASSETS/mailbox/apply-fip-handoff-v2.sh" "$root/opt/corbian/mailbox/"
cat > "$root/opt/corbian/mailbox/README.txt" <<'EOF'
CorBian ARM64 C906L CMDQU mailbox (v2 handoff, board-validated 2027-01-01)
- FIP on FAT /fip.bin = fip-arm64-sd-hybrid-handoff-ca53-v2.bin
  sha256 35c0d9786232bc2f46a83cab5a1b8ae6f02dddfa6821476195276f1d830903b8
- Module /lib/modules/7.3.10/extra/cvitek_rtos_cmdqu.ko (original, LINUX_CPU=0)
  sha256 03aa2a2a5b1817c8fc11aa972febb5d2fe2862047d846c8c6b69ccebdfb0a624
- Test: corbian-mailbox-ping 1000  (expect ok=1000 bad=0 err=0, RC 0)
        cat /proc/interrupts | grep cvi-rtos-cmdqu
- Diagnostics (read-only): modprobe corbian_cmdqu_diag || insmod /opt/corbian/mailbox/corbian_cmdqu_diag.ko
  (the diag module's dump_le read may raise an external abort after dumping; documented, not a mailbox fault)
- Handoff alternative (read-only unless apply=1): corbian_cmdqu_handoff.ko
- Do NOT use the v1/broken FIPs (*.broken-20270101 in the lab).
- Backup before changing /boot/fip.bin on the board; see apply-fip-handoff-v2.sh.
- Also present: cvitek_rtos_cmdqu-cpu1.ko (C906 variant, sha256 35e4342b...)
EOF

# --- AIC8800 modules/firmware (parallel lab, provisional) -------------------
mkdir -p "$MODDIR/extra/aic8800"
for ko in "$ASSETS"/aic8800/mods/*.ko; do
  install -o 0 -g 0 -m 0644 "$ko" "$MODDIR/extra/aic8800/$(basename "$ko")"
done
[ "$(find "$MODDIR/extra/aic8800" -name '*.ko' | wc -l)" = 14 ] || die "expected 14 AIC8800 modules"

# --- depmod and module index checks ---------------------------------------
chroot "$root" "${CHROOT_ENV[@]}" depmod -a "$KVER" || die "depmod failed"
mdep="$MODDIR/modules.dep"
for pat in 'extra/camera/ov5647.ko:' 'extra/camera/sophgo-sg2000-csi2.ko:' \
           'extra/camera/sophgo-sg2000-isp.ko:' 'extra/cvitek_rtos_cmdqu.ko:' \
           'extra/aic8800/aic8800_bsp.ko:' 'extra/aic8800/aic8800_fdrv.ko:'; do
  grep -q "$pat" "$mdep" || die "modules.dep missing $pat"
done

# --- root password / optional SSH key (as RISC-V pipeline) -----------------
if [ -n "${CORBIAN_WIFI_CONF:-}" ] && [ -s "$CORBIAN_WIFI_CONF" ]; then
  mkdir -p "$root/etc/wpa_supplicant"
  cp "$CORBIAN_WIFI_CONF" "$root/etc/wpa_supplicant/wpa_supplicant-wlan0.conf"
  chmod 600 "$root/etc/wpa_supplicant/wpa_supplicant-wlan0.conf"
fi
if [ -n "${CORBIAN_ROOT_PASSWORD_FILE:-}" ] && [ -s "$CORBIAN_ROOT_PASSWORD_FILE" ]; then
  root_pw="$(head -n 1 "$CORBIAN_ROOT_PASSWORD_FILE" | tr -d '\r')"
  [ -n "$root_pw" ] || die "empty root password file"
  printf 'root:%s\n' "$root_pw" | chroot "$root" "${CHROOT_ENV[@]}" chpasswd
  unset root_pw
  chroot "$root" "${CHROOT_ENV[@]}" chage -d 0 root
  root_shadow="$(awk -F: '$1=="root"{print $2 ":" $3}' "$root/etc/shadow")"
  root_hash="${root_shadow%%:*}"
  root_changed="${root_shadow##*:}"
  case "$root_hash" in \$6\$*|\$5\$*|\$y\$*) ;; *) die "root password hash missing or unexpected" ;; esac
  [ "$root_changed" = "0" ] || die "root password expiry not set to 0"
fi
"${CORBIAN_CHECK_SHADOW:?}" "$root"
if [ -n "${CORBIAN_SSH_AUTHORIZED_KEY_FILE:-}" ] && [ -s "$CORBIAN_SSH_AUTHORIZED_KEY_FILE" ]; then
  mkdir -p "$root/root/.ssh"; chmod 700 "$root/root/.ssh"
  cat "$CORBIAN_SSH_AUTHORIZED_KEY_FILE" > "$root/root/.ssh/authorized_keys"
  chmod 600 "$root/root/.ssh/authorized_keys"
  chown 0:0 "$root/root/.ssh" "$root/root/.ssh/authorized_keys"
fi

# --- licensing: mixed-model docs in the image (no CPUL over third-party) ----
lic_dir="$root/usr/share/doc/corbian"
mkdir -p "$lic_dir/LICENSES" "$lic_dir/docs"
cp "$stage/license/LICENSE" "$lic_dir/LICENSE"
cp "$stage/license/NOTICE" "$lic_dir/NOTICE"
cp -a "$stage/license/LICENSES/." "$lic_dir/LICENSES/"
for f in LICENSES.md OPEN-LICENSE-QUESTIONS.md; do
  cp "$stage/license/docs/$f" "$lic_dir/docs/$f"
done
cp "$stage/license/docs/ARM64-IMAGE-LICENSES.md" "$lic_dir/docs/ARM64-IMAGE-LICENSES.md"
chmod 0644 "$lic_dir/LICENSE" "$lic_dir/NOTICE" "$lic_dir"/docs/* "$lic_dir"/LICENSES/*
grep -q 'mixed licensing' "$lic_dir/docs/ARM64-IMAGE-LICENSES.md" || die "license doc missing mixed-licensing statement"
grep -q 'source-available' "$lic_dir/LICENSES/CPUL-1.1.txt" || die "CPUL-1.1 text missing"
grep -q 'Open Source Initiative' "$lic_dir/LICENSES/CPUL-1.1.txt" || die "CPUL-1.1 text missing"
[ -s "$lic_dir/LICENSES/GPL-2.0" ] || die "GPL-2.0 text missing"

# --- APT sources: Debian snapshot + embedded signed CorBian ARM64 repo -----
if [ -e "$root/etc/apt/sources.list" ]; then rm -f "$root/etc/apt/sources.list"; fi
mkdir -p "$root/etc/apt/sources.list.d"
cat > "$root/etc/apt/sources.list.d/debian.sources" <<'SRC'
# CorBian pinned Debian snapshot 20261130T210532Z
Types: deb
URIs: https://snapshot.debian.org/archive/debian/20261130T210532Z
Suites: trixie trixie-updates trixie-backports
Components: main contrib non-free non-free-firmware
Check-Valid-Until: no
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg

Types: deb
URIs: https://snapshot.debian.org/archive/debian-security/20261130T210532Z
Suites: trixie-security
Components: main contrib non-free non-free-firmware
Check-Valid-Until: no
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg
SRC
rm -rf "$root/usr/share/corbian/apt-repo"
mkdir -p "$root/usr/share/corbian/apt-repo"
cp -a "$stage/corbian-repo/." "$root/usr/share/corbian/apt-repo/"
cat > "$root/etc/apt/sources.list.d/corbian.sources" <<'SRC'
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# CorBian ARM64 signed public repository (multi-arch riscv64/arm64).
# The embedded offline copy remains at /usr/share/corbian/apt-repo.
Types: deb
URIs: https://corbian.corcor.org/apt
Suites: trixie
Components: main experimental
Architectures: arm64
Signed-By: /usr/share/keyrings/corbian-archive-keyring.gpg
SRC

# --- branding --------------------------------------------------------------
printf 'corbian-duos\n' > "$root/etc/hostname"
dver="$(cat "$root/etc/debian_version" 2>/dev/null || echo 13.8)"
cat > "$root/etc/os-release" <<EOF
PRETTY_NAME="CorBian 0.3.1 (Debian 13 trixie)"
NAME="CorBian"
VERSION_ID="13"
VERSION="13 (trixie)"
VERSION_CODENAME=trixie
ID=debian
ID_LIKE=debian
DEBIAN_VERSION_FULL="$dver"
HOME_URL="https://corbian.corcor.org/"
SUPPORT_URL="https://github.com/corcor-org/CorBian/issues"
BUG_REPORT_URL="https://github.com/corcor-org/CorBian/issues"
EOF
chmod 0644 "$root/etc/os-release"
printf 'CorBian 0.3.1 (Debian 13 trixie) \\l\n' > "$root/etc/issue"
printf 'CorBian 0.3.1 (Debian 13 trixie)\n' > "$root/etc/issue.net"
chmod 0644 "$root/etc/issue" "$root/etc/issue.net"
find "$root/etc/update-motd.d" -mindepth 1 -maxdepth 1 -delete 2>/dev/null || true
: > "$root/etc/motd"; chmod 0644 "$root/etc/motd"
printf '127.0.0.1 localhost\n127.0.1.1 corbian-duos\n::1 localhost ip6-localhost\n' > "$root/etc/hosts"
rm -f "$root/etc/resolv.conf"
ln -s /run/systemd/resolve/stub-resolv.conf "$root/etc/resolv.conf"
rm -f "$root"/etc/ssh/ssh_host_*
rm -rf "$root/var/lib/corbian/boot-confirmed" "$root/var/lib/corbian/first-boot-done"
[ -e "$root/etc/fake-hwclock.data" ] && date -u -d "@$SDE" '+%Y-%m-%d %H:%M:%S' > "$root/etc/fake-hwclock.data"

cat > "$root/etc/corbian/image-build" <<REL
build_label=$label
kernel=$KVER
arch=arm64
source_date_epoch=$SDE
boot_layout=corbian-arm64
REL

# Keep boot-pending consistent with the merged camera DTB.
pending="$root/var/lib/corbian/boot-pending"
[ -f "$pending" ] || die "boot-pending state missing after kernel install"
dtb_sha="$(sha256sum "$CAM_DTB" | awk '{print $1}')"
sed -i "s|^dtb_sha256=.*|dtb_sha256=$dtb_sha|" "$pending"
initrd_sha="$(sha256sum "$root/boot/uInitrd" | awk '{print $1}')"
sed -i "s|^uinitrd_sha256=.*|uinitrd_sha256=$initrd_sha|" "$pending"
grep -q '^boot_id_before=image-build$' "$pending" || die "boot-pending missing image-build marker"

# --- systemd units ---------------------------------------------------------
want="$root/etc/systemd/system/multi-user.target.wants"
required_units="systemd-networkd.service systemd-networkd.socket systemd-resolved.service systemd-timesyncd.service wpa_supplicant@wlan0.service ssh.service corbian-first-boot.service corbian-boot-confirm.service corbian-usb-gadget.service corbian-btattach.service"
for unit in $required_units; do
  case "$unit" in
    wpa_supplicant@wlan0.service) tgt="/lib/systemd/system/wpa_supplicant@.service" ;;
    *) tgt="/lib/systemd/system/$unit" ;;
  esac
  src="$root$tgt"
  if [ ! -e "$src" ] && [ -e "$root/usr$tgt" ]; then src="$root/usr$tgt"; fi
  [ -e "$src" ] || die "required systemd unit missing: $unit"
  ln -sfn "$tgt" "$want/$unit"
done
mkdir -p "$root/etc/systemd/system/corbian-first-boot.service.d"
cat > "$root/etc/systemd/system/corbian-first-boot.service.d/10-order.conf" <<'UNIT'
[Unit]
After=local-fs.target systemd-remount-fs.service
Wants=local-fs.target
Before=ssh.service
UNIT
# corbian-c906l.socket is enabled by its package postinst; verify.
[ -L "$root/etc/systemd/system/sockets.target.wants/corbian-c906l.socket" ] \
  || die "corbian-c906l.socket not enabled"

# --- TPU runtime prerequisites (ARM64): dma-buf heaps + library search path ---
if ! grep -qx 'cma_heap' "$root/etc/modules-load.d/corbian.conf" 2>/dev/null; then
  printf 'cma_heap\nsystem_heap\n' >> "$root/etc/modules-load.d/corbian.conf"
fi
mkdir -p "$root/etc/ld.so.conf.d"
printf '/usr/lib/corbian-tpu/lib\n' > "$root/etc/ld.so.conf.d/corbian-tpu.conf"

# --- boot confirmation waits for IPv4 (Wi-Fi DHCP can finish after network-online) ---
mkdir -p "$root/etc/systemd/system/corbian-boot-confirm.service.d"
cat > "$root/etc/systemd/system/corbian-boot-confirm.service.d/10-wait-ip.conf" <<'UNIT'
[Service]
ExecStartPre=/bin/sh -c 'i=0; while [ $i -lt 60 ]; do ip -4 -o addr show scope global 2>/dev/null | grep -q " inet " && exit 0; i=$((i+1)); sleep 1; done; exit 0'
UNIT

# --- fail-closed verification ----------------------------------------------
if chroot "$root" "${CHROOT_ENV[@]}" dpkg-query -W -f='${Package}\n' 2>/dev/null | grep -q '^armbian'; then
  die "Armbian packages installed"
fi
if grep -Rqs 'armbian' "$root/etc/apt/sources.list.d" "$root/etc/apt/sources.list" 2>/dev/null; then
  die "Armbian APT source present"
fi
for forbid in corbian-firmware-fip corbian-hw-detect; do
  if chroot "$root" "${CHROOT_ENV[@]}" dpkg-query -W -f='${Status}' "$forbid" 2>/dev/null | grep -q 'install ok installed'; then
    die "RISC-V package must not be installed: $forbid"
  fi
done
for pkg in apt dpkg wpasupplicant openssh-server systemd systemd-sysv systemd-resolved systemd-timesyncd iproute2 ca-certificates udev dosfstools util-linux sudo bluez rfkill python3 kmod gpgv corbian-keyring corbian-repo corbian-platform corbian-bluetooth corbian-firmware-aic8800 corbian-c906l corbian-tpu-userspace corbian-tpu-runtime corbian-linux-image-7.3.10-corevo-arm64 corbian-linux-dtb-7.3.10-corevo-arm64; do
  st="$(chroot "$root" "${CHROOT_ENV[@]}" dpkg-query -W -f='${Status}' "$pkg" 2>/dev/null || true)"
  case "$st" in *"install ok installed"*) ;; *) die "required package missing: $pkg" ;; esac
done
for f in boot/Image boot/boot.scr boot/corbian.env boot/uInitrd boot/fip.bin \
         boot/dtb/sophgo/sg2000-milkv-duo-s.dtb \
         boot/corbian/7.3.10/dtb/sg2000-milkv-duo-s.dtb \
         boot/overlay-user/corbian-c906l-arm64.dtbo \
         usr/bin/cam_diag usr/bin/cam_capture usr/bin/corbian-camera \
         usr/bin/corbian-mailbox-ping usr/bin/corbian-doctor usr/bin/corbian-update \
         usr/lib/corbian/corbian-camera-load.sh \
         etc/modules-load.d/corbian.conf etc/modules-load.d/corbian-camera.conf \
         etc/systemd/network/10-corbian-eth.network etc/ssh/sshd_config.d/10-corbian.conf \
         usr/share/corbian/apt-repo/dists/trixie/InRelease \
         usr/share/doc/corbian/LICENSE usr/share/doc/corbian/NOTICE \
         usr/share/doc/corbian/LICENSES/CPUL-1.1.txt \
         usr/share/doc/corbian/LICENSES/GPL-2.0 \
         usr/share/doc/corbian/docs/LICENSES.md \
         usr/share/doc/corbian/docs/ARM64-IMAGE-LICENSES.md \
         usr/lib/corbian-tpu/lib/libcviruntime.so usr/lib/corbian-tpu/lib/libcvikernel.so \
         usr/lib/corbian-tpu/bin/corbian-tpu-runtime-health usr/lib/corbian-tpu/bin/corbian-tpu-bench \
         usr/lib/corbian-tpu/bin/corbian-tpu-infer usr/lib/corbian-tpu/bin/corbian-tpu-gemm-example \
         usr/bin/corbian-tpu-runtime-health usr/bin/corbian-tpu-bench usr/bin/corbian-tpu-infer usr/bin/corbian-tpu-gemm-jit; do
  [ -e "$root/$f" ] || die "missing required file: $f"
done
[ "$(sha256sum "$root/boot/dtb/sophgo/sg2000-milkv-duo-s.dtb" | awk '{print $1}')" = "7843c8ee175dfbbfde6d29bd77166137e50eab0807bac81158ba361861dd7281" ] \
  || die "camera DTB hash mismatch"
[ "$(sha256sum "$root/boot/fip.bin" | awk '{print $1}')" = "35c0d9786232bc2f46a83cab5a1b8ae6f02dddfa6821476195276f1d830903b8" ] \
  || die "v2 FIP hash mismatch"
chroot "$root" "${CHROOT_ENV[@]}" test -x /sbin/init || die "/sbin/init not executable"
init_target="$(chroot "$root" "${CHROOT_ENV[@]}" readlink -f /sbin/init)"
case "$init_target" in /usr/lib/systemd/systemd|/lib/systemd/systemd) ;; *) die "unexpected init: $init_target" ;; esac
chroot "$root" "${CHROOT_ENV[@]}" /bin/busybox --list > "$tmp/busybox-applets"
grep -qx findfs "$tmp/busybox-applets" || die "busybox lacks findfs"
: > "$root/etc/machine-id"
rm -f "$root"/etc/ssh/ssh_host_*
[ ! -e "$root/etc/ssh/ssh_host_ed25519_key" ] || die "SSH host key still present"

# Component manifest for evidence (hashes only, no secrets).
{
  echo "# CorBian ARM64 full-install components (sha256)"
  sha256sum "$root/boot/Image" "$root/boot/dtb/sophgo/sg2000-milkv-duo-s.dtb" \
    "$root/boot/fip.bin" "$root/boot/uInitrd" \
    "$root/lib/modules/$KVER/extra/cvitek_rtos_cmdqu.ko" \
    "$root/usr/bin/cam_diag" "$root/usr/bin/cam_capture" "$root/usr/bin/corbian-camera" \
    "$root"/lib/modules/$KVER/extra/camera/*.ko \
    "$root"/lib/modules/$KVER/extra/aic8800/*.ko \
    "$root"/usr/lib/corbian-tpu/lib/*.so "$root"/usr/lib/corbian-tpu/bin/* 2>/dev/null | sed "s|$root||"
} > "$root/etc/corbian/arm64-components.txt"
chmod 0644 "$root/etc/corbian/arm64-components.txt"
log "customize OK (kernel $KVER, camera DTB 7843c8ee, FIP 35c0d978, cmdqu 03aa2a2a)"
