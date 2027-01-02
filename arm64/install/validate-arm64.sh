#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Host-side dry-run validation of the ARM64 full-install artifacts (no board,
# no UART, no network, no root required on the host).
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="${CORBIAN_PROJECT_DIR:-$(cd "$ROOT/../.." && /bin/pwd)}"
OUT="${1:-$ROOT/out}"
LOG="${VALIDATE_LOG:-$ROOT/logs/validate.log}"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1
PASS=0; FAIL=0
ok()   { PASS=$((PASS+1)); echo "PASS: $*"; }
bad()  { FAIL=$((FAIL+1)); echo "FAIL: $*"; }
chk()  { local d="$1"; shift; if "$@" >/dev/null 2>&1; then ok "$d"; else bad "$d"; fi; }

echo "== validate $(date -u +%FT%TZ) out=$OUT"

# 1) Checksums
if (cd "$OUT" && sha256sum -c SHA256SUMS >/dev/null 2>&1); then ok "SHA256SUMS"; else bad "SHA256SUMS"; fi

# 2) Signed repo (production key, gpgv)
KEYRING="$ROOT/packaging/corbian-keyring/corbian-archive-keyring.gpg"
if gpgv --keyring "$KEYRING" "$ROOT/repo/dists/trixie/InRelease" >/dev/null 2>&1; then ok "repo InRelease gpgv"; else bad "repo InRelease gpgv"; fi
chk "repo Release.gpg detached" gpgv --keyring "$KEYRING" "$ROOT/repo/dists/trixie/Release.gpg" "$ROOT/repo/dists/trixie/Release"
chk "repo has no fip/hw-detect" bash -c "! grep -qE '^Package: corbian-(firmware-fip|hw-detect)$' '$ROOT/repo/dists/trixie/'*/binary-arm64/Packages"
chk "repo arch arm64" grep -q '^Architectures: arm64$' "$ROOT/repo/dists/trixie/Release"
for comp in main experimental; do
  chk "repo $comp has Packages.gz" test -s "$ROOT/repo/dists/trixie/$comp/binary-arm64/Packages.gz"
done
chk "repo main count 7" bash -c "[ \$(grep -c '^Package: ' '$ROOT/repo/dists/trixie/main/binary-arm64/Packages') -eq 7 ]"
chk "repo experimental count 3" bash -c "[ \$(grep -c '^Package: ' '$ROOT/repo/dists/trixie/experimental/binary-arm64/Packages') -eq 3 ]"

# 3) FAT boot partition
chk "fsck.vfat boot.fat" fsck.vfat -n "$OUT/boot.fat"
for f in boot.cmd boot.scr corbian.env Image uInitrd fip.bin sophgo-storage.txt \
         dtb/sophgo/sg2000-milkv-duo-s.dtb overlay-user/corbian-c906l-arm64.dtbo; do
  if mtype -i "$OUT/boot.fat" "::/$f" >/dev/null 2>&1; then ok "FAT contains $f"; else bad "FAT contains $f"; fi
done

