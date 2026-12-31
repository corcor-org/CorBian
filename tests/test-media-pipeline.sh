#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Offline end-to-end test of scripts/build-media.sh with a minimal fixture rootfs.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d "${TMPDIR:-/tmp}/corbian-media-test.XXXXXX")"; trap 'rm -rf "$tmp"' EXIT
r="$tmp/root"
mkdir -p "$r/boot/dtb/sophgo" "$r/boot/overlay-user" "$r/etc" "$r/usr/bin" \
  "$r/usr/sbin" "$r/usr/lib/systemd/system/sysinit.target.wants" \
  "$r/usr/lib/systemd/system/sockets.target.wants" "$r/usr/lib/udev/rules.d" \
  "$r/home/corbian/.ssh" "$r/var/lib/corbian"
for f in usr/sbin/fsck.vfat usr/sbin/blkid usr/lib/systemd/systemd-udevd usr/bin/udevadm \
  usr/lib/udev/rules.d/60-persistent-storage.rules \
  usr/lib/systemd/system/systemd-udevd.service \
  usr/lib/systemd/system/systemd-udev-trigger.service \
  usr/lib/systemd/system/systemd-udevd-control.socket \
  usr/lib/systemd/system/systemd-udevd-kernel.socket; do
  printf 'fixture\n' > "$r/$f"
done
ln -s ../systemd-udevd.service "$r/usr/lib/systemd/system/sysinit.target.wants/systemd-udevd.service"
ln -s ../systemd-udev-trigger.service "$r/usr/lib/systemd/system/sysinit.target.wants/systemd-udev-trigger.service"
ln -s ../systemd-udevd-control.socket "$r/usr/lib/systemd/system/sockets.target.wants/systemd-udevd-control.socket"
ln -s ../systemd-udevd-kernel.socket "$r/usr/lib/systemd/system/sockets.target.wants/systemd-udevd-kernel.socket"
cp "$ROOT/boot/boot.cmd" "$r/boot/boot.cmd"
cp "$ROOT/boot/corbian.env.template" "$r/boot/corbian.env"
printf 'script\n' > "$r/boot/boot.scr"
printf 'fixture-kernel\n' > "$r/boot/Image"
printf 'fixture-initrd\n' > "$r/boot/uInitrd"
printf 'fixture-dtb\n' > "$r/boot/dtb/sophgo/sg2000-milkv-duo-s.dtb"
printf 'fixture-overlay\n' > "$r/boot/overlay-user/corbian-c906l.dtbo"
printf 'root:x:0:0:root:/root:/bin/sh\ncorbian:x:1000:1000::/home/corbian:/bin/sh\n' > "$r/etc/passwd"
printf 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFixtureKeyOnly fixture\n' > "$r/home/corbian/.ssh/authorized_keys"
chmod 700 "$r/home/corbian" "$r/home/corbian/.ssh"
chmod 600 "$r/home/corbian/.ssh/authorized_keys"
printf 'status=pending\nboot_id_before=image-build\n' > "$r/var/lib/corbian/boot-pending"
python3 - "$r" "$tmp/rootfs.tar" <<'PY'
import os, sys, tarfile
src, out = sys.argv[1], sys.argv[2]
with tarfile.open(out, 'w') as tf:
    for root, dirs, files in os.walk(src):
        dirs.sort(); files.sort()
        for name in dirs + files:
            path = os.path.join(root, name)
            rel = os.path.relpath(path, src)
            ti = tf.gettarinfo(path, arcname='./' + rel)
            ti.uname = ''; ti.gname = ''
            if rel == 'home/corbian' or rel.startswith('home/corbian/'):
                ti.uid = 1000; ti.gid = 1000
            else:
                ti.uid = 0; ti.gid = 0
            if ti.isfile():
                with open(path, 'rb') as f:
                    tf.addfile(ti, f)
            else:
                tf.addfile(ti)
PY
OUT="$tmp/out"
CORBIAN_BUILD_LABEL=test-fixture bash "$ROOT/scripts/build-media.sh" --rootfs "$tmp/rootfs.tar" --out-dir "$OUT" > "$tmp/build.log"
[ -s "$OUT/CorBian-DuoS-riscv64-sd.img.xz" ]
[ -s "$OUT/CorBian-DuoS-riscv64-emmc-usb.zip" ]
[ -s "$OUT/CorBian-DuoS-riscv64-build-manifest.json" ]
(cd "$OUT" && sha256sum -c SHA256SUMS >/dev/null)
xz -t "$OUT/CorBian-DuoS-riscv64-sd.img.xz"
python3 - "$OUT/CorBian-DuoS-riscv64-emmc-usb.zip" "$tmp/zip" <<'PY'
import sys, zipfile
z=zipfile.ZipFile(sys.argv[1]); names=set(z.namelist())
need={'fip.bin','armbian.emmc','partition_emmc.xml','README.txt','SHA256SUMS'}
if names != need:
    raise SystemExit('zip names mismatch: %r' % sorted(names))
