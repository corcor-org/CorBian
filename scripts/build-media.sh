#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Build the two CorBian installation media from one shared rootfs:
#   SD direct boot image (xz) and USB->eMMC CIMG package (zip).
# Media-specific root UUIDs, boot files, FIPs and containers are assigned only
# in this final stage. Run twice from clean work dirs to compare hashes.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# Rootfs ownership and device nodes are metadata-preserved through fakeroot
# (tar --numeric-owner + mke2fs -d); large file I/O is independently
# verified and retried because the build host has shown sporadic single-byte
# read/write corruption. Large media I/O is buffered by default and verified by
# fsync + full length/SHA-256 read-back; O_DIRECT is explicit opt-in only
# (CORBIAN_MEDIA_DIRECT=1 for dd, CORBIAN_CIMG_DIRECT=1 for the CIMG helper).
# An explicitly requested direct mode fails closed: it never falls back to
# buffered I/O. Do not hide verification mismatches behind silent retries.
sha_file() { python3 "$ROOT/scripts/corbian-cimg.py" hash --file "$1"; }
drop_cache() {
  python3 - "$1" <<'DC'
import os, sys
fd = os.open(sys.argv[1], os.O_RDONLY)
try:
    os.posix_fadvise(fd, 0, 0, os.POSIX_FADV_DONTNEED)
finally:
    os.close(fd)
DC
}
sync_file() {
  python3 - "$1" <<'SY'
import os, sys
path = sys.argv[1]
fd = None
for flags in (os.O_RDWR, os.O_RDONLY):
    try:
        fd = os.open(path, flags)
        break
    except OSError:
        continue
if fd is None:
    raise SystemExit("cannot open for sync: " + path)
try:
    os.fsync(fd)
finally:
    os.close(fd)
SY
}
# Copy one file into the raw disk image at an offset in MiB. The portable default
# is buffered; CORBIAN_MEDIA_DIRECT=1 requests O_DIRECT explicitly and fails
# closed (no silent buffered fallback) if the filesystem rejects direct I/O.
copy_to_disk() {
  local src="$1" raw="$2" seek_mib="$3"
  if [ "${CORBIAN_MEDIA_DIRECT:-0}" = "1" ]; then
    dd if="$src" of="$raw" bs=1M seek="$seek_mib" conv=notrunc iflag=direct oflag=direct status=none
  else
    dd if="$src" of="$raw" bs=1M seek="$seek_mib" conv=notrunc status=none
  fi
}

# Full length + SHA-256 read-back of a partition region from the assembled raw
# image after fsync and page-cache eviction. Any mismatch aborts (no retry).
verify_partition_sha() {
  local src="$1" raw="$2" seek_mib="$3" count_mib="$4"
  local want got
  want="$(sha_file "$src")"
  got="$(dd if="$raw" bs=1M skip="$seek_mib" count="$count_mib" status=none | sha256sum | awk '{print $1}')"
  [ -n "$got" ] && [ "$got" = "$want" ] || {
    echo "media read-back SHA-256 mismatch for $src (want $want, got $got)" >&2
    exit 1
  }
}

