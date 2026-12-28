#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
# Restore a backup created by scripts/board-backup.sh to eMMC block devices
# (or to regular-file test fixtures with --allow-file).
#
# Safety:
#  - verifies backup raw image hashes/sizes against meta/images.txt first;
#  - dry-run by default, writing requires --apply;
#  - refuses mounted partitions and too-small targets;
#  - resolves device names as <device>p1, <device>p2, <device>boot0,
#    <device>boot1 (e.g. /dev/mmcblk1 -> /dev/mmcblk1p1).
#
# Usage:
#   board-restore.sh --backup DIR --device /dev/mmcblk1 \
#     [--parts boot0,boot1,p1,p2,head16MiB|all] [--apply] [--allow-file]
#   board-restore.sh --backup DIR --root DIR --files [--apply]
#                   (restore /boot, /lib/modules and selected /etc files)
set -euo pipefail
BACKUP=""; DEVICE=""; ROOT=""; PARTS=""; APPLY=0; ALLOW_FILE=0; FILES=0
while [ $# -gt 0 ]; do
  case "$1" in
    --backup) BACKUP="$2"; shift 2 ;;
    --device) DEVICE="$2"; shift 2 ;;
    --root) ROOT="$2"; shift 2 ;;
    --parts) PARTS="$2"; shift 2 ;;
    --apply) APPLY=1; shift ;;
    --allow-file) ALLOW_FILE=1; shift ;;
    --files) FILES=1; shift ;;
    -h|--help) sed -n '2,18p' "$0"; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
done
die() { echo "ERROR: $*" >&2; exit 1; }
[ -n "$BACKUP" ] && [ -d "$BACKUP" ] || die "--backup DIR required"
[ -f "$BACKUP/meta/images.txt" ] || die "backup meta/images.txt missing"

verify_raw() {
  local name="$1"
  local line bytes sha file
  line="$(grep "^$name raw_bytes=" "$BACKUP/meta/images.txt" || true)"
  [ -n "$line" ] || die "no manifest entry for $name"
  bytes="$(sed -n 's/.*raw_bytes=\([0-9]*\).*/\1/p' <<<"$line")"
  sha="$(sed -n 's/.*raw_sha256=\([0-9a-f]*\).*/\1/p' <<<"$line")"
  file="$BACKUP/images/$name.raw.zst"
  [ -f "$file" ] || die "missing $file"
  zstd -t -q "$file" || die "zstd check failed: $file"
  local got sha2 size2
  got="$(zstd -dc "$file" | sha256sum | awk '{print $1}')"
  size2="$(zstd -dc "$file" | wc -c)"
  [ "$got" = "$sha" ] || die "sha256 mismatch for $name"
  [ "$size2" = "$bytes" ] || die "size mismatch for $name ($size2 != $bytes)"
}

if [ "$FILES" = "1" ]; then
  [ -n "$ROOT" ] && [ -d "$ROOT" ] || die "--root DIR required with --files"
  [ "$APPLY" = "1" ] || { echo "DRY-RUN: would restore boot/modules/etc into $ROOT"; exit 0; }
  for f in boot modules etc; do
    [ -f "$BACKUP/$f.tar.zst" ] || die "missing $f.tar.zst"
    zstd -t -q "$BACKUP/$f.tar.zst" || die "zstd check failed for $f.tar.zst"
  done
  zstd -dc "$BACKUP/boot.tar.zst" | tar -C "$ROOT" -xf -
  zstd -dc "$BACKUP/modules.tar.zst" | tar -C "$ROOT" -xf -
  zstd -dc "$BACKUP/etc.tar.zst" | tar -C "$ROOT" -xf -
  echo "restored file trees into $ROOT"
  exit 0
fi

[ -n "$DEVICE" ] || die "--device required"
[ -n "$PARTS" ] || die "--parts required"
[ "$PARTS" = "all" ] && PARTS="boot0,boot1,p1,p2"

check_target() {
  local t="$1" name="$2"
  [ -e "$t" ] || die "target does not exist: $t"
  if [ -b "$t" ]; then
    local want have
    want="$(sed -n "s/^$name raw_bytes=\([0-9]*\).*/\1/p" "$BACKUP/meta/images.txt")"
    have="$(blockdev --getsize64 "$t" 2>/dev/null || echo 0)"
    [ "$have" -ge "$want" ] || die "target $t too small ($have < $want)"
    if findmnt -n -S "$t" >/dev/null 2>&1; then die "target $t is mounted"; fi
  else
    [ "$ALLOW_FILE" = "1" ] || die "target $t is not a block device (use --allow-file for fixtures)"
  fi
}

IFS=, read -r -a plist <<<"$PARTS"
for part in "${plist[@]}"; do
  case "$part" in
    boot0|boot1) name="mmcblk1$part"; target="${DEVICE}${part}" ;;
    p1|p2) name="mmcblk1$part"; target="${DEVICE}${part}" ;;
    head16MiB) name="mmcblk1-head16MiB"; target="$DEVICE" ;;
    *) die "unknown part: $part" ;;
  esac
  verify_raw "$name"
  check_target "$target" "$name"
  if [ "$APPLY" = "0" ]; then
    echo "DRY-RUN: verified $name -> would write $target"
    continue
  fi
  if [ -b "$target" ]; then
    zstd -dc "$BACKUP/images/$name.raw.zst" \
      | dd of="$target" bs=4M conv=fsync status=none
  else
    truncate -s "$(sed -n "s/^$name raw_bytes=\([0-9]*\).*/\1/p" "$BACKUP/meta/images.txt")" "$target"
    zstd -dc "$BACKUP/images/$name.raw.zst" \
      | dd of="$target" bs=4M conv=notrunc status=none
  fi
  got="$(sha256sum "$target" | awk '{print $1}')"
  want="$(grep "^$name raw_bytes=" "$BACKUP/meta/images.txt" | sed -n "s/.*raw_sha256=\([0-9a-f]*\).*/\1/p")"
  [ "$got" = "$want" ] || die "post-restore hash mismatch on $target"
  echo "restored and verified: $name -> $target"
done
echo "restore complete (apply=$APPLY)"
