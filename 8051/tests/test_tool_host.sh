#!/bin/sh
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/.." && pwd)
U="$ROOT/userspace/corbian-8051"
FW="$ROOT/firmware/heartbeat-v2.bin"
T=$(mktemp -d) || exit 1
trap 'rm -rf "$T"' EXIT
make -C "$U" host >/dev/null || exit 1
B="$U/build/corbian-8051-host"
pass=0; fail=0
ok(){ pass=$((pass+1)); echo "PASS $1"; }
bad(){ fail=$((fail+1)); echo "FAIL $1"; }
check_rc(){ name=$1; exp=$2; shift 2; "$@" >"$T/out" 2>&1; rc=$?; if [ "$rc" = "$exp" ]; then ok "$name rc=$rc"; else bad "$name rc=$rc expected=$exp"; tail -3 "$T/out"; fi; }
check_reason(){ name=$1; file=$2; reason=$3; "$B" inspect "$file" >"$T/out" 2>&1; rc=$?; if [ "$rc" = 4 ] && grep -q "reason=$reason" "$T/out"; then ok "$name rc=4 reason=$reason"; else bad "$name rc=$rc expected=4/$reason"; tail -3 "$T/out"; fi; }
python3 - "$T" <<'PYEOF'
import pathlib, sys
d = pathlib.Path(sys.argv[1])
cases = {
    "empty.bin": b"",
    "one.bin": b"\x02",
    "two.bin": b"\x02\x00",
    "three.bin": b"\x02\x00\x10",
    "four.bin": b"\x02\x00\x10\x00",
    "badtarget.bin": b"\x02\x10\x00",
    "limit.bin": b"\x02\x00\x10" + b"\x00" * (0x1800 - 3),
    "over.bin": b"\x02\x00\x10" + b"\x00" * (0x1801 - 3),
    "r17fe.bin": b"\x02\x00\x10" + b"\x00" * (0x17fe - 3),
    "r17ff.bin": b"\x02\x00\x10" + b"\x00" * (0x17ff - 3),
}
for name, data in cases.items():
    (d / name).write_bytes(data)
