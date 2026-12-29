#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
# mmdebstrap customize hook: install CorBian kernel/DTB, boot assets, network
# test hooks (optional, internal only) and verify a Debian-native rootfs.
set -euo pipefail
root="$1"
REPO="${CORBIAN_REPO_ROOT:?}"
KVER="${CORBIAN_KERNEL_KVER:?}"
SDE="${SOURCE_DATE_EPOCH:?}"
label="${CORBIAN_BUILD_LABEL:-test}"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT

mkdir -p "$root/boot/overlay-user" "$root/boot/corbian-debs" "$root/etc/corbian" \
  "$root/usr/lib/systemd/system/multi-user.target.wants"
cp "$REPO/boot/boot.cmd" "$root/boot/boot.cmd"
sed -e "s|rootdev=UUID=.*|rootdev=UUID=00000000-0000-4000-8000-000000000000|" \
  "$REPO/boot/corbian.env.template" > "$root/boot/corbian.env"
mkimage -q -C none -A arm -T script -d "$root/boot/boot.cmd" "$root/boot/boot.scr"
dtc -@ -q -I dts -O dtb "$REPO/boot/overlays/corbian-c906l.dts" \
  -o "$root/boot/overlay-user/corbian-c906l.dtbo"
mkdir -p "$root/boot/dtb/sophgo/overlay"
dtc -@ -q -I dts -O dtb "$REPO/boot/overlays/usb-device.dts" \
  -o "$root/boot/overlay-user/usb-device.dtbo"
cp "$root/boot/overlay-user/usb-device.dtbo" \
  "$root/boot/dtb/sophgo/overlay/sg2000-usb-device.dtbo"
"$REPO/scripts/build-initramfs.sh" --busybox "$root/bin/busybox" \
  --init "$REPO/boot/initramfs-init" --out-uinitrd "$root/boot/uInitrd"

# Copy kernel/DTB debs into the chroot and install with image-build flags.
for deb in "$CORBIAN_KERNEL_IMAGE_DEB" "$CORBIAN_KERNEL_DTB_DEB"; do
  cp "$deb" "$root/boot/corbian-debs/"
done
imgdeb="$(basename "$CORBIAN_KERNEL_IMAGE_DEB")"
dtbdeb="$(basename "$CORBIAN_KERNEL_DTB_DEB")"
chroot "$root" /usr/bin/env -i PATH=/usr/sbin:/usr/bin:/sbin:/bin \
  DEBIAN_FRONTEND=noninteractive CORBIAN_SKIP_HW_CHECK=1 CORBIAN_IMAGE_BUILD=1 \
  CORBIAN_RUN_DEPMOD=1 SOURCE_DATE_EPOCH="$SDE" /bin/sh -c \
  "cd /boot/corbian-debs && dpkg -i './$imgdeb' './$dtbdeb'" >/dev/null
rm -rf "$root/boot/corbian-debs"
# Normalize time-dependent package artifacts to SOURCE_DATE_EPOCH.
if [ -e "$root/etc/fake-hwclock.data" ]; then
  date -u -d "@$SDE" '+%Y-%m-%d %H:%M:%S' > "$root/etc/fake-hwclock.data"
fi

# Optional internal test credentials/keys (never part of public artifacts).
if [ -n "${CORBIAN_WIFI_CONF:-}" ] && [ -s "$CORBIAN_WIFI_CONF" ]; then
  mkdir -p "$root/etc/wpa_supplicant"
  cp "$CORBIAN_WIFI_CONF" "$root/etc/wpa_supplicant/wpa_supplicant-wlan0.conf"
  chmod 600 "$root/etc/wpa_supplicant/wpa_supplicant-wlan0.conf"
