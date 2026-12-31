#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
# Host test for board/corbian-install-emmc.sh using image-file targets.
# No loop devices, no root, no board access: partitions and boot0 are
# verified purely by offsets, debugfs/mtools and sfdisk.
set -euo pipefail
export PATH="/usr/sbin:/sbin:$PATH"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPT="$ROOT/board/corbian-install-emmc.sh"
tmp="$(mktemp -d "${TMPDIR:-/tmp}/corbian-emmc-test.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT

fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

run_expect() {
  local want=$1; shift
  local rc=0
  sh "$SCRIPT" "$@" >"$tmp/last.log" 2>&1 || rc=$?
  if [ "$rc" -ne "$want" ]; then
    printf 'FAIL: expected exit %s, got %s: %s\n' "$want" "$rc" "$*" >&2
    sed 's/^/  /' "$tmp/last.log" >&2
    exit 1
  fi
}

# Fixture source root tree (old SD content).
src="$tmp/src"
mkdir -p "$src/etc/ssh" "$src/etc/corbian" "$src/var/lib/corbian" \
  "$src/var/log" "$src/tmp" "$src/home/corbian" "$src/usr/bin" \
  "$src/boot/dtb/sophgo/overlay" "$src/boot/overlay-user"
printf 'UUID=c0b1a001-0000-4000-8000-000000000001 / ext4 defaults,noatime 0 1\nUUID=4342-3031 /boot vfat defaults,umask=0077 0 2\n' > "$src/etc/fstab"
printf 'old-host\n' > "$src/etc/hostname"
printf '127.0.0.1 localhost\n127.0.1.1 old-host\n' > "$src/etc/hosts"
printf '0123456789abcdef0123456789abcdef\n' > "$src/etc/machine-id"
printf 'old-ssh-key\n' > "$src/etc/ssh/ssh_host_ed25519_key"
printf 'medium=sd\nroot_uuid=c0b1a001-0000-4000-8000-000000000001\nboot_fat_uuid=4342-3031\nfip_medium=sd\n' > "$src/etc/corbian/image-medium"
printf 'root:x:0:0:root:/root:/bin/sh\n' > "$src/etc/passwd"
printf 'done\n' > "$src/var/lib/corbian/first-boot-done"
printf 'done\n' > "$src/var/lib/corbian/boot-confirmed"
printf 'status=pending\n' > "$src/var/lib/corbian/boot-pending"
printf 'logline\n' > "$src/var/log/dummy.log"
printf 'tmpline\n' > "$src/tmp/dummy"
printf 'keep\n' > "$src/home/corbian/keep.txt"
printf '#!/bin/sh\necho hi\n' > "$src/usr/bin/hello"
printf 'cmd\n' > "$src/boot/boot.cmd"
printf 'script\n' > "$src/boot/boot.scr"
printf 'Image\n' > "$src/boot/Image"
printf 'uInitrd\n' > "$src/boot/uInitrd"
printf 'oldfip\n' > "$src/boot/fip.bin"
cp "$ROOT/boot/corbian.env.template" "$src/boot/corbian.env"
sed -i 's|^rootdev=.*|rootdev=UUID=c0b1a001-0000-4000-8000-000000000001|' "$src/boot/corbian.env"
printf 'dtb\n' > "$src/boot/dtb/sophgo/sg2000-milkv-duo-s.dtb"
printf 'dtb-ovl\n' > "$src/boot/dtb/sophgo/overlay/sg2000-usb-device.dtbo"
printf 'c906l\n' > "$src/boot/overlay-user/corbian-c906l.dtbo"
printf 'usb\n' > "$src/boot/overlay-user/usb-device.dtbo"

# Fixture FIP with checksum.
fip="$tmp/fip-duos-emmc.bin"
cp "$ROOT/packaging/corbian-firmware-fip/files/fip-duos-emmc.bin" "$fip"
cp "$ROOT/packaging/corbian-firmware-fip/files/fip-duos-emmc.bin.sha256" "$fip.sha256"
fip_sec=$(( $(stat -c %s "$fip") / 512 ))

# Image-file targets (sparse, no loop devices).
target="$tmp/target.img"
truncate -s $((3149824 * 512)) "$target"
small="$tmp/small.img"
truncate -s $((3145728 * 512)) "$small"
common=(--source "$src" --fip-source "$fip")

# 1) Dry-run is the default and writes nothing.
before_stat="$(stat -c '%s %b %Y' "$target")"
run_expect 0 "${common[@]}" --target "$target"
grep -q 'DRY-RUN' "$tmp/last.log" || fail "dry-run default message missing"
run_expect 0 "${common[@]}" --target "$target" --dry-run
grep -q 'DRY-RUN' "$tmp/last.log" || fail "dry-run message missing"
after_stat="$(stat -c '%s %b %Y' "$target")"
[ "$before_stat" = "$after_stat" ] || fail "dry-run modified target"
[ ! -e "$target.boot0" ] || fail "dry-run created boot0 emulation file"