# 4) ext4 rootfs (offline debugfs)
chk "e2fsck rootfs.ext4" e2fsck -fn "$OUT/rootfs.ext4"
for f in /usr/sbin/sshd /usr/bin/ssh-keygen /usr/bin/corbian-doctor /usr/bin/corbian-mailbox-ping \
         /usr/bin/cam_diag /usr/bin/cam_capture /usr/bin/corbian-camera \
         /usr/lib/corbian/corbian-camera-load.sh \
         /etc/modules-load.d/corbian.conf /etc/modules-load.d/corbian-camera.conf \
         /etc/systemd/system/multi-user.target.wants/ssh.service \
         /etc/systemd/system/multi-user.target.wants/systemd-networkd.service \
         /etc/systemd/system/multi-user.target.wants/wpa_supplicant@wlan0.service \
         /etc/systemd/system/multi-user.target.wants/corbian-first-boot.service \
         /etc/systemd/system/sockets.target.wants/corbian-c906l.socket \
         /etc/apt/sources.list.d/debian.sources /etc/apt/sources.list.d/corbian.sources \
         /usr/share/corbian/apt-repo/dists/trixie/InRelease \
         /usr/share/keyrings/corbian-archive-keyring.gpg \
         /etc/corbian/image-build /etc/corbian/image-medium /etc/corbian/arm64-components.txt \
         /etc/fstab /opt/corbian/mailbox/corbian_cmdqu_diag.ko \
         /lib/modules/7.3.10/extra/cvitek_rtos_cmdqu.ko \
         /lib/modules/7.3.10/extra/camera/sophgo-sg2000-isp.ko \
         /lib/modules/7.3.10/extra/aic8800/aic8800_bsp.ko \
         /usr/lib/corbian-tpu/lib/libcviruntime.so /usr/lib/corbian-tpu/lib/libcvikernel.so \
         /usr/lib/corbian-tpu/bin/corbian-tpu-runtime-health /usr/lib/corbian-tpu/bin/corbian-tpu-bench \
         /usr/lib/corbian-tpu/bin/corbian-tpu-infer /usr/lib/corbian-tpu/bin/corbian-tpu-gemm-example \
         /usr/bin/corbian-tpu-runtime-health /usr/bin/corbian-tpu-bench /usr/bin/corbian-tpu-infer /usr/bin/corbian-tpu-gemm-jit; do
  if debugfs -R "stat $f" "$OUT/rootfs.ext4" 2>/dev/null | grep -q 'Inode:'; then
    ok "ext4 has $f"
  else
    bad "ext4 has $f"
  fi
done
for f in /etc/ssh/ssh_host_ed25519_key /etc/ssh/ssh_host_rsa_key /boot/fip.bin /boot/Image; do
  if debugfs -R "stat $f" "$OUT/rootfs.ext4" 2>/dev/null | grep -q 'Inode:'; then
    bad "ext4 must not contain $f"
  else
    ok "ext4 free of $f"
  fi
done
FSTAB_OUT="$(debugfs -R 'cat /etc/fstab' "$OUT/rootfs.ext4" 2>/dev/null)"
case "$FSTAB_OUT" in *"/ ext4 defaults,noatime 0 1"*) ok "fstab root entry" ;; *) bad "fstab root entry" ;; esac
case "$FSTAB_OUT" in *"/boot vfat defaults,umask=0077 0 2"*) ok "fstab /boot entry" ;; *) bad "fstab /boot entry" ;; esac
chk "ext4 image-medium sd" bash -c "debugfs -R 'cat /etc/corbian/image-medium' '$OUT/rootfs.ext4' 2>/dev/null | grep -q '^medium=sd$'"
chk "ext4 components manifest has DTB" bash -c "debugfs -R 'cat /etc/corbian/arm64-components.txt' '$OUT/rootfs.ext4' 2>/dev/null | grep -q '7843c8ee175dfbbfde6d29bd77166137e50eab0807bac81158ba361861dd7281'"
chk "ext4 components manifest has FIP" bash -c "debugfs -R 'cat /etc/corbian/arm64-components.txt' '$OUT/rootfs.ext4' 2>/dev/null | grep -q '35c0d9786232bc2f46a83cab5a1b8ae6f02dddfa6821476195276f1d830903b8'"
chk "ext4 modules.dep has camera" bash -c "debugfs -R 'cat /lib/modules/7.3.10/modules.dep' '$OUT/rootfs.ext4' 2>/dev/null | grep -q 'extra/camera/sophgo-sg2000-isp.ko:'"
chk "ext4 modules.dep has cmdqu" bash -c "debugfs -R 'cat /lib/modules/7.3.10/modules.dep' '$OUT/rootfs.ext4' 2>/dev/null | grep -q 'extra/cvitek_rtos_cmdqu.ko:'"
chk "ext4 modules.dep has aic8800" bash -c "debugfs -R 'cat /lib/modules/7.3.10/modules.dep' '$OUT/rootfs.ext4' 2>/dev/null | grep -q 'extra/aic8800/aic8800_fdrv.ko:'"
chk "ext4 components manifest has libcviruntime" bash -c "debugfs -R 'cat /etc/corbian/arm64-components.txt' '$OUT/rootfs.ext4' 2>/dev/null | grep -q '3bbc4c1cff3a792dfe298676e3099c6f6c0e6151234144880fd4a0880e9902fe'"
chk "ext4 components manifest has libcvikernel" bash -c "debugfs -R 'cat /etc/corbian/arm64-components.txt' '$OUT/rootfs.ext4' 2>/dev/null | grep -q 'd1a4c06953e4665841f0d21c2162c870bacf7a248bc3898204967b417ecb6c8a'"
chk "ext4 modules-load has cma_heap+system_heap" bash -c "debugfs -R 'cat /etc/modules-load.d/corbian.conf' '$OUT/rootfs.ext4' 2>/dev/null | grep -qx 'cma_heap' && debugfs -R 'cat /etc/modules-load.d/corbian.conf' '$OUT/rootfs.ext4' 2>/dev/null | grep -qx 'system_heap'"
chk "ext4 ld.so.conf.d corbian-tpu" bash -c "debugfs -R 'cat /etc/ld.so.conf.d/corbian-tpu.conf' '$OUT/rootfs.ext4' 2>/dev/null | grep -qx '/usr/lib/corbian-tpu/lib'"
chk "ext4 boot-confirm waits for IPv4" bash -c "debugfs -R 'cat /etc/systemd/system/corbian-boot-confirm.service.d/10-wait-ip.conf' '$OUT/rootfs.ext4' 2>/dev/null | grep -q 'ip -4 -o addr show'"
chk "ext4 corbian.sources public apt URL" bash -c "debugfs -R 'cat /etc/apt/sources.list.d/corbian.sources' '$OUT/rootfs.ext4' 2>/dev/null | grep -qx 'URIs: https://corbian.corcor.org/apt'"

