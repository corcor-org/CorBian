#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Build the signed CorBian APT repository from apt/pool.
#
# Output (default: apt/repo):
#   dists/trixie/InRelease
#   dists/trixie/Release, Release.gpg
#   dists/trixie/<component>/binary-<arch>/Packages, Packages.gz
#     for components main (stable) and experimental
#   pool/main/... (copy of stable packages)
#   pool/experimental/... (copy of experimental packages)
#   corbian-archive-keyring.gpg / .asc (public key)
#
# The build pool (apt/pool/main/...) is not changed. Experimental packages
# (package name matching *-xtheadvector-exp* or the ARM64 kernel/DTB/C906L
# packages corbian-c906l and corbian-linux-{image,dtb}-7.3.10-corevo-arm64
# until CORBIAN_PROMOTE_STABLE_KERNEL=1) are published under the experimental
# component only; everything else goes to main. RISC-V-only packages
# corbian-firmware-fip and corbian-hw-detect are rejected fail-closed.
#
# Signing: GPG key from a local protected key directory (never in the repo).
# Reproducible: Release Date follows SOURCE_DATE_EPOCH (packaging/SOURCE_DATE_EPOCH).
# Replacement: staging is inside the target directory; the old repo is preserved
# and moved back on error (no data loss).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
POOL_DIR="${CORBIAN_POOL_DIR:-$ROOT/apt/pool}"
OUT_DIR="${CORBIAN_REPO_DIR:-$ROOT/apt/repo}"
KEY_DIR="${CORBIAN_KEY_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/corbian}"
SUITE="trixie"
CODENAME="trixie"
STABLE_COMPONENT="main"
EXPERIMENTAL_COMPONENT="experimental"
COMPONENTS="$STABLE_COMPONENT $EXPERIMENTAL_COMPONENT"
ARCH="${CORBIAN_ARCH:-arm64}"
UNSIGNED_MODE="${CORBIAN_REPO_UNSIGNED:-0}"
ORIGIN="CorBian"
LABEL="CorBian"
DESCRIPTION="${CORBIAN_REPO_DESCRIPTION:-CorBian APT Repository - Debian 13 (trixie) environment for Milk-V Duo S (${ARCH})}"

export GNUPGHOME="${CORBIAN_GNUPGHOME:-$KEY_DIR/gnupg}"
FPR_FILE="${CORBIAN_KEY_FPR_FILE:-$ROOT/packaging/corbian-keyring/fingerprint.txt}"
PASSPHRASE_FILE="${CORBIAN_PASSPHRASE_FILE:-$KEY_DIR/signing-passphrase}"
PUBKEY_BIN="$ROOT/packaging/corbian-keyring/corbian-archive-keyring.gpg"
PUBKEY_ASC="$ROOT/packaging/corbian-keyring/corbian-archive-keyring.asc"

if [ -z "${SOURCE_DATE_EPOCH:-}" ]; then
  if [ -s "$ROOT/packaging/SOURCE_DATE_EPOCH" ]; then
    SOURCE_DATE_EPOCH="$(tr -d '[:space:]' < "$ROOT/packaging/SOURCE_DATE_EPOCH")"
  else
    SOURCE_DATE_EPOCH="$(git -C "$ROOT" log -1 --format=%ct)"
  fi
fi
export SOURCE_DATE_EPOCH
export LC_ALL=C
umask 022

die() { printf 'build-repo: error: %s\n' "$*" >&2; exit 1; }
log() { printf '== %s\n' "$*" >&2; }

[ -d "$POOL_DIR" ] || die "pool directory missing: $POOL_DIR (run packaging/build-packages.sh first)"
if [ "$UNSIGNED_MODE" = "1" ]; then
  log "UNSIGNED MODE: private staging only, no signing key required"
  FPR=""
