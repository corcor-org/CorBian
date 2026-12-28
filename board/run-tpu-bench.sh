#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
# Reproducible micro-measurements for the bundled BF16 GEMM cvimodel.
# Usage: run-tpu-bench.sh OUTDIR
# Env: MODEL (default /opt/corbian/tests/model_tpu_bf16.cvimodel),
#      RUNNER (default model_runner), ION_SHIM (optional path to ion_shim.so)
set -euo pipefail

OUT="${1:?usage: $0 OUTDIR}"
MODEL="${MODEL:-/opt/corbian/tests/model_tpu_bf16.cvimodel}"
RUNNER="${RUNNER:-model_runner}"
ION_SHIM="${ION_SHIM:-}"

mkdir -p "$OUT"
{
	echo "date_utc=$(date -u +%FT%TZ)"
	echo "kernel=$(uname -r)"
	echo "boot_id=$(cat /proc/sys/kernel/random/boot_id 2>/dev/null || echo unavailable)"
	echo "runner=$($RUNNER --help 2>&1 | head -n 1)"
	echo "model=$MODEL"
	echo "model_sha256=$(sha256sum "$MODEL" | awk '{print $1}')"
	if [ -n "$ION_SHIM" ]; then
		echo "ion_shim_sha256=$(sha256sum "$ION_SHIM" | awk '{print $1}')"
	else
		echo "ion_shim=not-used"
	fi
} > "$OUT/system.txt"

run_series() {
	local label="$1" count="$2" runs="$3" preload="$4" i
	for i in $(seq 1 "$runs"); do
		if [ -n "$preload" ]; then
			LD_PRELOAD="$preload" "$RUNNER" --model "$MODEL" \
				--count "$count" --enable-timer \
				> "$OUT/${label}-${i}.txt" 2>&1
		else
			"$RUNNER" --model "$MODEL" --count "$count" \
				--enable-timer > "$OUT/${label}-${i}.txt" 2>&1
		fi
	done
}

run_series single-no-shim 1 5 ""
run_series runs100-no-shim 100 5 ""
if [ -n "$ION_SHIM" ]; then
	run_series single-with-shim 1 5 "$ION_SHIM"
	run_series runs100-with-shim 100 5 "$ION_SHIM"
fi
