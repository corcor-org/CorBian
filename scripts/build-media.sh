#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
# Build the two CorBian installation media from one shared rootfs:
#   SD direct boot image (xz) and USB->eMMC CIMG package (zip).
# Media-specific root UUIDs, boot files, FIPs and containers are assigned only
# in this final stage. Run twice from clean work dirs to compare hashes.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [ "${CORBIAN_MEDIA_UNDER_FAKEROOT:-0}" != "1" ]; then
  exec env CORBIAN_MEDIA_UNDER_FAKEROOT=1 fakeroot -- bash "$0" "$@"
fi
export LC_ALL=C TZ=UTC
OUT_DIR=""; ROOTFS=""
while [ $# -gt 0 ]; do
  case "$1" in
    --rootfs) ROOTFS="$2"; shift 2 ;;
    --out-dir) OUT_DIR="$2"; shift 2 ;;
    *) echo "usage: $0 --rootfs ROOTFS.tar[.gz] --out-dir DIR" >&2; exit 2 ;;
  esac
done
[ -n "$ROOTFS" ] && [ -s "$ROOTFS" ] || { echo "missing --rootfs" >&2; exit 2; }
[ -n "$OUT_DIR" ] || { echo "missing --out-dir" >&2; exit 2; }
SDE="$(tr -d '[:space:]' < "$ROOT/packaging/SOURCE_DATE_EPOCH")"
export SOURCE_DATE_EPOCH="$SDE" E2FSPROGS_FAKE_TIME="$SDE"
KVER="${CORBIAN_KERNEL_KVER:-7.3.10-corevo-xtheadvector-exp}"
PKGVER="${CORBIAN_KERNEL_PKGVER:-1.0.0~exp2}"
LABEL="${CORBIAN_BUILD_LABEL:-test}"
BOOT_MIB=256
ROOT_MIB=1280
P1_START_SECT=2048          # 1 MiB
P1_SECT=$((BOOT_MIB * 2048)) # 256 MiB
P2_START_SECT=$((P1_START_SECT + P1_SECT))
P2_SECT=$((ROOT_MIB * 2048))
TOTAL_BYTES=$(((P2_START_SECT + P2_SECT) * 512))
TOTAL_KB=$((TOTAL_BYTES / 1024))

if [ "${KVER#*-xtheadvector-}" != "$KVER" ]; then CHANNEL=experimental; else CHANNEL=stable; fi
mkdir -p "$OUT_DIR"
WORK="$(mktemp -d /tmp/media-work.XXXXXX)"
trap 'rm -rf "$WORK"' EXIT
FIP_SD="$WORK/fip-sd.bin"
FIP_EMMC="$WORK/fip-emmc.bin"
python3 "$ROOT/scripts/corbian-fip.py" build --template "$ROOT/assets/fip/sd-template.bin" \
  --blcp "$ROOT/assets/fip/cvirtos-heartbeat.bin" --runaddr 0x9fe00000 --out "$FIP_SD" >/dev/null
python3 "$ROOT/scripts/corbian-fip.py" verify --file "$FIP_SD" \
  --blcp "$ROOT/assets/fip/cvirtos-heartbeat.bin" --medium sd >/dev/null
python3 "$ROOT/scripts/corbian-fip.py" build --template "$ROOT/assets/fip/emmc-template.bin" \
  --blcp "$ROOT/assets/fip/cvirtos-heartbeat.bin" --runaddr 0x9fe00000 --out "$FIP_EMMC" >/dev/null
python3 "$ROOT/scripts/corbian-fip.py" verify --file "$FIP_EMMC" \
  --blcp "$ROOT/assets/fip/cvirtos-heartbeat.bin" --medium emmc >/dev/null

extract_rootfs() {
  local dst="$1"
  mkdir -p "$dst"
  case "$ROOTFS" in
    *.gz) tar --numeric-owner -xzf "$ROOTFS" -C "$dst" ;;
    *) tar --numeric-owner -xf "$ROOTFS" -C "$dst" ;;
  esac
  # Canonicalise ownership and timestamps inside the fakeroot session.
  chown -R 0:0 "$dst"
  find "$dst" -exec touch -h -d "@$SDE" {} +
}

