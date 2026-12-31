#!/bin/sh
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# CorBian onboard eMMC install: clone the running CorBian system (SD card)
# onto the eMMC with the onboard Linux tools (no Windows/CviBurn required).
#
# Modes:
#   --dry-run (default, or without --yes): preflight only, no writes.
#   --yes: write. Requires a real block device /dev/mmcblk1 or an image file
#          (host test mode).
#   --verify-only: verify layout, filesystems, UUIDs, FIP copies and a sample
#                  of file hashes on the target; no writes.
#
# Exit codes: 0 ok, 2 preflight/config error, 3 write error, 4 verify error.
#
# Requires (mandatory, must be in PATH):
#   mkfs.vfat, fsck.vfat (dosfstools), mke2fs, e2fsck, debugfs (e2fsprogs),
#   sfdisk, findmnt, blkid (util-linux), dd (coreutils), tar (tar).
# Optional fallbacks:
#   rsync (if missing: tar --numeric-owner pipeline, xattrs via --xattrs),
#   mcopy/mdir (if missing: mount -t vfat -o loop plus tar/cp; block device
#   runs only, or image mode with CORBIAN_EMMC_ALLOW_MOUNT=1),
#   uuidgen (if missing: /proc/sys/kernel/random/uuid, then /dev/urandom).
#
# Environment:
#   CORBIAN_EMMC_TMPDIR: staging directory for verification copies (FAT + root
#   image, ~1.6 GiB on the Duo S layout). Falls back to TMPDIR, then /tmp;
#   free space is checked before copying and /tmp use logs a warning.
#
# Product and host test path:
#   The partition layout, filesystem images, configuration files and the FIP
#   offsets (boot0 sectors 0 and 2048 = 0 and 1048576 bytes) are identical for
#   block devices and image files. On the board the eMMC boot0 hardware
#   partition /dev/mmcblk1boot0 is used; in image-file test mode it is
#   emulated by the sibling file <target>.boot0 (4 MiB, 8192 sectors).
#   A fixture source tree (--source DIR) skips the live ext4/vfat mount check;
#   all other preflight, write and verify steps are the same code path.
set -eu

PROG=corbian-install-emmc
die() { code=$1; shift; printf '%s: %s\n' "$PROG" "$*" >&2; exit "$code"; }
log() { printf '%s: %s\n' "$PROG" "$*"; }

TARGET=""
SOURCE="/"
SOURCE_BOOT=""
FIP_SOURCE=""
FIP_SHA=""
BOOT_FIP="/boot/fip.bin"
DO_WRITE=0
DRY_RUN=0
VERIFY_ONLY=0
work=""
vwork=""
FORCE_RO_PATH=""
MOUNT_POINT=""
UMOUNT=""
MOUNT=""
MCOPY=""
MDIR=""
RSYNC=""
UUIDGEN=""
TAR=""
TAR_XATTRS=""
TAR_ACLS=""
FAT_MODE=""

P1_START=2048
P1_SECT=524288
P2_START=526336
P2_MIN_SECT=2621440
IMAGE_MIN_BYTES=$(((P2_START + P2_MIN_SECT) * 512))
RESERVE_BYTES=67108864
DISK_ID=0x43423032

keep_work=0
cleanup() {
  if [ -n "${MOUNT_POINT:-}" ]; then
    if [ -n "${UMOUNT:-}" ] && "$UMOUNT" "$MOUNT_POINT" >/dev/null 2>&1; then
      MOUNT_POINT=""
    else
      printf '%s: ERROR: cannot unmount %s; keeping temporary trees for manual cleanup\n' "$PROG" "$MOUNT_POINT" >&2
      keep_work=1
    fi
  fi
  if [ -n "${FORCE_RO_PATH:-}" ]; then
    echo 1 > "$FORCE_RO_PATH" 2>/dev/null || true
    FORCE_RO_PATH=""
  fi
  if [ "$keep_work" = 1 ]; then
    [ -n "${work:-}" ] && printf '%s: ERROR: mount still active; left %s in place\n' "$PROG" "$work" >&2
    [ -n "${vwork:-}" ] && printf '%s: ERROR: mount still active; left %s in place\n' "$PROG" "$vwork" >&2
  else
    [ -n "${work:-}" ] && rm -rf "$work"
    [ -n "${vwork:-}" ] && rm -rf "$vwork"
  fi
  :
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
trap 'exit 129' HUP

usage() {
  cat <<EOF
Usage: $PROG --target DEV_OR_IMG [options]
  --target PATH       eMMC block device (/dev/mmcblk1) or image file (tests)
  --source DIR        source root filesystem tree (default /)
  --source-boot DIR   source boot tree (default /boot or SOURCE/boot)
  --fip-source FILE   eMMC FIP source (default packaged fip-duos-emmc.bin)
  --fip-sha256 FILE   expected FIP SHA256 (default FILE.sha256)
  --boot-fip FILE     fallback FIP path (default /boot/fip.bin)
  --dry-run           preflight only (default without --yes)
  --verify-only       verify existing target, no writes
  --yes               allow writes

Requires: mkfs.vfat, fsck.vfat (dosfstools); mke2fs, e2fsck, debugfs
(e2fsprogs); sfdisk, findmnt, blkid (util-linux); dd (coreutils); tar.
Optional: rsync (else tar pipeline), mcopy/mdir (else mount -t vfat for
block device targets or CORBIAN_EMMC_ALLOW_MOUNT=1), uuidgen (else kernel
random UUID, else /dev/urandom).
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --target) [ $# -ge 2 ] || die 2 "--target needs an argument"; TARGET=$2; shift 2 ;;
    --source) [ $# -ge 2 ] || die 2 "--source needs an argument"; SOURCE=$2; shift 2 ;;
    --source-boot) [ $# -ge 2 ] || die 2 "--source-boot needs an argument"; SOURCE_BOOT=$2; shift 2 ;;
    --fip-source) [ $# -ge 2 ] || die 2 "--fip-source needs an argument"; FIP_SOURCE=$2; shift 2 ;;
    --fip-sha256) [ $# -ge 2 ] || die 2 "--fip-sha256 needs an argument"; FIP_SHA=$2; shift 2 ;;
    --boot-fip) [ $# -ge 2 ] || die 2 "--boot-fip needs an argument"; BOOT_FIP=$2; shift 2 ;;
    --dry-run) DRY_RUN=1; shift ;;
    --verify-only) VERIFY_ONLY=1; shift ;;
    --yes) DO_WRITE=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) die 2 "unknown option: $1" ;;
  esac
done

