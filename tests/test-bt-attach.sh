#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
# Host test for /usr/lib/corbian/btattach and corbian-btattach.service with
# PATH stubs (no board, no root, no real UART).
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
grep -q '^After=.*systemd-modules-load.service' "$UNIT" || fail "unit After= missing"
grep -q '^ConditionPathExists=/usr/bin/hciattach$' "$UNIT" || fail "unit ConditionPathExists missing"
grep -q '^ConditionPathExists=/dev/ttyS4$' "$UNIT" && fail "unit must not hard-require /dev/ttyS4"
grep -q '^Restart=on-failure$' "$UNIT" || fail "unit Restart=on-failure missing"
grep -q '^RestartSec=15$' "$UNIT" || fail "unit RestartSec missing"
grep -qE '^(BindsTo|Requires)=.*tty' "$UNIT" && fail "unit must not bind hard to the tty"
grep -q '^Type=oneshot$' "$UNIT" || fail "unit Type=oneshot missing"
pass "static module order, softdep and unit shape"

# --- systemd-analyze verify on a temp unit copy (ExecStart -> temp script) ---
if command -v systemd-analyze >/dev/null 2>&1; then
  vdir="$tmp/verify"
  mkdir -p "$vdir"
  cp "$SCRIPT" "$vdir/btattach"
  chmod +x "$vdir/btattach"
  sed "s|ExecStart=/usr/lib/corbian/btattach|ExecStart=$vdir/btattach|" \
    "$UNIT" > "$vdir/corbian-btattach.service"
  set +e
  out="$(systemd-analyze verify "$vdir/corbian-btattach.service" 2>&1)"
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
cat > "$stub/modprobe" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >> "$MOCK_LOG.modprobe"
exit "${MOCK_MODPROBE_RC:-0}"
EOF
cat > "$stub/hciattach" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >> "$MOCK_LOG.hciattach"
n=$(( $(wc -l < "$MOCK_LOG.hciattach") ))
if [ "${MOCK_ATTACH_OK_ON:-1}" -gt 0 ] && [ "$n" -ge "${MOCK_ATTACH_OK_ON:-1}" ]; then
  mkdir -p "$CORBIAN_BT_SYSFS/hci0"
fi
[ "$n" -lt "${MOCK_ATTACH_OK_ON:-1}" ] && exit 1
exit 0
EOF
chmod +x "$stub/modprobe" "$stub/hciattach"
export PATH="$stub:$PATH"

run_attach() {
  export MOCK_LOG="$tmp/log.$1"
  : > "$MOCK_LOG.hciattach"; : > "$MOCK_LOG.modprobe"
  rm -rf "$tmp/sysfs"; mkdir -p "$tmp/sysfs"
  export CORBIAN_BT_SYSFS="$tmp/sysfs"
  export CORBIAN_BT_FW_DIR="$tmp/fw"
  export CORBIAN_BT_MODPROBE="$stub/modprobe"
  export CORBIAN_BT_RETRY_DELAY=0
  export CORBIAN_BT_ATTACH_WAIT=0
  export CORBIAN_BT_ATTACH_TIMEOUT=5
  export CORBIAN_BT_DEV_WAIT=0
  export CORBIAN_BT_MAX_TRIES=3
}

printf 'stub tty\n' > "$tmp/ttyS4"

# Case 1: hciattach missing -> exit 0 with note, no modprobe call
run_attach missing
export CORBIAN_BT_HCIATTACH="$tmp/no-such-hciattach"
export CORBIAN_BT_DEV="$tmp/ttyS4"
set +e; out="$("$SCRIPT" 2>&1)"; rc=$?; set -e
[ "$rc" -eq 0 ] || fail "missing hciattach must exit 0 (got $rc)"
printf '%s' "$out" | grep -q 'hciattach not installed' || fail "missing hciattach note absent"
[ ! -s "$MOCK_LOG.modprobe" ] || fail "modprobe must not run without hciattach"
pass "missing hciattach -> exit 0, no side effects"

# Case 2: hci0 already present -> exit 0, hciattach not called
run_attach present
export CORBIAN_BT_HCIATTACH="$stub/hciattach"
export CORBIAN_BT_DEV="$tmp/ttyS4"
mkdir -p "$tmp/sysfs/hci0"
set +e; out="$("$SCRIPT" 2>&1)"; rc=$?; set -e
[ "$rc" -eq 0 ] || fail "present hci0 must exit 0 (got $rc)"
[ ! -s "$MOCK_LOG.hciattach" ] || fail "hciattach must not run when hci0 exists"
pass "existing hci0 -> exit 0, idempotent"

