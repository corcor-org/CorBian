#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
# Run reproducible single-core C906 and C906L mailbox measurements on the board.
# Usage: run-dualcore-bench.sh OUTDIR
# Env: BENCH (default: ./corbian-dualcore-bench),
#      XT_BENCH (default: /opt/corbian/tests/xt_bench_scalar)
set -euo pipefail

OUT="${1:?usage: $0 OUTDIR}"
HERE="$(cd "$(dirname "$0")" && pwd)"
BENCH="${BENCH:-$HERE/corbian-dualcore-bench}"
XT_BENCH="${XT_BENCH:-/opt/corbian/tests/xt_bench_scalar}"

mkdir -p "$OUT"

{
	echo "date_utc=$(date -u +%FT%TZ)"
	echo "kernel=$(uname -r)"
	echo "boot_id=$(cat /proc/sys/kernel/random/boot_id 2>/dev/null || echo unavailable)"
	echo "nproc=$(nproc 2>/dev/null || echo unknown)"
	echo "cpu_max=$(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_max_freq 2>/dev/null || echo unavailable)"
	echo "cpu_cur=$(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq 2>/dev/null || echo unavailable)"
	echo "bench_sha256=$(sha256sum "$BENCH" | awk '{print $1}')"
	if [ -x "$XT_BENCH" ]; then
		echo "xt_bench_sha256=$(sha256sum "$XT_BENCH" | awk '{print $1}')"
	fi
} | tee "$OUT/system.txt"

cat /proc/stat > "$OUT/proc-stat-before.txt"
cat /proc/interrupts > "$OUT/proc-interrupts-before.txt"
grep -E '^(processor|hart|isa|mmu|uarch)' /proc/cpuinfo > "$OUT/proc-cpuinfo.txt" 2>/dev/null || true

# C906L mailbox round-trip, idle Linux core.
"$BENCH" --mailbox 1000 > "$OUT/mailbox-idle-1000.txt"
"$BENCH" --mailbox 5000 > "$OUT/mailbox-idle-5000.txt"

# C906 Linux single-core compute, no mailbox traffic.
"$BENCH" --cpu-bench 3 > "$OUT/cpu-bench-alone.txt"
if [ -x "$XT_BENCH" ]; then
	"$XT_BENCH" --quick --impl=scalar --json="$OUT/xt-bench-alone.json" \
		> "$OUT/xt-bench-alone.txt" 2>&1 || true
fi

# C906 Linux single-core compute while C906L mailbox is busy.
"$BENCH" --mailbox 100000 > "$OUT/mailbox-flood-during-cpu.txt" &
flood_pid=$!
sleep 0.2
"$BENCH" --cpu-bench 3 > "$OUT/cpu-bench-with-mailbox.txt"
wait "$flood_pid"

if [ -x "$XT_BENCH" ]; then
	"$BENCH" --mailbox 150000 > "$OUT/mailbox-flood-during-xt.txt" &
	flood_pid=$!
	sleep 0.2
	"$XT_BENCH" --quick --impl=scalar --json="$OUT/xt-bench-with-mailbox.json" \
		> "$OUT/xt-bench-with-mailbox.txt" 2>&1 || true
	wait "$flood_pid"
fi

# C906L mailbox round-trip while the C906 Linux core is busy.
"$BENCH" --cpu-bench 6 > "$OUT/cpu-load-background.txt" &
load_pid=$!
sleep 0.2
t0=$(date +%s%N)
"$BENCH" --mailbox 5000 > "$OUT/mailbox-under-cpu-load-5000.txt"
t1=$(date +%s%N)
wait "$load_pid"
echo "wall_ms=$(( (t1 - t0) / 1000000 ))" > "$OUT/mailbox-under-cpu-load-wall.txt"

cat /proc/interrupts > "$OUT/proc-interrupts-after.txt"
cat /proc/stat > "$OUT/proc-stat-after.txt"