[ -n "$TARGET" ] || { usage >&2; die 2 "--target is required"; }
[ "$DRY_RUN" = 1 ] && [ "$DO_WRITE" = 1 ] && die 2 "--dry-run and --yes are mutually exclusive"
[ "$VERIFY_ONLY" = 1 ] && [ "$DO_WRITE" = 1 ] && die 2 "--verify-only and --yes are mutually exclusive"

find_tool() {
  p=$(command -v "$1" 2>/dev/null || true)
  if [ -n "$p" ] && [ -x "$p" ]; then printf '%s\n' "$p"; return 0; fi
  return 1
}

# Mandatory tools: PATH first, then standard sbin/bin fallback locations.
find_required() {
  p=$(find_tool "$1" || true)
  if [ -n "$p" ]; then printf '%s\n' "$p"; return 0; fi
  for d in /usr/sbin /sbin /usr/bin /bin; do
    if [ -x "$d/$1" ]; then printf '%s\n' "$d/$1"; return 0; fi
  done
  return 1
}

# Target identity and safety checks (fail closed).
TARGET="${TARGET%/}"
[ -n "$TARGET" ] || die 2 "empty target"
case "$TARGET" in
  /dev/mmcblk0|/dev/mmcblk0p*|/dev/mmcblk0boot*|/dev/mmcblk0rpmb)
    die 2 "refusing to use SD card device as target: $TARGET" ;;
esac
[ -e "$TARGET" ] || die 2 "target does not exist: $TARGET"
IS_BLOCK=0
if [ -b "$TARGET" ]; then
  IS_BLOCK=1
elif [ -f "$TARGET" ]; then
  IS_BLOCK=0
else
  die 2 "target must be a block device or image file: $TARGET"
fi

SOURCE="${SOURCE%/}"
[ -n "$SOURCE" ] || SOURCE=/
[ -d "$SOURCE" ] || die 2 "source root not found: $SOURCE"
s_canon=$(readlink -f "$SOURCE" 2>/dev/null || printf '%s' "$SOURCE")
t_canon=$(readlink -f "$TARGET" 2>/dev/null || printf '%s' "$TARGET")
SOURCE="$s_canon"

if [ -z "$SOURCE_BOOT" ]; then
  if [ "$SOURCE" = / ]; then SOURCE_BOOT=/boot; else SOURCE_BOOT="$SOURCE/boot"; fi
fi
[ -d "$SOURCE_BOOT" ] || die 2 "source boot directory not found: $SOURCE_BOOT"
SOURCE_BOOT=$(readlink -f "$SOURCE_BOOT" 2>/dev/null || printf '%s' "$SOURCE_BOOT")