fi
# Optional initial root password (secret build input, never stored in the
# repository). The password is written as a crypt hash and expired so the
# first console or SSH login must change it immediately.
if [ -n "${CORBIAN_ROOT_PASSWORD_FILE:-}" ] && [ -s "$CORBIAN_ROOT_PASSWORD_FILE" ]; then
  root_pw="$(head -n 1 "$CORBIAN_ROOT_PASSWORD_FILE" | tr -d '\r')"
  [ -n "$root_pw" ] || { echo "rootfs-customize: empty root password file" >&2; exit 1; }
  printf 'root:%s\n' "$root_pw" | chroot "$root" /usr/bin/env -i \
    PATH=/usr/sbin:/usr/bin:/sbin:/bin chpasswd
  unset root_pw
  chroot "$root" /usr/bin/env -i PATH=/usr/sbin:/usr/bin:/sbin:/bin \
    chage -d 0 root
  root_shadow="$(awk -F: '$1=="root"{print $2 ":" $3}' "$root/etc/shadow")"
  root_hash="${root_shadow%%:*}"
  root_changed="${root_shadow##*:}"
  case "$root_hash" in
    \$6\$*|\$5\$*|\$y\$*) ;;
    *) echo "rootfs-customize: root password hash missing or unexpected" >&2; exit 1 ;;
  esac
  [ "$root_changed" = "0" ] || {
    echo "rootfs-customize: root password expiry not set to 0" >&2; exit 1; }
fi
corbian_uid="$(chroot "$root" id -u corbian 2>/dev/null || true)"
corbian_gid="$(chroot "$root" id -g corbian 2>/dev/null || true)"
[ -n "$corbian_uid" ] && [ -n "$corbian_gid" ] || {
  echo "rootfs-customize: corbian user missing" >&2; exit 1; }
chmod 700 "$root/home/corbian"
chown "$corbian_uid:$corbian_gid" "$root/home/corbian"
if [ -n "${CORBIAN_SSH_AUTHORIZED_KEY_FILE:-}" ] && [ -s "$CORBIAN_SSH_AUTHORIZED_KEY_FILE" ]; then
  mkdir -p "$root/root/.ssh"; chmod 700 "$root/root/.ssh"
  cat "$CORBIAN_SSH_AUTHORIZED_KEY_FILE" > "$root/root/.ssh/authorized_keys"
  chmod 600 "$root/root/.ssh/authorized_keys"
  chown 0:0 "$root/root/.ssh" "$root/root/.ssh/authorized_keys"
  mkdir -p "$root/home/corbian/.ssh"; chmod 700 "$root/home/corbian/.ssh"
  cat "$CORBIAN_SSH_AUTHORIZED_KEY_FILE" > "$root/home/corbian/.ssh/authorized_keys"
  chmod 600 "$root/home/corbian/.ssh/authorized_keys"
  chown "$corbian_uid:$corbian_gid" "$root/home/corbian/.ssh" "$root/home/corbian/.ssh/authorized_keys"
fi
if [ -n "${CORBIAN_SSH_CORBIAN_EXTRA_KEY_FILE:-}" ] && [ -s "$CORBIAN_SSH_CORBIAN_EXTRA_KEY_FILE" ]; then
  mkdir -p "$root/home/corbian/.ssh"; chmod 700 "$root/home/corbian/.ssh"
  cat "$CORBIAN_SSH_CORBIAN_EXTRA_KEY_FILE" >> "$root/home/corbian/.ssh/authorized_keys"
  sort -u -o "$root/home/corbian/.ssh/authorized_keys" "$root/home/corbian/.ssh/authorized_keys"
  chmod 600 "$root/home/corbian/.ssh/authorized_keys"
  chown "$corbian_uid:$corbian_gid" "$root/home/corbian/.ssh" "$root/home/corbian/.ssh/authorized_keys"
fi
for p in /home/corbian /home/corbian/.ssh /home/corbian/.ssh/authorized_keys; do
  [ -e "$root$p" ] || continue
  got="$(chroot "$root" stat -c '%u:%g' "$p")"
  [ "$got" = "$corbian_uid:$corbian_gid" ] || {
    echo "rootfs-customize: wrong ownership on $p ($got)" >&2; exit 1; }
done

# sudo for the key-only corbian admin user. The initial root password stays
# available on the console/SSH recovery path.
chroot "$root" getent group sudo >/dev/null || {
  echo "rootfs-customize: sudo group missing" >&2; exit 1; }
chroot "$root" usermod -aG sudo corbian
chroot "$root" id -nG corbian | tr ' ' '\n' | grep -qx sudo || {
  echo "rootfs-customize: corbian not in sudo group" >&2; exit 1; }