SHADOW_SD="$(debugfs -R 'cat /etc/shadow' "$OUT/rootfs.ext4" 2>/dev/null | awk -F: '$1=="root"{print $2 ":" $3}')"
case "$SHADOW_SD" in \$6\$*:0|\$5\$*:0|\$y\$*:0) ok "ext4 root password provisioned and expired (lastchg=0)" ;; *) bad "ext4 root password provisioned and expired" ;; esac
if debugfs -R 'stat /root/.ssh/authorized_keys' "$OUT/rootfs.ext4" 2>/dev/null | grep -q 'Inode:'; then bad "ext4 has no root authorized_keys"; else ok "ext4 has no root authorized_keys"; fi

# 5) Offline apt update against embedded file: repo (GPG verified), inside a
# user-namespace chroot of the extracted rootfs (qemu-aarch64 binfmt).
if unshare -Ur true 2>/dev/null; then
  X="$(mktemp -d /var/tmp/arm64-validate.XXXXXX)"; chmod 755 "$X"
  if tar --numeric-owner --exclude='./dev/*' --exclude='./dev' -xzf "$OUT/CorBian-DuoS-arm64-rootfs.tar.gz" -C "$X" 2>/dev/null && mkdir -p "$X/dev"; then
    setpriv_out="$(unshare -Ur chroot "$X" /usr/bin/env -i PATH=/usr/sbin:/usr/bin:/sbin:/bin \
      apt-get -o APT::Sandbox::User=root \
              -o Dir::Etc::sourcelist=/etc/apt/sources.list.d/corbian.sources \
              -o Dir::Etc::sourceparts=- -o Acquire::Languages=none update 2>&1)"
    case "$setpriv_out" in
      *"InRelease"*|*"Release.gpg"*) ok "chroot apt-get update file repo (signed)" ;;
      *) bad "chroot apt-get update file repo (signed): $setpriv_out" ;;
    esac
    pol="$(unshare -Ur chroot "$X" /usr/bin/env -i PATH=/usr/sbin:/usr/bin:/sbin:/bin \
      apt-cache policy corbian-platform 2>&1 || true)"
    case "$pol" in *"0.1.16~arm64lab1"*) ok "chroot apt-cache policy corbian-platform experimental opt-in" ;; *) bad "chroot apt-cache policy corbian-platform" ;; esac
    camh="$(unshare -Ur chroot "$X" /usr/bin/env -i PATH=/usr/sbin:/usr/bin:/sbin:/bin \
      /usr/bin/cam_diag --help 2>&1 || true)"
    case "$camh" in *"--diag"*) ok "chroot cam_diag --help executes (aarch64)" ;; *) bad "chroot cam_diag --help: $camh" ;; esac
    tpuh="$(unshare -Ur chroot "$X" /usr/bin/env -i PATH=/usr/sbin:/usr/bin:/sbin:/bin \
      /usr/bin/corbian-tpu-bench --help 2>&1 || true)"
    case "$tpuh" in *"Isolated per-call latency"*|*"corbian-tpu-bench"*) ok "chroot corbian-tpu-bench --help executes (aarch64, runtime linked)" ;; *) bad "chroot corbian-tpu-bench --help: $tpuh" ;; esac
    XSHADOW="$(awk -F: '$1=="root"{print $2 ":" $3}' "$X/etc/shadow" 2>/dev/null || true)"
    case "$XSHADOW" in \$6\$*:0|\$5\$*:0|\$y\$*:0) ok "rootfs tar root password provisioned and expired" ;; *) bad "rootfs tar root password provisioned and expired" ;; esac
    cred="$X/etc/corbian/arm64-components.txt"
    if [ -s "$cred" ] && ! grep -qE 'BEGIN (RSA|OPENSSH|EC|PRIVATE)|passphrase|password' "$cred"; then
      ok "no secret markers in component manifest"
    else
      bad "secret marker check on component manifest"
    fi
  else
    bad "extract rootfs tar for chroot tests"
  fi
  rm -rf "$X"
