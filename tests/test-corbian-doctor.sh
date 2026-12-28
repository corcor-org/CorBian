#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DOC="$ROOT/packaging/corbian-repo/files/corbian-doctor"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
r="$tmp/root"
mkdir -p "$r/boot/dtb/sophgo" "$r/boot/overlay-user" "$r/lib/modules/7.3.10-test" \
  "$r/lib/firmware/aic8800" "$r/etc/apt/sources.list.d" "$r/etc/apt/preferences.d" \
  "$r/dev" "$r/sys/class/net/wlan0" "$r/proc/sys/kernel/random" "$r/var/lib/corbian"
printf '7.3.10-test\n' > "$r/proc/sys/kernel/osrelease"
printf 'id-1\n' > "$r/proc/sys/kernel/random/boot_id"
printf 'image\n' > "$r/boot/Image"
printf 'dtb\n' > "$r/boot/dtb/sophgo/sg2000-milkv-duo-s.dtb"
printf 'initrd\n' > "$r/boot/uInitrd"
printf 'modules\n' > "$r/lib/modules/7.3.10-test/modules.dep"
printf 'user_overlays=demo\n' > "$r/boot/armbianEnv.txt"
printf 'overlay\n' > "$r/boot/overlay-user/demo.dtbo"
printf 'fw\n' > "$r/lib/firmware/aic8800/aic8800D80.bin"
printf 'deb https://corbian.corcor.org/apt trixie main\n' > "$r/etc/apt/sources.list.d/corbian.sources"
printf 'Package: *\nPin: origin corbian.corcor.org\nPin-Priority: 900\n' > "$r/etc/apt/preferences.d/corbian"
printf 'Types: deb\nURIs: https://deb.debian.org/debian\n' > "$r/etc/apt/sources.list.d/debian.sources"
: > "$r/dev/cvi-rtos-cmdqu"; : > "$r/dev/cvi-tpu0"
printf 'MemAvailable: 100000 kB\nCmaTotal: 196608 kB\nCmaFree: 65536 kB\n' > "$r/proc/meminfo"
bash "$DOC" --root "$r" --json > "$tmp/out.json"
grep -q '"failed":0' "$tmp/out.json"
python3 -c 'import json,sys; json.load(open(sys.argv[1]))' "$tmp/out.json"
grep -q '"name":"cmdqu","status":"pass"' "$tmp/out.json"
rm "$r/boot/Image"
if bash "$DOC" --root "$r" --json > "$tmp/bad.json"; then echo "FAIL: missing Image accepted" >&2; exit 1; fi
grep -q '"name":"boot_image","status":"fail"' "$tmp/bad.json"
if [ -e "$r/dev/watchdog0" ]; then echo "unexpected watchdog"; exit 1; fi
echo "test-corbian-doctor: OK"
