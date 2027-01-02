#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Build ARM64 CorBian 0.3.1 full-install media from a built rootfs tar:
#   - SD: FAT16 boot payload, ext4 root, raw disk image + .img.xz
#   - eMMC: separate disk image + deterministic CIMG USB package zip
#     (armbian.emmc, partition_emmc.xml, README.txt, fip.bin, SHA256SUMS)
#   - boot.fat, rootfs.ext4, rootfs tar.gz, build manifest and SHA256SUMS
# Does not touch any board, eMMC, UART or public repository.
set -euo pipefail
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="${CORBIAN_PROJECT_DIR:-$(cd "$ROOT/../.." && /bin/pwd)}"
ORIG_ARGS=("$@")
OUT_DIR=""
ROOTFS=""
while [ $# -gt 0 ]; do
  case "$1" in
    --rootfs) ROOTFS="$2"; shift 2 ;;
    --out-dir) OUT_DIR="$2"; shift 2 ;;
    *) echo "usage: $0 --rootfs ROOTFS.tar[.gz] --out-dir DIR" >&2; exit 2 ;;
  esac
done
[ -n "$ROOTFS" ] && [ -s "$ROOTFS" ] || { echo "missing --rootfs" >&2; exit 2; }
[ -n "$OUT_DIR" ] || { echo "missing --out-dir" >&2; exit 2; }

# Non-root media build: device nodes in the rootfs tar cannot be created on
# the host (mknod EPERM, also inside unshare -Ur). Re-exec under fakeroot so
# tar ownership/mknod and mke2fs -d work (same mechanism as the RISC-V media
# build).
if [ "${CORBIAN_MEDIA_UNDER_FAKEROOT:-0}" = "1" ]; then
  if [ -z "${FAKEROOTKEY:-}" ] || ! command -v fakeroot >/dev/null; then
    echo "build-arm64-media: fakeroot session required for CORBIAN_MEDIA_UNDER_FAKEROOT=1" >&2
    exit 2
  fi
  ROOT_MODE=fakeroot
elif unshare -Ur true 2>/dev/null && [ "${CORBIAN_MEDIA_FORCE_FAKEROOT:-0}" != "1" ] \
     && mknod "${TMPDIR:-/tmp}/.corbian-media-mknod-test.$$" c 1 3 2>/dev/null; then
  rm -f "${TMPDIR:-/tmp}/.corbian-media-mknod-test.$$"
  ROOT_MODE=unshare
else
  command -v fakeroot >/dev/null || { echo "build-arm64-media: need fakeroot or mknod permission" >&2; exit 2; }
  exec fakeroot -- env CORBIAN_MEDIA_UNDER_FAKEROOT=1 PATH="$PATH" \
    bash "$0" "${ORIG_ARGS[@]}"
fi

export SOURCE_DATE_EPOCH="${SOURCE_DATE_EPOCH:-$(tr -d '[:space:]' < "$ROOT/packaging/SOURCE_DATE_EPOCH")}"
export LC_ALL=C TZ=UTC
SDE="$SOURCE_DATE_EPOCH"
KVER=7.3.10
BOOT_MIB=256
ROOT_MIB_SD=2048
ROOT_MIB_EMMC="${CORBIAN_EMMC_ROOT_MIB:-2304}"
P1_START_SECT=2048
P1_SECT=$((BOOT_MIB * 2048))
CIMG_PY="${CORBIAN_CIMG_PY:-$PROJECT_DIR/scripts/corbian-cimg.py}"
[ -s "$CIMG_PY" ] || { echo "build-arm64-media: missing cimg helper $CIMG_PY" >&2; exit 2; }

# SD medium identity (unchanged from run 4)
ROOT_UUID_SD="c0b1a0ab-0000-4000-8000-0000000000aa"
FAT_ID_SD="0x41423635"
DISK_ID_SD="0x41523635"
# eMMC medium identity (distinct root UUID, FAT ID, disk ID)
ROOT_UUID_EMMC="c0b1a0ab-0000-4000-8000-0000000000ab"
FAT_ID_EMMC="0x41423636"
DISK_ID_EMMC="0x41523636"