if [ "$t_canon" = / ]; then die 2 "refusing root directory as target"; fi
if [ "$t_canon" = "$SOURCE" ]; then die 2 "target equals source root: $TARGET"; fi
if [ "$t_canon" = "$SOURCE_BOOT" ]; then die 2 "target equals source boot: $TARGET"; fi
if [ "$SOURCE" != / ]; then
  case "$t_canon" in
    "$SOURCE"/*) die 2 "target lies inside source tree: $TARGET" ;;
  esac
fi

if [ "$IS_BLOCK" = 1 ]; then
  [ "$t_canon" = /dev/mmcblk1 ] || die 2 "block device target must be /dev/mmcblk1 eMMC (got $t_canon)"
  [ "$(id -u)" = 0 ] || die 2 "root required for block device target $TARGET"
fi

# Required host/board tools (mandatory; clear package name on failure).
SFDISK=$(find_required sfdisk) || die 2 "required tool missing: sfdisk (install package: util-linux)"
MKFS_VFAT=$(find_required mkfs.vfat) || die 2 "required tool missing: mkfs.vfat (install package: dosfstools)"
FSCK_VFAT=$(find_required fsck.vfat || find_required fsck.fat) || die 2 "required tool missing: fsck.vfat (install package: dosfstools)"
MKE2FS=$(find_required mke2fs) || die 2 "required tool missing: mke2fs (install package: e2fsprogs)"
E2FSCK=$(find_required e2fsck) || die 2 "required tool missing: e2fsck (install package: e2fsprogs)"
DEBUGFS=$(find_required debugfs) || die 2 "required tool missing: debugfs (install package: e2fsprogs)"
FINDMNT=$(find_required findmnt) || die 2 "required tool missing: findmnt (install package: util-linux)"
BLKID=$(find_required blkid) || die 2 "required tool missing: blkid (install package: util-linux)"
DD=$(find_required dd) || die 2 "required tool missing: dd (install package: coreutils)"
TAR=$(find_required tar) || die 2 "required tool missing: tar (install package: tar)"
SHA256SUM=$(find_required sha256sum) || die 2 "required tool missing: sha256sum (install package: coreutils)"
DF=$(find_required df) || die 2 "required tool missing: df (install package: coreutils)"

# Optional tools and fallbacks (PATH only so tests can hide them).
MCOPY=$(find_tool mcopy || true)
MDIR=$(find_tool mdir || true)
MOUNT=$(find_required mount || true)
UMOUNT=$(find_required umount || true)
RSYNC=$(find_tool rsync || true)
UUIDGEN=$(find_tool uuidgen || true)
ALLOW_MOUNT=${CORBIAN_EMMC_ALLOW_MOUNT:-0}
if [ -n "$MCOPY" ] && [ -n "$MDIR" ]; then
  FAT_MODE=mtools
elif [ -n "$MOUNT" ] && [ -n "$UMOUNT" ] && { [ "$IS_BLOCK" = 1 ] || [ "$ALLOW_MOUNT" = 1 ]; }; then
  FAT_MODE=mount
elif [ "$IS_BLOCK" = 1 ]; then
  die 2 "required tool missing: mcopy/mdir (install package: mtools) or mount/umount (install package: util-linux)"
else
  die 2 "required tool missing: mcopy/mdir (install package: mtools); mount fallback needs a block device target or CORBIAN_EMMC_ALLOW_MOUNT=1"
fi

# Probe optional tar features once.
if "$TAR" --xattrs -cf /dev/null --files-from /dev/null 2>/dev/null; then
  TAR_XATTRS=--xattrs
else
  log "WARNING: tar does not support --xattrs; xattrs will not be preserved"
fi
if "$TAR" --acls -cf /dev/null --files-from /dev/null 2>/dev/null; then
  TAR_ACLS=--acls
else
  log "WARNING: tar does not support --acls; ACLs will not be preserved"
fi

# Never touch a mounted/active device or any target partition/child.
# Fail closed: any mount/swap source under the target prefix or on the eMMC
# target device family (/dev/mmcblk1, /dev/mmcblk1p*, /dev/mmcblk1boot*) is
# rejected. The installer must run from the SD card (or in image-file mode).
path_canon() {
  if [ -n "${1:-}" ]; then
    readlink -f "$1" 2>/dev/null || printf '%s' "$1"
  fi
}
reject_if_active() {
  mpath=$1
  [ -n "$mpath" ] || return 0
  mcanon=$(path_canon "$mpath")
  [ -n "$mcanon" ] || return 0
  case "$mcanon" in
    "$t_canon"|"$t_canon"*)
      die 2 "target or a target partition is mounted/active: $TARGET ($mpath)" ;;
  esac
  case "$mcanon" in
    /dev/mmcblk1|/dev/mmcblk1p*|/dev/mmcblk1boot*|/dev/mmcblk1rpmb)
      die 2 "eMMC install target device is mounted/active; run the installer from the SD card: $mpath" ;;
  esac
  return 0
}
mounted=$("$FINDMNT" -rn -o SOURCE 2>/dev/null || true)
for msrc in $mounted; do
  [ -n "$msrc" ] || continue
  reject_if_active "$msrc"
done
for mp in / /boot; do
  mdev=$("$FINDMNT" -no SOURCE "$mp" 2>/dev/null || true)
  [ -n "$mdev" ] && reject_if_active "$mdev"
done
if [ -r /proc/swaps ]; then
  while IFS=' ' read -r swpath _rest; do
    case "$swpath" in
      /*) reject_if_active "$swpath" ;;
    esac
  done < /proc/swaps
fi

# Source filesystem type checks (live system only).
if [ "$SOURCE" = / ]; then
  root_type=$("$FINDMNT" -no FSTYPE / 2>/dev/null || true)
  boot_type=$("$FINDMNT" -no FSTYPE /boot 2>/dev/null || true)
  [ "$root_type" = ext4 ] || die 2 "source / is not ext4 (found: ${root_type:-none})"
  [ "$boot_type" = vfat ] || die 2 "source /boot is not vfat (found: ${boot_type:-none})"
else
  log "source fixture tree: $SOURCE (mount fstype checks skipped)"
fi

# Required boot payload on the source.
for f in boot.cmd boot.scr corbian.env Image uInitrd \
         dtb/sophgo/sg2000-milkv-duo-s.dtb overlay-user/corbian-c906l.dtbo; do
  [ -s "$SOURCE_BOOT/$f" ] || die 2 "source boot file missing or empty: $f"
done

# FIP source selection and validation (same rules as corbian-firmware-fip).
if [ -z "$FIP_SOURCE" ]; then
  if [ -r /usr/lib/corbian/firmware/fip-duos-emmc.bin ]; then
    FIP_SOURCE=/usr/lib/corbian/firmware/fip-duos-emmc.bin
  elif [ -r "$BOOT_FIP" ]; then
    FIP_SOURCE=$BOOT_FIP
  else
    die 2 "eMMC FIP source missing (expected /usr/lib/corbian/firmware/fip-duos-emmc.bin or $BOOT_FIP)"
  fi
fi
[ -r "$FIP_SOURCE" ] || die 2 "eMMC FIP source not readable: $FIP_SOURCE"
if [ -z "$FIP_SHA" ]; then
  for c in "$FIP_SOURCE.sha256" /usr/lib/corbian/firmware/fip-duos-emmc.sha256; do
    if [ -r "$c" ]; then FIP_SHA=$c; break; fi
  done
  [ -n "$FIP_SHA" ] || die 2 "FIP SHA256 reference missing for $FIP_SOURCE"
fi
[ -r "$FIP_SHA" ] || die 2 "FIP SHA256 file not readable: $FIP_SHA"
fip_want=$(awk '{print $1; exit}' "$FIP_SHA" | tr 'A-F' 'a-f')
case "$fip_want" in
  ''|*[!0-9a-f]*) die 2 "malformed FIP SHA256 in $FIP_SHA" ;;
esac
[ "${#fip_want}" = 64 ] || die 2 "malformed FIP SHA256 in $FIP_SHA"
fip_got=$(sha256sum "$FIP_SOURCE" | cut -d' ' -f1)
[ "$fip_got" = "$fip_want" ] || die 2 "FIP SHA256 mismatch for $FIP_SOURCE"
fip_size=$(stat -c %s "$FIP_SOURCE")
[ "$fip_size" -gt 0 ] || die 2 "FIP source is empty: $FIP_SOURCE"
[ $((fip_size % 512)) -eq 0 ] || die 2 "FIP is not 512-byte aligned: $FIP_SOURCE"
fip_sectors=$((fip_size / 512))
[ "$fip_sectors" -le 2048 ] || die 2 "FIP exceeds 1 MiB (2048 sectors): $FIP_SOURCE"

# Target size and partition geometry.
if [ "$IS_BLOCK" = 1 ]; then
  if command -v blockdev >/dev/null 2>&1; then
    t_bytes=$(blockdev --getsize64 "$TARGET")
  else
    t_bytes=$(( $(cat "/sys/class/block/$(basename "$t_canon")/size") * 512 ))
  fi
else
  t_bytes=$(stat -c %s "$TARGET")
fi
usable_sectors=$((t_bytes / 512))
if [ "$usable_sectors" -le "$P2_START" ]; then
  die 2 "target too small: $t_bytes bytes"
fi
p2_sect=$(( ((usable_sectors - P2_START) / 2048) * 2048 ))
used_kb=$(du -skx "$SOURCE" 2>/dev/null | awk '{print $1; exit}')
[ -n "$used_kb" ] || used_kb=0
used_bytes=$((used_kb * 1024))
min_bytes=$IMAGE_MIN_BYTES
root_need=$((P2_START * 512 + used_bytes + RESERVE_BYTES))
[ "$root_need" -gt "$min_bytes" ] && min_bytes=$root_need
if [ "$t_bytes" -lt "$min_bytes" ]; then
  die 2 "target too small: $t_bytes bytes, need at least $min_bytes (source used $used_bytes + 64 MiB reserve)"
fi
[ "$p2_sect" -ge "$P2_MIN_SECT" ] || die 2 "target too small for the eMMC partition layout ($p2_sect sectors)"

# Image-file mode boot0 emulation precondition.
BOOT0_EMU="$TARGET.boot0"
if [ "$IS_BLOCK" = 0 ] && [ -e "$BOOT0_EMU" ]; then
  [ -f "$BOOT0_EMU" ] || die 2 "boot0 emulation path is not a regular file: $BOOT0_EMU"
  [ "$(stat -c %s "$BOOT0_EMU")" = 4194304 ] || die 2 "boot0 emulation file size is not 4 MiB: $BOOT0_EMU"
fi

# UUID reservations: fixed image UUIDs and source image-medium values.
reserved_uuids="c0b1a001-0000-4000-8000-000000000001 c0b1a002-0000-4000-8000-000000000002"
reserved_fats="4342-3031 4342-3032"
src_medium="$SOURCE/etc/corbian/image-medium"
if [ -r "$src_medium" ]; then
  u=$(sed -n 's/^root_uuid=//p' "$src_medium" | head -n 1)
  [ -n "$u" ] && reserved_uuids="$reserved_uuids $u"
  f=$(sed -n 's/^boot_fat_uuid=//p' "$src_medium" | head -n 1)
  [ -n "$f" ] && reserved_fats="$reserved_fats $f"
fi

new_uuid() {
  n=0
  while [ "$n" -lt 20 ]; do
    u=""
    if [ -n "$UUIDGEN" ]; then
      u=$("$UUIDGEN" 2>/dev/null || true)
    fi
    if [ -z "$u" ] && [ -r /proc/sys/kernel/random/uuid ]; then
      u=$(cat /proc/sys/kernel/random/uuid 2>/dev/null || true)
    fi
    if [ -z "$u" ]; then
      # Fallback: 16 random bytes as RFC 4122 version 4 UUID.
      u=$(od -An -N16 -tu1 /dev/urandom | awk '{
        for (i=1; i<=16; i++) b[i]=$i;
        b[7]=(b[7]%16)+64;
        b[9]=(b[9]%64)+128;
        s="";
        for (i=1; i<=16; i++) {
          s=s sprintf("%02x", b[i]);
          if (i==4 || i==6 || i==8 || i==10) s=s "-";
        }
        print s;
      }')
    fi
    case "$u" in
      ????????-????-????-????-????????????) ;;
      *) u="" ;;
    esac
    if [ -n "$u" ]; then
      case " $reserved_uuids " in
        *" $u "*) ;;
        *) printf '%s\n' "$u"; return 0 ;;
      esac
    fi
    n=$((n + 1))
  done
  die 2 "could not generate a unique root UUID"
}

new_fat_id() {
  n=0
  while [ "$n" -lt 20 ]; do
    hex=$(od -An -N4 -tx1 /dev/urandom | tr -d ' \n' | tr 'a-f' 'A-F')
    fmt="${hex%????}-${hex#????}"
    case " $reserved_fats " in
      *" $fmt "*) ;;
      *) printf '0x%s %s\n' "$hex" "$fmt"; return 0 ;;
    esac
    n=$((n + 1))
  done
  die 2 "could not generate a unique FAT boot id"
}

ext4_exists() {
  out=$("$DEBUGFS" -R "stat $2" "$1" 2>&1 || true)
  case "$out" in
    *"File not found"*) return 1 ;;
    *) return 0 ;;
  esac
}

dir_names() {
  "$DEBUGFS" -R "ls -p $2" "$1" 2>/dev/null |
    awk -F/ '{for (i=NF; i>=1; i--) if ($i!="") {print $i; break}}' |
    grep -Ev '^(\.|\.\.)$' || true
}

# Mount fallback for FAT boot images (mtools missing).
mount_fat_image() {
  img=$1 mnt=$2 ro=$3
  if [ "$ro" = 1 ]; then opts="loop,ro,umask=0000"; else opts="loop,umask=0000"; fi
  "$MOUNT" -t vfat -o "$opts" "$img" "$mnt" || return 1
  MOUNT_POINT=$mnt
  return 0
}

umount_fat_image() {
  mnt=${MOUNT_POINT:-}
  [ -n "$mnt" ] || return 0
  if [ -z "${UMOUNT:-}" ]; then
    log "ERROR: cannot unmount $mnt: umount tool missing"
    return 1
  fi
  if ! "$UMOUNT" "$mnt"; then
    log "ERROR: umount failed for $mnt; keeping mount point mounted"
    return 1
  fi
  rm -rf "$mnt" || true
  MOUNT_POINT=""
  return 0
}

# Root staging without rsync: tar pipeline through a FIFO (checks both sides).
tar_copy_root() {
  fifo="$work/root.tar.fifo"
  rm -f "$fifo" "$work/tar.failed"
  mkfifo "$fifo" || die 3 "mkfifo failed for tar staging"
  (
    if "$TAR" -C "$SOURCE" --numeric-owner $TAR_XATTRS $TAR_ACLS \
      --exclude=./proc --exclude='./proc/*' \
      --exclude=./sys --exclude='./sys/*' \
      --exclude=./dev --exclude='./dev/*' \
      --exclude=./run --exclude='./run/*' \
      --exclude=./tmp --exclude='./tmp/*' \
      --exclude=./mnt --exclude='./mnt/*' \
      --exclude=./media --exclude='./media/*' \
      --exclude=./lost+found --exclude='./lost+found/*' \
      -cf "$fifo" .; then
      :
    else
      printf 'failed\n' > "$work/tar.failed"
    fi
  ) &
  tpid=$!
  if "$TAR" -C "$stage" --numeric-owner $TAR_XATTRS $TAR_ACLS -xpf "$fifo"; then
    :
  else
    kill "$tpid" 2>/dev/null || true
    wait "$tpid" 2>/dev/null || true
    rm -f "$fifo"
    die 3 "tar staging extraction failed"
  fi
  wait "$tpid" 2>/dev/null || true
  if [ -e "$work/tar.failed" ]; then
    rm -f "$fifo"
    die 3 "tar staging creation failed"
  fi
  rm -f "$fifo"
}

# Copy a small directory tree (boot payload) without mtools.
tar_copy_small() {
  src=$1 dst=$2
  fifo="$work/small.tar.fifo"
  rm -f "$fifo" "$work/tar.failed"
  mkfifo "$fifo" || die 3 "mkfifo failed for FAT copy"
  (
    if "$TAR" -C "$src" -cf "$fifo" .; then
      :
    else
      printf 'failed\n' > "$work/tar.failed"
    fi
  ) &
  tpid=$!
  if "$TAR" -C "$dst" --no-same-owner --no-same-permissions -xf "$fifo"; then
    :
  else
    kill "$tpid" 2>/dev/null || true
    wait "$tpid" 2>/dev/null || true
    rm -f "$fifo"
    die 3 "tar copy to FAT image failed"
  fi
  wait "$tpid" 2>/dev/null || true
  if [ -e "$work/tar.failed" ]; then
    rm -f "$fifo"
    die 3 "tar creation for FAT image failed"
  fi
  rm -f "$fifo"
}

verify_target() {
  base=$1
  # Verification copies the FAT and ext4 partitions to a temporary tree.
  # Prefer CORBIAN_EMMC_TMPDIR, then TMPDIR, then /tmp, and check free space
  # beforehand (/tmp may be a small tmpfs on the board).
  vbase=""
  for cand in "${CORBIAN_EMMC_TMPDIR:-}" "${TMPDIR:-}" /tmp; do
    if [ -n "$cand" ] && [ -d "$cand" ] && [ -w "$cand" ]; then
      vbase=$cand; break
    fi
  done
  [ -n "$vbase" ] || die 4 "no writable temporary directory for verification (set CORBIAN_EMMC_TMPDIR)"
  need_kb=$(( 256 * 1024 + (p2_sect * 512) / 1024 + 65536 ))
  free_kb=$("$DF" -Pk "$vbase" 2>/dev/null | awk 'NR==2 {print $4}')
  [ -n "$free_kb" ] || die 4 "cannot determine free space in $vbase (df failed)"
  case "$free_kb" in
    ''|*[!0-9]*) die 4 "cannot determine free space in $vbase (df returned '$free_kb')" ;;
  esac
  if [ "$free_kb" -lt "$need_kb" ]; then
    die 4 "insufficient free space in $vbase for verification: need ${need_kb} KiB, have ${free_kb} KiB (set CORBIAN_EMMC_TMPDIR to a directory with enough space, e.g. on the SD card)"
  fi
  if [ "$vbase" = /tmp ]; then
    log "WARNING: verification staging uses /tmp (${need_kb} KiB needed); /tmp may be a small tmpfs, set CORBIAN_EMMC_TMPDIR to use another directory"
  fi
  vwork=$(mktemp -d "${vbase%/}/corbian-install-emmc-verify.XXXXXX") || die 4 "mktemp failed"
  log "verifying target $TARGET"

  sf=$("$SFDISK" -d "$TARGET" 2>/dev/null) || die 4 "sfdisk -d failed on $TARGET"
  printf '%s\n' "$sf" | grep -Eq 'label-id: 0x43423032' || die 4 "partition disk id mismatch"
  printf '%s\n' "$sf" | grep -Eq 'start= *2048, size= *524288, type=c, bootable' || die 4 "partition 1 layout mismatch"
  printf '%s\n' "$sf" | grep -Eq "start= *526336, size= *$p2_sect, type=83" || die 4 "partition 2 layout mismatch"

  fat_check="$vwork/boot.fat"
  ext4_check="$vwork/root.ext4"
  "$DD" if="$TARGET" of="$fat_check" bs=1M skip=1 count=256 conv=sparse status=none || die 4 "cannot read boot partition"
  "$DD" if="$TARGET" of="$ext4_check" bs=1M skip=$((P2_START / 2048)) count=$((p2_sect / 2048)) conv=sparse status=none || die 4 "cannot read root partition"
  "$FSCK_VFAT" -n "$fat_check" >/dev/null 2>&1 || die 4 "fsck.vfat reported errors"
  "$E2FSCK" -fn "$ext4_check" >/dev/null 2>&1 || die 4 "e2fsck reported errors"

  imgmed=$("$DEBUGFS" -R 'cat /etc/corbian/image-medium' "$ext4_check" 2>/dev/null) || die 4 "image-medium unreadable"
  [ "$(printf '%s\n' "$imgmed" | wc -l | tr -d ' ')" = 4 ] || die 4 "image-medium must have 4 lines"
  v_medium=$(printf '%s\n' "$imgmed" | sed -n 's/^medium=//p')
  v_root=$(printf '%s\n' "$imgmed" | sed -n 's/^root_uuid=//p')
  v_fat=$(printf '%s\n' "$imgmed" | sed -n 's/^boot_fat_uuid=//p')
  v_fipmed=$(printf '%s\n' "$imgmed" | sed -n 's/^fip_medium=//p')
  [ "$v_medium" = emmc ] || die 4 "image-medium medium is not emmc"
  [ "$v_fipmed" = emmc ] || die 4 "image-medium fip_medium is not emmc"
  [ -n "$v_root" ] && [ -n "$v_fat" ] || die 4 "image-medium UUID fields empty"
  case " $reserved_uuids " in *" $v_root "*) die 4 "root UUID is not unique: $v_root" ;; esac
  case " $reserved_fats " in *" $v_fat "*) die 4 "boot FAT id is not unique: $v_fat" ;; esac

  got_root=$("$BLKID" -p -o value -s UUID "$ext4_check" 2>/dev/null || true)
  got_fat=$("$BLKID" -p -o value -s UUID "$fat_check" 2>/dev/null || true)
  [ "$got_root" = "$v_root" ] || die 4 "ext4 UUID $got_root does not match image-medium $v_root"
  [ "$got_fat" = "$v_fat" ] || die 4 "FAT UUID $got_fat does not match image-medium $v_fat"

  fstab=$("$DEBUGFS" -R 'cat /etc/fstab' "$ext4_check" 2>/dev/null) || die 4 "fstab unreadable"
  printf '%s\n' "$fstab" | grep -qF "UUID=$v_root / ext4 defaults,noatime 0 1" || die 4 "fstab root entry mismatch"
  printf '%s\n' "$fstab" | grep -qF "UUID=$v_fat /boot vfat defaults,umask=0077 0 2" || die 4 "fstab boot entry mismatch"
  if printf '%s\n' "$fstab" | grep -q 'nofail'; then die 4 "fstab must not use nofail"; fi

  hostn=$("$DEBUGFS" -R 'cat /etc/hostname' "$ext4_check" 2>/dev/null) || die 4 "hostname unreadable"
  [ "$hostn" = corbian-duos ] || die 4 "hostname reset mismatch: $hostn"
  hosts=$("$DEBUGFS" -R 'cat /etc/hosts' "$ext4_check" 2>/dev/null) || die 4 "hosts unreadable"
  printf '%s\n' "$hosts" | grep -q '^127\.0\.1\.1 corbian-duos$' || die 4 "hosts reset mismatch"
  ext4_exists "$ext4_check" /etc/machine-id || die 4 "machine-id missing"
  mid=$("$DEBUGFS" -R 'cat /etc/machine-id' "$ext4_check" 2>/dev/null || true)
  [ -z "$mid" ] || die 4 "machine-id is not empty"
  if dir_names "$ext4_check" /etc/ssh | grep -q '^ssh_host_'; then
    die 4 "SSH host keys were not removed"
  fi
  for p in /var/lib/corbian/first-boot-done /var/lib/corbian/boot-confirmed /var/lib/corbian/boot-pending; do
    if ext4_exists "$ext4_check" "$p"; then die 4 "first-boot marker still present: $p"; fi
  done
  [ -z "$(dir_names "$ext4_check" /boot)" ] || die 4 "/boot in ext4 root is not empty"
  [ -z "$(dir_names "$ext4_check" /var/log)" ] || die 4 "/var/log is not empty"
  [ -z "$(dir_names "$ext4_check" /tmp)" ] || die 4 "/tmp is not empty"

  if [ "$FAT_MODE" = mtools ]; then
    envf="$vwork/corbian.env"
    "$MCOPY" -i "$fat_check" ::/corbian.env "$envf" >/dev/null 2>&1 || die 4 "corbian.env missing on boot FAT"
    grep -q "^rootdev=UUID=$v_root\$" "$envf" || die 4 "corbian.env rootdev mismatch"
    stf="$vwork/sophgo-storage.txt"
    "$MCOPY" -i "$fat_check" ::/sophgo-storage.txt "$stf" >/dev/null 2>&1 || die 4 "sophgo-storage.txt missing on boot FAT"
    [ "$(tr -d '\r\n' < "$stf")" = emmc ] || die 4 "sophgo-storage.txt is not emmc"
    for f in boot.cmd boot.scr corbian.env Image uInitrd fip.bin sophgo-storage.txt \
             dtb/sophgo/sg2000-milkv-duo-s.dtb overlay-user/corbian-c906l.dtbo; do
      "$MDIR" -i "$fat_check" "::/$f" >/dev/null 2>&1 || die 4 "boot FAT missing file: /$f"
    done
    fatfip="$vwork/fat-fip.bin"
    "$MCOPY" -i "$fat_check" ::/fip.bin "$fatfip" >/dev/null 2>&1 || die 4 "boot FAT fip.bin missing"
    [ "$(sha256sum "$fatfip" | cut -d' ' -f1)" = "$fip_got" ] || die 4 "boot FAT fip.bin SHA mismatch"
  else
    fmnt="$vwork/fat-mnt"
    mkdir -p "$fmnt" || die 4 "cannot create FAT mount point"
    mount_fat_image "$fat_check" "$fmnt" 1 || die 4 "mount -t vfat failed for boot FAT verification"
    [ -f "$fmnt/corbian.env" ] || die 4 "corbian.env missing on boot FAT"
    grep -q "^rootdev=UUID=$v_root\$" "$fmnt/corbian.env" || die 4 "corbian.env rootdev mismatch"
    [ -f "$fmnt/sophgo-storage.txt" ] || die 4 "sophgo-storage.txt missing on boot FAT"
    [ "$(tr -d '\r\n' < "$fmnt/sophgo-storage.txt")" = emmc ] || die 4 "sophgo-storage.txt is not emmc"
    for f in boot.cmd boot.scr corbian.env Image uInitrd fip.bin sophgo-storage.txt \
             dtb/sophgo/sg2000-milkv-duo-s.dtb overlay-user/corbian-c906l.dtbo; do
      [ -f "$fmnt/$f" ] || die 4 "boot FAT missing file: /$f"
    done
    [ "$(sha256sum "$fmnt/fip.bin" | cut -d' ' -f1)" = "$fip_got" ] || die 4 "boot FAT fip.bin SHA mismatch"
    umount_fat_image || die 4 "umount failed for boot FAT verification"
  fi

  if [ "$IS_BLOCK" = 1 ]; then
    b0="${t_canon}boot0"
    [ -b "$b0" ] || die 4 "boot0 device missing: $b0"
  else
    b0="$BOOT0_EMU"
    [ -f "$b0" ] || die 4 "boot0 emulation file missing: $b0"
    [ "$(stat -c %s "$b0")" = 4194304 ] || die 4 "boot0 emulation file size is not 4 MiB"
  fi
  for off in 0 2048; do
    got=$(dd if="$b0" bs=512 skip="$off" count="$fip_sectors" status=none 2>/dev/null | sha256sum | cut -d' ' -f1)
    [ "$got" = "$fip_got" ] || die 4 "boot0 FIP SHA mismatch at sector $off"
  done

  # File hash sample: compare extracted files against the base tree.
  find "$base" -xdev -maxdepth 4 -type f 2>/dev/null | sort > "$vwork/all.txt" || true
  sample_count=0
  while IFS= read -r f; do
    [ "$sample_count" -lt 8 ] || break
    if [ "$base" = / ]; then rel=${f#/}; else rel=${f#"$base"/}; fi
    [ -n "$rel" ] || continue
    case "$rel" in
      *" "*) continue ;;
      proc/*|sys/*|dev/*|run/*|tmp/*|mnt/*|media/*|lost+found/*|boot/*|\
      var/log/*|var/lib/corbian/*|etc/ssh/*|etc/fstab|etc/corbian/image-medium|\
      etc/hostname|etc/hosts|etc/machine-id) continue ;;
    esac
    rm -f "$vwork/sample.bin"
    "$DEBUGFS" -R "dump /$rel $vwork/sample.bin" "$ext4_check" >/dev/null 2>&1 || die 4 "sample file missing on target: /$rel"
    [ -f "$vwork/sample.bin" ] || die 4 "sample dump failed: /$rel"
    sh_src=$(sha256sum "$base/$rel" | cut -d' ' -f1)
    sh_dst=$(sha256sum "$vwork/sample.bin" | cut -d' ' -f1)
    [ "$sh_src" = "$sh_dst" ] || die 4 "sample file hash mismatch: /$rel"
    sample_count=$((sample_count + 1))
  done < "$vwork/all.txt"
  log "verified target ($sample_count sample files checked)"
}

# Verify-only mode never writes.
if [ "$VERIFY_ONLY" = 1 ]; then
  verify_target "$SOURCE"
  exit 0
fi

ROOT_UUID=$(new_uuid) || exit 2
[ -n "$ROOT_UUID" ] || die 2 "empty root UUID"
fatpair=$(new_fat_id) || exit 2
FAT_ID=${fatpair%% *}
FAT_FMT=${fatpair#* }
[ "$FAT_ID" != "$FAT_FMT" ] && [ -n "$FAT_FMT" ] || die 2 "empty FAT id"

log "source: $SOURCE (boot $SOURCE_BOOT)"
if [ "$IS_BLOCK" = 1 ]; then
  log "target: $TARGET (block device, $t_bytes bytes)"
else
  log "target: $TARGET (image file, $t_bytes bytes)"
fi
log "layout: disk-id $DISK_ID, p1 start=$P1_START size=$P1_SECT type=c bootable, p2 start=$P2_START size=$p2_sect type=83"
log "new UUIDs: root=$ROOT_UUID boot_fat=$FAT_FMT"
log "FIP: $FIP_SOURCE sha256=$fip_got sectors=$fip_sectors -> boot0 sectors 0 and 2048"

if [ "$DO_WRITE" != 1 ]; then
  log "DRY-RUN: preflight OK, no writes performed (use --yes to write)"
  exit 0
fi

# Backup boot0/boot1 and partition table on a real board run.
if [ "$IS_BLOCK" = 1 ]; then
  bdir="/var/backups/corbian/install-emmc/$(date -u +%Y%m%dT%H%M%SZ)"
  mkdir -p "$bdir" || die 3 "cannot create backup directory: $bdir"
  for part in boot0 boot1; do
    p="${t_canon}$part"
    if [ -b "$p" ]; then
      "$DD" if="$p" of="$bdir/$part.bin" bs=512 count=8192 status=none || die 3 "backup of $p failed"
    fi
  done
  "$SFDISK" -d "$TARGET" > "$bdir/sfdisk.txt" 2>/dev/null || : > "$bdir/sfdisk.txt"
  sync
  log "backup written to $bdir"
fi

work=$(mktemp -d "${TMPDIR:-/tmp}/corbian-install-emmc.XXXXXX") || die 3 "mktemp failed"
stage="$work/stage"
fatdir="$work/fat"
fat_img="$work/boot.fat"
ext4_img="$work/root.ext4"
mkdir -p "$stage" "$fatdir" || die 3 "cannot create work directories"

# Copy the source root filesystem into a staging tree (excludes virtual dirs).
if [ -n "$RSYNC" ]; then
  src_for_rsync="$SOURCE"
  [ "$src_for_rsync" = / ] || src_for_rsync="$SOURCE/"
  log "staging root filesystem with rsync"
  "$RSYNC" -aHAX --numeric-ids --one-file-system \
    --exclude=/proc --exclude=/sys --exclude=/dev --exclude=/run \
    --exclude=/tmp --exclude=/mnt --exclude=/media --exclude=/lost+found \
    "$src_for_rsync" "$stage/" || die 3 "rsync staging failed"
else
  log "rsync missing; staging root filesystem with tar pipeline"
  tar_copy_root
fi

# First-boot reset identical to the image build, plus clone specifics.
mkdir -p "$stage/etc/ssh" "$stage/etc/corbian" "$stage/var/lib/corbian" "$stage/var/log" "$stage/tmp" || die 3 "mkdir failed"
: > "$stage/etc/machine-id" || die 3 "cannot reset machine-id"
rm -f "$stage"/etc/ssh/ssh_host_* || die 3 "cannot remove SSH host keys"
rm -rf "$stage/var/lib/corbian/first-boot-done" "$stage/var/lib/corbian/boot-confirmed" || die 3 "cannot remove first-boot markers"
if [ -e "$stage/var/lib/corbian/boot-pending" ]; then
  log "dropping copied var/lib/corbian/boot-pending"
fi
rm -f "$stage/var/lib/corbian/boot-pending" || die 3 "cannot remove boot-pending"
printf 'corbian-duos\n' > "$stage/etc/hostname" || die 3 "cannot write hostname"
if [ -f "$stage/etc/hosts" ] && grep -q '^127\.0\.1\.1' "$stage/etc/hosts"; then
  sed -i 's/^127\.0\.1\.1.*/127.0.1.1 corbian-duos/' "$stage/etc/hosts" || die 3 "cannot update hosts"
