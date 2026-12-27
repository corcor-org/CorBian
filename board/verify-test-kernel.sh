#!/bin/sh
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
# CorBian board verification after reboot (order per user directive 15:00):
# 1 minimal boot, 2 XTheadVector evidence, 3 correctness (xt_regress), 4 performance
# (xt_bench), 5 TPU/Mailbox/C906L/services. No packages; writes only to an evidence
# directory under /var/tmp (runs as root).
set -u
KVER_EXP=7.3.10-corevo-xtheadvector-exp
TS="$(date -u +%Y%m%dT%H%M%SZ)"
EV="${CORBIAN_EVIDENCE_DIR:-/var/tmp/corbian-verify-$TS}"
TESTDIR="${CORBIAN_TESTDIR:-/opt/corbian/tests}"
pass=0; fail=0; skip=0
ok()   { printf 'PASS  %s\n' "$*"; pass=$((pass+1)); }
bad()  { printf 'FAIL  %s\n' "$*"; fail=$((fail+1)); }
skp()  { printf 'SKIP  %s\n' "$*"; skip=$((skip+1)); }
sec()  { printf '\n== %s ==\n' "$*"; }
mkdir -p "$EV"
echo "Evidence directory: $EV"

sec "1 Minimal boot"
uname -a | tee "$EV/uname.txt"
if [ "$(uname -r)" = "$KVER_EXP" ]; then ok "uname -r = $KVER_EXP"; else bad "uname -r is $(uname -r), expected $KVER_EXP"; fi
printf 'boot_id: %s\n' "$(cat /proc/sys/kernel/random/boot_id)"
ip -br addr 2>/dev/null | sed 's/^/  /'
[ -f /boot/corbian-stock-backup/stock-original/MANIFEST ] && ok "CorBian stock baseline present" || bad "CorBian stock baseline missing"
if lsmod | grep -q '^aic8800'; then ok "AIC8800 modules loaded (SSH/network working)"; else skp "AIC8800 module not loaded"; fi
lsmod | awk 'NR==1||/aic8800|cvitek_rtos_cmdqu|cv181x_tpu|rpmsg|remoteproc/' | tee "$EV/lsmod.txt"
dmesg > "$EV/dmesg.txt" 2>/dev/null || true
if grep -Ei 'call trace|kernel panic|Oops|BUG:' "$EV/dmesg.txt" >/dev/null; then bad "dmesg contains errors (see $EV/dmesg.txt)"; else ok "dmesg without call trace/BUG (check warnings separately)"; fi

sec "2 XTheadVector evidence"
dt="/proc/device-tree/cpus/cpu@0"
if tr -d '\000' < "$dt/riscv,isa-extensions" 2>/dev/null | grep -q xtheadvector; then ok "DT riscv,isa-extensions contains xtheadvector"; else bad "DT does not contain xtheadvector"; fi
vlenb="$(od -An -tu4 "$dt/thead,vlenb" 2>/dev/null | tr -d ' \n')"
[ "$vlenb" = "16" ] && ok "DT thead,vlenb=16 (16 bytes = VLEN 128)" || bad "DT thead,vlenb is not 16 (got: '$vlenb')"
grep -m1 -E '^(processor|hart|isa|uarch)' /proc/cpuinfo | tee "$EV/cpuinfo.txt" || true
ghost="$(cat /sys/devices/system/cpu/vulnerabilities/ghostwrite 2>/dev/null || echo missing)"
echo "ghostwrite: $ghost" | tee "$EV/ghostwrite.txt"
case "$ghost" in
  *"Not affected"*) ok "ghostwrite: Not affected (experimental DT exception active)" ;;
  *) bad "ghostwrite is not 'Not affected' (got: $ghost) -> XTheadVector may be disabled" ;;
esac
if [ -x "$TESTDIR/../corbian-xt-probe" ] || [ -x /tmp/corbian-xt-probe ]; then
  probe="$( [ -x /tmp/corbian-xt-probe ] && echo /tmp/corbian-xt-probe || echo "$TESTDIR/../corbian-xt-probe" )"
  if "$probe" | tee "$EV/hwprobe.txt"; then ok "riscv_hwprobe vendor bit XTheadVector present"; else bad "riscv_hwprobe vendor bit XTheadVector missing"; fi
else
  skp "corbian-xt-probe not present (/tmp/corbian-xt-probe) - not a PASS"
fi

