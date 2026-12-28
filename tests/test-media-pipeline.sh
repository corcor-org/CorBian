#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
# Offline end-to-end test of scripts/build-media.sh with a minimal fixture rootfs.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d "${TMPDIR:-/tmp}/corbian-media-test.XXXXXX")"; trap 'rm -rf "$tmp"' EXIT
r="$tmp/root"
mkdir -p "$r/boot/dtb/sophgo" "$r/boot/overlay-user" "$r/etc" "$r/usr/bin" "$r/var/lib/corbian"
cp "$ROOT/boot/boot.cmd" "$r/boot/boot.cmd"
cp "$ROOT/boot/corbian.env.template" "$r/boot/corbian.env"
printf 'script\n' > "$r/boot/boot.scr"
printf 'fixture-kernel\n' > "$r/boot/Image"
printf 'fixture-initrd\n' > "$r/boot/uInitrd"
printf 'fixture-dtb\n' > "$r/boot/dtb/sophgo/sg2000-milkv-duo-s.dtb"
printf 'fixture-overlay\n' > "$r/boot/overlay-user/corbian-c906l.dtbo"
printf 'root:x:0:0:root:/root:/bin/sh\n' > "$r/etc/passwd"
printf 'status=pending\nboot_id_before=image-build\n' > "$r/var/lib/corbian/boot-pending"
tar --numeric-owner -C "$r" -cf "$tmp/rootfs.tar" .
OUT="$tmp/out"
CORBIAN_BUILD_LABEL=test-fixture bash "$ROOT/scripts/build-media.sh" --rootfs "$tmp/rootfs.tar" --out-dir "$OUT" > "$tmp/build.log"
[ -s "$OUT/CorBian-DuoS-riscv64-sd.img.xz" ]
[ -s "$OUT/CorBian-DuoS-riscv64-emmc-usb.zip" ]
[ -s "$OUT/CorBian-DuoS-riscv64-build-manifest.json" ]
(cd "$OUT" && sha256sum -c SHA256SUMS >/dev/null)
xz -t "$OUT/CorBian-DuoS-riscv64-sd.img.xz"
python3 - "$OUT/CorBian-DuoS-riscv64-emmc-usb.zip" "$tmp/zip" <<'PY'
import sys, zipfile
z=zipfile.ZipFile(sys.argv[1]); names=set(z.namelist())
need={'fip.bin','armbian.emmc','partition_emmc.xml','README.txt','SHA256SUMS'}
if names != need:
    raise SystemExit('zip names mismatch: %r' % sorted(names))
z.extractall(sys.argv[2])
PY
grep -q '<partition label="ROOTFS" size_in_kb="1573888" file="armbian.emmc" />' "$tmp/zip/partition_emmc.xml"
python3 "$ROOT/scripts/corbian-cimg.py" verify --file "$tmp/zip/armbian.emmc" --label ROOTFS --raw-out "$tmp/emmc.img" >/dev/null
python3 "$ROOT/scripts/corbian-fip.py" verify --file "$tmp/zip/fip.bin" --blcp "$ROOT/assets/fip/cvirtos-heartbeat.bin" --medium emmc >/dev/null
xz -dc "$OUT/CorBian-DuoS-riscv64-sd.img.xz" > "$tmp/sd.img"
dd if="$tmp/sd.img" of="$tmp/root.ext4" bs=512 skip=526336 count=2621440 status=none
/sbin/debugfs -R 'stat /etc/passwd' "$tmp/root.ext4" 2>/dev/null | grep -q 'User: *0 *Group: *0' || { echo 'FAIL: ext4 ownership not root' >&2; exit 1; }
/sbin/sfdisk -d "$tmp/sd.img" > "$tmp/sd.sfdisk"
grep -q 'start= *2048, size= *524288, type=c, bootable' "$tmp/sd.sfdisk"
grep -q 'start= *526336, size= *2621440, type=83' "$tmp/sd.sfdisk"
mdir -i "$tmp/sd.img@@1048576" ::/fip.bin >/dev/null
mdir -i "$tmp/sd.img@@1048576" ::/corbian.env >/dev/null
mdir -i "$tmp/sd.img@@1048576" ::/boot.scr >/dev/null
mdir -i "$tmp/sd.img@@1048576" ::/overlay-user/corbian-c906l.dtbo >/dev/null
if mdir -i "$tmp/sd.img@@1048576" ::/fip-emmc.bin >/dev/null 2>&1; then echo 'FAIL: eMMC FIP on SD image' >&2; exit 1; fi
mcopy -i "$tmp/sd.img@@1048576" ::/fip.bin "$tmp/sd-fip.bin"
python3 "$ROOT/scripts/corbian-fip.py" verify --file "$tmp/sd-fip.bin" --blcp "$ROOT/assets/fip/cvirtos-heartbeat.bin" --medium sd >/dev/null
echo "test-media-pipeline: OK"