FIP_SD="$ROOT/assets/fip/fip-arm64-sd-hybrid-handoff-ca53-v2.bin"
EXPECT_FIP_SD_SHA="35c0d9786232bc2f46a83cab5a1b8ae6f02dddfa6821476195276f1d830903b8"
FIP_EMMC="$ROOT/assets/fip/fip-arm64-emmc-hybrid-handoff-ca53-v2.bin"
EXPECT_FIP_EMMC_SHA="ccef9ec90245a8573cdf26350530982b8a42b125d8263e1b064cfc5f75394b79"
CAM_DTB="$ROOT/assets/camera/sg2000-milkv-duo-s-arm64-cam-c906l.dtb"
EXPECT_DTB_SHA="7843c8ee175dfbbfde6d29bd77166137e50eab0807bac81158ba361861dd7281"

die() { echo "build-arm64-media: $*" >&2; exit 1; }
[ "$(sha256sum "$FIP_SD" | awk '{print $1}')" = "$EXPECT_FIP_SD_SHA" ] || die "SD v2 FIP hash mismatch"
[ "$(sha256sum "$FIP_EMMC" | awk '{print $1}')" = "$EXPECT_FIP_EMMC_SHA" ] || die "eMMC v2 FIP hash mismatch"
[ "$(sha256sum "$CAM_DTB" | awk '{print $1}')" = "$EXPECT_DTB_SHA" ] || die "camera DTB hash mismatch"

for tool in python3 tar gzip xz dd mcopy mdir mtype blkid mkfs.vfat fsck.vfat mke2fs e2fsck sfdisk debugfs mkimage zip; do
  command -v "$tool" >/dev/null || die "missing tool: $tool"
done

WORK="$(mktemp -d "${TMPDIR:-/tmp}/arm64-media.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$OUT_DIR"

extract_rootfs() {
  local dst="$1"
  mkdir -p "$dst"
  case "$ROOTFS" in
    *.gz) tar --numeric-owner -xzf "$ROOTFS" -C "$dst" ;;
    *) tar --numeric-owner -xf "$ROOTFS" -C "$dst" ;;
  esac
  find "$dst" -exec touch -h -d "@$SDE" {} +
}

make_ext4() {
  local dir="$1" uuid="$2" out="$3"
  if [ "${ROOT_MODE:-unshare}" = "unshare" ]; then
    if unshare -Ur -- /sbin/mke2fs -q -t ext4 -b 4096 -m 0 -I 256 -U "$uuid" \
        -E "hash_seed=$uuid,lazy_itable_init=0,lazy_journal_init=0,nodiscard" \
        -d "$dir" -F "$out" 2>/dev/null; then
      return 0
    fi
  fi
  /sbin/mke2fs -q -t ext4 -b 4096 -m 0 -I 256 -U "$uuid" \
    -E "hash_seed=$uuid,lazy_itable_init=0,lazy_journal_init=0,nodiscard" \
    -d "$dir" -F "$out"
}

