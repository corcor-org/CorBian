#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Test corbian-hw-detect with fixture roots (no root/board required).
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DETECT="$ROOT/packaging/corbian-hw-detect/files/usr/bin/corbian-hw-detect"
T="$(mktemp -d "${TMPDIR:-/tmp}/corbian-hwdetect.XXXXXX")"
trap 'rm -rf "$T"' EXIT
PASS=0
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
ok() { PASS=$((PASS + 1)); printf 'OK: %s\n' "$*"; }

[ -x "$DETECT" ] || fail "detector not executable: $DETECT"

write_dt_list() {
  local file="$1"; shift
  : > "$file"
  local tok
  for tok in "$@"; do
    printf '%s\0' "$tok" >> "$file"
  done
}

make_cpu() {
  local root="$1" idx="$2" compat="$3" with_xt="${4:-1}" with_vlenb="${5:-1}"
  local d="$root/proc/device-tree/cpus/cpu@$idx"
  mkdir -p "$d"
  # shellcheck disable=SC2086 # $compat is a space-separated token list
  write_dt_list "$d/compatible" $compat
  if [ "$with_xt" = "1" ]; then
    write_dt_list "$d/riscv,isa-extensions" \
      i m a f d c zicntr zicsr zifencei zihpm xtheadvector
  else
    write_dt_list "$d/riscv,isa-extensions" \
      i m a f d c zicntr zicsr zifencei zihpm
  fi
  write_dt_list "$d/riscv,isa" "rv64imafdc"
  if [ "$with_vlenb" = "1" ]; then
    printf '\0\0\0\20' > "$d/thead,vlenb"
  fi
}

make_duo_root() {
  local root="$1"
  mkdir -p "$root/proc/device-tree/cpus" "$root/proc"
  printf 'Milk-V Duo S\0' > "$root/proc/device-tree/model"
  write_dt_list "$root/proc/device-tree/compatible" milkv,duo-s sophgo,sg2000
  make_cpu "$root" 0 "thead,c906" 1 1
  make_cpu "$root" 1 "thead,c906" 1 1
  cat > "$root/proc/cpuinfo" <<'EOF'
processor	: 0
hart		: 0
isa		: rv64imafdc
mmu		: sv39

processor	: 1
hart		: 1
isa		: rv64imafdc
mmu		: sv39
EOF
}

make_foreign_root() {
  local root="$1" model="$2" compat="$3" cpucompat="$4"
  mkdir -p "$root/proc/device-tree/cpus" "$root/proc"
  printf '%s\0' "$model" > "$root/proc/device-tree/model"
  # shellcheck disable=SC2086 # $compat is a space-separated token list
  write_dt_list "$root/proc/device-tree/compatible" $compat
  make_cpu "$root" 0 "$cpucompat" 1 0
  cat > "$root/proc/cpuinfo" <<'EOF'
processor	: 0
hart		: 0
isa		: rv64imafdc
mmu		: sv39
EOF
}

# Check JSON with python3 expressions.
check_json() {
  local file="$1" desc="$2"
  if ! python3 - "$file" "$desc" <<'PY'
import json, sys
path, desc = sys.argv[1], sys.argv[2]
with open(path, encoding="utf-8") as fh:
    data = json.load(fh)
if not bool(eval(desc, {"d": data})):
    print("JSON assertion failed:", desc, file=sys.stderr)
    print(json.dumps(data, indent=2), file=sys.stderr)
    sys.exit(1)
PY
  then fail "JSON check failed: $desc"; fi
}

expect_rc() {
  local want="$1" desc="$2"; shift 2
  local out="$T/out"
  "$@" > "$out" 2> "$T/err"
  local rc=$?
  if [ "$rc" -ne "$want" ]; then
    cat "$T/err" >&2
    fail "$desc: expected exit $want, got $rc"
  fi
  ok "$desc (exit $rc)"
}

# 1. Valid Milk-V Duo S C906 fixture
DUO="$T/duo"
make_duo_root "$DUO"
rc=0
"$DETECT" --root "$DUO" --format json > "$T/duo.json" 2>"$T/err" || rc=$?
[ "$rc" -eq 0 ] || { cat "$T/err" >&2; fail "valid Duo fixture rejected (rc=$rc)"; }
check_json "$T/duo.json" "d['profile']=='milkv-duos-sg2000-c906' and d['supported'] is True and d['exit_code']==0 and len(d['cpus'])==2 and all(c['compatible']==['thead,c906'] and c['xtheadvector'] is True for c in d['cpus']) and d['reasons']==[] and d['cpuinfo']['processors']==2 and d['hwprobe']['status']=='skipped'"
ok "valid Duo S JSON output"

"$DETECT" --root "$DUO" > "$T/duo.txt" || fail "human output failed"
grep -q '^Profile: milkv-duos-sg2000-c906$' "$T/duo.txt" || fail "human profile missing"
grep -q '^Status: supported$' "$T/duo.txt" || fail "human status missing"
grep -q '^CPUs: 2$' "$T/duo.txt" || fail "human CPU count missing"
ok "human output"

