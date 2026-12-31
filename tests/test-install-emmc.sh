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
chmod 600 "$src/home/corbian/keep.txt"
printf '#!/bin/sh\necho hi\n' > "$src/usr/bin/hello"
chmod 755 "$src/usr/bin/hello"
ln -s keep.txt "$src/home/corbian/link"
mkdir -p "$src/proc"
printf 'virtual\n' > "$src/proc/never.txt"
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
debugfs -R 'stat /home/corbian/link' "$ext4" 2>&1 | grep -q 'Type: symlink' || fail "symlink not cloned"
if ! debugfs -R 'stat /proc/never.txt' "$ext4" 2>&1 | grep -q 'File not found'; then
  fail "excluded /proc content was cloned"
fi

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

# 6) Fallback run without rsync, mcopy/mdir and uuidgen in PATH.
#    PATH has only required/core tools plus mount/umount stubs that emulate
#    mount -t vfat -o loop via host mtools (kernel loop mount is not tested).
rbin="$tmp/rbin"
mkdir -p "$rbin" "$tmp/mntstub"
link_tool() {
  local t=$1 p
  p="$(command -v "$t" || true)"
  [ -n "$p" ] || fail "host tool missing for restricted PATH: $t"
  ln -sf "$p" "$rbin/$t"
}
for t in sh awk basename blkid cat chmod cp cut date dd debugfs df du e2fsck \
         find findmnt fsck.vfat grep head id mkdir mkfifo mke2fs mkfs.vfat \
         mktemp od readlink rm sed sha256sum sfdisk sort stat sync tar tr \
         truncate wc; do
  link_tool "$t"
done
real_mcopy="$(command -v mcopy || true)"
[ -n "$real_mcopy" ] || fail "host mcopy required for mount stub test"
cat > "$rbin/mount" <<'STUB'
#!/bin/sh
img=""; mnt=""; opts=""
while [ $# -gt 0 ]; do
  case "$1" in
    -o) opts=$2; shift 2 ;;
    -t) shift 2 ;;
    -*) shift ;;
    *) if [ -z "$img" ]; then img=$1; else mnt=$1; fi; shift ;;
  esac
done
[ -n "$img" ] && [ -n "$mnt" ] || { echo "mount stub: bad args" >&2; exit 1; }
mkdir -p "$mnt" "$MOUNT_STUB_STATE" || exit 1
printf '%s\n%s\n%s\n' "$img" "$mnt" "$opts" > "$MOUNT_STUB_STATE/active"
"$MOUNT_STUB_MCOPY" -s -m -o -i "$img" '::/*' "$mnt/" >/dev/null 2>&1 || true
exit 0
STUB
cat > "$rbin/umount" <<'STUB'
#!/bin/sh
if [ -n "${MOUNT_STUB_FAIL_UMOUNT:-}" ]; then
  echo "umount stub: forced failure" >&2
  exit 1