build_medium() {
  local medium="$1" root_uuid="$2" fat_id="$3" disk_id="$4" root_mib="$5" fip="$6" fip_sha="$7"
  local mwork="$WORK/$medium"
  mkdir -p "$mwork/root" "$mwork/fat"
  extract_rootfs "$mwork/root"
  local r="$mwork/root"
  [ -d "$r/etc/corbian" ] || die "$medium: rootfs is not a CorBian ARM64 rootfs"

  sed -i "s|^rootdev=.*|rootdev=UUID=$root_uuid|" "$r/boot/corbian.env"
  grep -q "^rootdev=UUID=$root_uuid$" "$r/boot/corbian.env" || die "$medium: corbian.env rootdev patch failed"
  grep -q '^extraargs=cma=64M$' "$r/boot/corbian.env" || die "$medium: corbian.env extraargs unexpected"
  grep -q '^overlays=$' "$r/boot/corbian.env" || die "$medium: corbian.env overlays must be empty (merged DTB)"
  local fat_fmt
  fat_fmt="$(printf '%04X-%04X' $((fat_id >> 16)) $((fat_id & 0xffff)))"
  cat > "$r/etc/fstab" <<FSTAB
# CorBian ARM64 full ${medium} media
UUID=$root_uuid / ext4 defaults,noatime 0 1
UUID=$fat_fmt /boot vfat defaults,umask=0077 0 2
FSTAB
  cat > "$r/etc/corbian/image-medium" <<MED
medium=$medium
arch=arm64
root_uuid=$root_uuid
boot_fat_uuid=$fat_fmt
fip_medium=$medium
fip_sha256=$fip_sha
MED
  chown 0:0 "$r/boot/corbian.env" "$r/etc/fstab" "$r/etc/corbian" "$r/etc/corbian/image-medium" 2>/dev/null || true

  [ "$(sha256sum "$r/boot/Image" | awk '{print $1}')" = "491a090231083116356d5449f9aec168bab24e80d4528a0216845b7ebe7ee151" ] || die "$medium: rootfs Image mismatch"
  [ "$(sha256sum "$r/boot/dtb/sophgo/sg2000-milkv-duo-s.dtb" | awk '{print $1}')" = "$EXPECT_DTB_SHA" ] || die "$medium: rootfs camera DTB mismatch"
  [ "$(sha256sum "$r/lib/modules/$KVER/extra/cvitek_rtos_cmdqu.ko" | awk '{print $1}')" = "03aa2a2a5b1817c8fc11aa972febb5d2fe2862047d846c8c6b69ccebdfb0a624" ] || die "$medium: rootfs cmdqu module mismatch"
  local rootfs_fip_sha
  rootfs_fip_sha="$(sha256sum "$r/boot/fip.bin" | awk '{print $1}')"
  case "$rootfs_fip_sha" in
    "$EXPECT_FIP_SD_SHA"|"$EXPECT_FIP_EMMC_SHA") ;;
    *) die "$medium: unexpected FIP in rootfs ($rootfs_fip_sha)" ;;
  esac
  cp "$fip" "$r/boot/fip.bin"
  chown 0:0 "$r/boot/fip.bin" 2>/dev/null || true
  [ "$(sha256sum "$r/boot/fip.bin" | awk '{print $1}')" = "$fip_sha" ] || die "$medium: medium FIP not applied"

  # Boot payload for the FAT16 partition.
  mkdir -p "$mwork/fat/dtb/sophgo" "$mwork/fat/overlay-user"
  cp "$r/boot/boot.cmd" "$r/boot/boot.scr" "$r/boot/corbian.env" "$r/boot/Image" "$r/boot/uInitrd" "$mwork/fat/"
  cp "$r/boot/dtb/sophgo/sg2000-milkv-duo-s.dtb" "$mwork/fat/dtb/sophgo/"
  cp "$r/boot/overlay-user/corbian-c906l-arm64.dtbo" "$mwork/fat/overlay-user/"
  cp "$r/boot/fip.bin" "$mwork/fat/fip.bin"
  printf '%s\n' "$medium" > "$mwork/fat/sophgo-storage.txt"
  find "$mwork/fat" -exec touch -h -d "@$SDE" {} +
  # The ext4 root never contains the separate FAT /boot payload.
  find "$r/boot" -mindepth 1 -delete
  chmod 0755 "$r/boot"
  find "$r" -exec touch -h -d "@$SDE" {} +

  local fat="$mwork/boot.fat" ext4="$mwork/root.ext4" raw="$mwork/disk.img"
  truncate -s $((BOOT_MIB * 1024 * 1024)) "$fat"
  mkfs.vfat --invariant -F 16 -n CORBIANBOOT -i "$fat_id" "$fat" >/dev/null
  (cd "$mwork/fat" && mcopy -s -m -i "$fat" boot.cmd boot.scr corbian.env Image uInitrd fip.bin \
    sophgo-storage.txt dtb overlay-user ::/)
  local got_fat_uuid
  got_fat_uuid="$(blkid -p -o value -s UUID "$fat" 2>/dev/null || true)"
  [ "$got_fat_uuid" = "$fat_fmt" ] || die "$medium: FAT UUID mismatch: got '$got_fat_uuid', expected '$fat_fmt'"
  fsck.vfat -n "$fat" >/dev/null
  # Verify FAT payload FIP and storage marker.
  local chk="$mwork/chk-fip.bin"
  mcopy -i "$fat" ::/fip.bin "$chk"
  [ "$(sha256sum "$chk" | awk '{print $1}')" = "$fip_sha" ] || die "$medium: FAT fip.bin hash mismatch"
  rm -f "$chk"
  [ "$(mtype -i "$fat" ::/sophgo-storage.txt 2>/dev/null | tr -d '\r\n')" = "$medium" ] || die "$medium: sophgo-storage.txt mismatch"

  truncate -s $((root_mib * 1024 * 1024)) "$ext4"
  make_ext4 "$r" "$root_uuid" "$ext4"
  e2fsck -fn "$ext4" >/dev/null
  local ext4_fstab
  ext4_fstab="$(debugfs -R 'cat /etc/fstab' "$ext4" 2>/dev/null)"
  printf '%s\n' "$ext4_fstab" | grep -q "UUID=$root_uuid / ext4 defaults,noatime 0 1" || die "$medium: ext4 fstab root entry mismatch"
  printf '%s\n' "$ext4_fstab" | grep -q "UUID=$fat_fmt /boot vfat defaults,umask=0077 0 2" || die "$medium: ext4 fstab /boot entry mismatch"
  debugfs -R "stat /boot/fip.bin" "$ext4" 2>/dev/null | grep -q 'Inode:' && die "$medium: ext4 /boot must not contain the FAT payload"
  debugfs -R "stat /opt/corbian/mailbox/corbian_cmdqu_diag.ko" "$ext4" 2>/dev/null | grep -q 'Inode:' || die "$medium: ext4 missing mailbox diag module"
  debugfs -R 'cat /etc/corbian/image-medium' "$ext4" 2>/dev/null | grep -q "^medium=$medium$" || die "$medium: ext4 image-medium mismatch"
  debugfs -R 'cat /etc/corbian/image-medium' "$ext4" 2>/dev/null | grep -q "^fip_medium=$medium$" || die "$medium: ext4 image-medium fip mismatch"
  if [ "${CORBIAN_ALLOW_LOCKED_ROOT:-0}" != "1" ]; then
    debugfs -R 'cat /etc/shadow' "$ext4" 2>/dev/null | awk -F: '$1=="root"{ if ($2 ~ /^\$[56y]\$/ && $3=="0") ok=1 } END{ exit ok?0:1 }' \
      || die "$medium: root password not provisioned/expired in ext4"
  else
    echo "build-arm64-media: WARNING: CORBIAN_ALLOW_LOCKED_ROOT=1, skipping root-password check (test build only)" >&2
  fi

  local p2_start p2_sect total_bytes total_kb
  p2_start=$((P1_START_SECT + P1_SECT))
  p2_sect=$((root_mib * 2048))
  total_bytes=$(( (p2_start + p2_sect) * 512 ))
  total_kb=$(( total_bytes / 1024 ))
  truncate -s "$total_bytes" "$raw"
  printf 'label: dos\nlabel-id: %s\nunit: sectors\nstart=%d, size=%d, type=c, bootable\nstart=%d, size=%d, type=83\n' \
    "$disk_id" "$P1_START_SECT" "$P1_SECT" "$p2_start" "$p2_sect" \
    | sfdisk --no-reread -q "$raw" >/dev/null
  dd if="$fat" of="$raw" bs=512 seek="$P1_START_SECT" conv=notrunc status=none
  dd if="$ext4" of="$raw" bs=512 seek="$p2_start" conv=notrunc status=none
  sync

  local got1 got2
  got1="$(dd if="$raw" bs=512 skip="$P1_START_SECT" count="$P1_SECT" status=none | sha256sum | awk '{print $1}')"
  [ "$got1" = "$(sha256sum "$fat" | awk '{print $1}')" ] || die "$medium: raw disk FAT partition mismatch"
  got2="$(dd if="$raw" bs=512 skip="$p2_start" count="$p2_sect" status=none | sha256sum | awk '{print $1}')"
  [ "$got2" = "$(sha256sum "$ext4" | awk '{print $1}')" ] || die "$medium: raw disk ext4 partition mismatch"

  printf '%s\n' "$total_bytes" > "$mwork/total_bytes"
  printf '%s\n' "$total_kb" > "$mwork/total_kb"
  printf '%s\n' "$fat_fmt" > "$mwork/fat_fmt"
  echo "built $medium medium: raw=$total_bytes bytes root_uuid=$root_uuid fat_uuid=$fat_fmt disk_id=$disk_id fip=$fip_sha"
}