PYEOF
check_rc "inspect_valid_firmware" 0 "$B" inspect "$FW"
"$B" inspect "$FW" | grep -q "result: VALID" && ok inspect_valid_text || bad inspect_valid_text
check_reason "empty" "$T/empty.bin" "empty-image"
check_reason "size_1" "$T/one.bin" "invalid-reset-vector"
check_reason "size_2" "$T/two.bin" "invalid-reset-vector"
check_reason "size_3_bad_hash" "$T/three.bin" "hash-mismatch"
check_reason "size_4_bad_hash" "$T/four.bin" "hash-mismatch"
check_reason "bad_reset_target" "$T/badtarget.bin" "reset-target-outside-code"
check_reason "limit_0x1800_structural_ok" "$T/limit.bin" "hash-mismatch"
check_reason "limit_plus_1_overflow" "$T/over.bin" "size-overflow"
check_reason "rounded_ok_17fe" "$T/r17fe.bin" "hash-mismatch"
check_reason "rounded_ok_17ff" "$T/r17ff.bin" "hash-mismatch"
check_rc "load_without_flag_locked" 5 "$B" load "$FW"
check_rc "load_allow_write_no_driver" 3 "$B" load "$FW" --allow-write --device "$T/nodev"
check_rc "start_without_flag_locked" 5 "$B" start
check_rc "stop_without_flag_locked" 5 "$B" stop
check_rc "info_ok" 0 "$B" info
check_rc "info_json_ok" 0 "$B" info --json
check_rc "plan_ok" 0 "$B" plan
check_rc "plan_json_ok" 0 "$B" plan --json
check_rc "probe_absent_driver_blocked" 3 "$B" probe --device "$T/nodev"
"$B" info --json | grep -q "$(sha256sum "$FW" | cut -d' ' -f1)" && ok pinned_sha_matches_file || bad pinned_sha_matches_file
# logic tests
if cc -I"$ROOT/shared" -O2 -std=c11 -Wall -Wextra -Werror -o "$T/test_logic" "$ROOT/tests/test_logic.c" && "$T/test_logic" >"$T/logic.out" 2>&1; then ok "logic_unit_tests ($(tail -1 "$T/logic.out"))"; else bad "logic_unit_tests"; tail -20 "$T/logic.out"; fi
# firmware simulator incl carry intermediate checks
if python3 "$ROOT/tests/fw_sim.py" "$FW" >"$T/fw_sim.out" 2>&1; then ok "firmware_simulator_seq_wrap_and_300loops ($(grep -c '^PASS' "$T/fw_sim.out") checks)"; else bad "firmware_simulator"; tail -30 "$T/fw_sim.out"; fi
# firmware reproducibility into isolated output dirs
mkdir -p "$T/out1" "$T/out2"
python3 "$ROOT/firmware/assemble_8051.py" --out "$T/out1" >"$T/asm1.log" 2>&1; rc1=$?
python3 "$ROOT/firmware/assemble_8051.py" --out "$T/out2" >"$T/asm2.log" 2>&1; rc2=$?
[ "$rc1" = 0 ] && [ "$rc2" = 0 ] && ok firmware_assembler_runs || bad firmware_assembler_runs
cmp -s "$T/out1/heartbeat-v2.bin" "$T/out2/heartbeat-v2.bin" && ok firmware_reproducible_bin || bad firmware_reproducible_bin
cmp -s "$T/out1/heartbeat-v2.hex" "$T/out2/heartbeat-v2.hex" && ok firmware_reproducible_hex || bad firmware_reproducible_hex
cmp -s "$T/out1/heartbeat-v2.manifest.json" "$T/out2/heartbeat-v2.manifest.json" && ok firmware_reproducible_manifest || bad firmware_reproducible_manifest
cmp -s "$T/out1/heartbeat-v2.bin" "$FW" && ok firmware_bin_matches_repo || bad firmware_bin_matches_repo
cmp -s "$T/out1/heartbeat-v2.hex" "$ROOT/firmware/heartbeat-v2.hex" && ok firmware_hex_matches_repo || bad firmware_hex_matches_repo
cmp -s "$T/out1/heartbeat-v2.manifest.json" "$ROOT/firmware/heartbeat-v2.manifest.json" && ok firmware_manifest_matches_repo || bad firmware_manifest_matches_repo
cmp -s "$T/out1/heartbeat_v2_blob.h" "$ROOT/firmware/heartbeat_v2_blob.h" && ok firmware_blob_header_matches_repo || bad firmware_blob_header_matches_repo
cmp -s "$T/out1/pinned_fw.h" "$ROOT/kernel/pinned_fw.h" && cmp -s "$T/out1/pinned_fw.h" "$U/src/pinned_fw.h" && ok pinned_headers_generated_match || bad pinned_headers_generated_match
[ "$(sha256sum "$FW" | cut -d' ' -f1)" = "9b60a340f6bae4c97d765dfd6a6e53e8ac5e8573bd63e7c4018a811b29469a83" ] && ok firmware_hash_v2 || bad firmware_hash_v2
[ "$(wc -c < "$FW")" = "270" ] && ok firmware_size_270 || bad firmware_size_270
grep -q "C8051_PINNED_SHA256 \"9b60a340f6bae4c97d765dfd6a6e53e8ac5e8573bd63e7c4018a811b29469a83\"" "$ROOT/kernel/pinned_fw.h" && ok pinned_header_hash || bad pinned_header_hash
python3 - "$T/out1/heartbeat-v2.manifest.json" <<'PYEOF' && ok manifest_has_26_data_refs || bad manifest_has_26_data_refs
import json,sys
m=json.load(open(sys.argv[1])); refs=m.get('data_refs',[])
assert len(refs)==26, len(refs)
assert 0x1600 in refs and 0x1619 in refs, refs
PYEOF
# CLI mock tests
cc -shared -fPIC -I"$ROOT/shared" -I"$U/include" -O2 -Wall -Wextra -Werror -o "$T/libmock.so" "$ROOT/tests/cli_mock.c" -ldl || bad cli_mock_compile
if [ -f "$T/libmock.so" ] && python3 "$ROOT/tests/cli_tests.py" "$B" "$T/libmock.so" "$T" >"$T/cli.out" 2>&1; then
  p=$(grep -c '^PASS' "$T/cli.out"); pass=$((pass+p)); echo "PASS cli_mock_suite ($p checks)"; grep '^FAIL' "$T/cli.out" || true
