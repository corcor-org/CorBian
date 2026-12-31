#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# CMA boot-memory contract (no board/root): cma=192M is anchored in the CorBian
# source of truth (env template + boot.cmd default) and enforced by the image
# scripts (rootfs-customize + build-media).
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fail() { echo "test-boot-cma: $*" >&2; exit 1; }
grep -q '^extraargs=cma=192M$' "$ROOT/boot/corbian.env.template" || fail "env template lacks extraargs=cma=192M"
grep -q '^setenv extraargs "cma=192M"$' "$ROOT/boot/boot.cmd" || fail "boot.cmd default extraargs is not cma=192M"
grep -q "extraargs=cma=192M" "$ROOT/scripts/rootfs-customize.sh" || fail "rootfs-customize does not enforce cma=192M"
grep -q "extraargs=cma=192M" "$ROOT/scripts/build-media.sh" || fail "build-media does not enforce cma=192M"
[ -f "$ROOT/docs/BOOT-MEMORY-POLICY.md" ] || fail "BOOT-MEMORY-POLICY.md missing"
grep -q 'cma=192M' "$ROOT/docs/BOOT-MEMORY-POLICY.md" || fail "policy doc lacks cma=192M"
echo "test-boot-cma: OK"
