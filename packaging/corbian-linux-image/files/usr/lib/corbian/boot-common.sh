# SPDX-License-Identifier: LicenseRef-CPUL-1.0
# CorBian shared boot-file backup/restore helpers (sourced by maintainer scripts).
# Fail-closed: only the exact Milk-V Duo S with the expected eMMC/UUID and mounts
# is modified. All replaced stock files are saved before the first change.

CORBIAN_KVER="${CORBIAN_KVER:-7.3.10-corevo-xtheadvector-exp}"
CORBIAN_BOOT_BACKUP="${CORBIAN_BOOT_BACKUP:-/boot/corbian-stock-backup/stock-original}"
CORBIAN_EXPECTED_ROOT_UUID="${CORBIAN_EXPECTED_ROOT_UUID:-01d8f8c2-f828-4a60-b98f-d5248c4880ef}"
CORBIAN_EXPECTED_EMMC="${CORBIAN_EXPECTED_EMMC:-8GTF4R}"
R="${CORBIAN_TEST_ROOT:-}"

corbian_log() { printf 'corbian: %s\n' "$*" >&2; }
corbian_die() { printf 'corbian: ERROR: %s\n' "$*" >&2; exit 1; }

corbian_hw_check() {
    if [ "${CORBIAN_SKIP_HW_CHECK:-0}" = "1" ]; then
        corbian_log "WARNING: hardware check skipped (CORBIAN_SKIP_HW_CHECK=1, test/chroot only)"
        return 0
    fi
    [ "$(id -u)" = "0" ] || corbian_die "must run as root"
    model=""
    for p in /proc/device-tree/model /sys/firmware/devicetree/base/model; do
        if [ -r "$p" ]; then model="$(tr -d '\000' < "$p" || true)"; break; fi
    done
    case "$model" in
        *"Milk-V Duo S"*) ;;
        *) corbian_die "unexpected device model: '$model' (expected Milk-V Duo S)" ;;
    esac
    cmdline="$(cat /proc/cmdline 2>/dev/null || true)"
    case "$cmdline" in
        *"root=UUID=$CORBIAN_EXPECTED_ROOT_UUID"*) ;;
        *) corbian_die "unexpected root UUID in /proc/cmdline" ;;
    esac
    emmc=""
    for p in /sys/class/block/mmcblk1/device/name /sys/block/mmcblk1/device/name; do
        if [ -r "$p" ]; then emmc="$(cat "$p" 2>/dev/null || true)"; break; fi
    done
    [ "$emmc" = "$CORBIAN_EXPECTED_EMMC" ] || corbian_die "unexpected eMMC name: '$emmc' (expected $CORBIAN_EXPECTED_EMMC)"
    rootsrc="$(findmnt -no SOURCE / 2>/dev/null || true)"
    bootsrc="$(findmnt -no SOURCE /boot 2>/dev/null || true)"
    bootfstype="$(findmnt -no FSTYPE /boot 2>/dev/null || true)"
    [ "$rootsrc" = "/dev/mmcblk1p2" ] || corbian_die "root is not on /dev/mmcblk1p2 (got: '$rootsrc')"
    [ "$bootsrc" = "/dev/mmcblk1p1" ] || corbian_die "/boot is not on /dev/mmcblk1p1 (got: '$bootsrc')"
    [ "$bootfstype" = "vfat" ] || corbian_die "/boot is not vfat (got: '$bootfstype')"
    corbian_log "hardware check OK: $model, eMMC $emmc, UUID $CORBIAN_EXPECTED_ROOT_UUID"
}

# Backup one file below /boot into the stock-original baseline. No-op if already
# present in the baseline (the first captured version is kept).
corbian_backup_file() {
    rel="$1"
    src="${R}/boot/$rel"
    dst="${R}${CORBIAN_BOOT_BACKUP}/$rel"
    [ -e "$src" ] || { corbian_log "no backup needed, $src missing"; return 0; }
    [ -L "$src" ] && corbian_die "backup target is a symlink: $src"
    [ -f "$src" ] || corbian_die "backup target is not a regular file: $src"
    mkdir -p "${R}${CORBIAN_BOOT_BACKUP}" "$(dirname "$dst")"
    if [ -e "$dst" ]; then
        corbian_log "backup already present: $dst"
        return 0
    fi
    cp -p "$src" "$dst"
    sum="$(sha256sum "$dst" | awk '{print $1}')"
    printf '%s  /boot/%s\n' "$sum" "$rel" >> "${R}${CORBIAN_BOOT_BACKUP}/MANIFEST"
    corbian_log "stock file backed up: /boot/$rel -> $dst"
}

# Atomically replace /boot/<rel> with a canonical package file.
corbian_install_boot_file() {
    rel="$1"; canon="$2"; mode="${3:-644}"
    src="${R}${canon}"
    dst="${R}/boot/$rel"
    [ -f "$src" ] || corbian_die "canonical file missing: $src"
    [ -L "$src" ] && corbian_die "canonical file is a symlink: $src"
    if [ -L "$dst" ]; then corbian_die "target is a symlink: $dst"; fi
    tmp="${dst}.corbian-tmp.$$"
    cp "$src" "$tmp"
    chmod "$mode" "$tmp"
    sync "$tmp" 2>/dev/null || sync
    mv -f "$tmp" "$dst"
    sync
    exp="$(sha256sum "$src" | awk '{print $1}')"
    got="$(sha256sum "$dst" | awk '{print $1}')"
    [ "$exp" = "$got" ] || corbian_die "SHA256 mismatch after installation: $dst"
    corbian_log "installed: /boot/$rel (sha256 $got)"
}

# Restore a previously backed-up file from the stock baseline, if present.
corbian_restore_file() {
    rel="$1"
    src="${R}${CORBIAN_BOOT_BACKUP}/$rel"
    dst="${R}/boot/$rel"
    if [ ! -f "$src" ]; then
        corbian_log "no backup for /boot/$rel available"
        return 0
    fi
    [ -L "$dst" ] && corbian_die "target is a symlink: $dst"
    tmp="${dst}.corbian-restore.$$"
    cp -p "$src" "$tmp"
    chmod 644 "$tmp"
    sync "$tmp" 2>/dev/null || sync
    mv -f "$tmp" "$dst"
    sync
    corbian_log "restored: /boot/$rel from $src"
}

corbian_secure_modules() {
    kver="$1"
    d="${R}/lib/modules/$kver"
    [ -d "$d" ] || { corbian_log "Modulverzeichnis missing: $d"; return 0; }
    if [ "$(id -u)" = "0" ]; then
        chown -R root:root "$d"
    fi
    find "$d" -type d -exec chmod 0755 {} +
    find "$d" -type f -exec chmod go-w {} +
    corbian_log "module permissions set: $d (root:root, not group/other-writable)"
}