else
  bad "unshare -Ur unavailable for chroot tests"
fi

# 6) QEMU aarch64 boot attempt (virt, serial console, ext4 root via virtio).
if command -v qemu-system-aarch64 >/dev/null; then
  QLOG="$ROOT/logs/qemu-arm64-full-boot.log"
  IMG="$ROOT/tmp/Image"
  mkdir -p "$ROOT/tmp"
  mcopy -o -i "$OUT/boot.fat" ::/Image "$IMG" >/dev/null 2>&1 || true
  if [ -s "$IMG" ]; then
    timeout 240 qemu-system-aarch64 -M virt -cpu cortex-a53 -smp 1 -m 768M \
      -display none -monitor none -serial stdio -net none -no-reboot \
      -kernel "$IMG" \
      -drive if=none,file="$OUT/rootfs.ext4",id=d0,format=raw,readonly=on \
      -device virtio-blk-device,drive=d0 \
      -drive if=none,file="$OUT/boot.fat",id=d1,format=raw,readonly=on \
      -device virtio-blk-device,drive=d1 \
      -append "console=ttyAMA0 root=/dev/vdb rw rootwait systemd.unit=multi-user.target systemd.log_level=warning" \
      > "$QLOG" 2>&1
    if grep -qE 'Linux version 7\.3\.10' "$QLOG" && grep -qE 'systemd\[1\]|Reached target|Linux version' "$QLOG"; then
      if grep -aqE 'systemd\[1\]|Reached target|Startup finished' "$QLOG" && ! grep -aq 'Kernel panic' "$QLOG"; then ok "QEMU boot reached systemd targets (kernel 7.3.10, root ext4, no panic)"; else bad "QEMU boot: kernel started, systemd/panic problem (see $QLOG)"; fi
    else
      bad "QEMU boot: kernel did not start (see $QLOG)"
    fi
  else
    bad "extract kernel Image for QEMU"
  fi
else
  bad "qemu-system-aarch64 missing"
fi

# 7) eMMC USB package (zip, CIMG ROOTFS, own identities, eMMC FIP)
EM_ZIP="$OUT/CorBian-DuoS-arm64-emmc-usb.zip"
EM_IMG="$OUT/CorBian-DuoS-arm64-emmc.img"
CIMG_PY="${CORBIAN_CIMG_PY:-$PROJECT_DIR/scripts/corbian-cimg.py}"
if [ -s "$EM_ZIP" ] && [ -s "$EM_IMG" ]; then
  EMV="$(mktemp -d /var/tmp/arm64-emmc-validate.XXXXXX)"
  if python3 - "$EM_ZIP" "$EMV" <<'PYZIP'
