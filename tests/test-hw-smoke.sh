#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
# Host test for board/corbian-hw-smoke.sh using PATH mocks (no board access).
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPT="$ROOT/board/corbian-hw-smoke.sh"
tmp="$(mktemp -d "${TMPDIR:-/tmp}/corbian-hw-smoke-test.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT

mock="$tmp/mock"
mkdir -p "$mock"

cat > "$mock/systemctl" <<'EOF'
#!/bin/sh
case "$1" in
  --failed)
    if [ "${HW_MOCK_FAILED:-0}" = "1" ]; then
      printf 'corrupt.service loaded failed failed Test failure\n'
    fi
    exit 0 ;;
  is-active)
    case "$2" in
      ssh.service|sshd.service|systemd-networkd.service) echo active; exit 0 ;;
      *) echo inactive; exit 3 ;;
    esac ;;
  *) exit 0 ;;
esac
EOF
cat > "$mock/dpkg" <<'EOF'
#!/bin/sh
if [ "${HW_MOCK_DPKG_CHANGES:-0}" = "1" ]; then
  printf '??5?????? /usr/bin/example\n'
fi
exit 0
EOF
cat > "$mock/findmnt" <<'EOF'
#!/bin/sh
last=""
for a in "$@"; do last=$a; done
case "$last" in
  *boot*)
    case "$*" in
      *UUID*|*FSTYPE*) echo "/dev/mmcblk1p1 vfat 11111111-2222-3333-4444-555555555555" ;;
      *) echo "/dev/mmcblk1p1" ;;
    esac ;;
  *)
    case "$*" in
      *UUID*|*FSTYPE*) echo "/dev/mmcblk1p2 ext4 66666666-7777-8888-9999-aaaaaaaaaaaa" ;;
      *) echo "/dev/mmcblk1p2" ;;
    esac ;;
esac
EOF
cat > "$mock/lsblk" <<'EOF'
#!/bin/sh
echo "NAME MAJ:MIN RM SIZE RO TYPE MOUNTPOINT"
echo "mmcblk1 179:0 0 29G 0 disk"
exit 0
EOF
cat > "$mock/uname" <<'EOF'
#!/bin/sh
case "$1" in
  -r) echo "7.3.10-corevo-riscv" ;;
  -m) echo "riscv64" ;;
  -srm|-a) echo "Linux 7.3.10-corevo-riscv #1 SMP riscv64 GNU/Linux" ;;
  *) echo "Linux" ;;
esac
EOF
cat > "$mock/ip" <<'EOF'
#!/bin/sh
printf '3: usb0: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 qdisc noqueue state UP\n'
printf '    inet 192.168.42.1/24 brd 192.168.42.255 scope global usb0\n'
exit 0
EOF
cat > "$mock/curl" <<'EOF'
#!/bin/sh
if [ "${HW_MOCK_OFFLINE:-0}" = "1" ]; then
  printf '000'
  exit 7
fi
printf '200'
exit 0
EOF
cat > "$mock/corbian-mailbox-ping" <<'EOF'
#!/bin/sh
if [ "${HW_MOCK_PING_FAIL:-0}" = "1" ]; then
  echo "mailbox timeout"
  exit 1