mkdir -p "$root/etc/sudoers.d"
cat > "$root/etc/sudoers.d/90-corbian" <<'SUDOERS'
# CorBian: the corbian user is provisioned with SSH keys; allow passwordless sudo.
Defaults:corbian !requiretty
corbian ALL=(ALL:ALL) NOPASSWD: ALL
SUDOERS
chown 0:0 "$root/etc/sudoers.d" "$root/etc/sudoers.d/90-corbian"
chmod 0755 "$root/etc/sudoers.d"
chmod 0440 "$root/etc/sudoers.d/90-corbian"
chroot "$root" visudo -c >/dev/null || {
  echo "rootfs-customize: sudoers configuration invalid" >&2; exit 1; }

# Debian snapshot APT source (pinned to the verified snapshot).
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

printf 'corbian-duos\n' > "$root/etc/hostname"
printf '127.0.0.1 localhost\n127.0.1.1 corbian-duos\n::1 localhost ip6-localhost\n' > "$root/etc/hosts"
rm -f "$root/etc/resolv.conf"
ln -s /run/systemd/resolve/stub-resolv.conf "$root/etc/resolv.conf"
rm -f "$root"/etc/ssh/ssh_host_* "$root/etc/corbian/install-profile"
rm -rf "$root/var/lib/corbian/boot-confirmed" "$root/var/lib/corbian/first-boot-done"

# Explain/record build nature without embedding internal details.
cat > "$root/etc/corbian/image-build" <<REL
build_label=$label
kernel=$KVER
source_date_epoch=$SDE
boot_layout=corbian-native
REL

# Enable required systemd units offline.
want="$root/etc/systemd/system/multi-user.target.wants"
for unit in systemd-networkd.service systemd-networkd.socket systemd-resolved.service \
            wpa_supplicant@wlan0.service ssh.service corbian-first-boot.service \
            corbian-boot-confirm.service corbian-usb-gadget.service; do
  case "$unit" in
    wpa_supplicant@wlan0.service)
      tgt="/lib/systemd/system/wpa_supplicant@.service" ;;
    *) tgt="/lib/systemd/system/$unit" ;;
  esac
  # Resolve usr-merged paths as present in the chroot.
  src="$root$tgt"
  if [ ! -e "$src" ] && [ -e "$root/usr$tgt" ]; then src="$root/usr$tgt"; fi
  if [ -e "$src" ]; then ln -sfn "$tgt" "$want/$unit"; fi
done
# First-boot ordering drop-in.
mkdir -p "$root/etc/systemd/system/corbian-first-boot.service.d"
cat > "$root/etc/systemd/system/corbian-first-boot.service.d/10-order.conf" <<'UNIT'
[Unit]
After=local-fs.target systemd-remount-fs.service
Wants=local-fs.target
Before=ssh.service
UNIT

# Fail build if Armbian leftovers or repositories slipped in.
if chroot "$root" dpkg-query -W -f='${Package}\n' 2>/dev/null | grep -q '^armbian'; then
  echo "rootfs-customize: Armbian packages installed" >&2; exit 1
fi
if grep -Rqs 'armbian' "$root/etc/apt/sources.list.d" "$root/etc/apt/sources.list" 2>/dev/null; then
  echo "rootfs-customize: Armbian APT source present" >&2; exit 1
fi
for f in boot/Image boot/dtb/sophgo/sg2000-milkv-duo-s.dtb boot/uInitrd          boot/overlay-user/corbian-c906l.dtbo; do
  [ -s "$root/$f" ] || { echo "rootfs-customize: missing $f" >&2; exit 1; }
done
if ! grep -q '^boot_id_before=image-build$' "$root/var/lib/corbian/boot-pending"; then
  echo "rootfs-customize: boot-pending missing image-build marker:" >&2
  cat "$root/var/lib/corbian/boot-pending" >&2 || true
  exit 1
fi
: > "$root/etc/machine-id"
rm -f "$root"/etc/ssh/ssh_host_*
if [ -e "$root/etc/ssh/ssh_host_ed25519_key" ]; then
  echo "rootfs-customize: SSH host key still present" >&2; exit 1
