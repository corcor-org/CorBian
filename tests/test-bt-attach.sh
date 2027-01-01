#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Offline tests using synthetic sysfs, /dev/null and stub executables only.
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

for line in \
    'Type=exec' \
    'ExecCondition=/usr/lib/corbian/btattach --condition' \
    'ExecStart=/usr/bin/flock -n -F /run/corbian-btattach.lock /usr/lib/corbian/btattach --start' \
    'ExecStartPost=/usr/lib/corbian/btattach --ready' \
    'After=systemd-modules-load.service' 'Before=bluetooth.service' \
    'Wants=systemd-modules-load.service bluetooth.service' \
    'ConditionPathExists=/usr/bin/hciattach' 'TimeoutStartSec=35s' \
    'Restart=always' 'RestartPreventExitStatus=4 1' 'RestartSec=10' \
    'StartLimitIntervalSec=300' 'StartLimitBurst=5' 'WantedBy=multi-user.target'; do
    grep -Fxq "$line" "$UNIT" || fail "missing unit directive: $line"
done
! grep -Eq '^(ExecStartPre|BindsTo|Requires)=' "$UNIT" || fail "unexpected unit dependency"
pass "module order, ownership gate, foreground launcher and bounded restarts"

# --- systemd-analyze verify on a temp unit copy (Exec* -> temp stubs) ---
if command -v systemd-analyze >/dev/null 2>&1; then
  vdir="$tmp/verify"
  mkdir -p "$vdir"
  cp "$SCRIPT" "$vdir/btattach"
  chmod +x "$vdir/btattach"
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
  sed -e "s|/usr/lib/corbian/btattach|$vdir/btattach|g" \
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

# A single simulated sysfs tree, with class links pointing to parent devices.
stub="$tmp/bin"
sys="$tmp/sys"
aic="$sys/bus/platform/devices/aic-bt"
usb="$sys/bus/usb/devices/1-1"
bt="$sys/class/bluetooth"
tty="$sys/class/tty/null"
rf="$sys/class/rfkill"
mkdir -p "$stub" "$aic" "$usb" "$bt" "$tty" "$rf" "$tmp/fw"
export MOCK_LOG="$tmp/actions" CORBIAN_BT_DEV=/dev/null CORBIAN_BT_SYSFS="$bt"
export CORBIAN_BT_FW_DIR="$tmp/fw" CORBIAN_BT_DEV_WAIT=0
export CORBIAN_BT_HCIATTACH="$stub/hciattach" CORBIAN_BT_MODPROBE="$stub/modprobe"
export CORBIAN_BT_RFKILL="$stub/rfkill" CORBIAN_BT_MGMT="$stub/btmgmt"
unset CORBIAN_BT_PLATFORM CORBIAN_BT_HCI_NAME MOCK_FAIL MOCK_DELAY || true
export MOCK_SYS="$sys"
cat > "$stub/modprobe" <<'EOF'
#!/bin/sh
echo "module $*" >>"$MOCK_LOG"
[ "${MOCK_FAIL:-}" != module ]
EOF
cat > "$stub/rfkill" <<'EOF'
#!/bin/sh
echo "radio $*" >>"$MOCK_LOG"
[ "$*" = "unblock 7" ] || exit 99
case ${MOCK_FAIL:-} in
  block) exit 1 ;;
  stuck) exit 0 ;;