main() {
  if [ "${CORBIAN_MEDIA_UNDER_FAKEROOT:-0}" != "1" ] && command -v fakeroot >/dev/null 2>&1; then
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
  WORK="$(mktemp -d "${TMPDIR:-/tmp}/corbian-media-work.XXXXXX")"
  trap 'rm -rf "$WORK"' EXIT

for tool in python3 tar gzip xz dd mcopy mdir; do
  command -v "$tool" >/dev/null || { echo "missing tool: $tool" >&2; exit 2; }
done
for tool in /usr/sbin/blkid /sbin/mkfs.vfat /sbin/fsck.vfat /sbin/mke2fs /sbin/e2fsck /sbin/sfdisk /sbin/debugfs; do
  [ -x "$tool" ] || { echo "missing tool: $tool" >&2; exit 2; }
done
if [ "${CORBIAN_MEDIA_UNDER_FAKEROOT:-0}" = "1" ]; then
  ROOT_MODE=fakeroot
elif unshare -Ur true 2>/dev/null; then
  ROOT_MODE=unshare
elif command -v fakeroot >/dev/null; then
  ROOT_MODE=fakeroot
else
  echo "need unshare -Ur or fakeroot to build a root-owned ext4 image" >&2; exit 2
fi
make_ext4() {
  local dir="$1" uuid="$2" out="$3"
  if [ "$ROOT_MODE" = unshare ]; then
    unshare -Ur -- /sbin/mke2fs -q -t ext4 -b 4096 -m 0 -I 256 -U "$uuid" \
      -E "hash_seed=$uuid,lazy_itable_init=0,lazy_journal_init=0,nodiscard" \
      -d "$dir" -F "$out"
  else
    /sbin/mke2fs -q -t ext4 -b 4096 -m 0 -I 256 -U "$uuid" \
      -E "hash_seed=$uuid,lazy_itable_init=0,lazy_journal_init=0,nodiscard" \
      -d "$dir" -F "$out"
  fi
}
FIP_SD="$WORK/fip-sd.bin"
FIP_EMMC="$WORK/fip-emmc.bin"
# Vendor FSBL + Armbian SD U-Boot/OpenSBI + CorBian heartbeat (issue #2,
# hardware validation pending). The Armbian-template FSBL does not start
# BLCP_2ND; use the vendor-FSBL hybrid SD FIP asset.
cp "$ROOT/assets/fip/fip-duos-sd-hybrid.bin" "$FIP_SD"
python3 "$ROOT/scripts/corbian-fip.py" verify --file "$FIP_SD" \
  --blcp "$ROOT/assets/fip/cvirtos-heartbeat.bin" --medium sd >/dev/null
# The Armbian-template FSBL does not start BLCP_2ND; use the validated hybrid
# eMMC FIP (vendor FSBL + Armbian U-Boot/OpenSBI + CorBian heartbeat) shipped
# by corbian-firmware-fip (see issue #1).
cp "$ROOT/packaging/corbian-firmware-fip/files/fip-duos-emmc.bin" "$FIP_EMMC"
python3 "$ROOT/scripts/corbian-fip.py" verify --file "$FIP_EMMC" \
  --blcp "$ROOT/assets/fip/cvirtos-heartbeat.bin" --medium emmc >/dev/null

extract_rootfs() {
  local dst="$1"
  mkdir -p "$dst"
  case "$ROOTFS" in
    *.gz) tar --numeric-owner -xzf "$ROOTFS" -C "$dst" ;;
    *) tar --numeric-owner -xf "$ROOTFS" -C "$dst" ;;
  esac
  # Keep the numeric ownership recorded in the rootfs tar (fakeroot records
  # chown calls from tar; a blanket chown would break guest users like corbian).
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
  grep -q '^overlays=.*corbian-c906l' "$r/boot/corbian.env"
  grep -q '^overlays=.*usb-device' "$r/boot/corbian.env"
  grep -q '^extraargs=cma=192M$' "$r/boot/corbian.env"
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
  chown 0:0 "$r/boot/corbian.env" "$r/etc/fstab" "$r/etc/corbian" \
    "$r/etc/corbian/image-medium"
  # Boot payload for the FAT16 partition.
  mkdir -p "$mwork/fat/dtb/sophgo" "$mwork/fat/overlay-user"
  cp "$r/boot/boot.cmd" "$r/boot/boot.scr" "$r/boot/corbian.env" "$r/boot/Image" "$r/boot/uInitrd" "$mwork/fat/"
  cp "$r/boot/dtb/sophgo/sg2000-milkv-duo-s.dtb" "$mwork/fat/dtb/sophgo/"
  if [ -d "$r/boot/dtb/sophgo/overlay" ]; then
    mkdir -p "$mwork/fat/dtb/sophgo/overlay"
    cp -a "$r/boot/dtb/sophgo/overlay/." "$mwork/fat/dtb/sophgo/overlay/"
  fi
  cp "$r/boot/overlay-user/corbian-c906l.dtbo" "$mwork/fat/overlay-user/"
  [ -f "$r/boot/overlay-user/usb-device.dtbo" ] && \
    cp "$r/boot/overlay-user/usb-device.dtbo" "$mwork/fat/overlay-user/"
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
  got_fat_uuid="$(/usr/sbin/blkid -p -o value -s UUID "$fat" 2>/dev/null || true)"
  [ "$got_fat_uuid" = "$fat_fmt" ] || {
    echo "FAT UUID mismatch: got '$got_fat_uuid', expected '$fat_fmt'" >&2; exit 1; }
  /sbin/fsck.vfat -n "$fat" >/dev/null
  truncate -s $((ROOT_MIB * 1024 * 1024)) "$ext4"
  make_ext4 "$r" "$root_uuid" "$ext4"
  /sbin/e2fsck -fn "$ext4" >/dev/null
  for f in /usr/sbin/fsck.vfat /usr/sbin/blkid \
           /usr/lib/systemd/systemd-udevd /usr/bin/udevadm \
           /usr/lib/udev/rules.d/60-persistent-storage.rules \
           /usr/lib/systemd/system/systemd-udevd.service \
           /usr/lib/systemd/system/systemd-udev-trigger.service \
           /usr/lib/systemd/system/systemd-udevd-control.socket \
           /usr/lib/systemd/system/systemd-udevd-kernel.socket \
           /usr/lib/systemd/system/sysinit.target.wants/systemd-udevd.service \
           /usr/lib/systemd/system/sysinit.target.wants/systemd-udev-trigger.service \
           /usr/lib/systemd/system/sockets.target.wants/systemd-udevd-control.socket \
           /usr/lib/systemd/system/sockets.target.wants/systemd-udevd-kernel.socket; do
    /sbin/debugfs -R "stat $f" "$ext4" 2>/dev/null | grep -q 'Inode:' || {
      echo "ext4 missing required boot dependency: $f" >&2; exit 1; }
  done
  ext4_fstab="$(/sbin/debugfs -R 'cat /etc/fstab' "$ext4" 2>/dev/null)"
  printf '%s\n' "$ext4_fstab" | grep -q "UUID=$root_uuid / ext4 defaults,noatime 0 1" || {
    echo "ext4 fstab root entry mismatch" >&2; exit 1; }
  printf '%s\n' "$ext4_fstab" | grep -q "UUID=$fat_fmt /boot vfat defaults,umask=0077 0 2" || {
    echo "ext4 fstab /boot entry mismatch" >&2; exit 1; }
  if printf '%s\n' "$ext4_fstab" | grep -q 'nofail'; then
    echo "ext4 fstab must not use nofail fallback" >&2; exit 1
  fi
  sync_file "$fat"
  sync_file "$ext4"
  corbian_ids="$(awk -F: '$1=="corbian"{print $3":"$4}' "$r/etc/passwd" 2>/dev/null || true)"
  if [ -n "$corbian_ids" ]; then
    got_ids="$(/sbin/debugfs -R 'stat /home/corbian' "$ext4" 2>/dev/null | awk '$1=="User:"{print $2":"$4}')"
    [ "$got_ids" = "$corbian_ids" ] || {
      echo "ext4 ownership mismatch for /home/corbian ($got_ids != $corbian_ids)" >&2; exit 1; }
    if [ -e "$r/home/corbian/.ssh/authorized_keys" ]; then
      got_ids="$(/sbin/debugfs -R 'stat /home/corbian/.ssh/authorized_keys' "$ext4" 2>/dev/null | awk '$1=="User:"{print $2":"$4}')"
      [ "$got_ids" = "$corbian_ids" ] || {
        echo "ext4 ownership mismatch for authorized_keys ($got_ids != $corbian_ids)" >&2; exit 1; }
    fi
  fi
  truncate -s "$TOTAL_BYTES" "$raw"
  printf 'label: dos\nlabel-id: %s\nunit: sectors\nstart=%d, size=%d, type=c, bootable\nstart=%d, size=%d, type=83\n' \
    "$disk_id" "$P1_START_SECT" "$P1_SECT" "$P2_START_SECT" "$P2_SECT" \
    | /sbin/sfdisk --no-reread -q "$raw" >/dev/null
  copy_to_disk "$fat" "$raw" 1
  copy_to_disk "$ext4" "$raw" $((P2_START_SECT / 2048))
  sync_file "$raw"
  drop_cache "$raw"
  verify_partition_sha "$fat" "$raw" 1 "$BOOT_MIB"
  verify_partition_sha "$ext4" "$raw" $((P2_START_SECT / 2048)) "$ROOT_MIB"
  printf '%s %s %s %s %s\n' "$medium" "$root_uuid" "$fat_fmt" "$disk_id" "$fip" > "$mwork/meta.txt"
}

