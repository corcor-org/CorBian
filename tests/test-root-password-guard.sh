#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Host test for the initial-root-password guards: build-rootfs.sh must not
# build an installation image without CORBIAN_ROOT_PASSWORD_FILE (the 0.3.0
# images shipped with a locked root entry), and rootfs-check-shadow.sh must
# validate the shadow entry (hash present, expired, no empty password).
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CHECK="$ROOT/scripts/rootfs-check-shadow.sh"
BUILD="$ROOT/scripts/build-rootfs.sh"
CUSTOMIZE="$ROOT/scripts/rootfs-customize.sh"

tmp="$(mktemp -d "${TMPDIR:-/tmp}/corbian-rootpw-test.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT

fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
pass() { printf 'OK: %s\n' "$*"; }

# --- static wiring ---
grep -q 'CORBIAN_ROOT_PASSWORD_FILE is required' "$BUILD" \
  || fail "build-rootfs.sh does not require CORBIAN_ROOT_PASSWORD_FILE"
grep -q 'CORBIAN_ALLOW_LOCKED_ROOT' "$BUILD" \
  || fail "build-rootfs.sh misses CORBIAN_ALLOW_LOCKED_ROOT opt-out"
grep -q 'rootfs-check-shadow.sh' "$BUILD" \
  || fail "build-rootfs.sh does not stage rootfs-check-shadow.sh"
grep -q 'CORBIAN_CHECK_SHADOW' "$CUSTOMIZE" \
  || fail "rootfs-customize.sh does not call the shadow check"
grep -q 'root-password-guard' "$ROOT/tests/run-all.sh" \
  || grep -q 'test-root-password-guard.sh' "$ROOT/tests/run-all.sh" \
  || fail "test-root-password-guard.sh missing in run-all.sh"
pass "static guard wiring"

# --- build-rootfs.sh refuses a build without the password secret ---
set +e
out="$(env -u CORBIAN_ROOT_PASSWORD_FILE -u CORBIAN_ALLOW_LOCKED_ROOT \
  bash "$BUILD" --out "$tmp/never.tar" 2>&1)"
rc=$?
set -e
[ "$rc" -eq 2 ] || fail "build-rootfs without secret must exit 2 (got $rc)"
printf '%s' "$out" | grep -q 'CORBIAN_ROOT_PASSWORD_FILE is required' \
  || fail "build-rootfs without secret misses the message"
[ ! -e "$tmp/never.tar" ] || fail "build-rootfs wrote an image without secret"
pass "build-rootfs without secret -> exit 2, no image"

# --- rootfs-check-shadow.sh cases ---
mk() {
  mkdir -p "$tmp/$1/etc"
  printf '%s\n' "$2" > "$tmp/$1/etc/shadow"
}
mk ok 'root:$y$j9T$abc$def:0:0:99999:7:::
nobody:*:20814:0:99999:7:::'
mk locked 'root:*:20814:0:99999:7:::
nobody:*:20814:0:99999:7:::'
mk bang 'root:!$y$j9T$abc:0:0:99999:7:::'
mk empty 'root::0:0:99999:7:::'
mk notexpired 'root:$6$abc$def:20814:0:99999:7:::'
mk otherpw 'root:$y$j9T$abc$def:0:0:99999:7:::
testuser::20814:0:99999:7:::'

run_check() { # name [ALLOW]
  if [ "${2:-0}" = "1" ]; then
    CORBIAN_ALLOW_LOCKED_ROOT=1 bash "$CHECK" "$tmp/$1" >/dev/null 2>&1
  else
    env -u CORBIAN_ALLOW_LOCKED_ROOT bash "$CHECK" "$tmp/$1" >/dev/null 2>&1
  fi
}

run_check ok || fail "valid expired yescrypt root hash rejected"
pass "valid expired root hash accepted"

for bad in locked bang empty notexpired otherpw; do
  if run_check "$bad"; then fail "shadow case '$bad' must be rejected"; fi
done
pass "locked, disabled, empty, not-expired and empty-password cases rejected"

run_check locked 1 || fail "locked root must pass with CORBIAN_ALLOW_LOCKED_ROOT=1"
pass "locked root accepted with CORBIAN_ALLOW_LOCKED_ROOT=1"

echo "test-root-password-guard: OK"