z.extractall(sys.argv[2])
PY
grep -q '<partition label="ROOTFS" size_in_kb="1573888" file="armbian.emmc" />' "$tmp/zip/partition_emmc.xml"
python3 "$ROOT/scripts/corbian-cimg.py" verify --file "$tmp/zip/armbian.emmc" --label ROOTFS --raw-out "$tmp/emmc.img" >/dev/null
dd if="$tmp/emmc.img" of="$tmp/emmc-root.ext4" bs=512 skip=526336 count=2621440 status=none
/sbin/debugfs -R 'stat /home/corbian/.ssh/authorized_keys' "$tmp/emmc-root.ext4" 2>/dev/null | grep -q 'User: *1000 *Group: *1000' || { echo 'FAIL: eMMC authorized_keys ownership not 1000:1000' >&2; exit 1; }
python3 "$ROOT/scripts/corbian-fip.py" verify --file "$tmp/zip/fip.bin" --blcp "$ROOT/assets/fip/cvirtos-heartbeat.bin" --medium emmc >/dev/null
xz -dc "$OUT/CorBian-DuoS-riscv64-sd.img.xz" > "$tmp/sd.img"
dd if="$tmp/sd.img" of="$tmp/root.ext4" bs=512 skip=526336 count=2621440 status=none
/sbin/debugfs -R 'stat /etc/passwd' "$tmp/root.ext4" 2>/dev/null | grep -q 'User: *0 *Group: *0' || { echo 'FAIL: ext4 ownership not root' >&2; exit 1; }
/sbin/debugfs -R 'stat /home/corbian' "$tmp/root.ext4" 2>/dev/null | grep -q 'User: *1000 *Group: *1000' || { echo 'FAIL: ext4 /home/corbian ownership not 1000:1000' >&2; exit 1; }
/sbin/debugfs -R 'stat /home/corbian/.ssh' "$tmp/root.ext4" 2>/dev/null | grep -q 'User: *1000 *Group: *1000' || { echo 'FAIL: ext4 .ssh ownership not 1000:1000' >&2; exit 1; }
/sbin/debugfs -R 'stat /home/corbian/.ssh/authorized_keys' "$tmp/root.ext4" 2>/dev/null | grep -q 'User: *1000 *Group: *1000' || { echo 'FAIL: ext4 authorized_keys ownership not 1000:1000' >&2; exit 1; }
/sbin/debugfs -R 'cat /etc/fstab' "$tmp/root.ext4" 2>/dev/null > "$tmp/fstab"
grep -q '^UUID=c0b1a001-0000-4000-8000-000000000001 / ext4 defaults,noatime 0 1$' "$tmp/fstab" || { echo 'FAIL: root fstab entry' >&2; exit 1; }
grep -q '^UUID=4342-3031 /boot vfat defaults,umask=0077 0 2$' "$tmp/fstab" || { echo 'FAIL: /boot fstab entry' >&2; exit 1; }
if grep -q 'nofail' "$tmp/fstab"; then echo 'FAIL: fstab must not use nofail' >&2; exit 1; fi
/sbin/sfdisk -d "$tmp/sd.img" > "$tmp/sd.sfdisk"
grep -q 'start= *2048, size= *524288, type=c, bootable' "$tmp/sd.sfdisk"
grep -q 'start= *526336, size= *2621440, type=83' "$tmp/sd.sfdisk"
mdir -i "$tmp/sd.img@@1048576" ::/fip.bin >/dev/null
mdir -i "$tmp/sd.img@@1048576" ::/corbian.env >/dev/null
mdir -i "$tmp/sd.img@@1048576" ::/boot.scr >/dev/null
mdir -i "$tmp/sd.img@@1048576" ::/overlay-user/corbian-c906l.dtbo >/dev/null
if mdir -i "$tmp/sd.img@@1048576" ::/fip-emmc.bin >/dev/null 2>&1; then echo 'FAIL: eMMC FIP on SD image' >&2; exit 1; fi
mcopy -i "$tmp/sd.img@@1048576" ::/fip.bin "$tmp/sd-fip.bin"
python3 "$ROOT/scripts/corbian-fip.py" verify --file "$tmp/sd-fip.bin" --blcp "$ROOT/assets/fip/cvirtos-heartbeat.bin" --medium sd >/dev/null
dd if="$tmp/sd.img" of="$tmp/sd-fat.img" bs=512 skip=2048 count=524288 status=none
[ "$(/usr/sbin/blkid -p -o value -s UUID "$tmp/sd-fat.img")" = "4342-3031" ] || { echo 'FAIL: SD FAT UUID mismatch' >&2; exit 1; }
/sbin/fsck.vfat -n "$tmp/sd-fat.img" >/dev/null
echo "test-media-pipeline: OK"
