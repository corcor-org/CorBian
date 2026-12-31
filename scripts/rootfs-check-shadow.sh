#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Fail-closed check for root login provisioning in a rootfs before an image
# is built. The documented first login (root plus initial password, forced
# change on first use) only works when root has a real password hash and an
# expired password date. A locked root entry (the 0.3.0 image defect) is
# accepted only when CORBIAN_ALLOW_LOCKED_ROOT=1 is set explicitly.
set -euo pipefail
root="${1:?rootfs path required}"
shadow="$root/etc/shadow"
[ -s "$shadow" ] || { echo "check-shadow: missing $shadow" >&2; exit 1; }
line="$(awk -F: '$1=="root"{print; exit}' "$shadow")"
[ -n "$line" ] || { echo "check-shadow: no root entry in etc/shadow" >&2; exit 1; }
IFS=: read -r _ hash lastchg _ <<<"$line"
locked=0
case "$hash" in
  ''|'*'|'!'*) locked=1 ;;
  \$y\$*|\$6\$*|\$5\$*) ;;
  *) echo "check-shadow: unexpected root password hash in etc/shadow" >&2; exit 1 ;;
esac
if [ "$locked" = "1" ]; then
  if [ "${CORBIAN_ALLOW_LOCKED_ROOT:-0}" = "1" ]; then
    echo "check-shadow: root password locked (CORBIAN_ALLOW_LOCKED_ROOT=1)" >&2
  else
    echo "check-shadow: root login is locked in this rootfs; build with CORBIAN_ROOT_PASSWORD_FILE" >&2
    exit 1
  fi
else
  if [ "$lastchg" != "0" ]; then
    echo "check-shadow: root password is not expired (last change $lastchg)" >&2
    exit 1
  fi
fi
empty="$(awk -F: '$2==""{print $1}' "$shadow")"
[ -z "$empty" ] || { echo "check-shadow: account without password: $empty" >&2; exit 1; }
echo "check-shadow: OK"
