#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Mandatory test suite entrypoint for CI and local checks.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
required=(
  test-corbian-update.sh
  test-hw-detect.sh
  test-kernel-select.sh
  test-kernel-packages.sh
  test-kernel-dual-channel.sh
  test-boot-config.sh
  test-boot-cma.sh
  test-snapshot-pin.sh
  test-hardware-profile.sh
  test-boot-set.sh
  test-package-rollback.sh
  test-corbian-doctor.sh
  test-board-restore.sh
  test-fip-cimg.sh
  test-initramfs.sh
  test-media-pipeline.sh
  test-media-io.sh
  test-corbian-c906l.sh
  test-tpu-userspace.sh
  test-docs-man.sh
  test-seo-check.sh
  test-hw-smoke.sh
  test-install-emmc.sh
  test-bt-attach.sh
  test-bluetooth-packaging.sh
  test-root-password-guard.sh
)
for t in "${required[@]}"; do
  if [ ! -f "$ROOT/tests/$t" ]; then
    printf 'MANDATORY TEST MISSING: tests/%s\n' "$t" >&2
    exit 1
  fi
  printf '=== %s ===\n' "$t"
  bash "$ROOT/tests/$t"
done
printf 'ALL MANDATORY TESTS PASSED (%d suites)\n' "${#required[@]}"
