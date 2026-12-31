#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Build a deterministic minimal initramfs (busybox-static) and U-Boot uInitrd.
# The initramfs locates the root filesystem by UUID or device from /proc/cmdline
# and switches to /sbin/init; storage and ext4 are built into the CorBian kernel.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUSYBOX=""
INIT="$ROOT/boot/initramfs-init"
OUT=""
OUT_CPIO=""
while [ $# -gt 0 ]; do
  case "$1" in
    --busybox) BUSYBOX="$2"; shift 2 ;;
    --init) INIT="$2"; shift 2 ;;
    --out-uinitrd) OUT="$2"; shift 2 ;;
    --out-cpio) OUT_CPIO="$2"; shift 2 ;;
    *) echo "usage: $0 --busybox FILE [--init FILE] --out-uinitrd FILE [--out-cpio FILE]" >&2; exit 2 ;;
  esac
done
[ -f "$BUSYBOX" ] || { echo "busybox binary missing: $BUSYBOX" >&2; exit 1; }
[ -f "$INIT" ] || { echo "init script missing: $INIT" >&2; exit 1; }
[ -n "$OUT" ] || { echo "--out-uinitrd required" >&2; exit 2; }
SDE="${SOURCE_DATE_EPOCH:-}"
if [ -z "$SDE" ]; then
  if [ -s "$ROOT/packaging/SOURCE_DATE_EPOCH" ]; then SDE="$(tr -d '[:space:]' < "$ROOT/packaging/SOURCE_DATE_EPOCH")"; else SDE="$(git -C "$ROOT" log -1 --format=%ct)"; fi
fi
export SOURCE_DATE_EPOCH="$SDE"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
cpio_file="$tmp/initramfs.cpio"
python3 - "$BUSYBOX" "$INIT" "$cpio_file" "$SDE" <<'PY'
import os, sys, stat
busybox, init, out, sde = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4])
entries = []
def add(name, mode, data):
    entries.append((name, mode, data))
add('dev', stat.S_IFDIR | 0o755, b'')
add('proc', stat.S_IFDIR | 0o755, b'')
add('sys', stat.S_IFDIR | 0o755, b'')
add('newroot', stat.S_IFDIR | 0o755, b'')
add('bin', stat.S_IFDIR | 0o755, b'')
add('init', stat.S_IFREG | 0o755, open(init, 'rb').read())
add('bin/busybox', stat.S_IFREG | 0o755, open(busybox, 'rb').read())
entries.sort(key=lambda e: e[0])
buf = bytearray()
ino = 1
for name, mode, data in entries:
    nb = name.encode() + b'\0'
    hdr = b'070701' + b''.join(f'{x:08x}'.encode() for x in (
        ino, mode, 0, 0, 2 if stat.S_ISDIR(mode) else 1, sde, len(data), 0, 0, 0, 0, len(nb), 0))
    assert len(hdr) == 110
    buf += hdr + nb
    while len(buf) % 4: buf += b'\0'
    buf += data
    while len(buf) % 4: buf += b'\0'
    ino += 1
nb = b'TRAILER!!!\0'
buf += b'070701' + b''.join(f'{x:08x}'.encode() for x in (0, 0, 0, 0, 1, sde, 0, 0, 0, 0, 0, len(nb), 0)) + nb
while len(buf) % 4: buf += b'\0'
open(out, 'wb').write(buf)
PY
gzip -9n -c "$cpio_file" > "$tmp/initramfs.cpio.gz"
if [ -n "$OUT_CPIO" ]; then mkdir -p "$(dirname "$OUT_CPIO")"; cp "$tmp/initramfs.cpio.gz" "$OUT_CPIO"; fi
mkdir -p "$(dirname "$OUT")"
mkimage -q -A riscv -O linux -T ramdisk -C gzip -n uInitrd -d "$tmp/initramfs.cpio.gz" "$OUT"
mkimage -l "$OUT" | sed -n '1,2p'
echo "built: $OUT"
sha256sum "$OUT"