build_medium sd   c0b1a001-0000-4000-8000-000000000001 0x43423031 0x43423031 "$FIP_SD"
build_medium emmc c0b1a002-0000-4000-8000-000000000002 0x43423032 0x43423032 "$FIP_EMMC"

SD_RAW="$WORK/sd/disk.img"
EM_RAW="$WORK/emmc/disk.img"
# SD deliverable: deterministic xz of the complete disk image.
sd_xz="$OUT_DIR/CorBian-DuoS-riscv64-sd.img.xz"
sd_tmp="$OUT_DIR/.sd.img.xz.tmp"
sd_ok=0
for attempt in 1 2 3; do
  rm -f "$sd_tmp"
  sync "$SD_RAW" 2>/dev/null || sync
  if { if [ "${CORBIAN_MEDIA_DIRECT:-0}" = "1" ]; then
         dd if="$SD_RAW" iflag=direct bs=4M status=none
       else
         dd if="$SD_RAW" bs=4M status=none
       fi
     } | xz -T2 -6 -c > "$sd_tmp"; then
    sync "$sd_tmp" 2>/dev/null || sync
    drop_cache "$sd_tmp"
    if xz -t "$sd_tmp"; then mv "$sd_tmp" "$sd_xz"; sd_ok=1; break; fi
  fi
  echo "SD xz integrity check failed (attempt $attempt), retrying" >&2