elif [ -f "$stage/etc/hosts" ]; then
  printf '127.0.1.1 corbian-duos\n' >> "$stage/etc/hosts" || die 3 "cannot update hosts"
else
  printf '127.0.0.1 localhost\n127.0.1.1 corbian-duos\n::1 localhost ip6-localhost\n' > "$stage/etc/hosts" || die 3 "cannot write hosts"
fi
rm -rf "$stage/var/log" "$stage/tmp" "$stage/boot" || die 3 "cannot clear log/tmp/boot"
mkdir -p "$stage/var/log" "$stage/tmp" "$stage/boot" || die 3 "cannot recreate cleared dirs"
chmod 0755 "$stage/boot" || true
chown 0:0 "$stage/tmp" 2>/dev/null || true
chmod 1777 "$stage/tmp" || die 3 "cannot set /tmp mode 1777"

cat > "$stage/etc/fstab" <<FSTAB || die 3 "cannot write fstab"
# CorBian emmc media
UUID=$ROOT_UUID / ext4 defaults,noatime 0 1
UUID=$FAT_FMT /boot vfat defaults,umask=0077 0 2
FSTAB
cat > "$stage/etc/corbian/image-medium" <<MED || die 3 "cannot write image-medium"
medium=emmc
root_uuid=$ROOT_UUID
boot_fat_uuid=$FAT_FMT
fip_medium=emmc
MED
chmod 0644 "$stage/etc/fstab" "$stage/etc/corbian/image-medium" || true