build_medium() {
  local medium="$1" root_uuid="$2" fat_id="$3" disk_id="$4" fip="$5"
  local mwork="$WORK/$medium"
  mkdir -p "$mwork/root" "$mwork/fat"
  extract_rootfs "$mwork/root"
  local r="$mwork/root"
  # Per-media boot configuration and fstab.
  sed -i "s|^rootdev=.*|rootdev=UUID=$root_uuid|" "$r/boot/corbian.env"
  grep -q '^overlays=corbian-c906l' "$r/boot/corbian.env"
  local fat_fmt
  fat_fmt="$(printf '%04X-%04X' $((fat_id >> 16)) $((fat_id & 0xffff)))"
  cat > "$r/etc/fstab" <<FSTAB
# CorBian ${medium} media
UUID=$root_uuid / ext4 defaults,noatime 0 1
UUID=$fat_fmt /boot vfat defaults,umask=0077 0 2
FSTAB
  mkdir -p "$r/etc/corbian"
  cat > "$r/etc/corbian/image-medium" <<MED
medium=$medium
root_uuid=$root_uuid
boot_fat_uuid=$fat_fmt
fip_medium=$medium
MED
  # Boot payload for the FAT16 partition.
  mkdir -p "$mwork/fat/dtb/sophgo" "$mwork/fat/overlay-user"
  cp "$r/boot/boot.cmd" "$r/boot/boot.scr" "$r/boot/corbian.env" "$r/boot/Image" "$r/boot/uInitrd" "$mwork/fat/"
  cp "$r/boot/dtb/sophgo/sg2000-milkv-duo-s.dtb" "$mwork/fat/dtb/sophgo/"
  cp "$r/boot/overlay-user/corbian-c906l.dtbo" "$mwork/fat/overlay-user/"
  cp "$fip" "$mwork/fat/fip.bin"
  printf '%s\n' "$medium" > "$mwork/fat/sophgo-storage.txt"
  find "$mwork/fat" -exec touch -h -d "@$SDE" {} +
  # The ext4 root never contains the separate FAT /boot payload.
  find "$r/boot" -mindepth 1 -delete
  chmod 0755 "$r/boot"
  touch -h -d "@$SDE" "$r/boot"
  find "$r" -exec touch -h -d "@$SDE" {} +

  local fat="$mwork/boot.fat" ext4="$mwork/root.ext4" raw="$mwork/disk.img"
  truncate -s $((BOOT_MIB * 1024 * 1024)) "$fat"
  /sbin/mkfs.vfat --invariant -F 16 -n CORBIANBOOT -i "$fat_id" "$fat" >/dev/null
  (cd "$mwork/fat" && mcopy -s -m -i "$fat" boot.cmd boot.scr corbian.env Image uInitrd fip.bin \
      sophgo-storage.txt dtb overlay-user ::/)
  truncate -s $((ROOT_MIB * 1024 * 1024)) "$ext4"
  /sbin/mke2fs -q -t ext4 -b 4096 -m 0 -I 256 -U "$root_uuid" \
    -E "hash_seed=$root_uuid,lazy_itable_init=0,lazy_journal_init=0,nodiscard" \
    -d "$r" -F "$ext4"
  /sbin/e2fsck -fn "$ext4" >/dev/null
  truncate -s "$TOTAL_BYTES" "$raw"
  printf 'label: dos\nlabel-id: %s\nunit: sectors\nstart=%d, size=%d, type=c, bootable\nstart=%d, size=%d, type=83\n' \
    "$disk_id" "$P1_START_SECT" "$P1_SECT" "$P2_START_SECT" "$P2_SECT" \
    | /sbin/sfdisk --no-reread -q "$raw" >/dev/null
  dd if="$fat" of="$raw" bs=1M seek=1 conv=notrunc status=none
  dd if="$ext4" of="$raw" bs=512 seek="$P2_START_SECT" conv=notrunc status=none
  printf '%s %s %s %s %s\n' "$medium" "$root_uuid" "$fat_fmt" "$disk_id" "$fip" > "$mwork/meta.txt"
}

build_medium sd   c0b1a001-0000-4000-8000-000000000001 0x43423031 0x43423031 "$FIP_SD"
build_medium emmc c0b1a002-0000-4000-8000-000000000002 0x43423032 0x43423032 "$FIP_EMMC"