else bad cli_mock_suite; tail -40 "$T/cli.out"; fi
# module checks
check_mod(){ name=$1; ko=$2; machine=$3; vm=$4; [ -f "$ko" ] || { bad "$name exists"; return; }; readelf -h "$ko" | grep -q "Machine:.*$machine" && ok "$name machine_$machine" || bad "$name machine_$machine"; strings "$ko" | grep -q "vermagic=$vm" && ok "$name vermagic" || bad "$name vermagic"; strings "$ko" | grep -qx "license=GPL" && ok "$name license_GPL" || bad "$name license_GPL"; ! strings "$ko" | grep -qiE "0x03000248|0x05026800|rtc_info|cmdq|cmdu" && ok "$name no_forbidden_refs" || bad "$name no_forbidden_refs"; strings "$ko" | grep -q "corbian_8051_abi=2" && ok "$name abi2" || bad "$name abi2"; }
check_mod module_arm64 "$ROOT/build/mod-arm64/corbian-8051.ko" "AArch64" "7.3.10 SMP preempt mod_unload aarch64"
check_mod module_riscv64_exp "$ROOT/build/mod-riscv64/corbian-8051.ko" "RISC-V" "7.3.10-corevo-xtheadvector-exp preempt mod_unload modversions riscv"
check_mod module_riscv64_stable "$ROOT/build/mod-riscv64-stable/corbian-8051.ko" "RISC-V" "7.3.10-corevo preempt mod_unload modversions riscv"
# source safety gates
grep -q 'syscon_regmap_lookup_by_compatible("sophgo,cv1800b-rtc")' "$ROOT/kernel/corbian-8051.c" && ok kernel_syscon_lookup || bad kernel_syscon_lookup
grep -q 'platform_device_register_simple("corbian-8051"' "$ROOT/kernel/corbian-8051.c" && ok kernel_own_platform_device || bad kernel_own_platform_device
grep -q 'module_param(allow_write, bool, 0400)' "$ROOT/kernel/corbian-8051.c" && ok allow_write_default_off_0400 || bad allow_write_default_off_0400
grep -q 'module_param(owner_confirmed, bool, 0400)' "$ROOT/kernel/corbian-8051.c" && ok owner_confirmed_default_off_0400 || bad owner_confirmed_default_off_0400
grep -q 'suppress_bind_attrs = true' "$ROOT/kernel/corbian-8051.c" && ok no_manual_sysfs_bind || bad no_manual_sysfs_bind
grep -q 'c8051_shutdown' "$ROOT/kernel/corbian-8051.c" && ok platform_shutdown_impl || bad platform_shutdown_impl
grep -q '\.freeze = c8051_pm_suspend' "$ROOT/kernel/corbian-8051.c" && grep -q '\.restore = c8051_pm_resume' "$ROOT/kernel/corbian-8051.c" && ok pm_freeze_thaw_poweroff_restore || bad pm_freeze_thaw_poweroff_restore
grep -q 'd->pm_busy = true' "$ROOT/kernel/corbian-8051.c" && ok pm_transition_blocks_ioctl || bad pm_transition_blocks_ioctl
! grep -R -n '/dev/mem' "$U/src" "$ROOT/shared" "$ROOT/kernel/corbian-8051.c" >/dev/null && ok no_devmem_source || bad no_devmem_source
# tools
for pair in "aarch64:$U/build/corbian-8051:AArch64" "riscv64:$U/build/riscv64/corbian-8051:RISC-V"; do arch=${pair%%:*}; rest=${pair#*:}; bin=${rest%%:*}; want=${rest##*:}; [ -f "$bin" ] || { bad "tool_$arch exists"; continue; }; readelf -h "$bin" | grep -q "Machine:.*$want" && ok "tool_$arch machine" || bad "tool_$arch machine"; readelf -l "$bin" | grep -q INTERP && bad "tool_$arch fully_static" || ok "tool_$arch fully_static"; ! strings "$bin" | grep -q '/dev/mem' && ok "tool_$arch no_devmem_string" || bad "tool_$arch no_devmem_string"; grep -q '9b60a340f6bae4c97d765dfd6a6e53e8ac5e8573bd63e7c4018a811b29469a83' "$bin" && ok "tool_$arch pinned_v2_hash" || bad "tool_$arch pinned_v2_hash"; done
echo "summary: pass=$pass fail=$fail"
[ "$fail" = 0 ]