out="$("$DETECT" --root "$DUO" --format profile)" || fail "profile format failed"
[ "$out" = "milkv-duos-sg2000-c906" ] || fail "profile format: $out"
ok "profile format"

out="$(CORBIAN_DETECT_ROOT="$DUO" "$DETECT" --json)" || fail "CORBIAN_DETECT_ROOT failed"
printf '%s' "$out" | python3 -c 'import json,sys; d=json.load(sys.stdin); assert d["supported"] is True' \
  || fail "env root JSON invalid"
ok "CORBIAN_DETECT_ROOT env"

# 2. Foreign C910 board
C910="$T/c910"
make_foreign_root "$C910" "Foreign C910 Board" "foreign,c910-board sophgo,sg2000" "thead,c910"
rc=0; "$DETECT" --root "$C910" --json > "$T/c910.json" 2>/dev/null || rc=$?
[ "$rc" -eq 1 ] || fail "foreign C910 expected exit 1, got $rc"
check_json "$T/c910.json" "d['profile']=='unsupported' and d['supported'] is False and any(r['code']=='cpu_compatible_mismatch' for r in d['reasons'])"
ok "foreign C910 rejected"

# 3. C920 CPU even with matching Duo S board strings
C920="$T/c920"
make_duo_root "$C920"
write_dt_list "$C920/proc/device-tree/cpus/cpu@0/compatible" thead,c920
rc=0; "$DETECT" --root "$C920" --json > "$T/c920.json" 2>/dev/null || rc=$?
[ "$rc" -eq 1 ] || fail "C920 expected exit 1, got $rc"
check_json "$T/c920.json" "d['profile']=='unsupported' and any(r['code']=='cpu_compatible_mismatch' for r in d['reasons'])"
ok "C920 CPU rejected"

# 4. SG2042 board
SG2042="$T/sg2042"
make_foreign_root "$SG2042" "Milk-V Pioneer" "milkv,pioneer sophgo,sg2042" "thead,c920"
rc=0; "$DETECT" --root "$SG2042" --json > "$T/sg2042.json" 2>/dev/null || rc=$?
[ "$rc" -eq 1 ] || fail "SG2042 expected exit 1, got $rc"
check_json "$T/sg2042.json" "d['profile']=='unsupported' and any(r['code']=='model_mismatch' for r in d['reasons']) and any(r['code']=='compatible_unexpected' for r in d['reasons'])"
ok "SG2042 rejected"

# 5. Mixed CPUs (C906 + C910)
MIXED="$T/mixed"
make_duo_root "$MIXED"
write_dt_list "$MIXED/proc/device-tree/cpus/cpu@1/compatible" thead,c910
rc=0; "$DETECT" --root "$MIXED" --json > "$T/mixed.json" 2>/dev/null || rc=$?
[ "$rc" -eq 1 ] || fail "mixed CPUs expected exit 1, got $rc"
check_json "$T/mixed.json" "d['profile']=='unsupported' and any(r['code']=='cpu_compatible_mismatch' for r in d['reasons'])"
ok "mixed CPUs rejected"

# 6. Mixed extensions (second CPU lacks xtheadvector)
MIXEDEXT="$T/mixedext"
make_duo_root "$MIXEDEXT"
write_dt_list "$MIXEDEXT/proc/device-tree/cpus/cpu@1/riscv,isa-extensions" \
  i m a f d c zicntr zicsr zifencei zihpm
rc=0; "$DETECT" --root "$MIXEDEXT" --json > "$T/mixedext.json" 2>/dev/null || rc=$?
[ "$rc" -eq 1 ] || fail "mixed extensions expected exit 1, got $rc"
check_json "$T/mixedext.json" "d['profile']=='unsupported' and any(r['code']=='cpu_extensions_incomplete' for r in d['reasons']) and any(r['code']=='cpu_extensions_inconsistent' for r in d['reasons'])"
ok "inconsistent extensions rejected"

# 7. Missing files
MISSING="$T/missing"
make_duo_root "$MISSING"
rm -f "$MISSING/proc/device-tree/model"
rc=0; "$DETECT" --root "$MISSING" --json > "$T/missing-model.json" 2>/dev/null || rc=$?
[ "$rc" -eq 1 ] || fail "missing model expected exit 1, got $rc"
check_json "$T/missing-model.json" "any(r['code']=='model_missing' for r in d['reasons'])"
ok "missing model rejected"

MISSING2="$T/missing2"
make_duo_root "$MISSING2"
rm -f "$MISSING2/proc/cpuinfo"
rc=0; "$DETECT" --root "$MISSING2" --json > "$T/missing-cpuinfo.json" 2>/dev/null || rc=$?
[ "$rc" -eq 1 ] || fail "missing cpuinfo expected exit 1, got $rc"
check_json "$T/missing-cpuinfo.json" "any(r['code']=='cpuinfo_missing' for r in d['reasons'])"
ok "missing cpuinfo rejected"