build_medium sd   "$ROOT_UUID_SD"   "$FAT_ID_SD"   "$DISK_ID_SD"   "$ROOT_MIB_SD"   "$FIP_SD"   "$EXPECT_FIP_SD_SHA"
build_medium emmc "$ROOT_UUID_EMMC" "$FAT_ID_EMMC" "$DISK_ID_EMMC" "$ROOT_MIB_EMMC" "$FIP_EMMC" "$EXPECT_FIP_EMMC_SHA"

SD_RAW="$WORK/sd/disk.img"
EM_RAW="$WORK/emmc/disk.img"
FAT_FMT_SD="$(cat "$WORK/sd/fat_fmt")"
FAT_FMT_EMMC="$(cat "$WORK/emmc/fat_fmt")"
EM_TOTAL_KB="$(cat "$WORK/emmc/total_kb")"

# SD deliverable: raw image, deterministic xz, components.
img="$OUT_DIR/CorBian-DuoS-arm64-sd.img"
img_xz="$img.xz"
rootfs_gz="$OUT_DIR/CorBian-DuoS-arm64-rootfs.tar.gz"
boot_fat_out="$OUT_DIR/boot.fat"
rootfs_ext4_out="$OUT_DIR/rootfs.ext4"
cp "$SD_RAW" "$img"
cp "$WORK/sd/boot.fat" "$boot_fat_out"
cp "$WORK/sd/root.ext4" "$rootfs_ext4_out"
case "$ROOTFS" in
  *.gz) cp "$ROOTFS" "$rootfs_gz" ;;
  *) gzip -n -9 -c "$ROOTFS" > "$rootfs_gz" ;;