fi
# Network/SSH package and unit check (fail closed on missing packages or
# dangling enablement symlinks).
for pkg in wpasupplicant openssh-server systemd systemd-sysv systemd-resolved iproute2 ca-certificates udev dosfstools util-linux sudo; do
  st="$(chroot "$root" dpkg-query -W -f='${Status}' "$pkg" 2>/dev/null || true)"
  case "$st" in
    *"install ok installed"*) ;;
    *) echo "rootfs-customize: required package missing: $pkg" >&2; exit 1 ;;
  esac
done
for f in usr/sbin/wpa_supplicant usr/sbin/sshd usr/lib/systemd/systemd-networkd \
         usr/lib/systemd/systemd usr/sbin/init usr/bin/ssh-keygen \
         usr/lib/systemd/system/wpa_supplicant.service \
         usr/lib/systemd/system/wpa_supplicant@.service \
         etc/wpa_supplicant/wpa_supplicant-wlan0.conf \
         etc/systemd/network/20-corbian-wlan0.network \
         etc/systemd/network/70-corbian-usb0.network \
         usr/lib/corbian/usb-gadget \
         usr/lib/systemd/system/corbian-usb-gadget.service \
         usr/lib/systemd/systemd-udevd usr/bin/udevadm \
         usr/lib/udev/rules.d/60-persistent-storage.rules \
         usr/lib/systemd/system/systemd-udevd.service \
         usr/lib/systemd/system/systemd-udev-trigger.service \
         usr/lib/systemd/system/systemd-udevd-control.socket \
         usr/lib/systemd/system/systemd-udevd-kernel.socket \
         usr/sbin/blkid usr/sbin/fsck.vfat \
         usr/bin/sudo usr/sbin/visudo \
         boot/dtb/sophgo/overlay/sg2000-usb-device.dtbo \
         boot/overlay-user/usb-device.dtbo; do
  [ -e "$root/$f" ] || { echo "rootfs-customize: missing network/ssh/usb/udev file: $f" >&2; exit 1; }
done
for bin in /lib/systemd/systemd-udevd /usr/bin/udevadm /usr/sbin/blkid /sbin/fsck.vfat /usr/bin/sudo /usr/sbin/visudo; do
  chroot "$root" test -x "$bin" || {
    echo "rootfs-customize: required executable missing: $bin" >&2; exit 1; }
done
chroot "$root" test -x /sbin/init || {
  echo "rootfs-customize: /sbin/init is not executable" >&2; exit 1; }
init_target="$(chroot "$root" readlink -f /sbin/init)"
case "$init_target" in
  /usr/lib/systemd/systemd|/lib/systemd/systemd) ;;
  *) echo "rootfs-customize: /sbin/init resolves to unexpected target: $init_target" >&2; exit 1 ;;
esac
chroot "$root" /bin/busybox --list > "$tmp/busybox-applets"
grep -qx findfs "$tmp/busybox-applets" || {
  echo "rootfs-customize: target busybox lacks findfs applet" >&2; exit 1; }
grep -q '/bin/busybox findfs' "$REPO/boot/initramfs-init" || {
  echo "rootfs-customize: initramfs-init does not use busybox findfs" >&2; exit 1; }
python3 - "$root/boot/uInitrd" "$REPO/boot/initramfs-init" <<'PY'
import gzip, sys
uinitrd, init_src = sys.argv[1], sys.argv[2]
raw = open(uinitrd, 'rb').read()
assert raw[:4] == b'\x27\x05\x19\x56', 'bad uInitrd magic'
cpio = gzip.decompress(raw[64:])
i = 0
init_data = None
while True:
    assert cpio[i:i+6] == b'070701', 'bad cpio header'
    fields = [int(cpio[i+6+8*j:i+6+8*(j+1)], 16) for j in range(13)]
    namesize, filesize = fields[11], fields[6]
    i += 110
    name = cpio[i:i+namesize-1].decode()
    i += namesize
    i = (i + 3) & ~3
    data = cpio[i:i+filesize]
    i += filesize
    i = (i + 3) & ~3
    if name == 'TRAILER!!!':
        break
    if name == 'init':
        init_data = data