else
  [ -s "$FPR_FILE" ] || die "fingerprint file missing: $FPR_FILE"
  [ -s "$PASSPHRASE_FILE" ] || die "passphrase file missing: $PASSPHRASE_FILE"
  [ "$(stat -c '%a' "$PASSPHRASE_FILE")" = "600" ] || die "passphrase file must have mode 600"
  [ -d "$GNUPGHOME" ] || die "GNUPGHOME missing: $GNUPGHOME"
  [ "$(stat -c '%a' "$GNUPGHOME")" = "700" ] || die "GNUPGHOME must have mode 700"
  [ -r "$PUBKEY_BIN" ] || die "public key missing: $PUBKEY_BIN"
  FPR="$(tr -d '[:space:]' < "$FPR_FILE")"
fi
if [ -z "$OUT_DIR" ] || [ "$OUT_DIR" = "/" ] || [ "$OUT_DIR" = "$HOME" ]; then
  die "unsafe output directory: $OUT_DIR"
fi

shopt -s nullglob
debs=("$POOL_DIR"/main/*/*/*.deb)
[ "${#debs[@]}" -gt 0 ] || die "no .deb packages in $POOL_DIR/main/*/*/"

parent="$(dirname "$OUT_DIR")"
mkdir -p "$parent"
stage="$(mktemp -d "$parent/.corbian-repo.tmp.XXXXXX")"
old="${OUT_DIR}.old"
cleanup() { rm -rf -- "$stage"; }
trap cleanup EXIT

log "building staging repo in $stage"
mkdir -p "$stage/pool/$STABLE_COMPONENT" "$stage/pool/$EXPERIMENTAL_COMPONENT"
for comp in $COMPONENTS; do
  mkdir -p "$stage/dists/$SUITE/$comp/binary-$ARCH" "$stage/pool/$comp"
done

# Classify and copy pool (only .deb, normalized permissions)
stable_count=0
exp_count=0
while IFS= read -r rel; do
  deb="$POOL_DIR/$rel"
  pkgname="$(dpkg-deb -f "$deb" Package)"
  [ -n "$pkgname" ] || die "cannot read Package field: $deb"
  case "$pkgname" in
    corbian-firmware-fip|corbian-hw-detect)
      die "RISC-V-only package must not be published for ${ARCH}: $deb" ;;
  esac
  pkgarch="$(dpkg-deb -f "$deb" Architecture)"
  case "$pkgarch" in
    "$ARCH"|all) ;;
    *) die "unexpected package architecture $pkgarch: $deb" ;;
  esac
  case "$pkgname" in
    *-xtheadvector-exp*)
      comp="$EXPERIMENTAL_COMPONENT"; exp_count=$((exp_count + 1)) ;;
    corbian-c906l|corbian-linux-image-7.3.10-corevo-arm64|corbian-linux-dtb-7.3.10-corevo-arm64)
      # Kernel/DTB/C906L are published to experimental first and promoted to
      # main only after board validation (matches ARM64 lab staging).
      if [ "${CORBIAN_PROMOTE_STABLE_KERNEL:-0}" = "1" ] && [ "$pkgname" != corbian-c906l ]; then
        comp="$STABLE_COMPONENT"; stable_count=$((stable_count + 1))
      else
        comp="$EXPERIMENTAL_COMPONENT"; exp_count=$((exp_count + 1))
      fi
      ;;
    *)
      comp="$STABLE_COMPONENT"; stable_count=$((stable_count + 1)) ;;
  esac
  sub="${rel#main/}"
  dst="$stage/pool/$comp/$sub"
  mkdir -p "$(dirname "$dst")"
  install -m 0644 "$deb" "$dst"
  log "publish [$comp] $pkgname ($(basename "$rel"))"
done < <(cd "$POOL_DIR" && find main -type f -name '*.deb' | sort)
log "packages: main=$stable_count experimental=$exp_count"

# Packages index per component (architectures all/riscv64)
for comp in $COMPONENTS; do
  idx="$stage/dists/$SUITE/$comp/binary-$ARCH"
  ( cd "$stage" && apt-ftparchive packages "pool/$comp" ) > "$idx/Packages"
  gzip -9n -c "$idx/Packages" > "$idx/Packages.gz"
  chmod 0644 "$idx/Packages" "$idx/Packages.gz"