done
[ "$sd_ok" = 1 ] || { echo "SD xz failed after 3 attempts" >&2; exit 1; }
# eMMC deliverable: USB package for CviUsbDownload/CviBurn with eMMC FIP.
EM_CIMG="$WORK/emmc/armbian.emmc"
sync "$EM_RAW" 2>/dev/null || sync
cimg_ok=0
attempt=1
while [ "$attempt" -le 5 ]; do
  sync
  if python3 "$ROOT/scripts/corbian-cimg.py" pack --input "$EM_RAW" \
      --output "$EM_CIMG" --label ROOTFS --offset 0 \
      >"$WORK/cimg_pack.out" 2>"$WORK/cimg_pack.err"; then
    if python3 "$ROOT/scripts/corbian-cimg.py" verify --file "$EM_CIMG" \
        --label ROOTFS >"$WORK/cimg_verify.json" 2>"$WORK/cimg_verify.err"; then
      vsha=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["image_sha256"])' "$WORK/cimg_verify.json")
      rsha=$(sha_file "$EM_RAW")
      if [ "$vsha" = "$rsha" ]; then
        cimg_ok=1
        break
      fi
    fi
  fi
  echo "CIMG pack/verify/round-trip failed (attempt $attempt), retrying" >&2
  attempt=$((attempt + 1))
  sleep 1
done
[ "$cimg_ok" = 1 ] || { echo "CIMG verification failed after 5 attempts" >&2; exit 1; }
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
em_raw_sha_expected="$(sha_file "$EM_RAW")"
em_zip="$OUT_DIR/CorBian-DuoS-riscv64-emmc-usb.zip"
em_tmp="$OUT_DIR/.emmc-usb.zip.tmp"
zip_ok=0
for attempt in 1 2 3; do
rm -f "$em_tmp"
python3 - "$ROOT" "$WORK/zip" "$em_tmp" "$SDE" <<'PY'
import importlib.util, os, sys, time, zipfile
root, src, dst, sde = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4])
spec = importlib.util.spec_from_file_location(
    "corbian_cimg", os.path.join(root, "scripts", "corbian-cimg.py"))