assert init_data is not None, 'uInitrd lacks init'
expected = open(init_src, 'rb').read()
assert init_data == expected, 'uInitrd init differs from boot/initramfs-init'
assert b'blkid' not in init_data, 'uInitrd init still references blkid'
print('rootfs-customize: uInitrd init verified')
PY
grep -q '^Address=192\.168\.42\.1/24$' "$root/etc/systemd/network/70-corbian-usb0.network" || {
  echo "rootfs-customize: usb0 network address is not 192.168.42.1/24" >&2; exit 1; }
grep -q '^overlays=.*usb-device' "$root/boot/corbian.env" || {
  echo "rootfs-customize: usb-device overlay not enabled in corbian.env" >&2; exit 1; }
check_unit_link() {
  local link="$root/$1" target
  if [ ! -L "$link" ]; then echo "rootfs-customize: missing unit symlink: $1" >&2; return 1; fi
  target="$(readlink "$link")"
  case "$target" in
    /*) [ -e "$root$target" ] ;;
    *) [ -e "$(dirname "$link")/$target" ] ;;
  esac || { echo "rootfs-customize: dangling unit symlink: $1 -> $target" >&2; return 1; }
}
for l in etc/systemd/system/multi-user.target.wants/ssh.service \
         etc/systemd/system/multi-user.target.wants/systemd-networkd.service \
         etc/systemd/system/multi-user.target.wants/systemd-networkd.socket \
         etc/systemd/system/multi-user.target.wants/systemd-resolved.service \
         etc/systemd/system/multi-user.target.wants/wpa_supplicant@wlan0.service \
         etc/systemd/system/multi-user.target.wants/corbian-usb-gadget.service; do
  check_unit_link "$l"
done
for link in "$root/etc/systemd/system/multi-user.target.wants"/*; do
  [ -L "$link" ] || continue
  target="$(readlink "$link")"
  case "$target" in
    /*) [ -e "$root$target" ] ;;
    *) [ -e "$(dirname "$link")/$target" ] ;;
  esac || { echo "rootfs-customize: dangling unit symlink: ${link#"$root"} -> $target" >&2; exit 1; }
done
check_root_link() {
  local rel="$1" link="$root/$1" target
  if [ ! -L "$link" ]; then echo "rootfs-customize: missing symlink: $rel" >&2; return 1; fi
  target="$(readlink "$link")"
  case "$target" in
    /*) [ -e "$root$target" ] ;;
    *) [ -e "$(dirname "$link")/$target" ] ;;
  esac || { echo "rootfs-customize: dangling symlink: $rel -> $target" >&2; return 1; }
}
for l in usr/lib/systemd/system/sysinit.target.wants/systemd-udevd.service \
         usr/lib/systemd/system/sysinit.target.wants/systemd-udev-trigger.service \
         usr/lib/systemd/system/sockets.target.wants/systemd-udevd-control.socket \
         usr/lib/systemd/system/sockets.target.wants/systemd-udevd-kernel.socket; do
  check_root_link "$l"
done
grep -q '^Sockets=.*systemd-udevd-control.socket.*systemd-udevd-kernel.socket' \
  "$root/usr/lib/systemd/system/systemd-udevd.service" || {
  echo "rootfs-customize: udevd socket dependencies missing" >&2; exit 1; }
grep -q '^Wants=systemd-udevd.service' \
  "$root/usr/lib/systemd/system/systemd-udev-trigger.service" || {
  echo "rootfs-customize: udev coldplug trigger dependency missing" >&2; exit 1; }
grep -q '^ExecStart=.*udevadm trigger' \
  "$root/usr/lib/systemd/system/systemd-udev-trigger.service" || {
  echo "rootfs-customize: udev coldplug trigger command missing" >&2; exit 1; }
if find "$root/etc/systemd/system" "$root/usr/lib/systemd/system" \
    -maxdepth 2 -type l -name 'systemd-udev-settle.service' 2>/dev/null | grep -q .; then
  echo "rootfs-customize: systemd-udev-settle must not be enabled" >&2; exit 1
fi
echo "rootfs-customize: OK ($label, $KVER)"