esac
xz -T2 -6 -c "$img" > "$img_xz.tmp"
xz -t "$img_xz.tmp"
mv "$img_xz.tmp" "$img_xz"

# eMMC deliverable: raw disk image and deterministic USB package zip.
em_img="$OUT_DIR/CorBian-DuoS-arm64-emmc.img"
cp "$EM_RAW" "$em_img"
EM_CIMG="$WORK/emmc/armbian.emmc"
sync "$EM_RAW" 2>/dev/null || sync
cimg_ok=0
attempt=1
while [ "$attempt" -le 5 ]; do
  sync
  if python3 "$CIMG_PY" pack --input "$EM_RAW" --output "$EM_CIMG" --label ROOTFS --offset 0 \
      >"$WORK/cimg_pack.out" 2>"$WORK/cimg_pack.err"; then
    if python3 "$CIMG_PY" verify --file "$EM_CIMG" --label ROOTFS >"$WORK/cimg_verify.json" 2>"$WORK/cimg_verify.err"; then
      vsha="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["image_sha256"])' "$WORK/cimg_verify.json")"
      rsha="$(sha256sum "$EM_RAW" | awk '{print $1}')"
      if [ "$vsha" = "$rsha" ]; then
        cimg_ok=1
        break
      fi
      echo "CIMG verify raw sha mismatch (attempt $attempt)" >&2
    fi
  fi
  echo "CIMG pack/verify round-trip failed (attempt $attempt), retrying" >&2
  attempt=$((attempt + 1))
  sleep 1
done
[ "$cimg_ok" = 1 ] || { cat "$WORK/cimg_pack.err" "$WORK/cimg_verify.err" >&2 2>/dev/null || true; die "CIMG verification failed after 5 attempts"; }
cimg_chunks="$(python3 - "$EM_CIMG" <<'PY'
import struct, sys
d = open(sys.argv[1], "rb").read(64)
print(struct.unpack_from("<I", d, 12)[0])
PY
)"
mkdir -p "$WORK/zip"
cp "$FIP_EMMC" "$WORK/zip/fip.bin"
cp "$EM_CIMG" "$WORK/zip/armbian.emmc"
cat > "$WORK/zip/partition_emmc.xml" <<XML
<physical_partition type="emmc">
	<partition label="ROOTFS" size_in_kb="$EM_TOTAL_KB" file="armbian.emmc" />
</physical_partition>
XML
cat > "$WORK/zip/README.txt" <<'TXT'
CorBian OS for Milk-V Duo S (SG2000 ARM64) - USB to eMMC test package
=====================================================================
Contents:
  fip.bin             eMMC bootloader FIP (ca53 v2 handoff, C906L CMDQU)
  armbian.emmc        CIMG container with the complete CorBian ARM64 disk
                      image (whole-device image: MBR, FAT16 boot, ext4 root)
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
     board boots from eMMC (MBR/FAT16 boot + ext4 root).

Recovery:
  - Keep any SD card out while flashing eMMC; the SD medium has its own
    root UUID/FAT UUID/disk ID.
  - Reflashing from an empty eMMC with the same package is supported.

