#!/bin/sh
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
# CorBian board installation of the experimental kernel package.
# Only after explicit user approval and a successful preflight.
# Usage on the board: sh install-test-kernel.sh --i-understand [--reboot]
set -eu
KVER=7.3.10-corevo-xtheadvector-exp
PKGVER="${CORBIAN_PKGVER:-1.0.0~exp1}"
if [ "${1:-}" != "--i-understand" ]; then
  echo "ABORT: requires --i-understand (user approval)." >&2
  exit 2
fi
shift || true
[ "$(id -u)" = 0 ] || { echo "must run as root" >&2; exit 1; }
[ "$(cat /proc/device-tree/model 2>/dev/null | tr -d '\000')" = "Milk-V Duo S" ] || { echo "unexpected board model" >&2; exit 1; }
case "$(cat /proc/cmdline)" in *root=UUID=01d8f8c2-f828-4a60-b98f-d5248c4880ef*) ;; *) echo "unexpected root UUID" >&2; exit 1;; esac
[ -f /boot/boot.scr ] && [ -f /boot/Image ] || { echo "unexpected /boot layout" >&2; exit 1; }
free_boot="$(df -Pm /boot | awk 'NR==2{print $4}')"; [ "$free_boot" -ge 96 ] || { echo "/boot too full: ${free_boot} MiB" >&2; exit 1; }
findmnt -no SOURCE /boot | grep -qx /dev/mmcblk1p1 || { echo "/boot is not mmcblk1p1" >&2; exit 1; }

if [ ! -f /etc/apt/sources.list.d/corbian.sources ]; then
  echo "== CorBian APT bootstrap required =="
  if [ -f /tmp/bootstrap-corbian-apt.sh ]; then
    sh /tmp/bootstrap-corbian-apt.sh --i-understand
  else
    echo "ERROR: /tmp/bootstrap-corbian-apt.sh missing; copy bootstrap-corbian-apt.sh to /tmp first" >&2
    exit 1
  fi
fi
echo "== apt update (CorBian/Debian per configuration only) =="
apt-get update
echo "== check candidates =="
apt-cache policy "corbian-linux-image-$KVER" "corbian-linux-dtb-$KVER"
apt-get install -y --no-install-recommends \
  "corbian-linux-image-$KVER=$PKGVER" "corbian-linux-dtb-$KVER=$PKGVER"
echo "== state after installation =="
cat /var/lib/corbian/active-image /var/lib/corbian/active-dtb
sha256sum /boot/Image /boot/dtb/sophgo/sg2000-milkv-duo-s.dtb
stat -c '%U:%G %a %n' /lib/modules/$KVER
sync
echo "Installation complete. Reboot required; automatic reboot only with --reboot."
for a in "$@"; do
  if [ "$a" = "--reboot" ]; then echo "Rebooting in 5 s (Ctrl-C to abort)"; sleep 5; reboot; fi
done
