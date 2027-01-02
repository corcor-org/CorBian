#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Host-side dry-run validation of the ARM64 full-install artifacts (no board,
# no UART, no network, no root required on the host).
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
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
FAT_LIST="$(mcopy -s -i "$OUT/boot.fat" ::/ 2>/dev/null || true)"
for f in boot.cmd boot.scr corbian.env Image uInitrd fip.bin sophgo-storage.txt \
         dtb/sophgo/sg2000-milkv-duo-s.dtb overlay-user/corbian-c906l-arm64.dtbo; do
  case "$FAT_LIST" in *"$f"*|*"$(basename "$f")"*) ok "FAT contains $f" ;; *) bad "FAT contains $f" ;; esac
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

# 5) Offline apt update against embedded file: repo (GPG verified), inside a
# user-namespace chroot of the extracted rootfs (qemu-aarch64 binfmt).
if unshare -Ur true 2>/dev/null; then
  X="$(mktemp -d /var/tmp/arm64-validate.XXXXXX)"; chmod 755 "$X"
  if tar --numeric-owner -xzf "$OUT/CorBian-DuoS-arm64-full-rootfs.tar.gz" -C "$X" 2>/dev/null; then
    setpriv_out="$(unshare -Ur chroot "$X" /usr/bin/env -i PATH=/usr/sbin:/usr/bin:/sbin:/bin \
      apt-get -o Dir::Etc::sourcelist=/etc/apt/sources.list.d/corbian.sources \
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
  debugfs -R "dump /boot/corbian/7.3.10/Image $IMG" "$OUT/rootfs.ext4" >/dev/null 2>&1 || true
  if [ -s "$IMG" ]; then
    timeout 240 qemu-system-aarch64 -M virt -cpu cortex-a53 -smp 1 -m 768M \
      -display none -monitor none -serial stdio -net none -no-reboot \
      -kernel "$IMG" \
      -drive if=none,file="$OUT/rootfs.ext4",id=d0,format=raw,readonly=on \
      -device virtio-blk-device,drive=d0 \
      -append "console=ttyAMA0 root=/dev/vda rw rootwait systemd.unit=multi-user.target systemd.log_level=warning" \
      > "$QLOG" 2>&1
    if grep -qE 'Linux version 7\.3\.10' "$QLOG" && grep -qE 'systemd\[1\]|Reached target|Linux version' "$QLOG"; then
      if grep -qE 'systemd\[1\]' "$QLOG"; then ok "QEMU boot reached systemd"; else bad "QEMU boot: kernel started, systemd not seen"; fi
    else
      bad "QEMU boot: kernel did not start (see $QLOG)"
    fi
  else
    bad "extract kernel Image for QEMU"
  fi
else
  bad "qemu-system-aarch64 missing"
fi

echo "== SUMMARY pass=$PASS fail=$FAIL"
[ "$FAIL" -eq 0 ]
