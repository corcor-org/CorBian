#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Host test for /usr/lib/corbian/btattach (one-shot prepare script) and
# corbian-btattach.service (Type=simple hciattach foreground unit) with PATH
# stubs (no board, no root, no real UART).
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPT="$ROOT/packaging/corbian-platform/files/usr/lib/corbian/btattach"
UNIT="$ROOT/packaging/corbian-platform/files/usr/lib/systemd/system/corbian-btattach.service"
MODLOAD="$ROOT/packaging/corbian-platform/files/etc/modules-load.d/corbian.conf"
MODPROBE_CONF="$ROOT/packaging/corbian-platform/files/etc/modprobe.d/corbian-aic8800.conf"

tmp="$(mktemp -d "${TMPDIR:-/tmp}/corbian-bt-attach-test.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT

fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
pass() { printf 'OK: %s\n' "$*"; }

# --- static checks: module order, softdep, unit shape ---
grep -qx 'aic8800_btlpm' "$MODLOAD" || fail "aic8800_btlpm missing in modules-load"
grep -q 'softdep aic8800_btlpm pre: aic8800_bsp' "$MODPROBE_CONF" \
  || fail "softdep aic8800_btlpm pre: aic8800_bsp missing"
bsp_line="$(grep -nx 'aic8800_bsp' "$MODLOAD" | cut -d: -f1)"
btlpm_line="$(grep -nx 'aic8800_btlpm' "$MODLOAD" | cut -d: -f1)"
[ "$bsp_line" -lt "$btlpm_line" ] || fail "aic8800_bsp must be listed before aic8800_btlpm"

[ -x "$SCRIPT" ] || fail "btattach script not executable"
head -n1 "$SCRIPT" | grep -qx '#!/bin/sh' || fail "btattach must be POSIX sh"
grep -q 'SPDX-License-Identifier: LicenseRef-CPUL-1.1' "$SCRIPT" \
  || fail "btattach missing SPDX"
grep -q 'SPDX-License-Identifier: LicenseRef-CPUL-1.1' "$UNIT" \
  || fail "unit missing SPDX"

grep -qx 'Type=simple' "$UNIT" || fail "unit Type=simple missing"
grep -qx 'ExecStartPre=/usr/lib/corbian/btattach' "$UNIT" \
  || fail "unit ExecStartPre missing"
grep -qx 'ExecStart=/usr/bin/hciattach -n -s 1500000 /dev/ttyS4 any 1500000 flow nosleep' "$UNIT" \
  || fail "unit ExecStart hciattach command missing/wrong"
grep -qx 'After=systemd-modules-load.service bluetooth.service' "$UNIT" \
  || fail "unit After= missing services"
grep -qx 'Wants=systemd-modules-load.service bluetooth.service' "$UNIT" \
  || fail "unit Wants= missing services"
grep -qx 'ConditionPathExists=/usr/bin/hciattach' "$UNIT" \
  || fail "unit ConditionPathExists missing"
grep -q '^ConditionPathExists=/dev/ttyS4' "$UNIT" \
  && fail "unit must not hard-require /dev/ttyS4"
grep -qE '^(BindsTo|Requires)=.*tty' "$UNIT" \
  && fail "unit must not bind hard to the tty"
grep -qx 'Restart=on-failure' "$UNIT" || fail "unit Restart=on-failure missing"
grep -qx 'RestartSec=10' "$UNIT" || fail "unit RestartSec=10 missing"
grep -qx 'StartLimitIntervalSec=300' "$UNIT" || fail "unit StartLimitIntervalSec missing"
grep -qx 'StartLimitBurst=5' "$UNIT" || fail "unit StartLimitBurst missing"
grep -qx 'WantedBy=multi-user.target' "$UNIT" || fail "unit WantedBy missing"
pass "static module order, softdep and unit shape"

# --- systemd-analyze verify on a temp unit copy (Exec* -> temp stubs) ---
if command -v systemd-analyze >/dev/null 2>&1; then
  vdir="$tmp/verify"
  mkdir -p "$vdir"
  cp "$SCRIPT" "$vdir/btattach"
  chmod +x "$vdir/btattach"
  cat > "$vdir/hciattach" <<'EOF'
#!/bin/sh
exit 0
EOF
  chmod +x "$vdir/hciattach"
  cat > "$vdir/bluetooth.service" <<'EOF'
[Unit]
Description=verify stub
[Service]
Type=oneshot
ExecStart=/bin/true
EOF
  cat > "$vdir/systemd-modules-load.service" <<'EOF'
