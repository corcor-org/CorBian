#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Read-only full backup of a running Milk-V Duo S (eMMC p1/p2/boot0/boot1,
# partition-table head, /boot, modules and selected /etc configuration).
# Uses SSH + sudo; never prints file contents. All images are zstd-compressed
# and verified by size and uncompressed SHA256.
#
# Usage:
#   board-backup.sh --dest DIR --ssh-config FILE --alias HOST --sudo CMD
#
# Environment (override only for tests): BOARD_BACKUP_RAW=0 to skip raw images.
set -euo pipefail
umask 077

DEST=""
SSH_CFG=""
ALIAS=""
SUDO=""
while [ $# -gt 0 ]; do
  case "$1" in
    --dest) DEST="$2"; shift 2 ;;
    --ssh-config) SSH_CFG="$2"; shift 2 ;;
    --alias) ALIAS="$2"; shift 2 ;;
    --sudo) SUDO="$2"; shift 2 ;;
    -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
done
[ -n "$DEST" ] && [ -n "$SSH_CFG" ] && [ -n "$ALIAS" ] && [ -n "$SUDO" ] || {
  echo "usage: $0 --dest DIR --ssh-config FILE --alias HOST --sudo CMD" >&2; exit 2; }
ssh_ro() { ssh -T -F "$SSH_CFG" -o BatchMode=yes -o ServerAliveInterval=15 -o ServerAliveCountMax=20 "$ALIAS" "$@"; }

mkdir -p "$DEST"/{images,meta,boot,modules,etc-root}
: > "$DEST/meta/fetch.log"
log() { echo "[$(date -u +%FT%TZ)] $*" | tee -a "$DEST/meta/fetch.log"; }

log "START board backup"
{
  echo "uname: $(ssh_ro 'uname -a')"
  echo "boot_id: $(ssh_ro 'cat /proc/sys/kernel/random/boot_id')"
  echo "cmdline: $(ssh_ro 'cat /proc/cmdline')"
  ssh_ro 'lsblk -b -o NAME,SIZE,TYPE,FSTYPE,LABEL,UUID,PARTUUID,MOUNTPOINTS'
  for b in mmcblk1 mmcblk1p1 mmcblk1p2 mmcblk1boot0 mmcblk1boot1; do
    echo "$b sectors=$(ssh_ro "cat /sys/class/block/$b/size 2>/dev/null || echo NA")"
  done
  $SUDO sfdisk -d /dev/mmcblk1 2>&1 || true
  ssh_ro 'mount; df -h / /boot 2>&1; systemctl is-system-running || true'
  ssh_ro 'dpkg-query -W -f="\${Package} \${Version}\n" | sort'
} > "$DEST/meta/state.txt" 2>&1

log "boot file hashes"
ssh_ro 'cd /boot && find . -type f -print0 | sort -z | xargs -0 sha256sum' > "$DEST/meta/boot-files.SHA256SUMS"

log "fetch /boot tar"
$SUDO tar -C / -cf - boot | zstd -T2 -q -3 -o "$DEST/boot.tar.zst"
zstd -t "$DEST/boot.tar.zst" 2>>"$DEST/meta/fetch.log"
zstd -dc "$DEST/boot.tar.zst" | tar -C "$DEST/boot" -xf -

log "fetch /lib/modules tar"
$SUDO tar -C / -cf - lib/modules | zstd -T2 -q -3 -o "$DEST/modules.tar.zst"
zstd -t "$DEST/modules.tar.zst" 2>>"$DEST/meta/fetch.log"
zstd -dc "$DEST/modules.tar.zst" | tar -C "$DEST/modules" -xf -

log "fetch selected /etc configuration (contents not printed)"
CONFIG_PATHS="etc/fstab etc/hostname etc/machine-id etc/netplan etc/NetworkManager/system-connections etc/network etc/systemd/network etc/modules-load.d etc/modprobe.d etc/ssh/sshd_config etc/ssh/sshd_config.d etc/systemd/system etc/udev/rules.d etc/modules etc/apt/sources.list etc/apt/sources.list.d etc/apt/preferences.d"
# shellcheck disable=SC2086
$SUDO tar -C / --ignore-failed-read -cf - $CONFIG_PATHS 2>>"$DEST/meta/fetch.log" \
  | zstd -T2 -q -3 -o "$DEST/etc.tar.zst"
zstd -t "$DEST/etc.tar.zst" 2>>"$DEST/meta/fetch.log"
zstd -dc "$DEST/etc.tar.zst" | tar -C "$DEST/etc-root" -xf -
chmod -R go-rwx "$DEST/etc-root"

