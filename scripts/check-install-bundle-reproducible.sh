#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
"$ROOT/scripts/build-install-bundle.sh" "$tmp/a.tar.gz" >/dev/null
"$ROOT/scripts/build-install-bundle.sh" "$tmp/b.tar.gz" >/dev/null
a="$(sha256sum "$tmp/a.tar.gz" | awk '{print $1}')"
b="$(sha256sum "$tmp/b.tar.gz" | awk '{print $1}')"
if [ "$a" = "$b" ]; then
  echo "REPRODUCIBLE install bundle: $a"
else
  echo "NOT REPRODUCIBLE: $a != $b" >&2; exit 1
fi
tar -tzf "$tmp/a.tar.gz" | grep -q 'corbian/MANIFEST.sha256'