esac
echo 0 >"$MOCK_SYS/class/rfkill/rfkill7/soft"
EOF
cat > "$stub/hciattach" <<'EOF'
#!/bin/sh
echo "attach $*" >>"$MOCK_LOG"
EOF
cat > "$stub/btmgmt" <<'EOF'
#!/bin/sh
echo "info $*" >>"$MOCK_LOG"
[ "$*" = "--index 3 info" ] || exit 99
[ "${MOCK_FAIL:-}" != mgmt ] || exit 1
[ "${MOCK_FAIL:-}" != wrong ] || { echo "hci0: wrong"; echo "supported settings: le"; exit 0; }
printf 'hci3:\tPrimary controller\n\tsupported settings: powered br/edr le secure-conn\n'
EOF
chmod +x "$stub"/*
run() {
    local expected="$1" rc=0
    shift
    : > "$MOCK_LOG"
    "$SCRIPT" "$@" >"$tmp/out" 2>&1 || rc=$?
    if [[ $rc != "$expected" ]]; then
        cat "$tmp/out" "$MOCK_LOG" >&2
        fail "expected $expected, got $rc for $*"
    fi
}
quiet() { [[ ! -s "$MOCK_LOG" ]] || fail "unexpected side effects: $(cat "$MOCK_LOG")"; }
no_power() { ! grep -Eq '^(radio|attach) ' "$MOCK_LOG" || fail "touched hardware"; }
radio() {
    local r="$rf/rfkill$1"
    mkdir -p "$r"
    ln -s "$2" "$r/device"
    echo bluetooth >"$r/type"
    echo bluetooth >"$r/name"
    echo 0 >"$r/hard"
    echo 1 >"$r/soft"
}
CORBIAN_BT_HCIATTACH="$tmp/missing" run 0
quiet
CORBIAN_BT_HCIATTACH="$tmp/missing" run 3 --start
quiet
CORBIAN_BT_DEV_WAIT=abc run 2
quiet
CORBIAN_BT_DEV="$tmp/no-tty" run 3 --start
quiet
run 2 --unknown
quiet
pass "optional legacy no-op, required launcher, configuration and UART checks"

# Even a foreign device named 'bluetooth' must not be changed.
radio 2 "$usb"
mkdir -p "$bt/hci0"
ln -s "$usb" "$bt/hci0/device"
run 0 --condition
quiet
run 5 --start
no_power
MOCK_FAIL=module run 5 --start
no_power
radio 7 "$aic"
radio 9 "$aic"
run 5 --start
no_power
mv "$rf/rfkill9" "$tmp/extra"
echo 1 >"$rf/rfkill7/hard"
run 5 --start
no_power
echo 0 >"$rf/rfkill7/hard"
echo wlan >"$rf/rfkill7/type"
run 5 --start
no_power
echo bluetooth >"$rf/rfkill7/type"
MOCK_FAIL=block run 5 --start
! grep -q '^attach ' "$MOCK_LOG" || fail "attached after rfkill failure"
MOCK_FAIL=stuck run 5 --start
! grep -q '^attach ' "$MOCK_LOG" || fail "attached while still blocked"
pass "no unknown, ambiguous, hard-blocked, wrong-type or stuck radio"

run 0 --start
expected=$'module aic8800_btlpm\nradio unblock 7\nattach -n -s 1500000 /dev/null any 1500000 flow nosleep'
[[ $(cat "$MOCK_LOG") = "$expected" ]] || fail "wrong launch sequence"
[[ $(cat "$rf/rfkill2/soft") = 1 ]] || fail "other adapter changed"
CORBIAN_BT_FW_DIR="$tmp/missing" run 0
grep -q 'firmware directory' "$tmp/out" || fail "missing firmware warning"
no_power
MOCK_FAIL=module run 0 --prepare
no_power
pass "targeted numeric unblock, explicit override, already on and loaded module"

run 6 --ready
quiet
mkdir -p "$bt/hci3"
ln -s "$tty" "$bt/hci3/device"
run 1 --condition
quiet
run 4 --start
quiet
run 0
quiet
CORBIAN_BT_HCI_NAME=hci0 run 6 --ready
quiet
MOCK_FAIL=mgmt run 6 --ready
MOCK_FAIL=wrong run 6 --ready
run 0 --ready
grep -Fxq 'info --index 3 info' "$MOCK_LOG" || fail "wrong controller selected"
pass "existing owner skips service, late conflict cannot reattach, unrelated hci0 is not readiness"

mv "$rf/rfkill7" "$tmp/pending"
mv "$bt/hci3" "$tmp/previous-hci"
echo 1 >"$tmp/pending/soft"
( sleep 0.1; mv "$tmp/pending" "$rf/rfkill7" ) &
producer=$!
CORBIAN_BT_DEV_WAIT=2 run 0 --start
wait "$producer"
[[ $(cat "$MOCK_LOG") = "$expected" ]] || fail "late radio did not attach"
pass "bounded wait for late platform switch"
echo "test-bt-attach: OK"