if [ "${BOARD_BACKUP_RAW:-1}" = "1" ]; then
  : > "$DEST/meta/images.txt"
  SECT_P1=$(ssh_ro 'cat /sys/class/block/mmcblk1p1/size')
  SECT_P2=$(ssh_ro 'cat /sys/class/block/mmcblk1p2/size')
  SECT_B0=$(ssh_ro 'cat /sys/class/block/mmcblk1boot0/size')
  SECT_B1=$(ssh_ro 'cat /sys/class/block/mmcblk1boot1/size')
  BYTES_P1=$((SECT_P1*512)); BYTES_P2=$((SECT_P2*512))
  BYTES_B0=$((SECT_B0*512)); BYTES_B1=$((SECT_B1*512))
  log "sizes: p1=$BYTES_P1 p2=$BYTES_P2 boot0=$BYTES_B0 boot1=$BYTES_B1"
  if ssh_ro 'command -v zstd >/dev/null 2>&1'; then BOARD_ZSTD=1; else BOARD_ZSTD=0; fi

  fetch_image() {
    local name="$1" dev="$2" bytes="$3" big="${4:-0}"
    log "dd $dev -> images/$name.raw.zst ($bytes bytes)"
    if [ "$big" = "1" ] && [ "$BOARD_ZSTD" = "1" ]; then
      $SUDO sh -c "nice -n 10 dd if='$dev' bs=4M status=none | nice -n 10 zstd -T1 -3 -q -c" \
        > "$DEST/images/$name.raw.zst"
    elif [ "$big" = "1" ]; then
      $SUDO dd if="$dev" bs=4M status=none | zstd -T2 -q -3 -o "$DEST/images/$name.raw.zst"
    else
      $SUDO dd if="$dev" bs=4M status=none | zstd -T2 -q -19 -o "$DEST/images/$name.raw.zst"
    fi
    zstd -t "$DEST/images/$name.raw.zst" 2>>"$DEST/meta/fetch.log"
    local rawsha rawsize
    rawsha=$(zstd -dc "$DEST/images/$name.raw.zst" | sha256sum | awk '{print $1}')
    rawsize=$(zstd -dc "$DEST/images/$name.raw.zst" | wc -c)
    echo "$name raw_bytes=$rawsize expected=$bytes raw_sha256=$rawsha" >> "$DEST/meta/images.txt"
    [ "$rawsize" = "$bytes" ] || { log "ERROR size mismatch $name"; return 1; }
  }

  fetch_image mmcblk1p1 /dev/mmcblk1p1 "$BYTES_P1"
  fetch_image mmcblk1boot0 /dev/mmcblk1boot0 "$BYTES_B0"
  fetch_image mmcblk1boot1 /dev/mmcblk1boot1 "$BYTES_B1"
  fetch_image mmcblk1p2 /dev/mmcblk1p2 "$BYTES_P2" 1
  $SUDO dd if=/dev/mmcblk1 bs=1M count=16 status=none \
    | zstd -T2 -q -19 -o "$DEST/images/mmcblk1-head16MiB.raw.zst"
  zstd -t "$DEST/images/mmcblk1-head16MiB.raw.zst" 2>>"$DEST/meta/fetch.log"
  rawsha=$(zstd -dc "$DEST/images/mmcblk1-head16MiB.raw.zst" | sha256sum | awk '{print $1}')
  rawsize=$(zstd -dc "$DEST/images/mmcblk1-head16MiB.raw.zst" | wc -c)
  echo "mmcblk1-head16MiB raw_bytes=$rawsize expected=16777216 raw_sha256=$rawsha" \
    >> "$DEST/meta/images.txt"
fi

log "write per-tree SHA256SUMS"
( cd "$DEST/boot" && find . -type f -print0 | sort -z | xargs -0 sha256sum ) > "$DEST/boot.SHA256SUMS"
( cd "$DEST/modules" && find . -type f -print0 | sort -z | xargs -0 sha256sum ) > "$DEST/modules.SHA256SUMS"
( cd "$DEST/etc-root" && find . -type f -print0 | sort -z | xargs -0 sha256sum ) > "$DEST/etc-root.SHA256SUMS"

log "write MANIFEST and SHA256SUMS"
{
  echo "CorBian board backup"
  echo "captured: $(date -u +%FT%TZ)"
  echo "format: corbian-board-backup-v1"
  cat "$DEST/meta/images.txt" 2>/dev/null || true
  echo "--- boot files ---"
  cat "$DEST/meta/boot-files.SHA256SUMS"
  echo "--- top-level archives ---"
  sha256sum "$DEST/boot.tar.zst" "$DEST/modules.tar.zst" "$DEST/etc.tar.zst"
  if compgen -G "$DEST/images/*.raw.zst" >/dev/null; then
    sha256sum "$DEST"/images/*.raw.zst
  fi
} > "$DEST/MANIFEST.txt"
# Finish the log before hashing the tree: meta/fetch.log is part of SHA256SUMS.
log "DONE"
size="$(du -sh "$DEST" | awk '{print $1}')"
( cd "$DEST" && find . -type f ! -name SHA256SUMS -print0 | sort -z | xargs -0 sha256sum ) > "$DEST/SHA256SUMS"
printf 'backup size: %s\n' "$size"
