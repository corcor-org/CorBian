#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# CorBian compliance check (read-only): secrets, license files, SPDX notices.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
fail=0
note() { printf 'NOTE: %s\n' "$*"; }
err() { printf 'ERROR: %s\n' "$*" >&2; fail=1; }

# 1. Required license files
for f in LICENSE NOTICE LICENSES/GPL-2.0 LICENSES/BSD-2-Clause \
         LICENSES/CPUL-1.1.txt LICENSES/Linux-syscall-note docs/LICENSES.md; do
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

# 4. SPDX notice in CorBian shell/Python/C/header/packaging/executable files
#    Kernel derivatives (mailbox, patches) must be GPL-2.0-only; all original
#    CorBian code must be LicenseRef-CPUL-1.1.
mapfile -t code_files < <({
  git ls-files '*.sh' '*.py' '*.c' '*.h' \
    'packaging/*/files/*' 'packaging/*/scripts/*' \
    '.githooks/*' 'kernel/mailbox/*'
  git ls-files -s | awk '$1=="100755"{print $4}'
} | sort -u)
for f in "${code_files[@]}"; do
  case "$f" in
    kernel/mailbox/*|arm64/camera/tools/*|8051/kernel/corbian-8051.c) expected='SPDX-License-Identifier: GPL-2.0-only' ;;
    packaging/corbian-firmware-aic8800/files/lib/firmware/*|packaging/corbian-firmware-fip/files/fip-duos-emmc.bin|packaging/corbian-firmware-fip/files/fip-duos-emmc.bin.sha256|packaging/corbian-firmware-fip/files/fip-duos-sd.bin|packaging/corbian-firmware-fip/files/fip-duos-sd.bin.sha256)
      # Upstream/vendor firmware blobs: provenance/license documented in
      # the package debian/copyright.
      continue ;;
    *) expected='SPDX-License-Identifier: LicenseRef-CPUL-1.1' ;;
  esac
  if ! grep -qF "$expected" "$f"; then
    err "missing/wrong SPDX notice: $f (expected $expected)"
  fi
done

# 5. Kernel patches must carry the GPL-2.0-only notice in the patch message
#    header (before the first diff); hunks stay untouched.
for f in $(git ls-files 'kernel/patches/*.patch' | grep -v '^kernel/patches/base/'); do
  first_diff="$(grep -n -m1 '^diff --git ' "$f" | cut -d: -f1 || true)"
  [ -n "$first_diff" ] || { err "malformed patch (no diff header): $f"; continue; }
  if ! head -n "$((first_diff - 1))" "$f" | grep -qF 'SPDX-License-Identifier: GPL-2.0-only'; then
    err "missing SPDX-License-Identifier: GPL-2.0-only in patch header: $f"
  fi
  if grep -qF 'SPDX-License-Identifier: LicenseRef-CPUL-1.1' "$f"; then
    err "prohibited CPUL SPDX notice in kernel patch: $f"
  fi
done

# 6. Kernel configuration is intentionally byte-identical to the build/package
#    state and carries no in-file SPDX comment; its GPL-2.0-only licensing and
#    current SHA256 must be documented in kernel/README.md.
if ! grep -qF 'GPL-2.0-only' kernel/README.md; then
  err "kernel/README.md must document GPL-2.0-only for kernel derivatives"
fi
for c in $(git ls-files 'kernel/config-*'); do
  [ -s "$c" ] || err "missing/empty kernel config: $c"
  base="$(basename "$c")"
  if ! grep -qF "$base" kernel/README.md; then
    err "kernel/README.md must reference kernel config: $base"
  fi
  hash="$(sha256sum "$c" | awk '{print $1}')"
  if ! grep -qF "$hash" kernel/README.md; then
    err "kernel/README.md must document current SHA256 of $base ($hash)"
  fi
  if grep -qF 'SPDX-License-Identifier: LicenseRef-CPUL-1.1' "$c"; then
    err "prohibited CPUL SPDX notice in kernel config: $c"
  fi
done

# 7. Exactly the allowed SPDX identifiers in code: CPUL only for original
#    CorBian code, GPL only in kernel derivative paths.
while IFS= read -r f; do
  case "$f" in
    # This checker contains rule literals, not license notices; its own header
    # is verified by section 4.
    scripts/license-check.sh|*.md|LICENSE|NOTICE|LICENSES/*) continue ;;
    kernel/patches/base/*)
      # Inherited third-party TPU base patch (Cvitek GPL-2.0-or-later and
      # GPL-2.0-only Kconfig/Makefile notices); original notices unchanged.
      while IFS= read -r id; do
        case "$id" in
          'SPDX-License-Identifier: GPL-2.0-only'|'SPDX-License-Identifier: GPL-2.0-or-later') ;;
          *) err "unexpected SPDX identifier in base patch: $f ($id)" ;;
        esac
      done < <(grep -o 'SPDX-License-Identifier: [A-Za-z0-9.-]*' "$f" || true)
      ;;
    kernel/mailbox/*|kernel/patches/*.patch|arm64/camera/tools/*|packaging/corbian-tpu-runtime/patches/*|packaging/corbian-tpu-runtime/debian/copyright|8051/kernel/corbian-8051.c|8051/kernel/Makefile)
      while IFS= read -r id; do
        [ "$id" = 'SPDX-License-Identifier: GPL-2.0-only' ] ||
          err "unexpected SPDX identifier in GPL path: $f ($id)"
      done < <(grep -o 'SPDX-License-Identifier: [A-Za-z0-9.-]*' "$f" || true)
      ;;
    *)
      while IFS= read -r id; do
        [ "$id" = 'SPDX-License-Identifier: LicenseRef-CPUL-1.1' ] ||
          err "unexpected SPDX identifier outside kernel paths: $f ($id)"
      done < <(grep -o 'SPDX-License-Identifier: [A-Za-z0-9.-]*' "$f" || true)
      ;;
  esac
done < <(git grep -l -I 'SPDX-License-Identifier:' -- . || true)

if [ "$fail" -ne 0 ]; then
  echo "license-check: FAILED" >&2
  exit 1
fi
echo "license-check: OK"