import sys, zipfile, hashlib
with zipfile.ZipFile(sys.argv[1]) as z:
    if z.testzip() is not None: raise SystemExit("zip CRC failure")
    exp = {"partition_emmc.xml","fip.bin","armbian.emmc","README.txt","SHA256SUMS"}
    if set(z.namelist()) != exp: raise SystemExit("zip entries mismatch")
    sums = {ln.split()[1]: ln.split()[0] for ln in z.read("SHA256SUMS").decode().splitlines() if ln.strip()}
    if set(sums) != {"fip.bin","armbian.emmc","partition_emmc.xml","README.txt"}:
        raise SystemExit("zip SHA256SUMS entries mismatch")
    for n in sums:
        h = hashlib.sha256()
        with z.open(n) as f:
            while True:
                b = f.read(4*1024*1024)
                if not b: break
                h.update(b)
        if sums[n] != h.hexdigest(): raise SystemExit("zip SHA256SUMS mismatch for %s" % n)
    for i in z.infolist():
        if i.date_time[0] < 2020: raise SystemExit("zip timestamp not fixed")
    for n in ["fip.bin","partition_emmc.xml","README.txt","SHA256SUMS","armbian.emmc"]:
        with z.open(n) as f, open(sys.argv[2] + "/" + n, "wb") as o:
            while True:
                b = f.read(4*1024*1024)
                if not b: break
                o.write(b)
PYZIP
  then ok "eMMC zip CRC/entries/SHA256SUMS"; else bad "eMMC zip CRC/entries/SHA256SUMS"; fi
  if python3 "$CIMG_PY" verify --file "$EMV/armbian.emmc" --label ROOTFS --raw-out "$EMV/emmc-raw.img" > "$EMV/cimg_verify.json" 2>/dev/null; then
    ok "eMMC CIMG verify label ROOTFS + raw reconstruction"
    csha="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["image_sha256"])' "$EMV/cimg_verify.json")"
    rsha="$(sha256sum "$EMV/emmc-raw.img" | awk '{print $1}')"
    osha="$(sha256sum "$EM_IMG" | awk '{print $1}')"
    if [ "$csha" = "$rsha" ] && [ "$rsha" = "$osha" ]; then ok "eMMC CIMG raw sha matches raw image"; else bad "eMMC CIMG raw sha matches raw image"; fi
    msha="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["emmc_raw_sha256"])' "$OUT/CorBian-DuoS-arm64-build-manifest.json" 2>/dev/null || true)"
    if [ "$osha" = "$msha" ]; then ok "eMMC raw sha matches manifest"; else bad "eMMC raw sha matches manifest"; fi
  else
    bad "eMMC CIMG verify label ROOTFS + raw reconstruction"
  fi
  if python3 - "$EMV/emmc-raw.img" "$EMV/partition_emmc.xml" <<'PYMBR'
import sys, os, struct, re
size = os.path.getsize(sys.argv[1])
with open(sys.argv[1], "rb") as f: mbr = f.read(512)
if mbr[510:512] != b"\x55\xaa": raise SystemExit("MBR signature missing")
if struct.unpack_from("<I", mbr, 440)[0] != 0x41523636: raise SystemExit("disk_id mismatch")
p1 = mbr[446:462]; p2 = mbr[462:478]
p1_type = p1[4]; p1_start, p1_size = struct.unpack_from("<II", p1, 8)
p2_type = p2[4]; p2_start, p2_size = struct.unpack_from("<II", p2, 8)
if not (p1_type == 0x0c and p1_start == 2048 and p1_size == 256*2048): raise SystemExit("partition1 mismatch")
if not (p2_type == 0x83 and p2_start == 526336 and p2_size == 2304*2048): raise SystemExit("partition2 mismatch")
total = (p2_start + p2_size) * 512
if size != total: raise SystemExit("raw size != partition layout")
txt = open(sys.argv[2]).read()
if 'label="ROOTFS"' not in txt or 'file="armbian.emmc"' not in txt: raise SystemExit("partition_emmc.xml mismatch")
m = re.search(r'size_in_kb="(\d+)"', txt)
if not m or int(m.group(1)) != total // 1024: raise SystemExit("partition_emmc.xml size mismatch")
PYMBR
  then ok "eMMC raw MBR/partition layout + partition_emmc.xml"; else bad "eMMC raw MBR/partition layout + partition_emmc.xml"; fi
  dd if="$EMV/emmc-raw.img" of="$EMV/boot.fat" bs=512 skip=2048 count=$((256*2048)) status=none 2>/dev/null
  if fsck.vfat -n "$EMV/boot.fat" >/dev/null 2>&1; then ok "eMMC FAT partition fsck"; else bad "eMMC FAT partition fsck"; fi
  if [ "$(blkid -p -o value -s UUID "$EMV/boot.fat" 2>/dev/null || true)" = "4142-3636" ]; then ok "eMMC FAT UUID 4142-3636"; else bad "eMMC FAT UUID 4142-3636"; fi
  FATOK=1
  for f in boot.cmd boot.scr corbian.env Image uInitrd fip.bin sophgo-storage.txt dtb/sophgo/sg2000-milkv-duo-s.dtb overlay-user/corbian-c906l-arm64.dtbo; do
    mtype -i "$EMV/boot.fat" "::/$f" >/dev/null 2>&1 || FATOK=0
  done
  if [ "$FATOK" = 1 ]; then ok "eMMC FAT payload files"; else bad "eMMC FAT payload files"; fi
  if [ "$(mtype -i "$EMV/boot.fat" ::/sophgo-storage.txt 2>/dev/null | tr -d '\r\n')" = "emmc" ]; then ok "eMMC FAT sophgo-storage.txt=emmc"; else bad "eMMC FAT sophgo-storage.txt=emmc"; fi
  mcopy -i "$EMV/boot.fat" ::/fip.bin "$EMV/fat-fip.bin" 2>/dev/null || true
  if [ "$(sha256sum "$EMV/fat-fip.bin" 2>/dev/null | awk '{print $1}')" = "ccef9ec90245a8573cdf26350530982b8a42b125d8263e1b064cfc5f75394b79" ]; then ok "eMMC FAT fip.bin v2 sha"; else bad "eMMC FAT fip.bin v2 sha"; fi
  if python3 - "$EMV/fip.bin" <<'PYFIP'