Notes:
  - The payload name armbian.emmc and the ROOTFS label are kept because the
    vendor loader/CviBurn expects them; the contents are CorBian OS.
  - Initial root login is the documented initial password and is forced
    expired on first login; root SSH keys are not preinstalled.
  - This is an unsigned private test build; do not publish or redistribute.
TXT
(cd "$WORK/zip" && sha256sum fip.bin armbian.emmc partition_emmc.xml README.txt > SHA256SUMS)
em_raw_sha_expected="$(sha256sum "$EM_RAW" | awk '{print $1}')"
em_zip="$OUT_DIR/CorBian-DuoS-arm64-emmc-usb.zip"
em_tmp="$OUT_DIR/.emmc-usb.zip.tmp"
zip_ok=0
for attempt in 1 2 3; do
  rm -f "$em_tmp"
  python3 - "$CIMG_PY" "$WORK/zip" "$em_tmp" "$SDE" <<'PY'
import importlib.util, os, sys, time, zipfile
cimg_py, src, dst, sde = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4])
spec = importlib.util.spec_from_file_location("corbian_cimg", cimg_py)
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
        with z.open(zi, 'w', force_zip64=True) as zf:
            for chunk in mod._iter_file(os.path.join(src, name)):
                zf.write(chunk)
PY
  sync "$em_tmp" 2>/dev/null || sync
  if python3 - "$em_tmp" "$em_raw_sha_expected" "$EXPECT_FIP_EMMC_SHA" <<'ZIPCHK'
import sys, zipfile, struct, zlib, hashlib
with zipfile.ZipFile(sys.argv[1]) as z:
    bad = z.testzip()
    if bad is not None:
        raise SystemExit("zip CRC failure: %s" % bad)
    names = set(z.namelist())
    expect = {"partition_emmc.xml", "fip.bin", "armbian.emmc", "README.txt", "SHA256SUMS"}
    if names != expect:
        raise SystemExit("zip names mismatch: %r" % sorted(names))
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
                if info.filename == "fip.bin":
                    fh = hashlib.sha256()
                    while True:
                        b = f.read(4 * 1024 * 1024)
                        if not b: break
                        fh.update(b)
                    if fh.hexdigest() != sys.argv[3]:
                        raise SystemExit("eMMC fip.bin hash mismatch inside zip")
                else:
                    while f.read(4 * 1024 * 1024): pass
ZIPCHK
  then
    mv "$em_tmp" "$em_zip"; zip_ok=1; break
  fi
  echo "eMMC zip integrity check failed (attempt $attempt), retrying" >&2
done
[ "$zip_ok" = 1 ] || die "eMMC zip failed after 3 attempts"

sha_sd="$(sha256sum "$img_xz" | awk '{print $1}')"
sha_sd_raw="$(sha256sum "$img" | awk '{print $1}')"
sha_tar="$(sha256sum "$rootfs_gz" | awk '{print $1}')"
sha_fat="$(sha256sum "$boot_fat_out" | awk '{print $1}')"
sha_ext4="$(sha256sum "$rootfs_ext4_out" | awk '{print $1}')"
sha_em_zip="$(sha256sum "$em_zip" | awk '{print $1}')"
sha_em_raw="$(sha256sum "$em_img" | awk '{print $1}')"
sha_cimg="$(sha256sum "$EM_CIMG" | awk '{print $1}')"
sha_xml="$(sha256sum "$WORK/zip/partition_emmc.xml" | awk '{print $1}')"
manifest="$OUT_DIR/CorBian-DuoS-arm64-build-manifest.json"
python3 - "$manifest" \
  "$sha_sd" "$(stat -c '%s' "$img_xz")" "$sha_sd_raw" "$(stat -c '%s' "$img")" \
  "$sha_tar" "$(stat -c '%s' "$rootfs_gz")" "$sha_fat" "$sha_ext4" \
  "$ROOT_UUID_SD" "$FAT_FMT_SD" "$DISK_ID_SD" "$EXPECT_FIP_SD_SHA" "$EXPECT_DTB_SHA" "$SDE" \
  "$sha_em_zip" "$(stat -c '%s' "$em_zip")" "$sha_em_raw" "$(stat -c '%s' "$em_img")" \
  "$ROOT_UUID_EMMC" "$FAT_FMT_EMMC" "$DISK_ID_EMMC" "$EXPECT_FIP_EMMC_SHA" \
  "$sha_cimg" "$cimg_chunks" "$sha_xml" <<'PY'
