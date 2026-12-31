#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Test corbian-kernel-select with fixture roots and opt-in variants.
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BINDIR="$ROOT/packaging/corbian-hw-detect/files/usr/bin"
DETECT="$BINDIR/corbian-hw-detect"
SELECT="$BINDIR/corbian-kernel-select"
T="$(mktemp -d "${TMPDIR:-/tmp}/corbian-ksel.XXXXXX")"
trap 'rm -rf "$T"' EXIT
PASS=0
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
ok() { PASS=$((PASS + 1)); printf 'OK: %s\n' "$*"; }

if [ ! -x "$DETECT" ] || [ ! -x "$SELECT" ]; then fail "tools not executable"; fi

write_dt_list() {
  local file="$1"; shift
  : > "$file"
  local tok
  for tok in "$@"; do printf '%s\0' "$tok" >> "$file"; done
}

make_cpu() {
  local root="$1" idx="$2" compat="$3"
  local d="$root/proc/device-tree/cpus/cpu@$idx"
  mkdir -p "$d"
  write_dt_list "$d/compatible" "$compat"
  write_dt_list "$d/riscv,isa-extensions" \
    i m a f d c zicntr zicsr zifencei zihpm xtheadvector
  write_dt_list "$d/riscv,isa" "rv64imafdc"
}

make_duo_root() {
  local root="$1"
  mkdir -p "$root/proc/device-tree/cpus" "$root/proc"
  printf 'Milk-V Duo S\0' > "$root/proc/device-tree/model"
  write_dt_list "$root/proc/device-tree/compatible" milkv,duo-s sophgo,sg2000
  make_cpu "$root" 0 "thead,c906"
  make_cpu "$root" 1 "thead,c906"
  cat > "$root/proc/cpuinfo" <<'EOF'
processor	: 0
hart		: 0
isa		: rv64imafdc
mmu		: sv39
EOF
}

make_foreign_root() {
  local root="$1"
  mkdir -p "$root/proc/device-tree/cpus" "$root/proc"
  printf 'Milk-V Pioneer\0' > "$root/proc/device-tree/model"
  write_dt_list "$root/proc/device-tree/compatible" milkv,pioneer sophgo,sg2042
  make_cpu "$root" 0 "thead,c910"
  cat > "$root/proc/cpuinfo" <<'EOF'
processor	: 0
hart		: 0
isa		: rv64imafdc
mmu		: sv39
EOF
}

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

run_select() {
  local outfile="$1"; shift
  "$@" > "$outfile" 2> "$T/err"
  local rc=$?
  if [ "$rc" -ne 0 ]; then
    cat "$T/err" >&2
    fail "selector exited $rc"
  fi
}

DUO="$T/duo"; make_duo_root "$DUO"
FOREIGN="$T/foreign"; make_foreign_root "$FOREIGN"

# 1. Default: conservative channel, no experimental DTB
env -u CORBIAN_EXPERIMENTAL_KERNEL -u CORBIAN_HW_DETECT_BIN \
  "$SELECT" --root "$DUO" --json > "$T/stable.json" 2>"$T/err" || { cat "$T/err" >&2; fail "default selection failed"; }
check_json "$T/stable.json" "d['profile']=='milkv-duos-sg2000-c906' and d['profile_supported'] is True and d['channel']=='stable' and d['experimental_opt_in'] is False and d['kernel_kver']=='7.3.10-corevo' and d['image_package']=='corbian-linux-image-7.3.10-corevo' and d['dtb_package']=='corbian-linux-dtb-7.3.10-corevo' and d['experimental_dtb_allowed'] is False and d['reason']=='stable_default' and 'xtheadvector-exp' not in d['packages'][0] and 'xtheadvector-exp' not in d['packages'][1]"
ok "default stable selection"

# 2. Human output stable
env -u CORBIAN_EXPERIMENTAL_KERNEL "$SELECT" --root "$DUO" > "$T/stable.txt" || fail "human selection failed"
grep -q '^Channel: stable$' "$T/stable.txt" || fail "human stable channel missing"
grep -q 'corbian-linux-image-7.3.10-corevo$' "$T/stable.txt" || fail "stable image missing"
if grep -q 'xtheadvector-exp' "$T/stable.txt"; then fail "experimental package leaked into stable human output"; fi
ok "default stable human output"

# 3. Env opt-in -> experimental
CORBIAN_EXPERIMENTAL_KERNEL=1 "$SELECT" --root "$DUO" --json > "$T/env.json" || fail "env opt-in failed"
check_json "$T/env.json" "d['channel']=='experimental' and d['experimental_opt_in'] is True and d['opt_in_source']=='env' and d['kernel_kver']=='7.3.10-corevo-xtheadvector-exp' and d['image_package']=='corbian-linux-image-7.3.10-corevo-xtheadvector-exp' and d['dtb_package']=='corbian-linux-dtb-7.3.10-corevo-xtheadvector-exp' and d['experimental_dtb_allowed'] is True and d['reason']=='experimental_opt_in'"
ok "env opt-in selects experimental"