fi
state="$MOUNT_STUB_STATE/active"
[ -f "$state" ] || { echo "umount stub: not mounted" >&2; exit 1; }
img=$(sed -n 1p "$state")
smnt=$(sed -n 2p "$state")
opts=$(sed -n 3p "$state")
if ! printf ',%s,' "$opts" | grep -q ',ro,'; then
  for e in "$smnt"/*; do
    [ -e "$e" ] || continue
    n=$(basename "$e")
    ( cd "$smnt" && "$MOUNT_STUB_MCOPY" -s -m -o -i "$img" "$n" ::/ ) >/dev/null || exit 1
  done
fi
rm -f "$state"
exit 0
STUB
chmod 755 "$rbin/mount" "$rbin/umount"

run_stub_expect() {
  local want=$1; shift
  local rc=0
  env PATH="$rbin" CORBIAN_EMMC_ALLOW_MOUNT=1 \
    MOUNT_STUB_STATE="$tmp/mntstub" MOUNT_STUB_MCOPY="$real_mcopy" \
    /bin/sh "$SCRIPT" "$@" >"$tmp/last.log" 2>&1 || rc=$?
  if [ "$rc" -ne "$want" ]; then
    printf 'FAIL: restricted PATH expected exit %s, got %s: %s\n' "$want" "$rc" "$*" >&2
    sed 's/^/  /' "$tmp/last.log" >&2
    exit 1
  fi
}

# Without mtools and without the explicit mount permission an image target fails.
rc=0
env PATH="$rbin" /bin/sh "$SCRIPT" "${common[@]}" --target "$target" >"$tmp/last.log" 2>&1 || rc=$?
[ "$rc" -eq 2 ] || fail "missing mtools in image mode must exit 2 (got $rc)"
grep -q 'mtools' "$tmp/last.log" || fail "missing mtools error lacks package hint"

target2="$tmp/target2.img"
truncate -s $((3149824 * 512)) "$target2"
run_stub_expect 0 "${common[@]}" --target "$target2" --yes
grep -q 'staging root filesystem with tar pipeline' "$tmp/last.log" || fail "tar fallback not used"
grep -q 'populating FAT via temporary mount' "$tmp/last.log" || fail "mount fallback not used"

sfdisk -d "$target2" > "$tmp/target2.sfdisk"
grep -q 'label-id: 0x43423032' "$tmp/target2.sfdisk" || fail "fallback disk id mismatch"
grep -Eq 'start= *2048, size= *524288, type=c, bootable' "$tmp/target2.sfdisk" || fail "fallback p1 layout mismatch"
grep -Eq 'start= *526336, size= *2623488, type=83' "$tmp/target2.sfdisk" || fail "fallback p2 layout mismatch"

fat2="$tmp/boot2.fat"
ext4_2="$tmp/root2.ext4"
dd if="$target2" of="$fat2" bs=1M skip=1 count=256 conv=sparse status=none
dd if="$target2" of="$ext4_2" bs=1M skip=257 count=1281 conv=sparse status=none
fsck.vfat -n "$fat2" >/dev/null
e2fsck -fn "$ext4_2" >/dev/null

root_uuid2="$(blkid -p -o value -s UUID "$ext4_2")"
fat_uuid2="$(blkid -p -o value -s UUID "$fat2")"
printf '%s\n' "$root_uuid2" | grep -Eq '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' || fail "fallback UUID format invalid: $root_uuid2"
[ "$root_uuid2" != "$root_uuid" ] || fail "fallback UUID reused previous run"
for old in c0b1a001-0000-4000-8000-000000000001 c0b1a002-0000-4000-8000-000000000002; do
  [ "$root_uuid2" != "$old" ] || fail "fallback root UUID reused: $old"
done
[ "$fat_uuid2" != "$fat_uuid" ] || fail "fallback FAT id reused previous run"

im_got2="$(debugfs -R 'cat /etc/corbian/image-medium' "$ext4_2" 2>/dev/null)"
im_expected2="$(printf 'medium=emmc\nroot_uuid=%s\nboot_fat_uuid=%s\nfip_medium=emmc' "$root_uuid2" "$fat_uuid2")"
[ "$im_got2" = "$im_expected2" ] || fail "fallback image-medium mismatch: $im_got2"
debugfs -R 'cat /etc/fstab' "$ext4_2" 2>/dev/null | grep -qF "UUID=$root_uuid2 / ext4 defaults,noatime 0 1" || fail "fallback fstab root mismatch"
debugfs -R 'cat /etc/fstab' "$ext4_2" 2>/dev/null | grep -qF "UUID=$fat_uuid2 /boot vfat defaults,umask=0077 0 2" || fail "fallback fstab boot mismatch"

mcopy -i "$fat2" ::/corbian.env "$tmp/corbian2.env" >/dev/null
grep -q "^rootdev=UUID=$root_uuid2\$" "$tmp/corbian2.env" || fail "fallback corbian.env mismatch"
mcopy -i "$fat2" ::/fip.bin "$tmp/fat2-fip.bin" >/dev/null
cmp -s "$fip" "$tmp/fat2-fip.bin" || fail "fallback FAT fip.bin mismatch"
mdir -i "$fat2" ::/dtb/sophgo/sg2000-milkv-duo-s.dtb >/dev/null || fail "fallback boot FAT dtb missing"
dd if="$target2.boot0" of="$tmp/b0-2a" bs=512 count=$fip_sec status=none
dd if="$target2.boot0" of="$tmp/b0-2b" bs=512 skip=2048 count=$fip_sec status=none
cmp -s "$fip" "$tmp/b0-2a" || fail "fallback FIP mismatch at boot0 sector 0"
cmp -s "$fip" "$tmp/b0-2b" || fail "fallback FIP mismatch at boot0 sector 2048"

octval() {
  local m="$1"
  m="$(printf '%s' "$m" | sed 's/^0*//')"
  [ -n "$m" ] || m=0
  echo $((8#$m))
}
mode_of() {
  debugfs -R "stat $2" "$1" 2>/dev/null | sed -n '1s/.*Mode: *\([0-7]*\).*/\1/p'
}
owner_of() {
  debugfs -R "stat $2" "$1" 2>/dev/null | awk '/^User:/{print $2":"$4}'
}
for rel in /home/corbian/keep.txt /usr/bin/hello; do
  srcf="$src$rel"
  [ "$(octval "$(mode_of "$ext4_2" "$rel")")" = "$(octval "$(stat -c %a "$srcf")")" ] ||
    fail "fallback mode not preserved for $rel"
  [ "$(owner_of "$ext4_2" "$rel")" = "$(stat -c '%u:%g' "$srcf")" ] ||
    fail "fallback owner not preserved for $rel"
done
[ "$(octval "$(mode_of "$ext4_2" /tmp)")" = $((8#1777)) ] || fail "fallback /tmp mode is not 1777: $(mode_of "$ext4_2" /tmp)"
[ "$(octval "$(mode_of "$ext4" /tmp)")" = $((8#1777)) ] || fail "/tmp mode is not 1777 (mtools path): $(mode_of "$ext4" /tmp)"
debugfs -R 'stat /home/corbian/link' "$ext4_2" 2>&1 | grep -q 'Type: symlink' || fail "fallback symlink not preserved"
if ! debugfs -R 'stat /proc/never.txt' "$ext4_2" 2>&1 | grep -q 'File not found'; then
  fail "fallback cloned excluded /proc content"
fi

# Standalone verify-only also works through the mount fallback.
run_stub_expect 0 "${common[@]}" --target "$target2" --verify-only
grep -q 'verified target' "$tmp/last.log" || fail "fallback verify message missing"

# 7) Mounted/active target detection (fail-closed, including partitions).
fstub="$tmp/fstub"
mkdir -p "$fstub"
cat > "$fstub/findmnt" <<'STUB'
#!/bin/sh
all="$*"
case "$all" in
  *"-no FSTYPE /boot"*) printf '%s\n' "${FAKE_BOOT_FSTYPE:-vfat}" ;;
  *"-no FSTYPE /"*) printf '%s\n' "${FAKE_ROOT_FSTYPE:-ext4}" ;;
  *"-no SOURCE /boot"*) printf '%s\n' "${FAKE_BOOT_SRC:-}" ;;
  *"-no SOURCE /"*) printf '%s\n' "${FAKE_ROOT_SRC:-}" ;;
  *"-rn -o SOURCE"*)
    [ -n "${FAKE_ROOT_SRC:-}" ] && printf '%s\n' "$FAKE_ROOT_SRC"
    [ -n "${FAKE_MNT_SRC:-}" ] && printf '%s\n' "$FAKE_MNT_SRC"
    printf '%s\n' "${FAKE_OTHER_SRC:-/dev/sda3}"
    ;;
  *) exit 1 ;;
esac
STUB
chmod 755 "$fstub/findmnt"

mnt_expect() {
  local want=$1; shift
  local rc=0
  env PATH="$fstub:$PATH" "$@" >"$tmp/last.log" 2>&1 || rc=$?
  if [ "$rc" -ne "$want" ]; then
    printf 'FAIL: findmnt stub expected exit %s, got %s\n' "$want" "$rc" >&2
    sed 's/^/  /' "$tmp/last.log" >&2
    exit 1
  fi
}

# Positive control: stub with non-eMMC root/boot lets preflight pass.
mnt_expect 0 FAKE_ROOT_SRC=/dev/sda2 FAKE_BOOT_SRC=/dev/sda1 \
  /bin/sh "$SCRIPT" "${common[@]}" --target "$target"

# Root partition of the eMMC target mounted -> refuse.
mnt_expect 2 FAKE_ROOT_SRC=/dev/mmcblk1p2 FAKE_MNT_SRC=/dev/mmcblk1p2 \
  /bin/sh "$SCRIPT" "${common[@]}" --target "$target"
grep -q 'mounted/active' "$tmp/last.log" || fail "mounted root p2 rejection message missing"

# Boot partition / any mounted target partition -> refuse.
mnt_expect 2 FAKE_ROOT_SRC=/dev/sda2 FAKE_MNT_SRC=/dev/mmcblk1p1 \
  /bin/sh "$SCRIPT" "${common[@]}" --target "$target"
grep -q 'mounted/active' "$tmp/last.log" || fail "mounted p1 rejection message missing"
mnt_expect 2 FAKE_ROOT_SRC=/dev/mmcblk1p1 FAKE_MNT_SRC=/dev/mmcblk1p1 \
  /bin/sh "$SCRIPT" "${common[@]}" --target "$target"

# Target-prefix child detection: target /.../mmcblk1, root on .../mmcblk1p2.
fkdev="$tmp/fakeblk"
mkdir -p "$fkdev"
truncate -s 0 "$fkdev/mmcblk1"
mnt_expect 2 FAKE_ROOT_SRC="$fkdev/mmcblk1p2" FAKE_MNT_SRC="$fkdev/mmcblk1p2" \
  /bin/sh "$SCRIPT" --source "$src" --fip-source "$fip" --target "$fkdev/mmcblk1"
grep -q 'target or a target partition' "$tmp/last.log" || fail "target-prefix partition match missing"

# 8) umount failure: mount point is preserved, no rm -rf on mounted tree.
target_um="$tmp/target-umount.img"
truncate -s $((3149824 * 512)) "$target_um"
umtmp="$tmp/umtmp"
mkdir -p "$umtmp"
rc=0
env PATH="$rbin" CORBIAN_EMMC_ALLOW_MOUNT=1 \
  MOUNT_STUB_STATE="$tmp/mntstub-um" MOUNT_STUB_MCOPY="$real_mcopy" \
  MOUNT_STUB_FAIL_UMOUNT=1 TMPDIR="$umtmp" \
  /bin/sh "$SCRIPT" "${common[@]}" --target "$target_um" --yes >"$tmp/last.log" 2>&1 || rc=$?
[ "$rc" -eq 3 ] || fail "umount failure must exit 3 (got $rc)"
grep -q 'umount failed' "$tmp/last.log" || fail "umount failure message missing"
grep -q 'cannot unmount' "$tmp/last.log" || fail "cleanup error on active mount missing"
leftmnt="$(find "$umtmp" -type d -name fat-mnt 2>/dev/null | head -n 1 || true)"
[ -n "$leftmnt" ] || fail "mounted work tree was removed despite umount failure"
[ -f "$leftmnt/corbian.env" ] || fail "mount point content lost after umount failure"
[ -f "$tmp/mntstub-um/active" ] || fail "umount stub state was dropped on failed umount"
rm -rf "$umtmp" "$tmp/mntstub-um"

# 9) Overwrite existing image: stale bytes must not survive sparse writes.
target3="$tmp/overwrite.img"
old_sectors=3200000
truncate -s $((old_sectors * 512)) "$target3"
p2_sect3=$(( ((old_sectors - 526336) / 2048) * 2048 ))
end_sector3=$((526336 + p2_sect3))
garbage_mib() {
  dd if=/dev/zero bs=1M count="$2" status=none | tr '\000' '\377' |
    dd of="$1" bs=1M seek="$3" conv=notrunc status=none
}
garbage_mib "$target3" 2 10      # inside boot FAT (1..257 MiB), sparse hole
garbage_mib "$target3" 2 677     # inside ext4 root (257..), sparse hole
# Tail beyond new image end (old file larger than new image end).
dd if=/dev/zero bs=512 count=$((old_sectors - end_sector3)) status=none |
  tr '\000' '\377' |
  dd of="$target3" bs=512 seek="$end_sector3" conv=notrunc status=none
truncate -s 4194304 "$target3.boot0"
dd if=/dev/zero bs=1M count=1 status=none | tr '\000' '\377' |
  dd of="$target3.boot0" bs=1M seek=3 conv=notrunc status=none
run_expect 0 "${common[@]}" --target "$target3" --yes
[ "$(stat -c %s "$target3")" = $((old_sectors * 512)) ] || fail "overwrite target size changed"
[ "$(dd if="$target3" bs=1M skip=10 count=2 status=none | tr -d '\000' | wc -c)" = 0 ] ||
  fail "stale bytes remain in boot FAT sparse region"
[ "$(dd if="$target3" bs=1M skip=677 count=2 status=none | tr -d '\000' | wc -c)" = 0 ] ||
  fail "stale bytes remain in ext4 sparse region"
[ "$(dd if="$target3" bs=512 skip="$end_sector3" status=none | tr -d '\000' | wc -c)" = 0 ] ||
  fail "stale bytes remain beyond image end"
[ "$(dd if="$target3.boot0" bs=1M skip=3 count=1 status=none | tr -d '\000' | wc -c)" = 0 ] ||
  fail "stale bytes remain in boot0 emulation file"
run_expect 0 "${common[@]}" --target "$target3" --verify-only

# 10) Verification temp directory selection and free-space guard.
dfstub="$tmp/dfstub"
mkdir -p "$dfstub" "$tmp/vtmp"
real_df="$(command -v df)"
cat > "$dfstub/df" <<STUB
#!/bin/sh
printf '%s\n' "\$*" >> "$tmp/df.log"
exec "$real_df" "\$@"
STUB
chmod 755 "$dfstub/df"
rm -f "$tmp/df.log"
env PATH="$dfstub:$PATH" CORBIAN_EMMC_TMPDIR="$tmp/vtmp" \
  /bin/sh "$SCRIPT" "${common[@]}" --target "$target" --verify-only >"$tmp/last.log" 2>&1 ||
  fail "verify with CORBIAN_EMMC_TMPDIR failed"
grep -qF "$tmp/vtmp" "$tmp/df.log" || fail "CORBIAN_EMMC_TMPDIR was not used for free-space check"
[ -z "$(find "$tmp/vtmp" -mindepth 1 -print -quit)" ] || fail "verify temp dir not cleaned up in CORBIAN_EMMC_TMPDIR"

env -u TMPDIR -u CORBIAN_EMMC_TMPDIR PATH="$dfstub:$PATH" \
  /bin/sh "$SCRIPT" "${common[@]}" --target "$target" --verify-only >"$tmp/last.log" 2>&1 ||
  fail "verify with default /tmp fallback failed"
grep -q 'WARNING: verification staging uses /tmp' "$tmp/last.log" || fail "/tmp staging warning missing"

dfbad="$tmp/dfbad"
mkdir -p "$dfbad"
cat > "$dfbad/df" <<'STUB'
#!/bin/sh
echo "Filesystem 1024-blocks Used Available Capacity Mounted on"
echo "/dev/fake 1000000 999000 1024 100% /fake"
STUB
chmod 755 "$dfbad/df"
rc=0
env PATH="$dfbad:$PATH" /bin/sh "$SCRIPT" "${common[@]}" --target "$target" --verify-only >"$tmp/last.log" 2>&1 || rc=$?
[ "$rc" -eq 4 ] || fail "insufficient verify temp space must exit 4 (got $rc)"
grep -q 'insufficient free space' "$tmp/last.log" || fail "free-space error message missing"

echo "test-install-emmc: OK"
