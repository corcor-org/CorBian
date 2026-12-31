#!/bin/sh
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# CorBian board verification for the stable 7.3.10-corevo kernel channel.
# Read-only hardware checks; writes only to an evidence directory under
# /var/tmp. Run as root after boot.
set -u
KVER_STABLE=7.3.10-corevo
EXPECTED_IMAGE_SHA=9b461805863759c32af6c67eed1765795a5fa9fc1f5c842dffcd052c195a609b
EXPECTED_DTB_SHA=17a501de4b49728a2c52cb79818c4601448a533e1764bd051f93cef20bf6aa1d
TS="$(date -u +%Y%m%dT%H%M%SZ)"
EV="${CORBIAN_EVIDENCE_DIR:-/var/tmp/corbian-verify-stable-$TS}"
TESTDIR="${CORBIAN_TESTDIR:-/opt/corbian/tests}"
TPU_MODEL="${CORBIAN_TPU_MODEL:-$TESTDIR/model_tpu_bf16.cvimodel}"
pass=0; fail=0; skip=0
ok()   { printf 'PASS  %s\n' "$*"; pass=$((pass+1)); }
bad()  { printf 'FAIL  %s\n' "$*"; fail=$((fail+1)); }
skp()  { printf 'SKIP  %s\n' "$*"; skip=$((skip+1)); }
sec()  { printf '\n== %s ==\n' "$*"; }
mkdir -p "$EV"
echo "Evidence directory: $EV"

sec "1 Kernel and boot"
uname -a | tee "$EV/uname.txt"
if [ "$(uname -r)" = "$KVER_STABLE" ]; then ok "uname -r = $KVER_STABLE"; else bad "uname -r is $(uname -r), expected $KVER_STABLE"; fi
printf 'boot_id: %s\n' "$(cat /proc/sys/kernel/random/boot_id)" | tee "$EV/boot_id.txt"
cat /proc/cmdline > "$EV/cmdline.txt"
tr -d '\000' < /proc/device-tree/model > "$EV/model.txt" 2>/dev/null || true
printf '\n' >> "$EV/model.txt"
grep -q 'Milk-V Duo S' "$EV/model.txt" && ok "device tree model is Milk-V Duo S" || bad "unexpected device tree model"
[ -f /boot/corbian-stock-backup/stock-original/MANIFEST ] && ok "CorBian stock baseline present" || bad "CorBian stock baseline missing"
if lsmod | grep -q '^aic8800'; then ok "AIC8800 modules loaded"; else bad "AIC8800 modules not loaded"; fi
dmesg > "$EV/dmesg.txt" 2>/dev/null || true
if grep -Ei 'call trace|kernel panic|BUG:' "$EV/dmesg.txt" >/dev/null || grep -E '(^|[^a-zA-Z])Oops([^a-zA-Z]|$)' "$EV/dmesg.txt" >/dev/null; then
  bad "dmesg contains call trace/BUG/Oops/panic"
else
  ok "dmesg without call trace/BUG/Oops/panic"
fi
systemctl --failed --no-pager > "$EV/failed-units.txt" 2>&1 || true
if grep -q '0 loaded units listed' "$EV/failed-units.txt"; then ok "no failed systemd units"; else bad "failed systemd units present"; fi

sec "2 Boot artifact hashes and config"
actual_image="$(sha256sum /boot/Image | awk '{print $1}')"
actual_dtb="$(sha256sum /boot/dtb/sophgo/sg2000-milkv-duo-s.dtb | awk '{print $1}')"
printf '/boot/Image %s\n/boot/dtb/sophgo/sg2000-milkv-duo-s.dtb %s\n' "$actual_image" "$actual_dtb" > "$EV/boot-files.sha256"
[ "$actual_image" = "$EXPECTED_IMAGE_SHA" ] && ok "active /boot/Image matches stable artifact" || bad "active /boot/Image hash mismatch"
[ "$actual_dtb" = "$EXPECTED_DTB_SHA" ] && ok "active DTB matches stable artifact" || bad "active DTB hash mismatch"
for f in Image System.map config dtb/sg2000-milkv-duo-s.dtb; do
  [ -f "/boot/corbian/$KVER_STABLE/$f" ] || bad "canonical stable file missing: $f"
done
[ -f "/boot/corbian/$KVER_STABLE/Image" ] && cmp -s /boot/Image "/boot/corbian/$KVER_STABLE/Image" && ok "active Image equals canonical stable copy" || bad "active Image differs from canonical stable copy"
[ -f "/boot/corbian/$KVER_STABLE/dtb/sg2000-milkv-duo-s.dtb" ] && cmp -s /boot/dtb/sophgo/sg2000-milkv-duo-s.dtb "/boot/corbian/$KVER_STABLE/dtb/sg2000-milkv-duo-s.dtb" && ok "active DTB equals canonical stable copy" || bad "active DTB differs from canonical stable copy"
cfg="/boot/corbian/$KVER_STABLE/config"
if grep -qx '# CONFIG_RISCV_ISA_XTHEADVECTOR is not set' "$cfg" 2>/dev/null \
   && grep -qx 'CONFIG_LOCALVERSION="-corevo"' "$cfg" 2>/dev/null \
   && grep -qx 'CONFIG_RISCV_ISA_VENDOR_EXT_THEAD=y' "$cfg" 2>/dev/null; then
  ok "stable config: XTheadVector disabled, LOCALVERSION=-corevo, vendor T-Head errata base preserved"
