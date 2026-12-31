#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Test corbian-snapshot-pin with mocked curl and temporary paths.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPT="$ROOT/packaging/corbian-repo/files/corbian-snapshot-pin"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/bin" "$tmp/etc" "$tmp/backup"
cat > "$tmp/bin/curl" <<'MOCK'
#!/usr/bin/env bash
if [ "${MOCK_CURL_FAIL:-0}" = "1" ]; then
  exit 22
fi
for a in "$@"; do
  case "$a" in
    *dists/trixie/Release|*dists/trixie-updates/Release|*dists/trixie-backports/Release|*dists/trixie-security/Release)
      printf '200'; exit 0 ;;
  esac
done
exit 22
MOCK
chmod +x "$tmp/bin/curl"
export PATH="$tmp/bin:$PATH"
export CORBIAN_SNAPSHOT_ALLOW_NONROOT=1
export CORBIAN_SNAPSHOT_SOURCES_FILE="$tmp/etc/debian.sources"
export CORBIAN_SNAPSHOT_BACKUP_DIR="$tmp/backup"
cat > "$CORBIAN_SNAPSHOT_SOURCES_FILE" <<'ORIG'
Types: deb
URIs: http://deb.debian.org/debian
Suites: trixie
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg
ORIG
# shellcheck disable=SC1090
source "$SCRIPT"
if cmd_status >/dev/null; then echo "FAIL: unpinned source reported pinned" >&2; exit 1; fi
echo "OK: status detects unpinned source"
cmd_check >/dev/null
echo "OK: check passes with mocked snapshot"
if ( MOCK_CURL_FAIL=1 cmd_check ) >/dev/null 2>&1; then echo "FAIL: unreachable snapshot accepted" >&2; exit 1; fi
echo "OK: unreachable snapshot rejected"
cmd_enable >/dev/null
grep -q "snapshot.debian.org/archive/debian/20261130T210532Z" "$CORBIAN_SNAPSHOT_SOURCES_FILE"
grep -q "snapshot.debian.org/archive/debian-security/20261130T210532Z" "$CORBIAN_SNAPSHOT_SOURCES_FILE"
grep -q 'trixie-security' "$CORBIAN_SNAPSHOT_SOURCES_FILE"
grep -q 'Check-Valid-Until: no' "$CORBIAN_SNAPSHOT_SOURCES_FILE"
grep -q 'deb.debian.org' "$tmp/backup/debian.sources"
echo "OK: enable writes pinned sources and keeps backup"
cmd_status >/dev/null
cmd_enable >/dev/null
grep -q 'deb.debian.org' "$tmp/backup/debian.sources"
echo "OK: second enable preserves original backup"
cmd_disable >/dev/null
grep -q 'deb.debian.org' "$CORBIAN_SNAPSHOT_SOURCES_FILE"
! grep -q 'snapshot.debian.org' "$CORBIAN_SNAPSHOT_SOURCES_FILE"
echo "OK: disable restores original sources"
echo "TESTS OK (snapshot-pin)"