# Boot payload for the FAT16 partition.
mkdir -p "$fatdir/dtb/sophgo" "$fatdir/overlay-user" || die 3 "mkdir boot failed"
for f in boot.cmd boot.scr Image uInitrd; do
  cp "$SOURCE_BOOT/$f" "$fatdir/$f" || die 3 "cannot copy boot file: $f"
done
cp "$SOURCE_BOOT/dtb/sophgo/sg2000-milkv-duo-s.dtb" "$fatdir/dtb/sophgo/" || die 3 "cannot copy dtb"
if [ -d "$SOURCE_BOOT/dtb/sophgo/overlay" ]; then
  mkdir -p "$fatdir/dtb/sophgo/overlay" || die 3 "mkdir overlay failed"
  cp -R "$SOURCE_BOOT/dtb/sophgo/overlay/." "$fatdir/dtb/sophgo/overlay/" || die 3 "cannot copy dtb overlay"
fi
cp "$SOURCE_BOOT/overlay-user/corbian-c906l.dtbo" "$fatdir/overlay-user/" || die 3 "cannot copy c906l overlay"
[ -f "$SOURCE_BOOT/overlay-user/usb-device.dtbo" ] &&
  cp "$SOURCE_BOOT/overlay-user/usb-device.dtbo" "$fatdir/overlay-user/" || true
