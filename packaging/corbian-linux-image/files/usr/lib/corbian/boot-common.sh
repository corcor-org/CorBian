# SPDX-License-Identifier: LicenseRef-CPUL-1.0
# CorBian shared boot-file backup/restore helpers (sourced by maintainer scripts).
# Fail-closed: only a validated Milk-V Duo S with /boot and / on the same eMMC
# (or SD) device is modified. All backup files are saved before the first change.

CORBIAN_KVER="${CORBIAN_KVER:-@KVER@}"
CORBIAN_BOOT_BACKUP="${CORBIAN_BOOT_BACKUP:-/boot/corbian-stock-backup/stock-original}"
R="${CORBIAN_TEST_ROOT:-}"
SYSROOT="${R%/}"
PROFILE_FILE="${SYSROOT}/etc/corbian/install-profile"

corbian_log() { printf 'corbian: %s\n' "$*" >&2; }
corbian_die() { printf 'corbian: ERROR: %s\n' "$*" >&2; exit 1; }

corbian_boot_avail_kb() {
    df -Pk "${SYSROOT}/boot" 2>/dev/null | awk 'NR==2 {print $4; found=1} END {if (!found) exit 1}'
}

corbian_check_boot_space() {
    need_kb="${1:-${CORBIAN_MIN_BOOT_KB:-16384}}"
    avail="$(corbian_boot_avail_kb)" || corbian_die "cannot determine free space on /boot"
    case "$avail" in ''|*[!0-9]*) corbian_die "invalid /boot free space value: '$avail'" ;; esac
    [ "$avail" -ge "$need_kb" ] || corbian_die "insufficient free space on /boot: ${avail} KiB available, ${need_kb} KiB required"
}

corbian_block_parent() {
    src="$1"
    name="$(basename "$src")"
    syslink="${SYSROOT}/sys/class/block/$name"
    if [ -e "$syslink" ] || [ -L "$syslink" ]; then
        resolved="$(readlink -f "$syslink" 2>/dev/null || true)"
        if [ -n "$resolved" ] && [ -f "$resolved/partition" ]; then
            basename "$(dirname "$resolved")"
            return 0
        fi
        if [ -d "$syslink" ]; then
            printf '%s\n' "$name"
            return 0
        fi
    fi
    case "$name" in
        mmcblk[0-9]*p[0-9]*) printf '%s\n' "${name%p*}" ;;
        mmcblk[0-9]*) printf '%s\n' "$name" ;;
        *) printf '%s\n' "" ;;
    esac
}

corbian_read_model() {
    for p in "${SYSROOT}/proc/device-tree/model" "${SYSROOT}/sys/firmware/devicetree/base/model"; do
        if [ -r "$p" ]; then
            tr -d '\000' < "$p"
            return 0
        fi
    done
    return 1
}

corbian_read_cmdline() {
    [ -r "${SYSROOT}/proc/cmdline" ] || return 1
    cat "${SYSROOT}/proc/cmdline"
}

corbian_profile_value() {
    key="$1" file="$2"
    [ -r "$file" ] || return 1
    awk -F= -v k="$key" '$1 == k { sub(/^[^=]*=/, ""); print; exit }' "$file"
}

corbian_save_profile() {
    [ -n "${CORBIAN_MODEL:-}" ] && [ -n "${CORBIAN_ROOT_UUID:-}" ] || return 0
    mkdir -p "${SYSROOT}/etc/corbian"
    tmp="$PROFILE_FILE.tmp.$$"
    {
        printf 'model=%s\n' "$CORBIAN_MODEL"
        printf 'root_uuid=%s\n' "$CORBIAN_ROOT_UUID"
        printf 'boot_uuid=%s\n' "$CORBIAN_BOOT_UUID"
        printf 'emmc=%s\n' "$CORBIAN_EMMC"
        printf 'root_parent=%s\n' "$CORBIAN_ROOT_PARENT"
        printf 'boot_parent=%s\n' "$CORBIAN_BOOT_PARENT"
    } > "$tmp"
    mv -f "$tmp" "$PROFILE_FILE"
    corbian_log "local installation profile recorded: /etc/corbian/install-profile"
}