import json, sys, time
out = sys.argv[1]
(sd_xz_sha, sd_xz_size, sd_raw_sha, sd_raw_size, tar_sha, tar_size, fat_sha, ext4_sha,
 root_uuid_sd, fat_uuid_sd, disk_id_sd, fip_sd_sha, dtb_sha, sde,
 em_zip_sha, em_zip_size, em_raw_sha, em_raw_size,
 root_uuid_em, fat_uuid_em, disk_id_em, fip_em_sha,
 cimg_sha, cimg_chunks, xml_sha) = sys.argv[2:]
doc = {
  "name": "CorBian-DuoS-arm64-full-0.3.1",
  "architecture": "arm64",
  "kernel": "7.3.10",
  "boot_layout": "corbian-arm64",
  "boot_partition": {"type": "fat16", "size_mib": 256, "label": "CORBIANBOOT"},
  "root_partition": {"type": "ext4"},
  "private": True,
  "published": False,
  "source_date_epoch": int(sde),
  "root_password_provisioned": True,
  "root_password_expiry_forced": True,
  "dtb": "sg2000-milkv-duo-s-arm64-cam-c906l.dtb (OV5647+CSI2+ISP GIC_SPI 8+C906L)",
  "dtb_sha256": dtb_sha,
  "sd_image": "CorBian-DuoS-arm64-sd.img.xz",
  "sd_raw_image": "CorBian-DuoS-arm64-sd.img",
  "rootfs_tar_gz": "CorBian-DuoS-arm64-rootfs.tar.gz",
  "rootfs_tar_gz_sha256": tar_sha,
  "rootfs_tar_gz_size": int(tar_size),
  "boot_fat_sha256": fat_sha,
  "rootfs_ext4_sha256": ext4_sha,
  "sd_xz_sha256": sd_xz_sha,
  "sd_xz_size": int(sd_xz_size),
  "sd_raw_sha256": sd_raw_sha,
  "sd_raw_size": int(sd_raw_size),
  "root_uuid": root_uuid_sd,
  "boot_fat_uuid": fat_uuid_sd,
  "disk_id": disk_id_sd,
  "fip": "fip-arm64-sd-hybrid-handoff-ca53-v2.bin (C906L CMDQU handoff v2, ca53)",
  "fip_medium": "sd",
  "fip_sha256": fip_sd_sha,
  "emmc_usb_zip": "CorBian-DuoS-arm64-emmc-usb.zip",
  "emmc_usb_zip_sha256": em_zip_sha,
  "emmc_usb_zip_size": int(em_zip_size),
  "emmc_raw_image": "CorBian-DuoS-arm64-emmc.img",
  "emmc_raw_sha256": em_raw_sha,
  "emmc_raw_size": int(em_raw_size),
  "emmc_root_uuid": root_uuid_em,
  "emmc_boot_fat_uuid": fat_uuid_em,
  "emmc_disk_id": disk_id_em,
  "emmc_fip": "fip-arm64-emmc-hybrid-handoff-ca53-v2.bin (C906L CMDQU handoff v2, ca53)",
  "emmc_fip_medium": "emmc",
  "emmc_fip_sha256": fip_em_sha,
  "emmc_cimg_sha256": cimg_sha,
  "emmc_cimg_chunks": int(cimg_chunks),
  "emmc_cimg_label": "ROOTFS",
  "emmc_payload_name": "armbian.emmc",
  "emmc_partition_xml_sha256": xml_sha,
}
with open(out, "w") as f:
    json.dump(doc, f, indent=1, sort_keys=True)
    f.write("\n")
PY

(cd "$OUT_DIR" && for f in CorBian-DuoS-arm64-sd.img.xz CorBian-DuoS-arm64-sd.img \
    CorBian-DuoS-arm64-emmc-usb.zip CorBian-DuoS-arm64-emmc.img \
    CorBian-DuoS-arm64-rootfs.tar.gz boot.fat rootfs.ext4 \
    CorBian-DuoS-arm64-build-manifest.json; do
  printf '%s  %s\n' "$(sha256sum "$f" | awk '{print $1}')" "$f"
done > SHA256SUMS)
echo "built media in $OUT_DIR"
(cd "$OUT_DIR" && cat SHA256SUMS)
