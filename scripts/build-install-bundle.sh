#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Build a deterministic CorBian install/recovery source bundle (tar.gz).
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="${1:?usage: $0 OUTPUT.tar.gz}"
SDE="${SOURCE_DATE_EPOCH:-$(tr -d '[:space:]' < "$ROOT/packaging/SOURCE_DATE_EPOCH" 2>/dev/null || git -C "$ROOT" log -1 --format=%ct)}"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
stage="$tmp/corbian"
mkdir -p "$stage"
for p in README.md LICENSES docs scripts packaging board; do
  [ -e "$ROOT/$p" ] || continue
  mkdir -p "$stage/$(dirname "$p")"
  cp -a "$ROOT/$p" "$stage/$p"
done
mkdir -p "$stage/packages"
for pkg in corbian-keyring corbian-repo corbian-hw-detect; do
  d="$ROOT/apt/pool/main/${pkg:0:1}/$pkg"
  if compgen -G "$d/*.deb" >/dev/null 2>&1; then
    cp -a "$d"/*.deb "$stage/packages/"
  fi
done
(cd "$stage" && find . -type f ! -name MANIFEST.sha256 -printf '%P\n' | LC_ALL=C sort | xargs sha256sum > MANIFEST.sha256)
mkdir -p "$(dirname "$OUT")"
tar --sort=name --mtime="@$SDE" --owner=0 --group=0 --numeric-owner \
  -C "$tmp" -cf - corbian | gzip -9n > "$OUT"
echo "built: $OUT"
sha256sum "$OUT"
