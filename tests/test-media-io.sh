#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Fast, root-free regression test for the disk I/O helpers in
# scripts/build-media.sh (P0 fix 57bb75e):
#   - buffered default copy_to_disk works and never requests O_DIRECT
#   - explicit CORBIAN_MEDIA_DIRECT=1 fails closed when O_DIRECT is rejected
#     (simulated dd EINVAL in a restricted PATH and real tmpfs when present)
#   - verify_partition_sha aborts on hash or length mismatch without retry
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# Source only the helper functions; the build-media main flow is guarded.
# shellcheck disable=SC1091
. "$ROOT/scripts/build-media.sh"

tmp="$(mktemp -d "${TMPDIR:-/tmp}/corbian-media-io.XXXXXX")"
shm_dir=""
cleanup() {
  rm -rf "$tmp"
  [ -n "$shm_dir" ] && rm -rf "$shm_dir"
}
trap cleanup EXIT

fail() { echo "FAIL: $*" >&2; exit 1; }

make_raw_aa() {
  python3 - "$1" "$2" <<'PY'
import sys
size = int(sys.argv[2])
with open(sys.argv[1], "wb") as f:
    f.write(b"\xaa" * size)
PY
}

check_region() {
  local src="$1" raw="$2" seek_mib="$3" count_mib="$4"
  dd if="$raw" bs=1M skip="$seek_mib" count="$count_mib" status=none | cmp -s - "$src" ||
    fail "partition region differs from source ($raw seek=$seek_mib count=$count_mib)"
}

check_aa_outside() {
  local raw="$1" seek_mib="$2" count_mib="$3"
  python3 - "$raw" "$seek_mib" "$count_mib" <<'PY'
import sys
path = sys.argv[1]
seek = int(sys.argv[2]) * 1024 * 1024
count = int(sys.argv[3]) * 1024 * 1024
data = open(path, "rb").read()
if data[:seek] != b"\xaa" * min(seek, len(data)):
    raise SystemExit("background before partition was modified")
end = seek + count
if len(data) < end or data[end:] != b"\xaa" * (len(data) - end):
    raise SystemExit("background after partition was modified")
PY
}

src="$tmp/src.bin"
python3 - "$src" <<'PY'
import sys
block = bytes((i * 131 + 7) & 0xff for i in range(1024 * 1024))
with open(sys.argv[1], "wb") as f:
    f.write(block)
    f.write(block)
PY
[ "$(stat -c %s "$src")" -eq $((2 * 1024 * 1024)) ] || fail "fixture payload size"

# 1) Default buffered path (CORBIAN_MEDIA_DIRECT unset).
raw_default="$tmp/raw-default.img"
make_raw_aa "$raw_default" $((4 * 1024 * 1024))
( unset CORBIAN_MEDIA_DIRECT; copy_to_disk "$src" "$raw_default" 1 )
check_region "$src" "$raw_default" 1 2
check_aa_outside "$raw_default" 1 2