corbian_hw_check() {
    if [ "${CORBIAN_SKIP_HW_CHECK:-0}" = "1" ]; then
        corbian_log "WARNING: hardware check skipped (CORBIAN_SKIP_HW_CHECK=1, test/chroot only)"
        return 0
    fi
    if [ -z "$R" ]; then
        [ "$(id -u)" = "0" ] || corbian_die "must run as root"
    fi
    model="$(corbian_read_model)" || corbian_die "device tree model not readable"
    case "$model" in
        *"Milk-V Duo S"*) ;;
        *) corbian_die "unexpected device model: '$model' (expected Milk-V Duo S)" ;;
    esac
    [ -d "${SYSROOT}/boot" ] || corbian_die "/boot directory is missing"

    rootsrc="$(findmnt -no SOURCE / 2>/dev/null || true)"
    bootsrc="$(findmnt -no SOURCE /boot 2>/dev/null || true)"
    bootfstype="$(findmnt -no FSTYPE /boot 2>/dev/null || true)"
    case "$rootsrc" in /dev/*) ;; *) corbian_die "root source is not a block device: '$rootsrc'" ;; esac
    case "$bootsrc" in /dev/*) ;; *) corbian_die "/boot source is not a block device: '$bootsrc'" ;; esac
    [ "$bootfstype" = "vfat" ] || corbian_die "/boot is not vfat (got: '$bootfstype')"
    [ "$rootsrc" != "$bootsrc" ] || corbian_die "root and /boot resolve to the same device: '$rootsrc'"

    root_parent="$(corbian_block_parent "$rootsrc")"
    boot_parent="$(corbian_block_parent "$bootsrc")"
    case "$root_parent" in mmcblk[0-9]*) ;; *) corbian_die "root device is not on an mmcblk device: '$rootsrc'" ;; esac
    case "$boot_parent" in mmcblk[0-9]*) ;; *) corbian_die "/boot device is not on an mmcblk device: '$bootsrc'" ;; esac
    [ "$root_parent" = "$boot_parent" ] || corbian_die "root and /boot are on different devices ('$rootsrc' vs '$bootsrc')"

    emmc=""
    for p in "${SYSROOT}/sys/class/block/${root_parent}/device/name" \
             "${SYSROOT}/sys/block/${root_parent}/device/name"; do
        if [ -r "$p" ]; then emmc="$(tr -d '\000\n' < "$p" 2>/dev/null || true)"; break; fi
    done
    [ -n "$emmc" ] || corbian_die "eMMC/SD product identity not readable for $root_parent"
    case "$emmc" in *[!A-Za-z0-9._-]*) corbian_die "invalid eMMC/SD product identity: '$emmc'" ;; esac

    root_uuid="$(blkid -s UUID -o value "$rootsrc" 2>/dev/null || true)"
    boot_uuid="$(blkid -s UUID -o value "$bootsrc" 2>/dev/null || true)"
    [ -n "$root_uuid" ] || corbian_die "root filesystem UUID not readable for $rootsrc"
    [ -n "$boot_uuid" ] || corbian_die "/boot filesystem UUID not readable for $bootsrc"
    [ "$root_uuid" != "$boot_uuid" ] || corbian_die "root and /boot have the same filesystem UUID"
    cmdline="$(corbian_read_cmdline || true)"
    cmd_root="$(printf '%s\n' "$cmdline" | tr ' ' '\n' | sed -n 's/^root=//p' | head -n 1)"
    case "$cmd_root" in
        UUID=*) [ "${cmd_root#UUID=}" = "$root_uuid" ] || corbian_die "/proc/cmdline root UUID does not match mounted root" ;;
        /dev/*) [ "$(basename "$cmd_root")" = "$(basename "$rootsrc")" ] || corbian_die "/proc/cmdline root device does not match mounted root" ;;
        '') corbian_die "root device not found in /proc/cmdline" ;;
        *) corbian_die "unsupported root= form in /proc/cmdline: '$cmd_root'" ;;
    esac

    if [ -r "$PROFILE_FILE" ]; then
        for field in model root_uuid boot_uuid emmc root_parent boot_parent; do
            expected="$(corbian_profile_value "$field" "$PROFILE_FILE" || true)"
            [ -n "$expected" ] || corbian_die "local installation profile is incomplete: missing $field"
        done
        [ "$(corbian_profile_value model "$PROFILE_FILE")" = "Milk-V Duo S" ] || corbian_die "local installation profile model mismatch"
        [ "$(corbian_profile_value root_uuid "$PROFILE_FILE")" = "$root_uuid" ] || corbian_die "local installation profile root UUID mismatch"
        [ "$(corbian_profile_value boot_uuid "$PROFILE_FILE")" = "$boot_uuid" ] || corbian_die "local installation profile /boot UUID mismatch"
        [ "$(corbian_profile_value emmc "$PROFILE_FILE")" = "$emmc" ] || corbian_die "local installation profile eMMC product mismatch"
        [ "$(corbian_profile_value root_parent "$PROFILE_FILE")" = "$root_parent" ] || corbian_die "local installation profile root device parent mismatch"
        [ "$(corbian_profile_value boot_parent "$PROFILE_FILE")" = "$boot_parent" ] || corbian_die "local installation profile /boot device parent mismatch"
        profile_state="local profile matched"
    else
        profile_state="no local profile yet"
    fi
    corbian_check_boot_space
    CORBIAN_MODEL="Milk-V Duo S"
    CORBIAN_ROOT_UUID="$root_uuid"
    CORBIAN_BOOT_UUID="$boot_uuid"
    CORBIAN_EMMC="$emmc"
    CORBIAN_ROOT_PARENT="$root_parent"
    CORBIAN_BOOT_PARENT="$boot_parent"
    corbian_log "hardware check OK: $model, root=$rootsrc (/boot=$bootsrc), device=$emmc, $profile_state"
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
    src_kb="$(( ( $(wc -c < "$src") + 1023 ) / 1024 ))"
    corbian_check_boot_space "$(( src_kb + 1024 ))"
    parent="$(dirname "$dst")"
    if [ -L "$parent" ]; then corbian_die "target directory is a symlink: $parent"; fi
    install -d -m 0755 "$parent"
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

corbian_boot_overlays() {
    if [ -r "${SYSROOT}/boot/armbianEnv.txt" ]; then
        envf="${SYSROOT}/boot/armbianEnv.txt"
        key="user_overlays"
    elif [ -r "${SYSROOT}/boot/corbian.env" ]; then
        envf="${SYSROOT}/boot/corbian.env"
        key="overlays"
    else
        corbian_die "boot environment file missing (/boot/corbian.env or /boot/armbianEnv.txt)"
    fi
    names="$(awk -F= -v k="$key" '$1 == k {print $2; exit}' "$envf" | tr ',' ' ')"
    for n in $names; do
        case "$n" in
            ''|*/*|*..*) corbian_die "invalid overlay name in boot environment: '$n'" ;;
        esac
        [ -s "${SYSROOT}/boot/overlay-user/${n}.dtbo" ] || \
            corbian_die "active overlay missing: /boot/overlay-user/${n}.dtbo"
    done
    [ -n "$names" ] && corbian_log "active overlays verified: $names" || true
}

