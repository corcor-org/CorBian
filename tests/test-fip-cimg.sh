#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
FIP="$ROOT/scripts/corbian-fip.py"
BLCP="$ROOT/assets/fip/cvirtos-heartbeat.bin"
python3 "$FIP" build --template "$ROOT/assets/fip/sd-template.bin" --blcp "$BLCP" --out "$tmp/sd.bin" >/dev/null
python3 "$FIP" verify --file "$tmp/sd.bin" --blcp "$BLCP" --medium sd >/dev/null
python3 "$FIP" build --template "$ROOT/assets/fip/emmc-template.bin" --blcp "$BLCP" --out "$tmp/emmc.bin" >/dev/null
python3 "$FIP" verify --file "$tmp/emmc.bin" --blcp "$BLCP" --medium emmc >/dev/null
if python3 "$FIP" verify --file "$tmp/sd.bin" --blcp "$BLCP" --medium emmc >/dev/null 2>&1; then
  echo "FAIL: SD FIP accepted as eMMC" >&2; exit 1
fi
python3 - "$tmp/emmc.bin" "$tmp/emmc-bad.bin" "$BLCP" <<'PY'
import sys
d=bytearray(open(sys.argv[1],'rb').read())
b=open(sys.argv[3],'rb').read()
i=d.find(b)
if i < 0:
    raise SystemExit('BLCP2 payload missing in FIP')
d[i+64] ^= 0xff
open(sys.argv[2],'wb').write(d)
PY
if python3 "$FIP" verify --file "$tmp/emmc-bad.bin" --blcp "$BLCP" --medium emmc >/dev/null 2>&1; then
  echo "FAIL: corrupted BLCP accepted" >&2; exit 1
fi
CIMG="$ROOT/scripts/corbian-cimg.py"
head -c $((17*1024*1024)) /dev/zero | tr '\0' 'A' > "$tmp/raw.img"
python3 "$CIMG" pack --input "$tmp/raw.img" --output "$tmp/raw.cimg" --label ROOTFS >/dev/null
python3 "$CIMG" verify --file "$tmp/raw.cimg" --label ROOTFS --raw-out "$tmp/out.img" >/dev/null
cmp "$tmp/raw.img" "$tmp/out.img"
python3 - "$tmp/raw.cimg" "$tmp/bad.cimg" <<'PY'
import sys
d=bytearray(open(sys.argv[1],'rb').read())
d[64+64+100] ^= 0x01
open(sys.argv[2],'wb').write(d)
PY
if python3 "$CIMG" verify --file "$tmp/bad.cimg" --label ROOTFS >/dev/null 2>&1; then
  echo "FAIL: CIMG CRC corruption accepted" >&2; exit 1
fi

# Large-file streaming regression (>1 GiB)
truncate -s $((1024*1024*1024 + 1)) "$tmp/large.raw"
python3 "$CIMG" pack --input "$tmp/large.raw" --output "$tmp/large.cimg" --label ROOTFS >/dev/null
python3 "$CIMG" verify --file "$tmp/large.cimg" --label ROOTFS > "$tmp/large.json"
[ "$(stat -c %s "$tmp/large.cimg")" -eq $((1024*1024*1024 + 1 + 65*64 + 64)) ]
python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert d["image_size"]==1024*1024*1024+1 and d["chunk_count"]==65' "$tmp/large.json"
echo "test-fip-cimg: OK"
