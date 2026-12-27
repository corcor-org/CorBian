#!/bin/sh
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
# CorBian APT bootstrap for the board (only after approval):
# downloads corbian-keyring/corbian-repo 0.1.0 via HTTPS, verifies pinned
# SHA256 values and installs them; then runs apt-get update against the signed repo.
set -eu
if [ "${1:-}" != "--i-understand" ]; then
  echo "ABORT: requires --i-understand (user approval)." >&2
  exit 2
fi
[ "$(id -u)" = 0 ] || { echo "must run as root" >&2; exit 1; }
BASE="https://corbian.corcor.org/apt"
TMP="$(mktemp -d /tmp/corbian-bootstrap.XXXXXX)"
trap 'rm -rf "$TMP"' EXIT
# Pinned SHA256 of the 0.1.0 packages (source: evidence/2026-12-27-phase1-apt-repo)
KR_SHA=783452df5684c9d2a88a7a00eb6afc6b770f37510ad7dfb5989ed8cda04c1597
RP_SHA=0be85888bbe8c14dbc5e8afe7e806f0f71f40e1a52a3529c2658b7d939e4889e
download() {
  url="$1"; out="$2"; exp="$3"
  curl -fsS --proto '=https' --tlsv1.2 -o "$out" "$url"
  act="$(sha256sum "$out" | awk '{print $1}')"
  [ "$act" = "$exp" ] || { echo "SHA256 mismatch: $url" >&2; exit 1; }
}
download "$BASE/pool/main/c/corbian-keyring/corbian-keyring_0.1.0_all.deb" "$TMP/keyring.deb" "$KR_SHA"
download "$BASE/pool/main/c/corbian-repo/corbian-repo_0.1.0_all.deb" "$TMP/repo.deb" "$RP_SHA"
dpkg -i "$TMP/keyring.deb" "$TMP/repo.deb"
apt-get update
echo "CorBian APT bootstrap OK; candidates:"
apt-cache policy corbian-keyring corbian-repo | sed 's/^/  /'
