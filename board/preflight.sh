#!/bin/sh
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
# CorBian board preflight (READ-ONLY): no writes to board files.
# Usage: ssh "$CORBIAN_BOARD_SSH" 'sh -s' < board/preflight.sh
set -u
fail=0; warn=0
ok()   { printf 'OK    %s\n' "$*"; }
bad()  { printf 'FAIL  %s\n' "$*"; fail=$((fail+1)); }
note() { printf 'WARN  %s\n' "$*"; warn=$((warn+1)); }
sec()  { printf '\n== %s ==\n' "$*"; }

sec "Device"
model="$(cat /proc/device-tree/model 2>/dev/null | tr -d '\000')"
[ "$model" = "Milk-V Duo S" ] && ok "model: $model" || bad "unexpected model: '$model'"
emmc="$(cat /sys/class/block/mmcblk1/device/name 2>/dev/null || cat /sys/block/mmcblk1/device/name 2>/dev/null)"
[ "$emmc" = "8GTF4R" ] && ok "eMMC: $emmc" || bad "unexpected eMMC: '$emmc'"
cmdline="$(cat /proc/cmdline)"
case "$cmdline" in *root=UUID=01d8f8c2-f828-4a60-b98f-d5248c4880ef*) ok "root UUID as expected";; *) bad "unexpected root UUID";; esac
echo "cmdline: $cmdline"

sec "Current kernel/system"
echo "uname: $(uname -a)"
echo "boot_id: $(cat /proc/sys/kernel/random/boot_id)"
ghost="/sys/devices/system/cpu/vulnerabilities/ghostwrite"
[ -r "$ghost" ] && echo "ghostwrite: $(cat "$ghost")" || note "ghostwrite status unreadable"

sec "Mounts/space"
findmnt -no SOURCE,FSTYPE,OPTIONS /boot
findmnt -no SOURCE,FSTYPE /
free_boot="$(df -Pm /boot | awk 'NR==2{print $4}')"
free_root="$(df -Pm / | awk 'NR==2{print $4}')"
[ "${free_boot:-0}" -ge 96 ] 2>/dev/null && ok "/boot free: ${free_boot} MiB" || bad "/boot has only ${free_boot} MiB free (>=96 recommended)"
[ "${free_root:-0}" -ge 800 ] 2>/dev/null && ok "/ free: ${free_root} MiB" || note "/ has only ${free_root} MiB free (>=800 recommended)"
rsrc="$(findmnt -no SOURCE /)"; bsrc="$(findmnt -no SOURCE /boot)"; btyp="$(findmnt -no FSTYPE /boot)"
[ "$rsrc" = "/dev/mmcblk1p2" ] && [ "$bsrc" = "/dev/mmcblk1p1" ] && [ "$btyp" = "vfat" ] && ok "mounts as expected" || bad "unexpected mounts"

sec "Boot files (read-only)"
for f in /boot/Image /boot/uInitrd /boot/boot.scr /boot/boot.cmd /boot/armbianEnv.txt /boot/fip.bin /boot/dtb/sophgo/sg2000-milkv-duo-s.dtb; do
  if [ -f "$f" ]; then printf '  %-50s %s\n' "$f" "$(sha256sum "$f" | cut -d' ' -f1)"; else note "missing: $f"; fi
done
if [ -f /boot/armbianEnv.txt ]; then echo "armbianEnv:"; sed 's/^/  /' /boot/armbianEnv.txt; fi
[ -d /boot/corbian-stock-backup/stock-original ] && ok "CorBian stock baseline present" || note "no CorBian stock baseline yet (created on package installation)"

sec "Modules/module state"
if [ -d /lib/modules/7.3.10-corevo-xtheadvector-exp ]; then
  echo "current/previous module directory: $(stat -c '%U:%G %a' /lib/modules/7.3.10-corevo-xtheadvector-exp) ($(find /lib/modules/7.3.10-corevo-xtheadvector-exp -name '*.ko*' | wc -l) modules)"
else note "no module directory 7.3.10-corevo-xtheadvector-exp"; fi
lsmod | awk 'NR==1||/aic8800|cmdqu|cv181x_tpu|rpmsg|remoteproc|cfg80211/'

sec "Device nodes / C906L / TPU"
for p in /dev/cvi-tpu0 /dev/cvi-rtos-cmdqu /dev/rpmsg0 /dev/remoteproc0; do
  [ -e "$p" ] && echo "  present: $p ($(stat -c '%F %U:%G %a' "$p"))" || echo "  missing: $p"
done
echo "  /sys/class/remoteproc: $(ls /sys/class/remoteproc 2>/dev/null | tr '\n' ' ')"
dmesg 2>/dev/null | grep -Ei 'tpu|cmdqu|rpmsg|remoteproc|c906|ghostwrite|xthead' | tail -20 | sed 's/^/  /' || true

sec "CorBian APT status (without apt update)"
[ -f /etc/apt/sources.list.d/corbian.sources ] && ok "corbian.sources present" || note "corbian.sources missing"
[ -f /etc/apt/preferences.d/corbian ] && ok "corbian preferences present" || note "preferences missing"
command -v corbian-update >/dev/null && echo "  corbian-update: $(command -v corbian-update)" || note "corbian-update missing"
sha256sum /usr/share/keyrings/corbian-archive-keyring.gpg 2>/dev/null || note "keyring missing"

sec "Services"
systemctl is-system-running 2>/dev/null || true
echo "  failed units: $(systemctl --failed --no-legend 2>/dev/null | wc -l)"
echo "  network: $(ip -br addr 2>/dev/null | tr '\n' ';')"

sec "Result"
echo "FAIL=$fail WARN=$warn"
[ "$fail" -eq 0 ]