else
  bad "stable config options are not as expected"
fi
grep -E 'CONFIG_(RISCV_ISA_XTHEADVECTOR|RISCV_ISA_VENDOR_EXT_THEAD|LOCALVERSION|SOPHGO_CV181X_TPU|AIC8800|MAILBOX|MODULE_COMPRESS_ZSTD|MODULE_SIG)' "$cfg" > "$EV/config-options.txt" 2>/dev/null || true

sec "3 XTheadVector disabled / CPU capabilities / GhostWrite"
cpu="/proc/device-tree/cpus/cpu@0"
if tr -d '\000' < "$cpu/riscv,isa-extensions" 2>/dev/null | grep -q xtheadvector; then
  bad "DT still advertises xtheadvector"
else
  ok "DT riscv,isa-extensions has no xtheadvector"
fi
if [ -e "$cpu/thead,vlenb" ]; then
  bad "DT still contains thead,vlenb"
else
  ok "DT has no thead,vlenb"
fi
if grep -q xtheadvector /proc/cpuinfo; then bad "/proc/cpuinfo still mentions xtheadvector"; else ok "/proc/cpuinfo has no xtheadvector"; fi
grep -m1 -E '^(processor|hart|isa|uarch|isa-ext)' /proc/cpuinfo > "$EV/cpuinfo.txt" 2>/dev/null || true
grep -E '^isa[[:space:]:]' /proc/cpuinfo | head -2 >> "$EV/cpuinfo.txt" 2>/dev/null || true
probe=""
[ -x "$TESTDIR/corbian-xt-probe" ] && probe="$TESTDIR/corbian-xt-probe"
[ -z "$probe" ] && [ -x /tmp/corbian-xt-probe ] && probe=/tmp/corbian-xt-probe
if [ -n "$probe" ]; then
  "$probe" > "$EV/hwprobe.txt" 2>&1
  probe_rc=$?
  sed 's/^/  /' "$EV/hwprobe.txt"
  if [ "$probe_rc" -eq 1 ] && grep -q 'MISSING/UNSUPPORTED' "$EV/hwprobe.txt" && ! grep -q 'hwprobe error' "$EV/hwprobe.txt"; then
    ok "riscv_hwprobe vendor key 11 bit 0 on XTheadVector absent"
  else
    bad "riscv_hwprobe XTheadVector unexpectedly present or syscall failed (rc=$probe_rc)"
  fi
else
  skp "corbian-xt-probe not present - not a PASS"
fi
ghost="$(cat /sys/devices/system/cpu/vulnerabilities/ghostwrite 2>/dev/null || echo missing)"
echo "ghostwrite: $ghost" | tee "$EV/ghostwrite.txt"
if [ "$ghost" = "Not affected" ]; then
  ok "ghostwrite: Not affected (XTheadVector support compiled out)"
else
  bad "ghostwrite state is not 'Not affected' (got: $ghost)"
fi

sec "4 Modules and depmod"
for m in cv181x_tpu cvitek_rtos_cmdqu aic8800_fdrv aic8800_bsp; do
  if grep -q "^${m} " /proc/modules; then
    ok "module loaded: $m"
    vermagic="$(modinfo -F vermagic "$m" 2>/dev/null)"
    case "$vermagic" in
      "$KVER_STABLE "*) ok "vermagic matches $KVER_STABLE for $m" ;;
      *) bad "vermagic mismatch for $m: $vermagic" ;;
    esac
  else
    bad "module not loaded: $m"
  fi
done
lsmod | awk 'NR==1||/aic8800|cvitek_rtos_cmdqu|cv181x_tpu|rpmsg|remoteproc/' | tee "$EV/lsmod.txt"
if find "/lib/modules/$KVER_STABLE" -maxdepth 0 -printf '%u:%g %m\n' 2>/dev/null | grep -q '^root:root 755'; then
  ok "module directory root:root 755"
else
  bad "module directory is not root:root 755"
fi
[ -f "/lib/modules/$KVER_STABLE/updates/dkms/cvitek_rtos_cmdqu.ko.zst" ] && ok "cvitek_rtos_cmdqu.ko.zst installed" || bad "cvitek_rtos_cmdqu.ko.zst missing"
grep -q 'updates/dkms/cvitek_rtos_cmdqu.ko.zst' "/lib/modules/$KVER_STABLE/modules.dep" 2>/dev/null && ok "depmod includes cvitek_rtos_cmdqu" || bad "depmod index lacks cvitek_rtos_cmdqu"
modcount="$(find "/lib/modules/$KVER_STABLE" -name '*.ko.zst' | wc -l)"
echo "module_count=$modcount" | tee "$EV/module_count.txt"
if [ "$modcount" -ge 2370 ]; then ok "module tree count complete ($modcount)"; else bad "too few modules: $modcount"; fi

