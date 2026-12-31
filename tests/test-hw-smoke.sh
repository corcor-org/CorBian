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
if [ "${HW_MOCK_DPKG_NASTY:-0}" = "1" ]; then
  printf '??5?????? /usr/bin/ex"ample\\path\tfile\n'
  exit 0
fi
if [ "${HW_MOCK_DPKG_CHANGES:-0}" = "1" ]; then
  printf '??5?????? /usr/bin/example\n'
fi
exit 0
EOF
cat > "$mock/findmnt" <<'EOF'
#!/bin/sh
path=""
full=0
for a in "$@"; do
  case "$a" in
    *SOURCE,TARGET,FSTYPE,UUID*) full=1 ;;
    /*) path=$a ;;
  esac
done
root_uuid="${HW_MOCK_ROOT_UUID:-66666666-7777-8888-9999-aaaaaaaaaaaa}"
boot_uuid="${HW_MOCK_BOOT_UUID:-11111111-2222-3333-4444-555555555555}"
is_boot=0
case "$path" in
  *boot*) is_boot=1 ;;
esac
if [ "$is_boot" -eq 1 ]; then
  if [ "${HW_MOCK_BOOT_MOUNT:-1}" = "0" ]; then
    exit 1
  fi
  if [ "$full" -eq 1 ]; then
    echo "/dev/mmcblk1p1 /boot vfat $boot_uuid"
  else
    echo "/dev/mmcblk1p1"
  fi
else
  if [ "$full" -eq 1 ]; then
    echo "/dev/mmcblk1p2 / ext4 $root_uuid"
  else
    echo "/dev/mmcblk1p2"
  fi
fi
EOF
cat > "$mock/lsblk" <<'EOF'
#!/bin/sh
echo "NAME MAJ:MIN RM SIZE RO TYPE MOUNTPOINT"
echo "mmcblk1 179:0 0 29G 0 disk"
exit 0
EOF
cat > "$mock/uname" <<'EOF'
#!/bin/sh
if [ "${HW_MOCK_UNAME_NASTY:-0}" = "1" ]; then
  case "$1" in
    -r) printf '7.3-k"q\\path\t\n' ;;
    -m) printf 'riscv64\n' ;;
    -srm|-a) printf 'Linux "q" \\x\t\nline2\n' ;;
    *) printf 'Linux\n' ;;
  esac
  exit 0
fi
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

# Timeout wrapper mock: logs the requested timeout and can simulate exit 124.
tomock="$tmp/tomock"
mkdir -p "$tomock"
real_timeout="$(command -v timeout)"
cat > "$tomock/timeout" <<EOF
#!/bin/sh
if [ -n "\${HW_MOCK_TIMEOUT_LOG:-}" ]; then
  printf '%s\n' "\$1" >> "\$HW_MOCK_TIMEOUT_LOG"
fi
if [ "\${HW_MOCK_TIMEOUT_124:-0}" = "1" ]; then
  exit 124
fi
exec "$real_timeout" "\$@"
EOF
chmod +x "$tomock/timeout"

# Fixture /boot tree and image-medium builder.
root_uuid="66666666-7777-8888-9999-aaaaaaaaaaaa"
boot_uuid="11111111-2222-3333-4444-555555555555"
new_fixture() {
  dir="$1"
  mkdir -p "$dir/dtb/sophgo"
  printf 'kernel-image\n' > "$dir/Image"
  printf 'initrd\n' > "$dir/uInitrd"
  printf 'script\n' > "$dir/boot.scr"
  printf 'cmd\n' > "$dir/boot.cmd"
  printf 'rootdev=UUID=%s\noverlays=usb-device\n' "$root_uuid" > "$dir/corbian.env"
  printf 'fixture-fip\n' > "$dir/fip.bin"
  printf 'dtb\n' > "$dir/dtb/sophgo/sg2000-milkv-duo-s.dtb"
  printf 'sd\n' > "$dir/sophgo-storage.txt"
}
write_medium() {
  mf="$1"
  mmed="$2"
  mroot="${3:-$root_uuid}"
  mfat="${4:-$boot_uuid}"
  mfip="${5:-$mmed}"
  {
    printf 'medium=%s\n' "$mmed"
    printf 'root_uuid=%s\n' "$mroot"
    printf 'boot_fat_uuid=%s\n' "$mfat"
    printf 'fip_medium=%s\n' "$mfip"
  } > "$mf"
}

bootdir="$tmp/boot"
new_fixture "$bootdir"
write_medium "$tmp/image-medium" sd

fwdir="$tmp/fw"
mkdir -p "$fwdir"
fip_sha="$(python3 -c 'import hashlib,sys; print(hashlib.sha256(open(sys.argv[1],"rb").read()).hexdigest())' "$bootdir/fip.bin")"
printf '%s  fip-duos-sd.bin\n' "$fip_sha" > "$fwdir/fip-duos-sd.sha256"

export PATH="$mock:$PATH"
export CORBIAN_MAILBOX_PING="$mock/corbian-mailbox-ping"
export CORBIAN_BOOT_DIR="$bootdir"
export CORBIAN_IMAGE_MEDIUM_FILE="$tmp/image-medium"
export CORBIAN_FIP_FIRMWARE_DIR="$fwdir"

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
python3 - "$tmp/out.json" "$report" "$ALL_IDS" "$fip_sha" <<'PY'
import json, re, sys
out_path, rep_path, all_ids, fip_sha = sys.argv[1], sys.argv[2], sys.argv[3].split(), sys.argv[4]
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
assert fip_sha in by_id['boot.contents']['detail'], by_id['boot.contents']['detail']
assert 'hash ok' in by_id['boot.contents']['detail'], by_id['boot.contents']['detail']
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

# 9. JSON escaping: quotes, backslash, tab and newline must parse cleanly.
nasty_report="$tmp/nasty.json"
set +e
HW_MOCK_UNAME_NASTY=1 HW_MOCK_DPKG_NASTY=1 sh "$SCRIPT" --run --check system.uname --check pkg.verify \
  --json --report "$nasty_report" > "$tmp/nasty.out"
rc=$?
set -e
[ "$rc" -eq 0 ] || { echo "FAIL: nasty run expected exit 0, got $rc" >&2; cat "$tmp/nasty.out" >&2; exit 1; }
python3 - "$nasty_report" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
u = d['host']['uname']
assert '"' in u and '\\' in u and '\t' in u and '\n' in u, repr(u)
assert u.startswith('Linux "q" \\x'), repr(u)
by_id = {c['id']: c for c in d['checks']}
det = by_id['system.uname']['detail']
assert '"q"' in det and '\\' in det, det
assert '\n' not in det and '\t' not in det, repr(det)
dp = by_id['pkg.verify']
assert dp['status'] == 'warn', dp
assert 'ex"ample' in dp['detail'] and '\\path' in dp['detail'], dp['detail']
PY

# 10. Configurable timeouts: pkg.verify uses CORBIAN_HW_SMOKE_PKG_TIMEOUT.
tlog="$tmp/timeout.log"
: > "$tlog"
tmo_report="$tmp/tmo.json"
set +e
PATH="$tomock:$PATH" CORBIAN_HW_SMOKE_PKG_TIMEOUT=77 HW_MOCK_TIMEOUT_LOG="$tlog" \
  sh "$SCRIPT" --run --check pkg.verify --json --report "$tmo_report" > "$tmp/tmo.out"
rc=$?
set -e
[ "$rc" -eq 0 ] || { echo "FAIL: timeout-config run failed ($rc)" >&2; exit 1; }
grep -q '^77$' "$tlog" || { echo "FAIL: expected pkg.verify timeout 77, got: $(cat "$tlog")" >&2; exit 1; }
python3 - "$tmo_report" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
assert d['checks'][0]['status'] == 'pass', d['checks']
PY

# 11. Exit 124 from timeout is reported as WARN with a timeout detail.
tmo124_report="$tmp/tmo124.json"
set +e
PATH="$tomock:$PATH" HW_MOCK_TIMEOUT_124=1 sh "$SCRIPT" --run --check pkg.verify --json \
  --report "$tmo124_report" > "$tmp/tmo124.out"
rc=$?
set -e
[ "$rc" -eq 0 ] || { echo "FAIL: timeout-124 run expected exit 0, got $rc" >&2; exit 1; }
python3 - "$tmo124_report" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
c = d['checks'][0]
assert c['status'] == 'warn', c
assert 'timeout' in c['detail'] and '124' in c['detail'], c
PY

# 12. Missing timeout binary makes command-based checks SKIP.
nobin="$tmp/nobin"
mkdir -p "$nobin"
for b in sed tr date dirname mkdir awk; do
  ln -s "$(command -v "$b")" "$nobin/$b"
done
set +e
env PATH="$nobin" CORBIAN_BOOT_DIR="$bootdir" CORBIAN_IMAGE_MEDIUM_FILE="$tmp/image-medium" \
  CORBIAN_FIP_FIRMWARE_DIR="$fwdir" /bin/sh "$SCRIPT" --run --check pkg.verify --json \
  --report "$tmp/notimeout.json" > "$tmp/notimeout.out"
rc=$?
set -e
[ "$rc" -eq 0 ] || { echo "FAIL: no-timeout run expected exit 0, got $rc" >&2; cat "$tmp/notimeout.out" >&2; exit 1; }
python3 - "$tmp/notimeout.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
c = d['checks'][0]
assert c['status'] == 'skip', c
assert 'timeout' in c['detail'], c
PY

# 13. medium.layout mismatches: root UUID, boot FAT UUID, fip_medium -> FAIL.
set +e
write_medium "$tmp/med-badroot" sd "00000000-0000-0000-0000-000000000000"
CORBIAN_IMAGE_MEDIUM_FILE="$tmp/med-badroot" sh "$SCRIPT" --run --check medium.layout --json \
  --report "$tmp/badroot.json" > /dev/null
rc=$?
set -e
[ "$rc" -eq 1 ] || { echo "FAIL: root_uuid mismatch expected exit 1, got $rc" >&2; exit 1; }
python3 - "$tmp/badroot.json" <<'PY'
import json, sys
c = json.load(open(sys.argv[1]))['checks'][0]
assert c['status'] == 'fail' and 'root_uuid mismatch' in c['detail'], c
PY

set +e
write_medium "$tmp/med-badfat" sd "$root_uuid" "12121212-3434-5656-7878-909090909090"
CORBIAN_IMAGE_MEDIUM_FILE="$tmp/med-badfat" sh "$SCRIPT" --run --check medium.layout --json \
  --report "$tmp/badfat.json" > /dev/null
rc=$?
set -e
[ "$rc" -eq 1 ] || { echo "FAIL: boot_fat_uuid mismatch expected exit 1, got $rc" >&2; exit 1; }
python3 - "$tmp/badfat.json" <<'PY'
import json, sys
c = json.load(open(sys.argv[1]))['checks'][0]
assert c['status'] == 'fail' and 'boot_fat_uuid mismatch' in c['detail'], c
PY

set +e
write_medium "$tmp/med-badfip" sd "$root_uuid" "$boot_uuid" emmc
CORBIAN_IMAGE_MEDIUM_FILE="$tmp/med-badfip" sh "$SCRIPT" --run --check medium.layout --json \
  --report "$tmp/badfip.json" > /dev/null
rc=$?
set -e
[ "$rc" -eq 1 ] || { echo "FAIL: fip_medium mismatch expected exit 1, got $rc" >&2; exit 1; }
python3 - "$tmp/badfip.json" <<'PY'
import json, sys
c = json.load(open(sys.argv[1]))['checks'][0]
assert c['status'] == 'fail' and 'fip_medium' in c['detail'], c
PY

# 14. medium.layout: /boot not a separate mount -> WARN, no duplicate_uuid.
set +e
HW_MOCK_BOOT_MOUNT=0 sh "$SCRIPT" --run --check medium.layout --json \
  --report "$tmp/nobmount.json" > /dev/null
rc=$?
set -e
[ "$rc" -eq 0 ] || { echo "FAIL: missing /boot mount expected exit 0, got $rc" >&2; exit 1; }
python3 - "$tmp/nobmount.json" <<'PY'
import json, sys
c = json.load(open(sys.argv[1]))['checks'][0]
assert c['status'] == 'warn', c
assert 'not a separate mount' in c['detail'], c
assert 'duplicate_uuid' not in c['detail'], c
PY

# 15. medium.layout: corbian.env rootdev mismatch -> FAIL.
envbad="$tmp/boot-envbad"
cp -a "$bootdir" "$envbad"
printf 'rootdev=UUID=00000000-0000-0000-0000-000000000000\n' > "$envbad/corbian.env"
set +e
CORBIAN_BOOT_DIR="$envbad" sh "$SCRIPT" --run --check medium.layout --json \
  --report "$tmp/envbad.json" > /dev/null
rc=$?
set -e
[ "$rc" -eq 1 ] || { echo "FAIL: corbian.env rootdev mismatch expected exit 1, got $rc" >&2; exit 1; }
python3 - "$tmp/envbad.json" <<'PY'
import json, sys
c = json.load(open(sys.argv[1]))['checks'][0]
assert c['status'] == 'fail' and 'rootdev mismatch' in c['detail'], c
PY

# 16. boot.contents: empty and missing files -> FAIL.
emptyboot="$tmp/boot-empty"
cp -a "$bootdir" "$emptyboot"
: > "$emptyboot/boot.cmd"
set +e
CORBIAN_BOOT_DIR="$emptyboot" sh "$SCRIPT" --run --check boot.contents --json \
  --report "$tmp/emptyboot.json" > /dev/null
rc=$?
set -e
[ "$rc" -eq 1 ] || { echo "FAIL: empty boot file expected exit 1, got $rc" >&2; exit 1; }
python3 - "$tmp/emptyboot.json" <<'PY'
import json, sys
c = json.load(open(sys.argv[1]))['checks'][0]
assert c['status'] == 'fail' and 'empty: boot.cmd' in c['detail'], c
PY

missboot="$tmp/boot-missing"
cp -a "$bootdir" "$missboot"
rm -f "$missboot/uInitrd"
set +e
CORBIAN_BOOT_DIR="$missboot" sh "$SCRIPT" --run --check boot.contents --json \
  --report "$tmp/missboot.json" > /dev/null
rc=$?
set -e
[ "$rc" -eq 1 ] || { echo "FAIL: missing boot file expected exit 1, got $rc" >&2; exit 1; }
python3 - "$tmp/missboot.json" <<'PY'
import json, sys
c = json.load(open(sys.argv[1]))['checks'][0]
assert c['status'] == 'fail' and 'uInitrd' in c['detail'] and 'missing' in c['detail'], c
PY

# 17. boot.contents: vmlinuz* satisfies the kernel image requirement.
vmlboot="$tmp/boot-vmlinuz"
cp -a "$bootdir" "$vmlboot"
rm -f "$vmlboot/Image"
printf 'vmlinuz-image\n' > "$vmlboot/vmlinuz-7.3.10-corevo-riscv"
set +e
CORBIAN_BOOT_DIR="$vmlboot" sh "$SCRIPT" --run --check boot.contents --json \
  --report "$tmp/vmlboot.json" > /dev/null
rc=$?
set -e
[ "$rc" -eq 0 ] || { echo "FAIL: vmlinuz boot dir expected exit 0, got $rc" >&2; exit 1; }
python3 - "$tmp/vmlboot.json" <<'PY'
import json, sys
c = json.load(open(sys.argv[1]))['checks'][0]
assert c['status'] == 'pass', c
PY

# 18. boot.contents: fip.bin hash mismatch -> FAIL; missing hash source -> WARN.
fwbad="$tmp/fwbad"
mkdir -p "$fwbad"
printf 'deadbeef  fip-duos-sd.bin\n' > "$fwbad/fip-duos-sd.sha256"
set +e
CORBIAN_FIP_FIRMWARE_DIR="$fwbad" sh "$SCRIPT" --run --check boot.contents --json \
  --report "$tmp/fwbad.json" > /dev/null
rc=$?
set -e
[ "$rc" -eq 1 ] || { echo "FAIL: fip hash mismatch expected exit 1, got $rc" >&2; exit 1; }
python3 - "$tmp/fwbad.json" <<'PY'
import json, sys
c = json.load(open(sys.argv[1]))['checks'][0]
assert c['status'] == 'fail' and 'mismatch' in c['detail'], c
PY

fwempty="$tmp/fwempty"
mkdir -p "$fwempty"
set +e
CORBIAN_FIP_FIRMWARE_DIR="$fwempty" sh "$SCRIPT" --run --check boot.contents --json \
  --report "$tmp/fwempty.json" > /dev/null
rc=$?
set -e
[ "$rc" -eq 0 ] || { echo "FAIL: missing hash source expected exit 0, got $rc" >&2; exit 1; }
python3 - "$tmp/fwempty.json" <<'PY'
import json, sys
c = json.load(open(sys.argv[1]))['checks'][0]
assert c['status'] == 'warn' and 'hash source missing' in c['detail'], c
PY

# 19. Report write error -> exit 3 (explicit path and default fallback).
blocker="$tmp/blocker"
printf 'not a directory\n' > "$blocker"
set +e
sh "$SCRIPT" --run --check boot.id --json --report "$blocker/report.json" \
  > "$tmp/blocked.out" 2> "$tmp/blocked.err"
rc=$?
set -e
[ "$rc" -eq 3 ] || { echo "FAIL: report write error expected exit 3, got $rc" >&2; exit 1; }
grep -q 'cannot write report' "$tmp/blocked.err"

set +e
CORBIAN_HW_SMOKE_DIR="$blocker" TMPDIR="$blocker" sh "$SCRIPT" --run --check boot.id \
  > "$tmp/blocked2.out" 2> "$tmp/blocked2.err"
rc=$?
set -e
[ "$rc" -eq 3 ] || { echo "FAIL: default report write error expected exit 3, got $rc" >&2; exit 1; }
grep -q 'cannot write report' "$tmp/blocked2.err"

# 20. Log write error only warns; report is still written, exit 0.
logerr_report="$tmp/logerr.json"
set +e
sh "$SCRIPT" --run --check boot.id --report "$logerr_report" --log "$blocker/run.log" \
  > "$tmp/logerr.out" 2> "$tmp/logerr.err"
rc=$?
set -e
[ "$rc" -eq 0 ] || { echo "FAIL: log write error expected exit 0, got $rc" >&2; exit 1; }
grep -q 'cannot write log' "$tmp/logerr.err"
python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert d["opt_in"] is True' "$logerr_report"

echo "test-hw-smoke: OK"