sec "3 XTheadVector correctness (xt_regress, VLEN 128 required)"
if [ -x "$TESTDIR/xt_regress" ] && [ -x "$TESTDIR/xt_regress_scalar" ]; then
  if "$TESTDIR/xt_regress" --json="$EV/xt_regress.json" > "$EV/xt_regress.log" 2>&1; then ok "xt_regress exit 0"; else bad "xt_regress exit != 0"; fi
  tail -20 "$EV/xt_regress.log" | sed 's/^/  /'
  if grep -Eq '"vlen(_bits)?"[[:space:]]*:[[:space:]]*128|VLEN[=: ]+128' "$EV/xt_regress.json" "$EV/xt_regress.log" 2>/dev/null; then
    ok "VLEN=128 proven"
  else
    bad "VLEN=128 not proven (SKIPs/missing hwprobe key do not count as PASS)"
  fi
  if grep -Eqi '"(status|result)"[[:space:]]*:[[:space:]]*"(skip|skipped|fail)' "$EV/xt_regress.json" 2>/dev/null; then bad "xt_regress JSON reports SKIP/FAIL"; else ok "xt_regress JSON without SKIP/FAIL marker"; fi
  if "$TESTDIR/xt_regress_scalar" > "$EV/xt_regress_scalar.log" 2>&1; then ok "xt_regress_scalar exit 0"; else bad "xt_regress_scalar exit != 0"; fi
else
  skp "xt_regress/xt_regress_scalar missing in $TESTDIR - not a PASS"
fi

sec "4 XTheadVector performance (xt_bench)"
if [ -x "$TESTDIR/xt_bench_xt" ] && [ -x "$TESTDIR/xt_bench_scalar" ]; then
  if "$TESTDIR/xt_bench_xt" --repeat 10 --json="$EV/xt_bench_xt.json" > "$EV/xt_bench_xt.log" 2>&1; then ok "xt_bench_xt exit 0"; else bad "xt_bench_xt exit != 0"; fi
  if "$TESTDIR/xt_bench_scalar" --repeat 10 --json="$EV/xt_bench_scalar.json" > "$EV/xt_bench_scalar.log" 2>&1; then ok "xt_bench_scalar exit 0"; else bad "xt_bench_scalar exit != 0"; fi
  tail -20 "$EV/xt_bench_xt.log" | sed 's/^/  /'
else
  skp "xt_bench_xt/xt_bench_scalar missing in $TESTDIR - not a PASS"
fi

sec "5 TPU/Mailbox/C906L/services"
for m in cv181x_tpu cvitek_rtos_cmdqu aic8800_fdrv aic8800_bsp; do
  if grep -q "^${m} " /proc/modules; then ok "module loaded: $m"; else skp "module not loaded: $m"; fi
done
if find /lib/modules/"$(uname -r)" -maxdepth 0 -printf '%u:%g %m\n' 2>/dev/null | grep -q '^root:root 755'; then ok "module directory root:root 755"; else bad "module directory is not root:root 755"; fi
[ -c /dev/cvi-tpu0 ] && ok "/dev/cvi-tpu0 present ($(stat -c '%a %U:%G' /dev/cvi-tpu0))" || bad "/dev/cvi-tpu0 missing"
grep -Ei 'tpu' "$EV/dmesg.txt" | tail -10 | sed 's/^/  /' || true
[ -c /dev/cvi-rtos-cmdqu ] && ok "/dev/cvi-rtos-cmdqu present" || skp "/dev/cvi-rtos-cmdqu missing"
ls /dev/rpmsg* 2>/dev/null | sed 's/^/  /' || true
[ -d /sys/class/remoteproc ] && ls /sys/class/remoteproc 2>/dev/null | sed 's/^/  /' || true
if ls /dev/rpmsg* >/dev/null 2>&1 || [ -n "$(ls -A /sys/class/remoteproc 2>/dev/null)" ]; then ok "C906L/remoteproc/rpmsg interface visible"; else skp "C906L not active (no rpmsg/remoteproc) - firmware/FIP required"; fi
grep -Ei 'c906|cmdqu|rtos|rpmsg|remoteproc' "$EV/dmesg.txt" | tail -15 | sed 's/^/  /' || true
if ip link show 2>/dev/null | grep -q wlan; then ok "WLAN interface present"; else skp "no WLAN interface"; fi
systemctl is-system-running 2>/dev/null || true
sha256sum /boot/Image /boot/dtb/sophgo/sg2000-milkv-duo-s.dtb | tee "$EV/boot-files.sha256"

sec "Result"
echo "PASS=$pass FAIL=$fail SKIP=$skip EVIDENCE=$EV"
echo "SKIPs are not PASS; XTheadVector (test 1) only passes with exit 0, VLEN=128 and no SKIPs."
[ "$fail" -eq 0 ]
