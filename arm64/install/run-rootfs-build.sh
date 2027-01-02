#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Convenience wrapper: prepare TMPDIR and run the ARM64 rootfs build.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export TMPDIR="${TMPDIR:-/var/tmp/arm64-build}"
mkdir -p "$TMPDIR"; chmod 0755 "$TMPDIR"
cd "$ROOT"
exec "$ROOT/build-arm64-rootfs.sh" "$@"