[Unit]
Description=verify stub
[Service]
Type=oneshot
ExecStart=/bin/true
EOF
  sed -e "s|^ExecStartPre=/usr/lib/corbian/btattach\$|ExecStartPre=$vdir/btattach|" \
      -e "s|^ExecStart=/usr/bin/hciattach |ExecStart=$vdir/hciattach |" \
      "$UNIT" > "$vdir/corbian-btattach.service"
  set +e
  out="$(SYSTEMD_UNIT_PATH="$vdir:" systemd-analyze verify "$vdir/corbian-btattach.service" 2>&1)"
  rc=$?
  set -e
  if [ "$rc" -ne 0 ]; then
    printf '%s\n' "$out" >&2
    fail "systemd-analyze verify failed (rc $rc)"
  fi
  if printf '%s\n' "$out" | grep -q 'Unknown key'; then
    fail "systemd-analyze reported unknown key: $out"
  fi
  pass "systemd-analyze verify (temp unit copy)"
else
  pass "systemd-analyze verify skipped (not installed)"
fi

# --- stubs ---
stub="$tmp/bin"
mkdir -p "$stub" "$tmp/sysfs" "$tmp/fw"
cat > "$stub/hciattach" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >> "$MOCK_LOG.hciattach"
exit 0
EOF
cat > "$stub/modprobe" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >> "$MOCK_LOG.modprobe"
printf 'modprobe %s\n' "$*" >> "$MOCK_LOG.trace"
exit "${MOCK_MODPROBE_RC:-0}"
EOF
cat > "$stub/rfkill" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >> "$MOCK_LOG.rfkill"
printf 'rfkill %s\n' "$*" >> "$MOCK_LOG.trace"
exit "${MOCK_RFKILL_RC:-0}"
EOF
chmod +x "$stub/hciattach" "$stub/modprobe" "$stub/rfkill"
export PATH="$stub:$PATH"

printf 'stub tty\n' > "$tmp/ttyS4"

run_prep() {
  export MOCK_LOG="$tmp/log.$1"
  : > "$MOCK_LOG.hciattach"; : > "$MOCK_LOG.modprobe"
  : > "$MOCK_LOG.rfkill"; : > "$MOCK_LOG.trace"
  rm -rf "$tmp/sysfs"; mkdir -p "$tmp/sysfs"
  export CORBIAN_BT_SYSFS="$tmp/sysfs"
  export CORBIAN_BT_FW_DIR="$tmp/fw"
  export CORBIAN_BT_DEV="$tmp/ttyS4"
  export CORBIAN_BT_HCIATTACH="$stub/hciattach"
  export CORBIAN_BT_MODPROBE="$stub/modprobe"
  export CORBIAN_BT_RFKILL="$stub/rfkill"
  export CORBIAN_BT_HCI_NAME=hci0
  export CORBIAN_BT_DEV_WAIT=0
  unset MOCK_MODPROBE_RC MOCK_RFKILL_RC || true
}

# Case 1: hciattach missing -> exit 0 with note, no modprobe/rfkill calls
run_prep missing
export CORBIAN_BT_HCIATTACH="$tmp/no-such-hciattach"
set +e; out="$("$SCRIPT" 2>&1)"; rc=$?; set -e
[ "$rc" -eq 0 ] || fail "missing hciattach must exit 0 (got $rc)"
printf '%s' "$out" | grep -q 'hciattach not installed' || fail "missing hciattach note absent"
[ ! -s "$MOCK_LOG.modprobe" ] || fail "modprobe must not run without hciattach"
[ ! -s "$MOCK_LOG.rfkill" ] || fail "rfkill must not run without hciattach"
pass "missing hciattach -> exit 0, no side effects"

# Case 2: hci0 already present -> exit 0, no modprobe/rfkill calls
run_prep present
mkdir -p "$tmp/sysfs/hci0"
set +e; out="$("$SCRIPT" 2>&1)"; rc=$?; set -e
[ "$rc" -eq 0 ] || fail "present hci0 must exit 0 (got $rc)"
printf '%s' "$out" | grep -q 'already present' || fail "present hci0 note absent"
[ ! -s "$MOCK_LOG.modprobe" ] || fail "modprobe must not run when hci0 exists"
[ ! -s "$MOCK_LOG.rfkill" ] || fail "rfkill must not run when hci0 exists"
pass "existing hci0 -> exit 0, idempotent"

# Case 3: normal prepare -> exit 0, exact arguments, modprobe before rfkill
run_prep normal
set +e; out="$("$SCRIPT" 2>&1)"; rc=$?; set -e
[ "$rc" -eq 0 ] || fail "normal prepare must exit 0 (got $rc)"
grep -qx 'aic8800_btlpm' "$MOCK_LOG.modprobe" \
  || fail "modprobe aic8800_btlpm not called: $(cat "$MOCK_LOG.modprobe")"