# 2) Preflight failures (exit 2).
run_expect 2 "${common[@]}" --target "$tmp/missing.img"
run_expect 2 "${common[@]}" --target /dev/mmcblk0
run_expect 2 "${common[@]}" --target /
run_expect 2 "${common[@]}" --target "$src"
run_expect 2 "${common[@]}" --target "$src/home/corbian/keep.txt"
[ "$(cat "$src/home/corbian/keep.txt")" = keep ] || fail "source file modified by rejected target"
run_expect 2 "${common[@]}" --target "$small"
run_expect 2 "${common[@]}" --target "$target" --yes --dry-run
run_expect 2 --source "$src" --fip-source "$tmp/missing.fip" --target "$target"
badfip="$tmp/bad.fip"
cp "$fip" "$badfip"
printf 'x' >> "$badfip"
run_expect 2 --source "$src" --fip-source "$badfip" --fip-sha256 "$fip.sha256" --target "$target"
bigfip="$tmp/big.fip"
dd if=/dev/zero of="$bigfip" bs=512 count=2049 status=none
sha256sum "$bigfip" | sed 's|  .*|  big.fip|' > "$bigfip.sha256"
run_expect 2 --source "$src" --fip-source "$bigfip" --fip-sha256 "$bigfip.sha256" --target "$target"
[ ! -e "$target.boot0" ] || fail "failed preflight created boot0 file"

# 3) Full write with --yes.
run_expect 0 "${common[@]}" --target "$target" --yes
grep -q 'install-emmc complete' "$tmp/last.log" || fail "write completion message missing"
[ "$(stat -c %s "$target")" = $((3149824 * 512)) ] || fail "target size changed"

sfdisk -d "$target" > "$tmp/target.sfdisk"
grep -q 'label-id: 0x43423032' "$tmp/target.sfdisk" || fail "disk id mismatch"
grep -Eq 'start= *2048, size= *524288, type=c, bootable' "$tmp/target.sfdisk" || fail "partition 1 layout mismatch"
grep -Eq 'start= *526336, size= *2623488, type=83' "$tmp/target.sfdisk" || fail "partition 2 rest size mismatch"

fat="$tmp/boot.fat"
ext4="$tmp/root.ext4"
dd if="$target" of="$fat" bs=1M skip=1 count=256 conv=sparse status=none
dd if="$target" of="$ext4" bs=1M skip=257 count=1281 conv=sparse status=none
fsck.vfat -n "$fat" >/dev/null
e2fsck -fn "$ext4" >/dev/null

root_uuid="$(blkid -p -o value -s UUID "$ext4")"
fat_uuid="$(blkid -p -o value -s UUID "$fat")"
[ -n "$root_uuid" ] || fail "missing ext4 UUID"
[ -n "$fat_uuid" ] || fail "missing FAT UUID"
for old in c0b1a001-0000-4000-8000-000000000001 c0b1a002-0000-4000-8000-000000000002; do
  [ "$root_uuid" != "$old" ] || fail "root UUID reused: $old"
done
for old in 4342-3031 4342-3032; do
  [ "$fat_uuid" != "$old" ] || fail "FAT id reused: $old"
done
[ "$root_uuid" != "$fat_uuid" ] || fail "root and FAT UUID identical"

im_got="$(debugfs -R 'cat /etc/corbian/image-medium' "$ext4" 2>/dev/null)"
im_expected="$(printf 'medium=emmc\nroot_uuid=%s\nboot_fat_uuid=%s\nfip_medium=emmc' "$root_uuid" "$fat_uuid")"
[ "$im_got" = "$im_expected" ] || fail "image-medium content mismatch: $im_got"

fstab="$(debugfs -R 'cat /etc/fstab' "$ext4" 2>/dev/null)"
printf '%s\n' "$fstab" | grep -qF "UUID=$root_uuid / ext4 defaults,noatime 0 1" || fail "fstab root entry mismatch"
printf '%s\n' "$fstab" | grep -qF "UUID=$fat_uuid /boot vfat defaults,umask=0077 0 2" || fail "fstab boot entry mismatch"
if printf '%s\n' "$fstab" | grep -q 'nofail'; then fail "fstab uses nofail"; fi

[ "$(debugfs -R 'cat /etc/hostname' "$ext4" 2>/dev/null)" = corbian-duos ] || fail "hostname not reset"
debugfs -R 'cat /etc/hosts' "$ext4" 2>/dev/null | grep -q '^127\.0\.1\.1 corbian-duos$' || fail "hosts not reset"
if debugfs -R 'stat /etc/machine-id' "$ext4" 2>&1 | grep -q 'File not found'; then
  fail "machine-id missing"
