#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d "${TMPDIR:-/tmp}/corbian-initramfs-test.XXXXXX")"; trap 'rm -rf "$tmp"' EXIT
BB="${CORBIAN_TEST_BUSYBOX:-$(command -v busybox)}"
[ -f "$BB" ] || { echo "busybox not found" >&2; exit 1; }
INIT="$ROOT/boot/initramfs-init"

check_uinitrd() {
  local image="$1" busybox="$2" init="$3"
  python3 - "$image" "$busybox" "$init" <<'PY'
import gzip, sys
image, busybox, init_src = sys.argv[1:4]
raw = open(image, 'rb').read()
if raw[:4] != b'\x27\x05\x19\x56':
    raise SystemExit('bad legacy uImage magic')
cpio = gzip.decompress(raw[64:])
i = 0
entries = {}
while True:
    if cpio[i:i+6] != b'070701':
        raise SystemExit('bad cpio header')
    fields = [int(cpio[i+6+8*j:i+6+8*(j+1)], 16) for j in range(13)]
    namesize, filesize = fields[11], fields[6]
    i += 110
    name = cpio[i:i+namesize-1].decode()
    i += namesize
    i = (i + 3) & ~3
    data = cpio[i:i+filesize]
    i += filesize
    i = (i + 3) & ~3
    if name == 'TRAILER!!!':
        break
    entries[name] = data
for need in ('dev', 'proc', 'sys', 'newroot', 'bin', 'init', 'bin/busybox'):
    if need not in entries:
        raise SystemExit('uInitrd missing entry: ' + need)
if entries['bin/busybox'] != open(busybox, 'rb').read():
    raise SystemExit('uInitrd busybox differs from input')
init = open(init_src, 'rb').read()
if entries['init'] != init:
    raise SystemExit('uInitrd init differs from boot/initramfs-init')
if b'/bin/busybox findfs' not in init:
    raise SystemExit('init does not use busybox findfs')
if b'blkid' in init:
    raise SystemExit('init still references blkid')
if b'/proc/cmdline' not in init or b'read -r cmdline < /proc/cmdline' not in init:
    raise SystemExit('init does not read /proc/cmdline via shell read')
if b'/sbin/init' not in init:
    raise SystemExit('init does not hand over to /sbin/init')
PY
}

bash "$ROOT/scripts/build-initramfs.sh" --busybox "$BB" --init "$INIT" --out-uinitrd "$tmp/a" >/dev/null
bash "$ROOT/scripts/build-initramfs.sh" --busybox "$BB" --init "$INIT" --out-uinitrd "$tmp/b" >/dev/null
cmp "$tmp/a" "$tmp/b"
check_uinitrd "$tmp/a" "$BB" "$INIT"
"$BB" sh -n "$INIT"
a="$(sha256sum "$tmp/a" | awk '{print $1}')"

# Optional deeper regression with the real target RISC-V busybox and a
# finished uInitrd. Skipped in generic CI; run locally against build outputs.
RB="${CORBIAN_RISCV_BUSYBOX:-}"
if [ -n "$RB" ] && [ -f "$RB" ] && "$RB" true >/dev/null 2>&1; then
  "$RB" --list > "$tmp/r-applets"
  grep -qx findfs "$tmp/r-applets" || { echo "target busybox lacks findfs" >&2; exit 1; }
  "$RB" sh -n "$INIT"
  bash "$ROOT/scripts/build-initramfs.sh" --busybox "$RB" --init "$INIT" --out-uinitrd "$tmp/r" >/dev/null
  check_uinitrd "$tmp/r" "$RB" "$INIT"
  if command -v unshare >/dev/null 2>&1 && unshare -Ur true 2>/dev/null; then
    for tcase in missing malformed unknown; do
      sb="$tmp/sb-$tcase"
      mkdir -p "$sb/bin" "$sb/proc" "$sb/sys" "$sb/dev" "$sb/newroot"
      cp "$RB" "$sb/bin/busybox"
      cp "$INIT" "$sb/init"
      chmod 0755 "$sb/bin/busybox" "$sb/init"
      case "$tcase" in
        missing) printf 'console=ttyS0\n' > "$sb/proc/cmdline" ;;
        malformed) printf 'root=UUID=not-a-uuid\n' > "$sb/proc/cmdline" ;;
        unknown) printf 'root=UUID=deadbeef-0000-4000-8000-000000000000\n' > "$sb/proc/cmdline" ;;
      esac
      CHROOT="$(command -v chroot || true)"
      [ -n "$CHROOT" ] || CHROOT=/usr/sbin/chroot
      set +e
      out="$(timeout 60 unshare -Urm "$CHROOT" "$sb" /init < /dev/null 2>&1)"
      rc=$?
      set -e
      case "$tcase" in
        missing) echo "$out" | grep -q 'root= missing' ;;
        malformed) echo "$out" | grep -q 'malformed root UUID' ;;
        unknown) echo "$out" | grep -q 'root filesystem not found' ;;
      esac || { echo "initramfs failure test '$tcase' failed (rc=$rc): $out" >&2; exit 1; }
    done
  fi
fi
FU="${CORBIAN_FINISHED_UINITRD:-}"
if [ -n "$FU" ] && [ -f "$FU" ]; then
  [ -n "$RB" ] && [ -f "$RB" ] || { echo "CORBIAN_RISCV_BUSYBOX required for finished uInitrd" >&2; exit 1; }
  check_uinitrd "$FU" "$RB" "$INIT"
fi
echo "test-initramfs: OK ($a)"
