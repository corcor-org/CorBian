#!/bin/sh
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# CorBian board rollback: restore replaced stock files from
# /boot/corbian-stock-backup/stock-original.
# Usage: sh rollback-stock.sh --i-understand [--reboot]
set -eu
if [ "${1:-}" != "--i-understand" ]; then
  echo "ABORT: requires --i-understand (user approval)." >&2
  exit 2
fi
shift || true
[ "$(id -u)" = 0 ] || { echo "must run as root" >&2; exit 1; }
[ -x /usr/sbin/corbian-stock-rollback ] || { echo "corbian-stock-rollback is missing" >&2; exit 1; }
/usr/sbin/corbian-stock-rollback
sync
echo "Rollback complete. Reboot with --reboot or manually."
for a in "$@"; do
  [ "$a" = "--reboot" ] && { echo "Rebooting in 5 s"; sleep 5; reboot; }
done