sec "5 TPU and C906L mailbox"
[ -c /dev/cvi-tpu0 ] && ok "/dev/cvi-tpu0 present ($(stat -c '%a %U:%G' /dev/cvi-tpu0))" || bad "/dev/cvi-tpu0 missing"
[ -c /dev/cvi-rtos-cmdqu ] && ok "/dev/cvi-rtos-cmdqu present" || bad "/dev/cvi-rtos-cmdqu missing"
grep -Ei 'tpu' "$EV/dmesg.txt" | tail -10 | sed 's/^/  /' || true
if [ -x "$TESTDIR/corbian-mailbox-ping" ]; then
  if "$TESTDIR/corbian-mailbox-ping" 1000 > "$EV/mailbox_ping.log" 2>&1; then
    cat "$EV/mailbox_ping.log"
    if grep -q 'ok=1000 bad=0 err=0' "$EV/mailbox_ping.log"; then ok "mailbox CMDQU round trip 1000/1000, 0 errors"; else bad "mailbox ping counts unexpected"; fi
  else
    bad "mailbox CMDQU round trip failed"
  fi
else
  skp "corbian-mailbox-ping missing in $TESTDIR - not a PASS"
fi
if command -v model_runner >/dev/null 2>&1 && [ -f "$TPU_MODEL" ]; then
  if (cd /tmp && timeout 30 model_runner --model "$TPU_MODEL" --count 1 --enable-timer > "$EV/tpu_model_runner.log" 2>&1); then
    if grep -q 'Performance result' "$EV/tpu_model_runner.log"; then ok "TPU runtime model_runner executes BF16 GEMM model"; else bad "TPU model_runner: no Performance result"; fi
  else
    bad "TPU model_runner failed (see $EV/tpu_model_runner.log)"
  fi
  tail -8 "$EV/tpu_model_runner.log" | sed 's/^/  /'
else
  skp "model_runner or TPU model missing - not a PASS"
fi
grep -Ei 'c906|cmdqu|rtos|rpmsg|remoteproc' "$EV/dmesg.txt" | tail -15 | sed 's/^/  /' || true

sec "6 Network, eMMC and filesystems"
ip -br addr show > "$EV/network.txt" 2>&1 || true
cat "$EV/network.txt"
if ip -4 -o addr show wlan0 2>/dev/null | grep -q 'inet '; then ok "wlan0 has an IPv4 address"; else bad "wlan0 has no IPv4 address"; fi
if ip route 2>/dev/null | grep -q '^default via .* dev wlan0'; then ok "default route via wlan0"; else bad "no default route via wlan0"; fi
if findmnt -n -o SOURCE / 2>/dev/null | grep -q '^/dev/mmcblk1p2$'; then ok "root filesystem on eMMC /dev/mmcblk1p2"; else bad "root filesystem not on expected eMMC partition"; fi
if findmnt -n -o SOURCE /boot 2>/dev/null | grep -q '^/dev/mmcblk1p1$'; then ok "/boot on eMMC /dev/mmcblk1p1"; else bad "/boot not on expected eMMC partition"; fi
if findmnt -n -o OPTIONS / 2>/dev/null | grep -q '^rw'; then ok "root filesystem mounted read-write"; else bad "root filesystem not rw"; fi
df -h / /boot 2>&1 | tee "$EV/disk-free.txt"
df -i / /boot 2>&1 | tee "$EV/inode-free.txt"
if findmnt -n -o OPTIONS /boot 2>/dev/null | grep -q '^rw'; then ok "/boot mounted read-write"; else bad "/boot not rw"; fi
grep -Ei 'mmc1|ext4-fs|vfat' "$EV/dmesg.txt" | tail -15 | sed 's/^/  /' || true

sec "7 Boot time"
systemd-analyze > "$EV/boot-time.txt" 2>&1 || true
cat "$EV/boot-time.txt"
systemd-analyze blame 2>/dev/null | head -8 | sed 's/^/  /' || true

sec "8 Kernel selection (if installed)"
if command -v corbian-kernel-select >/dev/null 2>&1; then
  corbian-kernel-select --json > "$EV/kernel-select.json" 2> "$EV/kernel-select.err" || true
  cat "$EV/kernel-select.json"
  if grep -q '"kernel_kver": "7.3.10-corevo"' "$EV/kernel-select.json"; then
    ok "corbian-kernel-select selects stable 7.3.10-corevo"
  else
    bad "corbian-kernel-select does not select 7.3.10-corevo"
  fi
else
  skp "corbian-kernel-select not installed - not a PASS"
fi

sec "Result"
echo "PASS=$pass FAIL=$fail SKIP=$skip EVIDENCE=$EV"
echo "SKIPs are not PASS."
[ "$fail" -eq 0 ]