cp "$FIP_SOURCE" "$fatdir/fip.bin" || die 3 "cannot stage FIP"
printf 'emmc\n' > "$fatdir/sophgo-storage.txt" || die 3 "cannot write sophgo-storage.txt"
cp "$SOURCE_BOOT/corbian.env" "$fatdir/corbian.env" || die 3 "cannot copy corbian.env"
if grep -q '^rootdev=' "$fatdir/corbian.env"; then
  sed -i "s|^rootdev=.*|rootdev=UUID=$ROOT_UUID|" "$fatdir/corbian.env" || die 3 "cannot update corbian.env"
else
  printf 'rootdev=UUID=%s\n' "$ROOT_UUID" >> "$fatdir/corbian.env" || die 3 "cannot update corbian.env"
fi

log "creating FAT16 boot image"
truncate -s $((P1_SECT * 512)) "$fat_img" || die 3 "cannot create FAT image"
"$MKFS_VFAT" -F 16 -n CORBIANBOOT -i "$FAT_ID" "$fat_img" >/dev/null || die 3 "mkfs.vfat failed"
if [ "$FAT_MODE" = mtools ]; then
  ( cd "$fatdir" || exit 1
    "$MCOPY" -s -m -i "$fat_img" boot.cmd boot.scr corbian.env Image uInitrd \
      fip.bin sophgo-storage.txt dtb overlay-user ::/ ) || die 3 "mcopy failed"