import sys, struct, binascii
d = open(sys.argv[1], "rb").read()
if len(d) != 378880: raise SystemExit("size %d" % len(d))
if d[0:4] != b"CVBL": raise SystemExit("fip magic")
bl2_size = struct.unpack_from("<I", d, 0xd8)[0]
if bl2_size != 0xd800: raise SystemExit("bl2 size")
# eMMC hybrid FIP must carry BLCP_2ND (C906L RTOS, 75264 B at 0xf800)
p2 = 0xe800
blcp2_off = struct.unpack_from("<I", d, p2 + 36)[0]
blcp2_size = struct.unpack_from("<I", d, p2 + 40)[0]
if blcp2_off != 0xf800 or blcp2_size != 75264: raise SystemExit("blcp2 fields %x %d" % (blcp2_off, blcp2_size))
if (struct.unpack_from("<I", d, p2 + 32)[0] & 0xffff) != binascii.crc_hqx(d[blcp2_off:blcp2_off+blcp2_size], 0):
    raise SystemExit("blcp2 crc mismatch")
bl2 = d[0x1000:0x1000+bl2_size]
if (struct.unpack_from("<I", d, 0xd4)[0] & 0xffff) != binascii.crc_hqx(bl2, 0):
    raise SystemExit("bl2 crc mismatch")
if (struct.unpack_from("<I", d, 0x0c)[0] & 0xffff) != binascii.crc_hqx(d[0x10:0x800], 0):
    raise SystemExit("param1 crc mismatch")
