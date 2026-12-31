#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
# Offline self-test for scripts/seo_check.py (no network access).
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="$(python3 "$ROOT/scripts/seo_check.py" --self-test 2>&1)"
printf '%s\n' "$OUT" | tail -n 1
printf '%s\n' "$OUT" | grep -q 'Self-test: 32 passed, 0 failed'
echo "seo-check self-test: OK"
