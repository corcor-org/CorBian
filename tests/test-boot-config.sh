#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Fake-root tests for corbian-boot-config (no board or root required).
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPT="$ROOT/packaging/corbian-repo/files/corbian-boot-config"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
fixture="$tmp/root"
mkdir -p "$fixture/boot/dtb/sophgo"
printf 'verbosity=1\n' > "$fixture/boot/armbianEnv.txt"
printf 'boot command\n' > "$fixture/boot/boot.cmd"
printf 'boot script\n' > "$fixture/boot/boot.scr"
printf 'initramfs\n' > "$fixture/boot/uInitrd"
printf 'old initrd\n' > "$fixture/boot/initrd.img-7.3.10-test"
printf 'fip\n' > "$fixture/boot/fip.bin"
printf 'fip emmc\n' > "$fixture/boot/fip-emmc.bin"
printf 'kernel\n' > "$fixture/boot/Image"
printf 'dtb\n' > "$fixture/boot/dtb/sophgo/sg2000-milkv-duo-s.dtb"

out="$("$SCRIPT" --root "$fixture" status)"
printf '%s\n' "$out" | grep -q '^managed_files=9$'
printf '%s\n' "$out" | grep -q 'boot/armbianEnv.txt'
printf '%s\n' "$out" | grep -q 'boot/fip-emmc.bin'

bak="$tmp/backup"
"$SCRIPT" --root "$fixture" backup "$bak" >/dev/null
[ -f "$bak/manifest.sha256" ]
[ "$(wc -l < "$bak/manifest.sha256" | tr -d ' ')" = 9 ]
"$SCRIPT" --root "$fixture" verify "$bak" >/dev/null
if "$SCRIPT" --root "$fixture" backup "$bak" >/dev/null 2>&1; then
	echo "backup should refuse existing destination" >&2
	exit 1
fi
"$SCRIPT" --root "$fixture" --force backup "$bak" >/dev/null

printf 'changed\n' > "$fixture/boot/uInitrd"
if "$SCRIPT" --root "$fixture" verify "$bak" >/dev/null 2>&1; then
	echo "verify should detect mismatch" >&2
	exit 1
fi
"$SCRIPT" --root "$fixture" restore "$bak" >/dev/null
"$SCRIPT" --root "$fixture" verify "$bak" >/dev/null
"$SCRIPT" --root "$fixture" restore "$bak" >/dev/null
"$SCRIPT" --root "$fixture" verify "$bak" >/dev/null

# A manifest path outside boot/ must be rejected.
cp -a "$bak" "$tmp/bad"
printf '%s  %s\n' "$(sha256sum "$fixture/boot/Image" | awk '{print $1}')" 'etc/passwd' >> "$tmp/bad/manifest.sha256"
if "$SCRIPT" --root "$fixture" restore "$tmp/bad" >/dev/null 2>&1; then
	echo "manifest path outside boot/ should be rejected" >&2
	exit 1
fi

# Live-root restore without --apply must be refused before any write.
if "$SCRIPT" --root / restore "$bak" >/dev/null 2>&1; then
	echo "live restore without --apply should fail" >&2
	exit 1
fi

echo "test-boot-config: OK"
