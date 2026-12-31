#!/bin/sh
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# CorBian APT bootstrap for the board (only after approval):
# downloads corbian-keyring/corbian-repo 0.1.1 via HTTPS, verifies pinned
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
# Pinned SHA256 of the 0.1.1 packages (recorded in evidence/ and release notes)
KR_SHA=b8734e6c2b148d26512689467bd9de4292217b5ae8a6098aa4b7cf4015fd12f8
RP_SHA=37e1d9c3aa0629e5436e185e06811f4daf633ae99678e0ff96c5f7df1e7729f1
download() {
  url="$1"; out="$2"; exp="$3"
  curl -fsS --proto '=https' --tlsv1.2 -o "$out" "$url"
  act="$(sha256sum "$out" | awk '{print $1}')"
  [ "$act" = "$exp" ] || { echo "SHA256 mismatch: $url" >&2; exit 1; }
}
download "$BASE/pool/main/c/corbian-keyring/corbian-keyring_0.1.1_all.deb" "$TMP/keyring.deb" "$KR_SHA"
download "$BASE/pool/main/c/corbian-repo/corbian-repo_0.1.1_all.deb" "$TMP/repo.deb" "$RP_SHA"
dpkg -i "$TMP/keyring.deb" "$TMP/repo.deb"
apt-get update
echo "CorBian APT bootstrap OK; candidates:"
apt-cache policy corbian-keyring corbian-repo | sed 's/^/  /'