# Case 3: success on attempt 2 -> exit 0, documented arguments, retry logged
run_attach retry
export CORBIAN_BT_HCIATTACH="$stub/hciattach"
export CORBIAN_BT_DEV="$tmp/ttyS4"
export MOCK_ATTACH_OK_ON=2
set +e; out="$("$SCRIPT" 2>&1)"; rc=$?; set -e
[ "$rc" -eq 0 ] || fail "attach on 2nd attempt must exit 0 (got $rc)"
[ "$(wc -l < "$MOCK_LOG.hciattach")" -eq 2 ] || fail "expected 2 hciattach calls"
grep -qx -- "-s 1500000 $tmp/ttyS4 any 1500000 flow nosleep" "$MOCK_LOG.hciattach" \
  || fail "unexpected hciattach arguments: $(cat "$MOCK_LOG.hciattach")"
grep -qx 'aic8800_btlpm' "$MOCK_LOG.modprobe" || fail "modprobe aic8800_btlpm not called"
printf '%s' "$out" | grep -q 'attached after attempt 2' || fail "success note absent"
pass "retry until hci0 appears, arguments and modprobe verified"

# Case 4: all attempts fail -> exit 1, exactly MAX_TRIES attempts
run_attach fail
export CORBIAN_BT_HCIATTACH="$stub/hciattach"
export CORBIAN_BT_DEV="$tmp/ttyS4"
export MOCK_ATTACH_OK_ON=0
set +e; out="$("$SCRIPT" 2>&1)"; rc=$?; set -e
[ "$rc" -eq 1 ] || fail "failed attach must exit 1 (got $rc)"
[ "$(wc -l < "$MOCK_LOG.hciattach")" -eq 3 ] || fail "expected exactly 3 attempts"
printf '%s' "$out" | grep -q 'attach failed after 3 attempts' || fail "failure note absent"
pass "bounded retries, failure exit code 1"

# Case 5: no serial device -> exit 3, hciattach not called
run_attach nodev
export CORBIAN_BT_HCIATTACH="$stub/hciattach"
export CORBIAN_BT_DEV="$tmp/no-such-tty"
set +e; out="$("$SCRIPT" 2>&1)"; rc=$?; set -e
[ "$rc" -eq 3 ] || fail "missing tty must exit 3 (got $rc)"
[ ! -s "$MOCK_LOG.hciattach" ] || fail "hciattach must not run without tty"
pass "missing ttyS4 -> exit 3, no attach attempt"

# Case 6: invalid numeric override -> exit 2
run_attach badnum
export CORBIAN_BT_HCIATTACH="$stub/hciattach"
export CORBIAN_BT_DEV="$tmp/ttyS4"
export CORBIAN_BT_MAX_TRIES=abc
set +e; "$SCRIPT" >/dev/null 2>&1; rc=$?; set -e
[ "$rc" -eq 2 ] || fail "invalid parameter must exit 2 (got $rc)"
unset CORBIAN_BT_MAX_TRIES
pass "invalid parameter -> exit 2"

# Case 7: empty error log for the retry-success path (no false errors)
run_attach quiet
export CORBIAN_BT_HCIATTACH="$stub/hciattach"
export CORBIAN_BT_DEV="$tmp/ttyS4"
export MOCK_ATTACH_OK_ON=1
set +e; out="$("$SCRIPT" 2>&1)"; rc=$?; set -e
[ "$rc" -eq 0 ] || fail "single-attempt success must exit 0 (got $rc)"
printf '%s' "$out" | grep -q 'port.*closed\|cannot open' && fail "unexpected error text"
pass "single-attempt success"

# Case 8: hanging hciattach is killed by timeout and retried (short runtime)
hangdir="$tmp/hang"
mkdir -p "$hangdir"
cat > "$hangdir/hciattach" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >> "$MOCK_LOG.hciattach"
exec sleep 30
EOF
chmod +x "$hangdir/hciattach"
run_attach hang
export CORBIAN_BT_HCIATTACH="$hangdir/hciattach"
export CORBIAN_BT_DEV="$tmp/ttyS4"
export CORBIAN_BT_ATTACH_TIMEOUT=1
export CORBIAN_BT_MAX_TRIES=2
SECONDS=0
set +e; out="$("$SCRIPT" 2>&1)"; rc=$?; set -e
elapsed=$SECONDS
[ "$rc" -eq 1 ] || fail "hanging hciattach must exit 1 (got $rc)"
[ "$(wc -l < "$MOCK_LOG.hciattach")" -eq 2 ] || fail "expected 2 timeout attempts"
printf '%s' "$out" | grep -q 'status 124' || fail "timeout status not logged: $out"
[ "$elapsed" -le 10 ] || fail "hanging hciattach test took too long (${elapsed}s)"
pass "hanging hciattach timeout and retry"

echo "test-bt-attach: OK"
