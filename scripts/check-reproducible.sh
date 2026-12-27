#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
# Build the CorBian packages twice into separate directories and compare
# the SHA256 hashes (proof of reproducible builds).
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

CORBIAN_POOL_DIR="$tmp/pool-a" "$ROOT/packaging/build-packages.sh" >"$tmp/a.log" 2>&1
CORBIAN_POOL_DIR="$tmp/pool-b" "$ROOT/packaging/build-packages.sh" >"$tmp/b.log" 2>&1
( cd "$tmp/pool-a" && find main -type f | sort | xargs sha256sum | sed 's|^\([0-9a-f]*\)  |\1  |' ) > "$tmp/a.sha"
( cd "$tmp/pool-b" && find main -type f | sort | xargs sha256sum ) > "$tmp/b.sha"
if diff -u "$tmp/a.sha" "$tmp/b.sha" >"$tmp/diff.txt"; then
  echo "REPRODUCIBLE: two builds produced identical SHA256 hashes"
  while IFS= read -r line; do
    printf '  %s\n' "$line"
  done < "$tmp/a.sha"
else
  echo "NOT REPRODUCIBLE: mismatch between build 1 and build 2:" >&2
  cat "$tmp/diff.txt" >&2
  exit 1
fi