SD_RAW="$WORK/sd/disk.img"
EM_RAW="$WORK/emmc/disk.img"
# SD deliverable: deterministic xz of the complete disk image.
xz -T2 -6 -c "$SD_RAW" > "$OUT_DIR/CorBian-DuoS-riscv64-sd.img.xz"
# eMMC deliverable: USB package for CviUsbDownload/CviBurn with eMMC FIP.
EM_CIMG="$WORK/emmc/armbian.emmc"
python3 "$ROOT/scripts/corbian-cimg.py" pack --input "$EM_RAW" --output "$EM_CIMG" \
  --label ROOTFS --offset 0 >/dev/null
python3 "$ROOT/scripts/corbian-cimg.py" verify --file "$EM_CIMG" --label ROOTFS \
  --raw-out "$WORK/emmc/extracted.img" >/dev/null
cmp "$EM_RAW" "$WORK/emmc/extracted.img"
mkdir -p "$WORK/zip"
cp "$FIP_EMMC" "$WORK/zip/fip.bin"
cp "$EM_CIMG" "$WORK/zip/armbian.emmc"
cat > "$WORK/zip/partition_emmc.xml" <<XML
<physical_partition type="emmc">
	<partition label="ROOTFS" size_in_kb="$TOTAL_KB" file="armbian.emmc" />
</physical_partition>
XML
cat > "$WORK/zip/README.txt" <<'TXT'
CorBian OS for Milk-V Duo S (SG2000 RISC-V 64) - USB to eMMC test build
=======================================================================
Contents:
  fip.bin             eMMC bootloader FIP including the C906L heartbeat RTOS
  armbian.emmc        CIMG container with the complete CorBian disk image
                      (whole-device image: MBR, FAT16 boot, ext4 root)
  partition_emmc.xml  partition description for CviUsbDownload/CviBurn
  SHA256SUMS          checksums of the files above

Requirements:
  - A Windows PC with the CviUsbDownload/CviBurn tool installed separately
    (the vendor tool is not bundled here).
  - An empty Milk-V Duo S eMMC target connected through the USB boot ROM
    interface (USB-C data port, boot ROM mode); do not insert a microSD
    card during the USB installation.
  - Verify SHA256SUMS before flashing.

Windows procedure:
  1. Verify the checksums: certutil -hashfile <file> SHA256
     (compare with SHA256SUMS).
  2. Put fip.bin, armbian.emmc and partition_emmc.xml in one folder.
  3. Run the CviBurn/CviUsbDownload tool and select partition_emmc.xml.
     Run a dry-run/device detection check first and confirm the target is
     the SG2000/CV181x boot ROM device (VID 3346 PID 1000) at the expected
     USB port.
  4. Start the flash. Do not unplug USB or power until the tool reports
     success (exit code 0).
  5. Power off, disconnect USB, remove any microSD card and power on. The
     board boots from eMMC (MBR/FAT16 boot + ext4 root) including C906L.

Recovery:
  - The eMMC can be reflashed with the same package from an empty eMMC.
  - Keep the board's existing SD card out while flashing; for rollback use
    a previously tested CorBian SD image or the documented recovery image.

Notes:
  - The payload name armbian.emmc and the ROOTFS label are kept because the
    vendor loader/CviBurn expects them; the contents are CorBian OS.
  - No boot0/boot1 raw write is performed manually by the user; the boot
    ROM/tool and loader handle the hardware boot partition.
  - This is an unsigned test build; do not publish or redistribute it.