MISSING3="$T/missing3"
make_duo_root "$MISSING3"
rm -f "$MISSING3/proc/device-tree/cpus/cpu@1/riscv,isa-extensions"
rc=0; "$DETECT" --root "$MISSING3" --json > "$T/missing-ext.json" 2>/dev/null || rc=$?
[ "$rc" -eq 1 ] || fail "missing extensions expected exit 1, got $rc"
check_json "$T/missing-ext.json" "any(r['code']=='cpu_extensions_missing' for r in d['reasons'])"
ok "missing extensions rejected"

NONEXIST="$T/does-not-exist"
rc=0; "$DETECT" --root "$NONEXIST" --json > "$T/nonexist.json" 2>/dev/null || rc=$?
[ "$rc" -eq 1 ] || fail "nonexistent root expected exit 1, got $rc"
check_json "$T/nonexist.json" "d['profile']=='unsupported' and any(r['code']=='device_tree_missing' for r in d['reasons'])"
ok "nonexistent root rejected"

# 8. cpuinfo mismatch and missing xtheadvector
BADISA="$T/badisa"
make_duo_root "$BADISA"
sed -i 's/^isa.*/isa\t\t: rv64imafdcv/' "$BADISA/proc/cpuinfo"
rc=0; "$DETECT" --root "$BADISA" --json > "$T/badisa.json" 2>/dev/null || rc=$?
[ "$rc" -eq 1 ] || fail "cpuinfo with standard V expected exit 1, got $rc"
check_json "$T/badisa.json" "any(r['code']=='cpuinfo_isa_mismatch' for r in d['reasons'])"
ok "cpuinfo standard V rejected"

NOXT="$T/noxt"
make_duo_root "$NOXT"
write_dt_list "$NOXT/proc/device-tree/cpus/cpu@0/riscv,isa-extensions" i m a f d c zicntr zicsr zifencei zihpm
write_dt_list "$NOXT/proc/device-tree/cpus/cpu@1/riscv,isa-extensions" i m a f d c zicntr zicsr zifencei zihpm
rc=0; "$DETECT" --root "$NOXT" --json > "$T/noxt.json" 2>/dev/null || rc=$?
[ "$rc" -eq 1 ] || fail "missing xtheadvector expected exit 1, got $rc"
check_json "$T/noxt.json" "any(r['code']=='cpu_extensions_incomplete' for r in d['reasons'])"
ok "missing xtheadvector rejected"

# 9. hwprobe helper: consistent, contradictory, failing
cat > "$T/probe-ok" <<'SH'
#!/usr/bin/env bash
echo "xtheadvector=1"
SH
cat > "$T/probe-no" <<'SH'
#!/usr/bin/env bash
echo "xtheadvector=0"
SH
cat > "$T/probe-fail" <<'SH'
#!/usr/bin/env bash
exit 3
SH
chmod +x "$T/probe-ok" "$T/probe-no" "$T/probe-fail"

rc=0; CORBIAN_HWPROBE_CMD="$T/probe-ok" "$DETECT" --root "$DUO" --json > "$T/probe-ok.json" 2>/dev/null || rc=$?
[ "$rc" -eq 0 ] || fail "hwprobe ok expected exit 0, got $rc"
check_json "$T/probe-ok.json" "d['hwprobe']['status']=='ok' and d['hwprobe']['xtheadvector'] is True"
ok "hwprobe consistent"

rc=0; CORBIAN_HWPROBE_CMD="$T/probe-no" "$DETECT" --root "$DUO" --json > "$T/probe-no.json" 2>/dev/null || rc=$?
[ "$rc" -eq 1 ] || fail "hwprobe contradiction expected exit 1, got $rc"
check_json "$T/probe-no.json" "d['hwprobe']['status']=='ok' and d['hwprobe']['xtheadvector'] is False and any(r['code']=='hwprobe_contradiction' for r in d['reasons'])"
ok "hwprobe contradiction rejected"

rc=0; CORBIAN_HWPROBE_CMD="$T/probe-fail" "$DETECT" --root "$DUO" --json > "$T/probe-fail.json" 2>/dev/null || rc=$?
[ "$rc" -eq 1 ] || fail "hwprobe failure expected exit 1, got $rc"
check_json "$T/probe-fail.json" "any(r['code']=='hwprobe_error' for r in d['reasons'])"
ok "hwprobe failure rejected"

# 10. Usage error
rc=0; "$DETECT" --unknown-option >/dev/null 2>"$T/usage.err" || rc=$?
[ "$rc" -eq 2 ] || fail "usage error expected exit 2, got $rc"
ok "usage error exit 2"

printf 'test-hw-detect: OK (%d checks)\n' "$PASS"