# 2) Simulated dd rejecting O_DIRECT with EINVAL via restricted PATH wrapper.
real_dd="$(command -v dd)"
case "$real_dd" in
  /*) ;;
  *) real_dd="$(cd "$(dirname "$real_dd")" && pwd)/$(basename "$real_dd")" ;;
esac
fakebin="$tmp/fakebin"
dd_log="$tmp/dd.log"
mkdir -p "$fakebin"
cat > "$fakebin/dd" <<WRAP
#!/usr/bin/env bash
printf '%s\n' "\$*" >> "$dd_log"
for arg in "\$@"; do
  case "\$arg" in
    iflag=*direct*|oflag=*direct*)
      echo "dd: simulated O_DIRECT EINVAL" >&2
      exit 1 ;;
  esac
done
exec "$real_dd" "\$@"
WRAP
chmod +x "$fakebin/dd"

# 2a) Default path still uses buffered dd through the wrapper.
raw_wrap="$tmp/raw-wrapper-default.img"
make_raw_aa "$raw_wrap" $((4 * 1024 * 1024))
: > "$dd_log"
( unset CORBIAN_MEDIA_DIRECT; PATH="$fakebin:$PATH" copy_to_disk "$src" "$raw_wrap" 1 )
if grep -Eq 'iflag=[^ ]*direct|oflag=[^ ]*direct' "$dd_log"; then
  fail "default copy_to_disk requested direct I/O"
fi
[ "$(wc -l < "$dd_log")" -eq 1 ] || fail "default copy_to_disk dd call count"
check_region "$src" "$raw_wrap" 1 2
check_aa_outside "$raw_wrap" 1 2

# 2b) Explicit direct mode must fail closed (no buffered fallback, no retry).
raw_sim="$tmp/raw-wrapper-direct.img"
make_raw_aa "$raw_sim" $((4 * 1024 * 1024))
: > "$dd_log"
if ( PATH="$fakebin:$PATH" CORBIAN_MEDIA_DIRECT=1 copy_to_disk "$src" "$raw_sim" 1 ) 2>"$tmp/direct-sim.err"; then
  fail "CORBIAN_MEDIA_DIRECT=1 silently fell back after simulated O_DIRECT EINVAL"
fi
grep -q 'iflag=direct' "$dd_log" || fail "direct mode did not pass iflag=direct"
grep -q 'oflag=direct' "$dd_log" || fail "direct mode did not pass oflag=direct"
[ "$(wc -l < "$dd_log")" -eq 1 ] || fail "direct mode retried or fell back to buffered dd"
grep -q 'simulated O_DIRECT EINVAL' "$tmp/direct-sim.err" || fail "missing dd EINVAL diagnostic"
check_aa_outside "$raw_sim" 1 2

# 3) Real filesystem probes (ext4 /tmp and tmpfs /dev/shm when available).
probe_direct_fs() {
  local label="$1" raw="$2" err="$3"
  make_raw_aa "$raw" $((4 * 1024 * 1024))
  if ( CORBIAN_MEDIA_DIRECT=1 copy_to_disk "$src" "$raw" 1 ) 2>"$err"; then
    check_region "$src" "$raw" 1 2
    check_aa_outside "$raw" 1 2
    echo "test-media-io: direct mode on $label succeeded (O_DIRECT supported)"
  else
    [ -s "$err" ] || fail "direct copy failed silently on $label"
    if dd if="$raw" bs=1M skip=1 count=2 status=none | cmp -s - "$src"; then
      fail "direct mode failed on $label but buffered fallback wrote the payload"
    fi
    echo "test-media-io: direct mode on $label rejected (fail-closed)"
  fi
}
fs_tmp="$(stat -f -c %T "$tmp" 2>/dev/null || echo unknown)"
probe_direct_fs "$fs_tmp ($tmp)" "$tmp/raw-direct-fs.img" "$tmp/direct-fs.err"

if [ -d /dev/shm ] && [ -w /dev/shm ] && [ "$(stat -f -c %T /dev/shm 2>/dev/null || true)" = tmpfs ]; then
  shm_dir="$(mktemp -d /dev/shm/corbian-media-io.XXXXXX)"
  raw_shm_default="$shm_dir/raw-default.img"
  make_raw_aa "$raw_shm_default" $((4 * 1024 * 1024))
  ( unset CORBIAN_MEDIA_DIRECT; copy_to_disk "$src" "$raw_shm_default" 1 )
  check_region "$src" "$raw_shm_default" 1 2
  probe_direct_fs "tmpfs (/dev/shm)" "$shm_dir/raw-direct.img" "$shm_dir/direct.err"
else
  echo "test-media-io: /dev/shm tmpfs not available; skipping real tmpfs probe"
fi

# 4) verify_partition_sha: matching region succeeds, mismatch aborts.
raw_verify="$tmp/raw-verify.img"
make_raw_aa "$raw_verify" $((4 * 1024 * 1024))
( unset CORBIAN_MEDIA_DIRECT; copy_to_disk "$src" "$raw_verify" 1 )
verify_partition_sha "$src" "$raw_verify" 1 2 || fail "matching partition verification failed"

# 4a) Hash mismatch: flip one byte inside the copied ext4-style region.
raw_bad="$tmp/raw-hash-bad.img"
cp "$raw_verify" "$raw_bad"
python3 - "$raw_bad" $((1024 * 1024 + 4321)) <<'PY'
import sys
path, pos = sys.argv[1], int(sys.argv[2])
with open(path, "r+b") as f:
    f.seek(pos)
    b = f.read(1)
    f.seek(pos)
    f.write(bytes([b[0] ^ 0x01]))
PY
if ( verify_partition_sha "$src" "$raw_bad" 1 2 ) 2>"$tmp/hash-bad.err"; then
  fail "verify_partition_sha accepted a corrupted partition"
fi
grep -q 'media read-back SHA-256 mismatch' "$tmp/hash-bad.err" || fail "missing hash mismatch diagnostic"
python3 - "$raw_bad" $((1024 * 1024 + 4321)) <<'PY'
import sys
data = open(sys.argv[1], "rb").read()
want = ((4321 * 131 + 7) & 0xff) ^ 0x01
if data[int(sys.argv[2])] != want:
    raise SystemExit("corrupted byte was repaired/changed after failed verify")
PY

# 4b) Length mismatch: truncated raw image (region shorter than expected).
raw_short="$tmp/raw-length-bad.img"
cp "$raw_verify" "$raw_short"
truncate -s $((2 * 1024 * 1024)) "$raw_short"
if ( verify_partition_sha "$src" "$raw_short" 1 2 ) 2>"$tmp/len-bad.err"; then
  fail "verify_partition_sha accepted a truncated raw image"
fi
grep -Eq 'media read-back SHA-256 mismatch|dd:|truncated' "$tmp/len-bad.err" || fail "missing length mismatch diagnostic"

# 4c) Source length mismatch (source shorter than declared partition count).
src_short="$tmp/src-short.bin"
head -c $((1024 * 1024)) "$src" > "$src_short"
if ( verify_partition_sha "$src_short" "$raw_verify" 1 2 ) 2>"$tmp/src-len-bad.err"; then
  fail "verify_partition_sha accepted a short source for a larger partition"
fi
grep -q 'media read-back SHA-256 mismatch' "$tmp/src-len-bad.err" || fail "missing source length mismatch diagnostic"

echo "test-media-io: OK"
