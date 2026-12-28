#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
BB="$(command -v busybox)"
bash "$ROOT/scripts/build-initramfs.sh" --busybox "$BB" --out-uinitrd "$tmp/a" >/dev/null
bash "$ROOT/scripts/build-initramfs.sh" --busybox "$BB" --out-uinitrd "$tmp/b" >/dev/null
cmp "$tmp/a" "$tmp/b"
a="$(sha256sum "$tmp/a" | awk '{print $1}')"
echo "test-initramfs: OK ($a)"