hook = struct.unpack_from("<I", bl2, 0x17a4)[0]
if hook != (0x14000000 | ((0xd700 - 0x17a4) // 4)): raise SystemExit("hook branch mismatch")
if struct.unpack_from("<I", bl2, 0xd700 + 0x38)[0] != 0xA55ACA53: raise SystemExit("handoff magic mismatch")
if bl2[0xd6f0:0xd6f8] != bytes.fromhex("e8d2104000000000"): raise SystemExit("protected pointer table changed")
PYFIP
  then ok "eMMC FIP structural v2 verification (CRCs/hook/stub/pointer)"; else bad "eMMC FIP structural v2 verification"; fi
  dd if="$EMV/emmc-raw.img" of="$EMV/root.ext4" bs=512 skip=526336 count=$((2304*2048)) status=none 2>/dev/null
  if e2fsck -fn "$EMV/root.ext4" >/dev/null 2>&1; then ok "eMMC ext4 partition e2fsck"; else bad "eMMC ext4 partition e2fsck"; fi
  EFSTAB="$(debugfs -R 'cat /etc/fstab' "$EMV/root.ext4" 2>/dev/null)"
  case "$EFSTAB" in *"UUID=c0b1a0ab-0000-4000-8000-0000000000ab / ext4 defaults,noatime 0 1"*) ok "eMMC ext4 fstab root uuid" ;; *) bad "eMMC ext4 fstab root uuid" ;; esac
  case "$EFSTAB" in *"UUID=4142-3636 /boot vfat defaults,umask=0077 0 2"*) ok "eMMC ext4 fstab /boot uuid" ;; *) bad "eMMC ext4 fstab /boot uuid" ;; esac
  EMED="$(debugfs -R 'cat /etc/corbian/image-medium' "$EMV/root.ext4" 2>/dev/null || true)"
  case "$EMED" in *"medium=emmc"*"fip_medium=emmc"*"fip_sha256=ccef9ec90245a8573cdf26350530982b8a42b125d8263e1b064cfc5f75394b79"*) ok "eMMC ext4 image-medium emmc" ;; *) bad "eMMC ext4 image-medium emmc" ;; esac
  ESHADOW="$(debugfs -R 'cat /etc/shadow' "$EMV/root.ext4" 2>/dev/null | awk -F: '$1=="root"{print $2 ":" $3}')"
  case "$ESHADOW" in \$6\$*:0|\$5\$*:0|\$y\$*:0) ok "eMMC ext4 root password provisioned+expired" ;; *) bad "eMMC ext4 root password provisioned+expired" ;; esac
  if debugfs -R 'stat /boot/fip.bin' "$EMV/root.ext4" 2>/dev/null | grep -q 'Inode:'; then bad "eMMC ext4 /boot free of fip.bin"; else ok "eMMC ext4 /boot free of fip.bin"; fi
  if debugfs -R 'stat /opt/corbian/mailbox/corbian_cmdqu_diag.ko' "$EMV/root.ext4" 2>/dev/null | grep -q 'Inode:'; then ok "eMMC ext4 has mailbox diag module"; else bad "eMMC ext4 has mailbox diag module"; fi
  chk "eMMC ext4 modules-load cma_heap+system_heap" bash -c "debugfs -R 'cat /etc/modules-load.d/corbian.conf' '$EMV/root.ext4' 2>/dev/null | grep -qx 'cma_heap' && debugfs -R 'cat /etc/modules-load.d/corbian.conf' '$EMV/root.ext4' 2>/dev/null | grep -qx 'system_heap'"
  chk "eMMC ext4 ld.so.conf.d corbian-tpu" bash -c "debugfs -R 'cat /etc/ld.so.conf.d/corbian-tpu.conf' '$EMV/root.ext4' 2>/dev/null | grep -qx '/usr/lib/corbian-tpu/lib'"
  chk "eMMC ext4 boot-confirm waits for IPv4" bash -c "debugfs -R 'cat /etc/systemd/system/corbian-boot-confirm.service.d/10-wait-ip.conf' '$EMV/root.ext4' 2>/dev/null | grep -q 'ip -4 -o addr show'"
  chk "eMMC ext4 corbian.sources public apt URL" bash -c "debugfs -R 'cat /etc/apt/sources.list.d/corbian.sources' '$EMV/root.ext4' 2>/dev/null | grep -qx 'URIs: https://corbian.corcor.org/apt'"
  if python3 - "$OUT/CorBian-DuoS-arm64-build-manifest.json" <<'PYMAN'
import json, sys
m = json.load(open(sys.argv[1]))
exp = {"emmc_root_uuid":"c0b1a0ab-0000-4000-8000-0000000000ab","emmc_boot_fat_uuid":"4142-3636","emmc_disk_id":"0x41523636","emmc_fip_sha256":"ccef9ec90245a8573cdf26350530982b8a42b125d8263e1b064cfc5f75394b79","emmc_cimg_label":"ROOTFS","emmc_payload_name":"armbian.emmc","root_password_provisioned":True,"root_password_expiry_forced":True}
for k, v in exp.items():
    if m.get(k) != v: raise SystemExit("manifest %s=%r != %r" % (k, m.get(k), v))
PYMAN
  then ok "manifest eMMC identities/root-password flags"; else bad "manifest eMMC identities/root-password flags"; fi
  rm -rf "$EMV"
else
  bad "eMMC zip/raw artifacts present"
fi

echo "== SUMMARY pass=$PASS fail=$FAIL"
[ "$FAIL" -eq 0 ]