# 4. Config opt-in -> experimental
mkdir -p "$DUO/etc/corbian"
printf '# CorBian kernel selection\nexperimental_kernel=1\n' > "$DUO/etc/corbian/kernel-select.conf"
env -u CORBIAN_EXPERIMENTAL_KERNEL "$SELECT" --root "$DUO" --json > "$T/config.json" || fail "config opt-in failed"
check_json "$T/config.json" "d['channel']=='experimental' and d['opt_in_source']=='config' and d['config_status']=='ok'"
ok "config opt-in selects experimental"

# 5. Config invalid/unknown key stays conservative
printf 'unknown_key=1\nexperimental_kernel=1\n' > "$DUO/etc/corbian/kernel-select.conf"
env -u CORBIAN_EXPERIMENTAL_KERNEL "$SELECT" --root "$DUO" --json > "$T/config-invalid.json" || fail "invalid config selection failed"
check_json "$T/config-invalid.json" "d['channel']=='stable' and d['experimental_opt_in'] is False and d['config_status']=='invalid'"
ok "invalid config stays conservative"

# 6. Config disabled (0) stays conservative
printf 'experimental_kernel=0\n' > "$DUO/etc/corbian/kernel-select.conf"
env -u CORBIAN_EXPERIMENTAL_KERNEL "$SELECT" --root "$DUO" --json > "$T/config-off.json" || fail "config=0 selection failed"
check_json "$T/config-off.json" "d['channel']=='stable' and d['experimental_opt_in'] is False"
ok "config=0 stays conservative"

# 7. Env=0 overrides config=1
printf 'experimental_kernel=1\n' > "$DUO/etc/corbian/kernel-select.conf"
CORBIAN_EXPERIMENTAL_KERNEL=0 "$SELECT" --root "$DUO" --json > "$T/env-off.json" || fail "env override failed"
check_json "$T/env-off.json" "d['channel']=='stable' and d['experimental_opt_in'] is False and d['opt_in_source']=='env-off'"
ok "env=0 overrides config=1"

# 8. Explicit --config path
printf 'experimental_kernel=1\n' > "$T/custom.conf"
env -u CORBIAN_EXPERIMENTAL_KERNEL "$SELECT" --root "$DUO" --json --config "$T/custom.conf" > "$T/custom.json" || fail "explicit config failed"
check_json "$T/custom.json" "d['channel']=='experimental' and d['opt_in_source']=='config'"
ok "explicit --config opt-in"

# 9. Unsupported hardware + opt-in -> conservative only, experimental DTB never
CORBIAN_EXPERIMENTAL_KERNEL=1 "$SELECT" --root "$FOREIGN" --json > "$T/foreign.json" || fail "foreign selection failed"
check_json "$T/foreign.json" "d['profile']=='unsupported' and d['profile_supported'] is False and d['channel']=='stable' and d['experimental_opt_in'] is True and d['experimental_dtb_allowed'] is False and d['kernel_kver']=='7.3.10-corevo' and d['reason']=='profile_unsupported' and 'xtheadvector-exp' not in d['packages'][0]"
ok "unsupported hardware forced conservative despite opt-in"

# 10. Missing root -> conservative only
CORBIAN_EXPERIMENTAL_KERNEL=1 "$SELECT" --root "$T/nonexistent" --json > "$T/nonexist.json" || fail "missing root selection failed"
check_json "$T/nonexist.json" "d['profile']=='unsupported' and d['channel']=='stable' and d['experimental_dtb_allowed'] is False and d['reason']=='profile_unsupported'"
ok "missing root forced conservative"

# 11. Detector unavailable -> conservative only
CORBIAN_EXPERIMENTAL_KERNEL=1 CORBIAN_HW_DETECT_BIN="$T/no-such-detector" \
  "$SELECT" --root "$DUO" --json > "$T/nodet.json" || fail "missing detector selection failed"
check_json "$T/nodet.json" "d['detector_status']=='unavailable' and d['channel']=='stable' and d['experimental_dtb_allowed'] is False and d['reason']=='detector_unavailable'"
ok "unavailable detector forced conservative"

# 12. Detector error -> conservative only
printf '#!/usr/bin/env bash\nexit 2\n' > "$T/bad-detector"
chmod +x "$T/bad-detector"
CORBIAN_EXPERIMENTAL_KERNEL=1 CORBIAN_HW_DETECT_BIN="$T/bad-detector" \
  "$SELECT" --root "$DUO" --json > "$T/baddet.json" || fail "failing detector selection failed"
check_json "$T/baddet.json" "d['detector_status']=='error' and d['channel']=='stable' and d['experimental_dtb_allowed'] is False and d['reason']=='detector_error'"
ok "detector error forced conservative"

# 13. Usage error
rc=0; "$SELECT" --bogus >/dev/null 2>"$T/usage.err" || rc=$?
[ "$rc" -eq 2 ] || fail "usage error expected exit 2, got $rc"
ok "usage error exit 2"

printf 'test-kernel-select: OK (%d checks)\n' "$PASS"