TXT
(cd "$WORK/zip" && sha256sum fip.bin armbian.emmc partition_emmc.xml README.txt > SHA256SUMS)
python3 - "$WORK/zip" "$OUT_DIR/CorBian-DuoS-riscv64-emmc-usb.zip" "$SDE" <<'PY'
import os, sys, zipfile
src, dst, sde = sys.argv[1], sys.argv[2], int(sys.argv[3])
import time
t = time.gmtime(sde)
dt = (t.tm_year, t.tm_mon, t.tm_mday, t.tm_hour, t.tm_min, t.tm_sec)
with zipfile.ZipFile(dst, 'w', compression=zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    for name in ['partition_emmc.xml', 'fip.bin', 'armbian.emmc', 'README.txt', 'SHA256SUMS']:
        zi = zipfile.ZipInfo(name, date_time=dt)
        zi.compress_type = zipfile.ZIP_DEFLATED
        zi.external_attr = 0o644 << 16
        with open(os.path.join(src, name), 'rb') as f:
            z.writestr(zi, f.read())
PY

sha_sd="$(sha256sum "$OUT_DIR/CorBian-DuoS-riscv64-sd.img.xz" | awk '{print $1}')"
sha_em="$(sha256sum "$OUT_DIR/CorBian-DuoS-riscv64-emmc-usb.zip" | awk '{print $1}')"
sd_raw_sha="$(sha256sum "$SD_RAW" | awk '{print $1}')"
em_raw_sha="$(sha256sum "$EM_RAW" | awk '{print $1}')"
sd_fip_sha="$(sha256sum "$FIP_SD" | awk '{print $1}')"
em_fip_sha="$(sha256sum "$FIP_EMMC" | awk '{print $1}')"
cimg_sha="$(sha256sum "$EM_CIMG" | awk '{print $1}')"
xml_sha="$(sha256sum "$WORK/zip/partition_emmc.xml" | awk '{print $1}')"
rootfs_sha="$(sha256sum "$ROOTFS" | awk '{print $1}')"
cimg_chunks="$(python3 - "$EM_CIMG" <<'PY'
import struct,sys
d=open(sys.argv[1],'rb').read(64)
print(struct.unpack_from('<I',d,12)[0])
PY
)"
python3 - "$OUT_DIR/CorBian-DuoS-riscv64-build-manifest.json" <<PY
import json,sys
m={
 "format":"corbian-media-build-v1",
 "test_build":True if "$LABEL" == "test-internal" else ("$LABEL".startswith("test")),
 "build_label":"$LABEL",
 "source_date_epoch":int("$SDE"),
 "kernel":"$KVER",
 "kernel_package_version":"$PKGVER",
 "kernel_channel":"$CHANNEL",
 "rootfs_tar_sha256":"$rootfs_sha",
 "artifacts":{
   "CorBian-DuoS-riscv64-sd.img.xz":{
     "sha256":"$sha_sd","size":__import__('os').path.getsize("$OUT_DIR/CorBian-DuoS-riscv64-sd.img.xz"),
     "raw_sha256":"$sd_raw_sha","raw_size":$TOTAL_BYTES,
     "root_uuid":"c0b1a001-0000-4000-8000-000000000001","boot_fat_uuid":"4342-3031",
     "disk_id":"0x43423031","fip_medium":"sd","fip_sha256":"$sd_fip_sha"
   },
   "CorBian-DuoS-riscv64-emmc-usb.zip":{
     "sha256":"$sha_em","size":__import__('os').path.getsize("$OUT_DIR/CorBian-DuoS-riscv64-emmc-usb.zip"),
     "raw_sha256":"$em_raw_sha","raw_size":$TOTAL_BYTES,
     "root_uuid":"c0b1a002-0000-4000-8000-000000000002","boot_fat_uuid":"4342-3032",
     "disk_id":"0x43423032","fip_medium":"emmc","fip_sha256":"$em_fip_sha",
     "cimg_sha256":"$cimg_sha","cimg_chunks":$cimg_chunks,
     "partition_xml_sha256":"$xml_sha","payload_name":"armbian.emmc","cimg_label":"ROOTFS"
   }
 },
 "tools":{"fip_builder":"scripts/corbian-fip.py","cimg":"scripts/corbian-cimg.py","rootfs":"scripts/build-rootfs.sh","initramfs":"scripts/build-initramfs.sh"}
}
open(sys.argv[1],'w').write(json.dumps(m,indent=2,sort_keys=True)+"\n")
PY
(cd "$OUT_DIR" && sha256sum "CorBian-DuoS-riscv64-sd.img.xz" "CorBian-DuoS-riscv64-emmc-usb.zip" \
   "CorBian-DuoS-riscv64-build-manifest.json" > SHA256SUMS)
echo "built media in $OUT_DIR"
(cd "$OUT_DIR" && cat SHA256SUMS)
