#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
# Documentation/manpage contract for CorBian packages (host only).
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fail() { echo "test-docs-man: $*" >&2; exit 1; }
# Every package source has README.md
for p in "$ROOT"/packaging/corbian-*; do
  [ -f "$p/README.md" ] || fail "missing README.md in $(basename "$p")"
  grep -q 'LicenseRef-CPUL-1.0' "$p/README.md" || fail "README lacks SPDX in $(basename "$p")"
done
# CLI -> man page mapping (section file exists and has SPDX header)
check_man() {
  local pkg="$1" man="$2" tool="$3"
  local f="$ROOT/packaging/$pkg/man/$man"
  [ -s "$f" ] || fail "missing man page $man in $pkg"
  grep -q 'LicenseRef-CPUL-1.0' "$f" || fail "man $man lacks SPDX"
  grep -q "$tool" "$f" || fail "man $man does not name $tool"
}
check_man corbian-repo corbian-update.1 corbian-update
check_man corbian-repo corbian-doctor.1 corbian-doctor
check_man corbian-repo corbian-snapshot-pin.1 corbian-snapshot-pin
check_man corbian-repo corbian-boot-config.8 corbian-boot-config
check_man corbian-hw-detect corbian-hw-detect.1 corbian-hw-detect
check_man corbian-hw-detect corbian-kernel-select.1 corbian-kernel-select
check_man corbian-firmware-fip fip-install.8 fip-install
check_man corbian-c906l c906l-ctrl.8 c906l-ctrl
check_man corbian-c906l corbian-c906l.7 corbian-c906l
check_man corbian-linux-image corbian-boot-confirm.8 corbian-boot-confirm
check_man corbian-linux-image corbian-stock-rollback.8 corbian-stock-rollback
# generic build support exists (man + README)
grep -q 'usr/share/man/man\$sec' "$ROOT/packaging/build-packages.sh" || fail "generic man build missing"
grep -q 'README.md' "$ROOT/packaging/build-packages.sh" || fail "generic README install missing"
# --help works without side effects for host-safe tools
help_ok() { local out; out="$("$@" 2>&1)" || return 1; printf '%s\n' "$out" | grep -qi 'usage\|verwendung\|commands\|options'; }
help_ok bash "$ROOT/packaging/corbian-repo/files/corbian-update" --help || fail "corbian-update --help"
help_ok bash "$ROOT/packaging/corbian-repo/files/corbian-doctor" --help || fail "corbian-doctor --help"
help_ok bash "$ROOT/packaging/corbian-repo/files/corbian-snapshot-pin" --help || fail "corbian-snapshot-pin --help"
help_ok bash "$ROOT/packaging/corbian-repo/files/corbian-boot-config" --help || fail "corbian-boot-config --help"
help_ok bash "$ROOT/packaging/corbian-hw-detect/files/usr/bin/corbian-hw-detect" --help || fail "corbian-hw-detect --help"
help_ok bash "$ROOT/packaging/corbian-hw-detect/files/usr/bin/corbian-kernel-select" --help || fail "corbian-kernel-select --help"
[ -f "$ROOT/docs/TOOL-DOCS-AUDIT.md" ] || fail "audit doc missing"
echo "test-docs-man: OK"