fi
[ -z "$(debugfs -R 'cat /etc/machine-id' "$ext4" 2>/dev/null)" ] || fail "machine-id not empty"
if debugfs -R 'ls -p /etc/ssh' "$ext4" 2>/dev/null | grep -q 'ssh_host_'; then
  fail "SSH host keys not removed"
fi
for p in /var/lib/corbian/first-boot-done /var/lib/corbian/boot-confirmed /var/lib/corbian/boot-pending; do
  if ! debugfs -R "stat $p" "$ext4" 2>&1 | grep -q 'File not found'; then
    fail "first-boot marker still present: $p"
  fi
done
dir_names() {
  debugfs -R "ls -p $2" "$1" 2>/dev/null |
    awk -F/ '{for (i=NF; i>=1; i--) if ($i!="") {print $i; break}}' |
    grep -Ev '^(\.|\.\.)$' || true
}
[ -z "$(dir_names "$ext4" /boot)" ] || fail "/boot not empty in ext4 root"
[ -z "$(dir_names "$ext4" /var/log)" ] || fail "/var/log not empty"
[ -z "$(dir_names "$ext4" /tmp)" ] || fail "/tmp not empty"
[ "$(debugfs -R 'cat /home/corbian/keep.txt' "$ext4" 2>/dev/null)" = keep ] || fail "home file not cloned"

mcopy -i "$fat" ::/corbian.env "$tmp/corbian.env" >/dev/null
grep -q "^rootdev=UUID=$root_uuid\$" "$tmp/corbian.env" || fail "corbian.env rootdev mismatch"
mcopy -i "$fat" ::/sophgo-storage.txt "$tmp/sophgo-storage.txt" >/dev/null
[ "$(tr -d '\r\n' < "$tmp/sophgo-storage.txt")" = emmc ] || fail "sophgo-storage.txt mismatch"
mcopy -i "$fat" ::/fip.bin "$tmp/fat-fip.bin" >/dev/null
cmp -s "$fip" "$tmp/fat-fip.bin" || fail "FAT fip.bin mismatch"
for f in boot.cmd boot.scr corbian.env Image uInitrd fip.bin sophgo-storage.txt \
         dtb/sophgo/sg2000-milkv-duo-s.dtb overlay-user/corbian-c906l.dtbo \
         overlay-user/usb-device.dtbo; do
  mdir -i "$fat" "::/$f" >/dev/null || fail "missing boot FAT file: /$f"
done

# FIP at boot0 sectors 0 and 2048 (offset 0 and 1048576 bytes).
[ -f "$target.boot0" ] || fail "boot0 emulation file missing"
[ "$(stat -c %s "$target.boot0")" = 4194304 ] || fail "boot0 emulation file size mismatch"
dd if="$target.boot0" of="$tmp/b0-a" bs=512 count=$fip_sec status=none
dd if="$target.boot0" of="$tmp/b0-b" bs=512 skip=2048 count=$fip_sec status=none
cmp -s "$fip" "$tmp/b0-a" || fail "FIP mismatch at boot0 sector 0"
cmp -s "$fip" "$tmp/b0-b" || fail "FIP mismatch at boot0 sector 2048"

# 4) Verify-only passes on a clean target.
run_expect 0 "${common[@]}" --target "$target" --verify-only
grep -q 'verified target' "$tmp/last.log" || fail "verify success message missing"

# 5) Verify detects corruption: boot0 FIP and sample file content.
cp "$target.boot0" "$tmp/boot0.bak"
dd if=/dev/zero of="$target.boot0" bs=512 seek=2048 count=1 conv=notrunc status=none
run_expect 4 "${common[@]}" --target "$target" --verify-only
cp "$tmp/boot0.bak" "$target.boot0"

block="$(debugfs -R 'stat /home/corbian/keep.txt' "$ext4" 2>/dev/null | sed -n 's/^(0):\([0-9][0-9]*\).*/\1/p' | head -n 1)"
[ -n "$block" ] || fail "cannot find sample file block"
off=$(( 257 * 1024 * 1024 + block * 4096 ))
dd if="$target" of="$tmp/byte.bak" bs=1 skip="$off" count=1 status=none
printf 'X' | dd of="$target" bs=1 seek="$off" count=1 conv=notrunc status=none
run_expect 4 "${common[@]}" --target "$target" --verify-only
dd if="$tmp/byte.bak" of="$target" bs=1 seek="$off" count=1 conv=notrunc status=none

run_expect 0 "${common[@]}" --target "$target" --verify-only

echo "test-install-emmc: OK"