else
  log "mtools missing; populating FAT via temporary mount"
  fmnt="$work/fat-mnt"
  mkdir -p "$fmnt" || die 3 "cannot create FAT mount point"
  mount_fat_image "$fat_img" "$fmnt" 0 || die 3 "mount -t vfat -o loop failed for boot image"
  tar_copy_small "$fatdir" "$fmnt"
  sync
  umount_fat_image || die 3 "umount failed for boot image"
fi
got_fat=$("$BLKID" -p -o value -s UUID "$fat_img" 2>/dev/null || true)
[ "$got_fat" = "$FAT_FMT" ] || die 3 "new FAT UUID mismatch: got '$got_fat' expected '$FAT_FMT'"
"$FSCK_VFAT" -n "$fat_img" >/dev/null 2>&1 || die 3 "fsck.vfat failed on new boot image"

log "creating ext4 root image ($((p2_sect * 512)) bytes)"
truncate -s $((p2_sect * 512)) "$ext4_img" || die 3 "cannot create ext4 image"
"$MKE2FS" -q -t ext4 -b 4096 -m 0 -I 256 -U "$ROOT_UUID" \
  -E "hash_seed=$ROOT_UUID,lazy_itable_init=0,lazy_journal_init=0,nodiscard" \
  -d "$stage" -F "$ext4_img" >/dev/null || die 3 "mke2fs failed"