grep -qx 'unblock bluetooth' "$MOCK_LOG.rfkill" \
  || fail "rfkill unblock bluetooth not called: $(cat "$MOCK_LOG.rfkill")"
[ ! -s "$MOCK_LOG.hciattach" ] || fail "prepare script must not run hciattach"
mp_line="$(grep -n '^modprobe ' "$MOCK_LOG.trace" | head -n1 | cut -d: -f1)"
rf_line="$(grep -n '^rfkill ' "$MOCK_LOG.trace" | head -n1 | cut -d: -f1)"
[ -n "$mp_line" ] && [ -n "$rf_line" ] || fail "call trace incomplete"
[ "$mp_line" -lt "$rf_line" ] || fail "modprobe must run before rfkill unblock"
printf '%s' "$out" | grep -q 'prepared for hciattach' || fail "prepare note absent"
pass "normal prepare: modprobe then rfkill unblock, exit 0"

# Case 4: missing serial device -> exit 3
run_prep nodev
export CORBIAN_BT_DEV="$tmp/no-such-tty"
set +e; out="$("$SCRIPT" 2>&1)"; rc=$?; set -e
[ "$rc" -eq 3 ] || fail "missing tty must exit 3 (got $rc)"
printf '%s' "$out" | grep -q 'not present; cannot attach' || fail "missing tty log absent"
grep -qx 'aic8800_btlpm' "$MOCK_LOG.modprobe" || fail "modprobe should run before tty wait"
pass "missing ttyS4 -> exit 3"

# Case 5: invalid numeric DEV_WAIT -> exit 2
run_prep badnum
export CORBIAN_BT_DEV_WAIT=abc
set +e; out="$("$SCRIPT" 2>&1)"; rc=$?; set -e
[ "$rc" -eq 2 ] || fail "invalid DEV_WAIT must exit 2 (got $rc)"
printf '%s' "$out" | grep -q 'invalid numeric parameter' || fail "invalid parameter note absent"
pass "invalid DEV_WAIT -> exit 2"

# Case 6: missing firmware directory -> note + exit 0
run_prep nofw
export CORBIAN_BT_FW_DIR="$tmp/no-such-fw"
set +e; out="$("$SCRIPT" 2>&1)"; rc=$?; set -e
[ "$rc" -eq 0 ] || fail "missing firmware dir must exit 0 (got $rc)"
printf '%s' "$out" | grep -q 'firmware directory .* not present' \
  || fail "missing firmware directory note absent"
pass "missing firmware directory -> note + exit 0"

# Case 7: modprobe failure is only a note
run_prep modprobe_fail
export MOCK_MODPROBE_RC=1
set +e; out="$("$SCRIPT" 2>&1)"; rc=$?; set -e
[ "$rc" -eq 0 ] || fail "modprobe failure must not fail prepare (got $rc)"
printf '%s' "$out" | grep -q 'modprobe aic8800_btlpm failed' || fail "modprobe failure note absent"
grep -qx 'unblock bluetooth' "$MOCK_LOG.rfkill" || fail "rfkill must still run after modprobe failure"
pass "modprobe error -> note only, exit 0"

# Case 8: modprobe missing is only a note
run_prep modprobe_missing
export CORBIAN_BT_MODPROBE="$tmp/no-such-modprobe"
set +e; out="$("$SCRIPT" 2>&1)"; rc=$?; set -e
[ "$rc" -eq 0 ] || fail "missing modprobe must not fail prepare (got $rc)"
printf '%s' "$out" | grep -q 'modprobe not available' || fail "modprobe missing note absent"
grep -qx 'unblock bluetooth' "$MOCK_LOG.rfkill" || fail "rfkill must still run without modprobe"
pass "modprobe not available -> note only, exit 0"

# Case 9: rfkill failure is only a note
run_prep rfkill_fail
export MOCK_RFKILL_RC=1
set +e; out="$("$SCRIPT" 2>&1)"; rc=$?; set -e
[ "$rc" -eq 0 ] || fail "rfkill failure must not fail prepare (got $rc)"
printf '%s' "$out" | grep -q 'rfkill unblock bluetooth failed' || fail "rfkill failure note absent"
pass "rfkill error -> note only, exit 0"

# Case 10: rfkill missing is only a note
run_prep rfkill_missing
export CORBIAN_BT_RFKILL="$tmp/no-such-rfkill"
set +e; out="$("$SCRIPT" 2>&1)"; rc=$?; set -e
[ "$rc" -eq 0 ] || fail "missing rfkill must not fail prepare (got $rc)"
printf '%s' "$out" | grep -q 'rfkill not available' || fail "rfkill missing note absent"
pass "rfkill not available -> note only, exit 0"

echo "test-bt-attach: OK"
