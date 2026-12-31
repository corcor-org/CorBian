#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Rebuild the experimental kernel/DTB packages twice from the same artifacts
# and compare package hashes. Requires CORBIAN_KERNEL_ARTIFACTS/MODULES.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
art="${CORBIAN_KERNEL_ARTIFACTS:?set CORBIAN_KERNEL_ARTIFACTS}"
mods="${CORBIAN_KERNEL_MODULES:?set CORBIAN_KERNEL_MODULES}"
for d in a b; do
  CORBIAN_POOL_DIR="$tmp/$d" CORBIAN_KERNEL_ARTIFACTS="$art" CORBIAN_KERNEL_MODULES="$mods" \
    bash "$ROOT/packaging/build-kernel-packages.sh" >/dev/null
done
(cd "$tmp/a" && find main -type f | sort | xargs sha256sum) > "$tmp/a.sha"
(cd "$tmp/b" && find main -type f | sort | xargs sha256sum) > "$tmp/b.sha"
if diff -u "$tmp/a.sha" "$tmp/b.sha"; then
  echo "REPRODUCIBLE kernel/DTB packages:"
  cat "$tmp/a.sha"
else
  echo "NOT REPRODUCIBLE kernel/DTB packages" >&2; exit 1
fi