"$E2FSCK" -fn "$ext4_img" >/dev/null 2>&1 || die 3 "e2fsck failed on new root image"

# Image-file mode: clear the whole target first (sparse dd below skips zero
# blocks, so stale bytes from a previous image would survive otherwise).
if [ "$IS_BLOCK" = 0 ]; then
  : > "$TARGET" || die 3 "cannot truncate target image: $TARGET"
  truncate -s "$t_bytes" "$TARGET" || die 3 "cannot resize target image: $TARGET"
fi

log "writing partition table"
printf 'label: dos\nlabel-id: %s\nunit: sectors\nstart=%d, size=%d, type=c, bootable\nstart=%d, size=%d, type=83\n' \
  "$DISK_ID" "$P1_START" "$P1_SECT" "$P2_START" "$p2_sect" |
  "$SFDISK" --no-reread -q "$TARGET" >/dev/null || die 3 "sfdisk failed"

if [ "$IS_BLOCK" = 1 ]; then
  dd_conv="notrunc,fsync"
else
  dd_conv="sparse,notrunc"
fi
log "writing boot and root partitions"
"$DD" if="$fat_img" of="$TARGET" bs=1M seek=1 conv="$dd_conv" status=none || die 3 "writing boot partition failed"
"$DD" if="$ext4_img" of="$TARGET" bs=1M seek=$((P2_START / 2048)) conv="$dd_conv" status=none || die 3 "writing root partition failed"
sync

log "writing eMMC FIP (boot0 sectors 0 and 2048)"
if [ "$IS_BLOCK" = 1 ]; then
  b0="${t_canon}boot0"
  [ -b "$b0" ] || die 3 "boot0 device missing: $b0"
  sys="/sys/block/$(basename "$b0")"
  [ -w "$sys/force_ro" ] || die 3 "$sys/force_ro not writable"
  [ "$(cat "$sys/size" 2>/dev/null || echo 0)" = 8192 ] || die 3 "unexpected boot0 size (expected 8192 sectors)"
  echo 0 > "$sys/force_ro" || die 3 "cannot clear $sys/force_ro"
  FORCE_RO_PATH="$sys/force_ro"
  "$DD" if="$FIP_SOURCE" of="$b0" bs=512 seek=0 conv=fsync,notrunc status=none || die 3 "boot0 write at sector 0 failed"
  "$DD" if="$FIP_SOURCE" of="$b0" bs=512 seek=2048 conv=fsync,notrunc status=none || die 3 "boot0 write at sector 2048 failed"
  sync
else
  b0="$BOOT0_EMU"
  if [ -e "$b0" ]; then
    [ "$(stat -c %s "$b0")" = 4194304 ] || die 3 "boot0 emulation file size is not 4 MiB"
    # Clear stale content; FIP is written at sectors 0 and 2048 only.
    : > "$b0" || die 3 "cannot truncate boot0 emulation file"
  fi
  truncate -s 4194304 "$b0" || die 3 "cannot create/resize boot0 emulation file"
  "$DD" if="$FIP_SOURCE" of="$b0" bs=512 seek=0 conv=notrunc status=none || die 3 "boot0 emulation write at sector 0 failed"
  "$DD" if="$FIP_SOURCE" of="$b0" bs=512 seek=2048 conv=notrunc status=none || die 3 "boot0 emulation write at sector 2048 failed"
fi
for off in 0 2048; do
  got=$("$DD" if="$b0" bs=512 skip="$off" count="$fip_sectors" status=none 2>/dev/null | sha256sum | cut -d' ' -f1)
  [ "$got" = "$fip_got" ] || die 4 "boot0 FIP readback mismatch at sector $off"
done
if [ -n "$FORCE_RO_PATH" ]; then
  echo 1 > "$FORCE_RO_PATH" || die 3 "cannot restore force_ro"
  FORCE_RO_PATH=""
fi
sync

verify_target "$stage"
log "install-emmc complete: target $TARGET ready"