done

# Release file
release="$stage/dists/$SUITE/Release"
release_date="$(date -u -d "@$SOURCE_DATE_EPOCH" '+%a, %d %b %Y %H:%M:%S UTC')"
suite_dir="$stage/dists/$SUITE"
{
  printf 'Origin: %s\n' "$ORIGIN"
  printf 'Label: %s\n' "$LABEL"
  printf 'Suite: %s\n' "$SUITE"
  printf 'Codename: %s\n' "$CODENAME"
  printf 'Date: %s\n' "$release_date"
  printf 'Architectures: %s\n' "$ARCH"
  printf 'Components: %s\n' "$COMPONENTS"
  printf 'Description: %s\n' "$DESCRIPTION"
  for alg in MD5Sum SHA1 SHA256 SHA512; do
    printf '%s:\n' "$alg"
    while IFS= read -r rel; do
      case "$alg" in
        MD5Sum) h="$(md5sum "$suite_dir/$rel" | cut -d' ' -f1)" ;;
        SHA1)   h="$(sha1sum "$suite_dir/$rel" | cut -d' ' -f1)" ;;
        SHA256) h="$(sha256sum "$suite_dir/$rel" | cut -d' ' -f1)" ;;
        SHA512) h="$(sha512sum "$suite_dir/$rel" | cut -d' ' -f1)" ;;
      esac
      size="$(stat -c '%s' "$suite_dir/$rel")"
      printf ' %s %s %s\n' "$h" "$size" "$rel"
    done < <(cd "$suite_dir" && find $COMPONENTS -type f | sort)
  done
} > "$release"
chmod 0644 "$release"

if [ "$UNSIGNED_MODE" = "1" ]; then
  log "skipping signing/InRelease/Release.gpg/key copy (unsigned private staging)"
  rm -f "$stage/dists/$SUITE/InRelease" "$stage/dists/$SUITE/Release.gpg"
else
  log "signing Release with key $FPR"
  gpg --batch --yes --pinentry-mode loopback --passphrase-file "$PASSPHRASE_FILE" \
    --local-user "$FPR" --digest-algo SHA256 \
    --clearsign -o "$stage/dists/$SUITE/InRelease" "$release"
  gpg --batch --yes --pinentry-mode loopback --passphrase-file "$PASSPHRASE_FILE" \
    --local-user "$FPR" --digest-algo SHA256 --armor --detach-sign \
    -o "$stage/dists/$SUITE/Release.gpg" "$release"
  chmod 0644 "$stage/dists/$SUITE/InRelease" "$stage/dists/$SUITE/Release.gpg"

  # Ship the public key with the repository
  install -m 0644 "$PUBKEY_BIN" "$stage/corbian-archive-keyring.gpg"
  install -m 0644 "$PUBKEY_ASC" "$stage/corbian-archive-keyring.asc"

  # Signature self-check with gpgv (public key only)
  log "verifying InRelease with gpgv"
  gpgv --keyring "$PUBKEY_BIN" "$stage/dists/$SUITE/InRelease" >/dev/null 2>&1 \
    || die "gpgv verification of own InRelease failed"
fi

# Normalize permissions
find "$stage" -type d -exec chmod 0755 {} +
find "$stage" -type f -exec chmod 0644 {} +

# Safe replacement with rollback
rm -rf -- "$old"
if [ -e "$OUT_DIR" ]; then
  mv "$OUT_DIR" "$old"
fi
if ! mv "$stage" "$OUT_DIR"; then
  [ -e "$old" ] && mv "$old" "$OUT_DIR"
  trap - EXIT
  die "replacement failed, previous repo restored"
fi
rm -rf -- "$old"
trap - EXIT

log "done: ${OUT_DIR#"$ROOT"/}"
find "$OUT_DIR" -type f -printf '%M %s %P\n' | sort -k3
