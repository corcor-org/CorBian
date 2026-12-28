#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
# Boot-set preconditions and post-boot confirmation tests (fake root).
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
R="$T/root"; K=7.3.10-corevo-xtheadvector-exp; V=1.0.0~exp2
mkdir -p "$R/boot/corbian/$K/dtb" "$R/boot/overlay-user" "$R/boot/dtb/sophgo" \
  "$R/lib/modules/$K" "$R/lib/firmware" "$R/usr/lib/systemd/system" \
  "$R/var/lib/corbian" "$R/proc/sys/kernel/random" "$R/run/systemd/system" "$T/bin"
printf 'base\n' > "$R/boot/armbianEnv.txt"
printf 'user_overlays=good\n' > "$R/boot/armbianEnv.txt"
printf 'overlay\n' > "$R/boot/overlay-user/good.dtbo"
printf 'image\n' > "$R/boot/corbian/$K/Image"
printf 'dtb\n' > "$R/boot/corbian/$K/dtb/sg2000-milkv-duo-s.dtb"
printf 'initrd\n' > "$R/boot/uInitrd"
printf 'firmware\n' > "$R/lib/firmware/aic8800.bin"
printf 'module\n' > "$R/lib/modules/$K/cvitek_rtos_cmdqu.ko.zst"
printf 'modules\n' > "$R/lib/modules/$K/modules.dep"
printf '%s\n' "$K" > "$R/proc/sys/kernel/osrelease"
printf 'boot-old\n' > "$R/proc/sys/kernel/random/boot_id"
printf 'image\n' > "$R/boot/Image"
printf 'dtb\n' > "$R/boot/dtb/sophgo/sg2000-milkv-duo-s.dtb"
COMMON="$ROOT/packaging/corbian-linux-image/files/usr/lib/corbian/boot-common.sh"
run_verify() { ( export CORBIAN_TEST_ROOT="$R" CORBIAN_RUN_DEPMOD=1; . "$COMMON"; corbian_verify_boot_set "$K" ) >/dev/null 2>"$T/err"; }
run_verify && echo "OK: complete boot set accepted"
for case_name in missing_overlay missing_dtb missing_uinitrd missing_firmware; do
  case "$case_name" in
    missing_overlay) mv "$R/boot/overlay-user/good.dtbo" "$T/ov" ;;
    missing_dtb) mv "$R/boot/corbian/$K/dtb/sg2000-milkv-duo-s.dtb" "$T/dtb" ;;
    missing_uinitrd) mv "$R/boot/uInitrd" "$T/initrd" ;;
    missing_firmware) mv "$R/lib/firmware/aic8800.bin" "$T/fw" ;;
  esac
  if run_verify; then echo "FAIL: accepted $case_name" >&2; exit 1; fi
  echo "OK: rejected $case_name"
  case "$case_name" in
    missing_overlay) mv "$T/ov" "$R/boot/overlay-user/good.dtbo" ;;
    missing_dtb) mv "$T/dtb" "$R/boot/corbian/$K/dtb/sg2000-milkv-duo-s.dtb" ;;
    missing_uinitrd) mv "$T/initrd" "$R/boot/uInitrd" ;;
    missing_firmware) mv "$T/fw" "$R/lib/firmware/aic8800.bin" ;;
  esac
done

# Pending state written by postinst; confirmation requires new boot_id + hashes.
( export CORBIAN_TEST_ROOT="$R"; . "$COMMON"; corbian_write_pending_state "$K" "$V" ) >/dev/null 2>&1
grep -q '^status=pending$' "$R/var/lib/corbian/boot-pending"
printf 'boot-new\n' > "$R/proc/sys/kernel/random/boot_id"
cat > "$T/bin/findmnt" <<'EOS'
#!/usr/bin/env bash
echo rw
EOS
cat > "$T/bin/systemctl" <<'EOS'
#!/usr/bin/env bash
echo running
EOS
cat > "$T/bin/ip" <<'EOS'
#!/usr/bin/env bash
echo '2: wlan0    inet 192.0.2.10/24 brd 192.0.2.255 scope global wlan0'
EOS
chmod +x "$T/bin/findmnt" "$T/bin/systemctl" "$T/bin/ip"
CONFIRM="$ROOT/packaging/corbian-linux-image/files/usr/sbin/corbian-boot-confirm"
( export CORBIAN_TEST_ROOT="$R" PATH="$T/bin:$PATH"; sh "$CONFIRM" ) >/dev/null
grep -q '^status=confirmed$' "$R/var/lib/corbian/boot-confirmed"
[ ! -e "$R/var/lib/corbian/boot-pending" ]
echo "OK: pending boot confirmed after boot_id change and hash checks"

( export CORBIAN_TEST_ROOT="$R"; . "$COMMON"; corbian_write_pending_state "$K" "$V" ) >/dev/null 2>&1
printf 'boot-new\n' > "$R/proc/sys/kernel/random/boot_id"
if ( export CORBIAN_TEST_ROOT="$R" PATH="$T/bin:$PATH"; sh "$CONFIRM" ) >/dev/null 2>&1; then
  echo "FAIL: confirmed without new boot_id" >&2; exit 1
fi
echo "OK: rejected unchanged boot_id"
printf 'boot-new-2\n' > "$R/proc/sys/kernel/random/boot_id"
printf 'tampered\n' > "$R/boot/Image"
if ( export CORBIAN_TEST_ROOT="$R" PATH="$T/bin:$PATH"; sh "$CONFIRM" ) >/dev/null 2>&1; then
  echo "FAIL: confirmed with mismatched image hash" >&2; exit 1
fi
echo "OK: rejected mismatched image hash"
echo "test-boot-set: OK"