corbian_verify_boot_set() {
    kver="$1"
    [ -d "${SYSROOT}/lib/firmware" ] || corbian_die "firmware directory missing: /lib/firmware"
    [ -n "$(ls -A "${SYSROOT}/lib/firmware" 2>/dev/null | head -n 1)" ] || corbian_die "firmware directory is empty: /lib/firmware"
    [ -s "${SYSROOT}/boot/uInitrd" ] || corbian_die "initramfs /boot/uInitrd missing or empty"
    [ -s "${SYSROOT}/boot/Image" ] || [ -f "${SYSROOT}/boot/corbian/$kver/Image" ] || corbian_die "kernel image missing for $kver"
    [ -s "${SYSROOT}/boot/corbian/$kver/Image" ] || corbian_die "canonical kernel image missing: /boot/corbian/$kver/Image"
    [ -s "${SYSROOT}/boot/corbian/$kver/dtb/sg2000-milkv-duo-s.dtb" ] || corbian_die "canonical base DTB missing: /boot/corbian/$kver/dtb/sg2000-milkv-duo-s.dtb"
    d="${SYSROOT}/lib/modules/$kver"
    [ -d "$d" ] && [ -n "$(ls -A "$d" 2>/dev/null | head -n 1)" ] || corbian_die "module directory missing or empty: /lib/modules/$kver"
    if [ -z "$R" ] || [ "${CORBIAN_RUN_DEPMOD:-0}" = "1" ]; then
        [ -s "$d/modules.dep" ] || corbian_die "depmod index missing: /lib/modules/$kver/modules.dep"
    fi
    corbian_boot_overlays
    [ -d "${SYSROOT}/usr/lib/systemd/system" ] || [ -d "${SYSROOT}/lib/systemd/system" ] || [ -d "${SYSROOT}/etc/systemd/system" ] || corbian_die "systemd unit directories missing"
    corbian_log "boot set preconditions verified for $kver"
}

corbian_write_pending_state() {
    kver="$1"; version="$2"
    mkdir -p "${R}/var/lib/corbian"
    image_sha="$(sha256sum "${R}/boot/corbian/$kver/Image" | awk '{print $1}')"
    dtb_sha="$(sha256sum "${R}/boot/corbian/$kver/dtb/sg2000-milkv-duo-s.dtb" | awk '{print $1}')"
    initrd_sha="$(sha256sum "${R}/boot/uInitrd" | awk '{print $1}')"
    boot_id="$(cat "${SYSROOT}/proc/sys/kernel/random/boot_id" 2>/dev/null || true)"
    if [ "${CORBIAN_IMAGE_BUILD:-0}" = "1" ]; then
        boot_id="image-build"
    fi
    tmp="${R}/var/lib/corbian/boot-pending.tmp.$$"
    {
        printf 'status=pending\n'
        printf 'target_kver=%s\n' "$kver"
        printf 'target_version=%s\n' "$version"
        printf 'image_sha256=%s\n' "$image_sha"
        printf 'dtb_sha256=%s\n' "$dtb_sha"
        printf 'uinitrd_sha256=%s\n' "$initrd_sha"
        printf 'boot_id_before=%s\n' "$boot_id"
        if [ "${CORBIAN_IMAGE_BUILD:-0}" = "1" ] && [ -n "${SOURCE_DATE_EPOCH:-}" ]; then
        activated="$(date -u -d "@${SOURCE_DATE_EPOCH}" +%FT%TZ 2>/dev/null || date -u +%FT%TZ)"
    else
        activated="$(date -u +%FT%TZ)"
    fi
    printf 'activated_utc=%s\n' "$activated"
    } > "$tmp"
    mv -f "$tmp" "${R}/var/lib/corbian/boot-pending"
    corbian_log "pending boot state recorded for $kver $version (confirmed only after reboot)"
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
