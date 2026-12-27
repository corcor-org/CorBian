#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
# CorBian compliance check (read-only): secrets, license files, SPDX notices.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
fail=0
note() { printf 'NOTE: %s\n' "$*"; }
err() { printf 'ERROR: %s\n' "$*" >&2; fail=1; }

# 1. Required license files
for f in LICENSE NOTICE LICENSES/GPL-2.0 LICENSES/BSD-2-Clause \
         LICENSES/CPUL-1.0.txt docs/LICENSES.md; do
  [ -s "$f" ] || err "missing/empty: $f"
done

# 2. Secret patterns (workspace only; never print values)
if git grep -I -n -E 'BEGIN [A-Z ]*PRIVATE KEY|ghp_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}' -- . >/tmp/license-check-secrets.txt 2>/dev/null; then
  err "possible secrets in tree (see /tmp/license-check-secrets.txt)"
fi
rm -f /tmp/license-check-secrets.txt

# 3. No .env or private key files tracked
if git ls-files | grep -E '(^|/)\.env$|\.key$|\.pem$|signing-passphrase|\.gnupg' >/dev/null; then
  err "private key/environment files tracked"
fi

# 4. SPDX notice in CorBian shell/Python/C/header files
while IFS= read -r f; do
  case "$f" in
    kernel/mailbox/*) expected='SPDX-License-Identifier: GPL-2.0-only' ;;
    *) expected='SPDX-License-Identifier: LicenseRef-CPUL-1.0' ;;
  esac
  if ! grep -q "$expected" "$f"; then
    err "missing/wrong SPDX notice: $f (expected $expected)"
  fi
done < <(git ls-files '*.sh' '*.py' '*.c' '*.h' 'packaging/corbian-repo/files/*')

if [ "$fail" -ne 0 ]; then
  echo "license-check: FAILED" >&2
  exit 1
fi
echo "license-check: OK"