fi
echo "pong"
exit 0
EOF
chmod +x "$mock"/*

# Fixture /boot and image-medium file.
bootdir="$tmp/boot"
mkdir -p "$bootdir/dtb/sophgo"
printf 'kernel-image\n' > "$bootdir/Image"
printf 'initrd\n' > "$bootdir/uInitrd"
printf 'script\n' > "$bootdir/boot.scr"
printf 'cmd\n' > "$bootdir/boot.cmd"
printf 'medium=sd\n' > "$bootdir/corbian.env"
printf 'fixture-fip\n' > "$bootdir/fip.bin"
printf 'dtb\n' > "$bootdir/dtb/sophgo/sg2000-milkv-duo-s.dtb"
printf 'storage\n' > "$bootdir/sophgo-storage.txt"
printf 'medium=sd\n' > "$tmp/image-medium"

export PATH="$mock:$PATH"
export CORBIAN_MAILBOX_PING="$mock/corbian-mailbox-ping"
export CORBIAN_BOOT_DIR="$bootdir"
export CORBIAN_IMAGE_MEDIUM_FILE="$tmp/image-medium"

ALL_IDS="boot.id system.uname pkg.verify system.failed_units services.core net.usb_gadget apt.reach boot.contents medium.layout hw.c906l_mailbox hw.tpu"

# 1. --list works without opt-in and lists all check IDs.
list_out="$(sh "$SCRIPT" --list)"
for id in $ALL_IDS; do
  printf '%s\n' "$list_out" | grep -q "^$id " || { echo "FAIL: --list missing $id" >&2; exit 1; }
done

# 2. Running without opt-in fails with usage exit 2.
set +e
sh "$SCRIPT" --json --report "$tmp/no-optin.json" > "$tmp/no-optin.out" 2> "$tmp/no-optin.err"
rc=$?
set -e
[ "$rc" -eq 2 ] || { echo "FAIL: expected exit 2 without opt-in, got $rc" >&2; exit 1; }
grep -q 'opt-in' "$tmp/no-optin.err"
[ ! -e "$tmp/no-optin.json" ]

# 3. Full run with mocks: valid JSON, all IDs, summary consistency, exit 0.
report="$tmp/report.json"
set +e
sh "$SCRIPT" --run --json --report "$report" > "$tmp/out.json"
rc=$?
set -e
[ "$rc" -eq 0 ] || { echo "FAIL: expected exit 0, got $rc" >&2; cat "$tmp/out.json" >&2; exit 1; }
python3 - "$tmp/out.json" "$report" "$ALL_IDS" <<'PY'
import json, re, sys
out_path, rep_path, all_ids = sys.argv[1], sys.argv[2], sys.argv[3].split()
out = json.load(open(out_path))
rep = json.load(open(rep_path))
assert out == rep, 'stdout JSON and report file differ'
d = out
assert d['schema'] == 'corbian-hw-smoke/1', d['schema']
assert d['opt_in'] is True and d['destructive'] is False
assert re.match(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z$', d['generated_at']), d['generated_at']
assert d['host']['boot_id'], 'empty host.boot_id'
assert 'riscv64' in d['host']['uname'], d['host']['uname']
assert d['host']['medium'] == 'sd', d['host']['medium']
checks = d['checks']
ids = [c['id'] for c in checks]
assert ids == all_ids, ids
for c in checks:
    assert c['status'] in ('pass', 'warn', 'fail', 'skip'), c
    assert isinstance(c['detail'], str), c
counts = {k: sum(1 for c in checks if c['status'] == k) for k in ('pass', 'warn', 'fail', 'skip')}
assert d['summary'] == counts, (d['summary'], counts)
by_id = {c['id']: c for c in checks}
assert by_id['boot.id']['status'] == 'pass', by_id['boot.id']
assert by_id['system.uname']['status'] == 'pass', by_id['system.uname']
assert by_id['pkg.verify']['status'] == 'pass', by_id['pkg.verify']
assert by_id['system.failed_units']['status'] == 'pass', by_id['system.failed_units']
assert by_id['services.core']['status'] == 'pass', by_id['services.core']
assert by_id['net.usb_gadget']['status'] == 'warn', by_id['net.usb_gadget']
assert by_id['apt.reach']['status'] == 'pass', by_id['apt.reach']
assert by_id['boot.contents']['status'] == 'pass', by_id['boot.contents']
import hashlib
fip_sha = hashlib.sha256(b'fixture-fip\n').hexdigest()
assert fip_sha in by_id['boot.contents']['detail'], by_id['boot.contents']['detail']
assert by_id['medium.layout']['status'] == 'pass', by_id['medium.layout']
assert by_id['hw.c906l_mailbox']['status'] == 'pass', by_id['hw.c906l_mailbox']
assert by_id['hw.tpu']['status'] == 'skip', by_id['hw.tpu']
assert d['summary']['fail'] == 0
PY

# 4. FAIL case: systemctl --failed lists a unit -> exit 1.
failed_report="$tmp/failed.json"
set +e
HW_MOCK_FAILED=1 sh "$SCRIPT" --run --json --report "$failed_report" > "$tmp/failed.out"
rc=$?
set -e
[ "$rc" -eq 1 ] || { echo "FAIL: expected exit 1 on failed units, got $rc" >&2; exit 1; }
python3 - "$failed_report" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
by_id = {c['id']: c for c in d['checks']}
assert by_id['system.failed_units']['status'] == 'fail', by_id['system.failed_units']
assert 'corrupt.service' in by_id['system.failed_units']['detail']
assert d['summary']['fail'] == 1, d['summary']
assert d['summary']['fail'] == sum(1 for c in d['checks'] if c['status'] == 'fail')
PY

# 5. WARN case: offline apt -> exit 0 with warn.
warn_report="$tmp/warn.json"
set +e
HW_MOCK_OFFLINE=1 sh "$SCRIPT" --run --check apt.reach --json --report "$warn_report" > "$tmp/warn.out"
rc=$?
set -e
[ "$rc" -eq 0 ] || { echo "FAIL: expected exit 0 on warn, got $rc" >&2; exit 1; }
python3 - "$warn_report" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
assert len(d['checks']) == 1, d['checks']
c = d['checks'][0]
assert c['id'] == 'apt.reach' and c['status'] == 'warn', c
assert d['summary'] == {'pass': 0, 'warn': 1, 'fail': 0, 'skip': 0}, d['summary']
PY

# 6. --check filter and human-readable output with --log.
log="$tmp/run.log"
human_report="$tmp/human.json"
set +e
sh "$SCRIPT" --run --check boot.id --check pkg.verify --report "$human_report" --log "$log" > "$tmp/human.out"
rc=$?
set -e
[ "$rc" -eq 0 ] || { echo "FAIL: expected exit 0 for filtered run, got $rc" >&2; exit 1; }
grep -q '^PASS boot.id ' "$tmp/human.out" || { cat "$tmp/human.out" >&2; exit 1; }
grep -q "^Report: $human_report" "$tmp/human.out"
grep -q '^PASS boot.id ' "$log"
python3 - "$human_report" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
assert [c['id'] for c in d['checks']] == ['boot.id', 'pkg.verify'], d['checks']
assert d['opt_in'] is True and d['destructive'] is False
PY

# 7. No side writes: only the report file appears in an isolated TMPDIR run.
sandbox="$tmp/sandbox"
mkdir -p "$sandbox"
set +e
TMPDIR="$sandbox" CORBIAN_HW_SMOKE_DIR="$sandbox/missing" sh "$SCRIPT" --run --check boot.id > "$tmp/default.out"
rc=$?
set -e
[ "$rc" -eq 0 ] || { echo "FAIL: default report run failed ($rc)" >&2; exit 1; }
found="$(find "$sandbox" -type f | sort)"
count="$(printf '%s\n' "$found" | grep -c . || true)"
[ "$count" -eq 1 ] || { echo "FAIL: expected one file in sandbox, found: $found" >&2; exit 1; }
printf '%s\n' "$found" | grep -qE 'hw-smoke-[0-9T]+Z\.json$'
grep -q "^Report: $found" "$tmp/default.out"

# 8. Env opt-in CORBIAN_HW_SMOKE=1 works without --run.
set +e
CORBIAN_HW_SMOKE=1 sh "$SCRIPT" --check hw.c906l_mailbox --json --report "$tmp/env.json" > "$tmp/env.out"
rc=$?
set -e
[ "$rc" -eq 0 ] || { echo "FAIL: env opt-in run failed ($rc)" >&2; exit 1; }
python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert d["opt_in"] is True' "$tmp/env.json"

echo "test-hw-smoke: OK"
