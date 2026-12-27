#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
# Create the CorBian APT signing key (one-time, idempotent).
#
# Storage (never in the git repository):
#   <config-dir>/gnupg/                 GNUPGHOME (0700), private key
#   <config-dir>/signing-passphrase     passphrase (0600), stored separately
#   <config-dir>/backup/                passphrase-protected secret export + revocation (0600)
#   <config-dir>/signing-key.fingerprint
#
# Parameters: RSA 4096, sign-only key, valid for 5 years,
# Identity: CorBian APT Repository <apt@corbian.corcor.org>
set -euo pipefail

CONF_DIR="${CORBIAN_KEY_DIR:-$HOME/.config/corbian}"
GNUPGHOME_DIR="$CONF_DIR/gnupg"
PASSPHRASE_FILE="$CONF_DIR/signing-passphrase"
BACKUP_DIR="$CONF_DIR/backup"
FPR_FILE="$CONF_DIR/signing-key.fingerprint"
NAME="CorBian APT Repository"
EMAIL="apt@corbian.corcor.org"
EXPIRE="5y"

umask 077
mkdir -p "$GNUPGHOME_DIR" "$BACKUP_DIR"
chmod 700 "$CONF_DIR" "$GNUPGHOME_DIR" "$BACKUP_DIR"

if [ -s "$FPR_FILE" ]; then
  existing_fpr="$(tr -d '[:space:]' < "$FPR_FILE")"
  if GNUPGHOME="$GNUPGHOME_DIR" gpg --batch --list-secret-keys "$existing_fpr" >/dev/null 2>&1; then
    echo "signing key already exists: $existing_fpr"
    exit 0
  fi
  echo "fingerprint file present ($existing_fpr), but no secret key in $GNUPGHOME_DIR - aborting." >&2
  echo "Recovery: import secret export from backup/." >&2
  exit 1
fi

if [ ! -s "$PASSPHRASE_FILE" ]; then
  python3 -c 'import base64,os; print(base64.b64encode(os.urandom(32)).decode())' > "$PASSPHRASE_FILE"
  chmod 600 "$PASSPHRASE_FILE"
fi
[ "$(stat -c '%a' "$PASSPHRASE_FILE")" = "600" ] || { echo "passphrase file must have mode 600" >&2; exit 1; }

export GNUPGHOME="$GNUPGHOME_DIR"
pass="$(cat "$PASSPHRASE_FILE")"

gpg --batch --pinentry-mode loopback --generate-key <<EOF
Key-Type: RSA
Key-Length: 4096
Key-Usage: sign
Name-Real: $NAME
Name-Email: $EMAIL
Expire-Date: $EXPIRE
Passphrase: $pass
%commit
%echo key generated
EOF
unset pass

fpr="$(gpg --batch --list-keys --with-colons "$EMAIL" | awk -F: '$1=="fpr"{print $10; exit}')"
[ -n "$fpr" ] || { echo "cannot determine fingerprint" >&2; exit 1; }
printf '%s\n' "$fpr" > "$FPR_FILE"
chmod 600 "$FPR_FILE"

# Backup artifacts (private export remains passphrase-protected)
gpg --batch --armor --export "$fpr" > "$BACKUP_DIR/corbian-archive-key-public.asc"
gpg --batch --pinentry-mode loopback --passphrase-file "$PASSPHRASE_FILE" \
  --armor --export-secret-keys "$fpr" > "$BACKUP_DIR/corbian-archive-key-secret.asc"
revoc="$GNUPGHOME_DIR/openpgp-revocs.d/$fpr.rev"
if [ -f "$revoc" ]; then
  cp "$revoc" "$BACKUP_DIR/corbian-archive-key-revocation.asc"
fi
find "$BACKUP_DIR" -maxdepth 1 -type f -exec chmod 600 {} +
chmod 700 "$BACKUP_DIR"

echo "Fingerprint: $fpr"