mod = importlib.util.module_from_spec(spec)
spec.loader.exec_module(mod)
t = time.gmtime(sde)
dt = (t.tm_year, t.tm_mon, t.tm_mday, t.tm_hour, t.tm_min, t.tm_sec)
with zipfile.ZipFile(dst, 'w', compression=zipfile.ZIP_DEFLATED, compresslevel=9,
                     allowZip64=True) as z:
    for name in ['partition_emmc.xml', 'fip.bin', 'armbian.emmc', 'README.txt', 'SHA256SUMS']:
        zi = zipfile.ZipInfo(name, date_time=dt)
        zi.compress_type = zipfile.ZIP_DEFLATED
        zi.external_attr = 0o644 << 16
        with z.open(zi, 'w') as zf:
            for chunk in mod._iter_file(os.path.join(src, name)):
                zf.write(chunk)
PY
sync "$em_tmp" 2>/dev/null || sync
drop_cache "$em_tmp"
if python3 - "$em_tmp" "$em_raw_sha_expected" <<'ZIPCHK'
import sys, zipfile, struct, zlib, hashlib
with zipfile.ZipFile(sys.argv[1]) as z:
    bad = z.testzip()
    if bad is not None:
        raise SystemExit("zip CRC failure: %s" % bad)
    for info in z.infolist():
        if info.filename == "armbian.emmc":
            h = hashlib.sha256(); f = z.open(info)
            hdr = f.read(64)
            if hdr[:4] != b"CIMG": raise SystemExit("CIMG magic bad in zip")
            ver, hsz, n, payload = struct.unpack_from("<4I", hdr, 4)
            for i in range(n):
                ch = f.read(64); csize = struct.unpack_from("<I", ch, 4)[0]
                crc = struct.unpack_from("<I", ch, 16)[0]
                left = csize; c = 0
                while left:
                    b = f.read(min(left, 4 * 1024 * 1024))
                    if not b: raise SystemExit("truncated CIMG in zip")
                    h.update(b); c = zlib.crc32(b, c); left -= len(b)
                if (c & 0xffffffff) != crc:
                    raise SystemExit("CIMG chunk %d CRC bad inside zip" % i)
            if h.hexdigest() != sys.argv[2]:
                raise SystemExit("CIMG raw sha mismatch inside zip")
        else:
            with z.open(info) as f:
                while f.read(4 * 1024 * 1024): pass
ZIPCHK
then
  mv "$em_tmp" "$em_zip"; zip_ok=1; break
fi
echo "eMMC zip integrity check failed (attempt $attempt), retrying" >&2
done
[ "$zip_ok" = 1 ] || { echo "eMMC zip failed after 3 attempts" >&2; exit 1; }
sha_sd="$(sha_file "$OUT_DIR/CorBian-DuoS-riscv64-sd.img.xz")"
sha_em="$(sha_file "$OUT_DIR/CorBian-DuoS-riscv64-emmc-usb.zip")"
sd_raw_sha="$(sha_file "$SD_RAW")"
em_raw_sha="$(sha_file "$EM_RAW")"
sd_fip_sha="$(sha_file "$FIP_SD")"
em_fip_sha="$(sha_file "$FIP_EMMC")"
cimg_sha="$(sha_file "$EM_CIMG")"
xml_sha="$(sha_file "$WORK/zip/partition_emmc.xml")"
rootfs_sha="$(sha_file "$ROOTFS")"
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
(cd "$OUT_DIR" && for f in "CorBian-DuoS-riscv64-sd.img.xz" "CorBian-DuoS-riscv64-emmc-usb.zip" \
   "CorBian-DuoS-riscv64-build-manifest.json"; do printf '%s  %s\n' "$(sha_file "$OUT_DIR/$f")" "$f"; done > SHA256SUMS)
echo "built media in $OUT_DIR"
(cd "$OUT_DIR" && cat SHA256SUMS)
}
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  main "$@"
fi
