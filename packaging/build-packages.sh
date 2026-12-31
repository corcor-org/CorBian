#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Build the CorBian packages (corbian-keyring, corbian-repo,
# corbian-hw-detect, corbian-platform, corbian-bluetooth,
# corbian-firmware-aic8800, corbian-firmware-fip, corbian-c906l,
# corbian-tpu-userspace) reproducibly
# with dpkg-deb and place them in apt/pool/main/<initial>/<package>/.
# Optional arguments restrict the build to the named packages.
#
# corbian-tpu-userspace needs the RISC-V cross compiler (RISCV_CC, default
# riscv64-linux-gnu-gcc). If it is missing, the package is skipped with a
# SKIP message; set STRICT=1 to fail the build instead.
#
# Reproducibility: SOURCE_DATE_EPOCH (environment, else packaging/SOURCE_DATE_EPOCH,
# else last git commit), fixed file modes, --root-owner-group, xz compression.
set -euo pipefail
umask 022

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
POOL="${CORBIAN_POOL_DIR:-$ROOT/apt/pool}"
PACKAGES=("corbian-keyring" "corbian-repo" "corbian-hw-detect" "corbian-platform" "corbian-bluetooth" "corbian-firmware-aic8800" "corbian-firmware-fip" "corbian-c906l" "corbian-tpu-userspace")
if [ "$#" -gt 0 ]; then
  PACKAGES=("$@")
fi

if [ -z "${SOURCE_DATE_EPOCH:-}" ]; then
  if [ -s "$ROOT/packaging/SOURCE_DATE_EPOCH" ]; then
    SOURCE_DATE_EPOCH="$(tr -d '[:space:]' < "$ROOT/packaging/SOURCE_DATE_EPOCH")"
  else
    SOURCE_DATE_EPOCH="$(git -C "$ROOT" log -1 --format=%ct)"
  fi
fi
export SOURCE_DATE_EPOCH
export LC_ALL=C

log() { printf '== %s\n' "$*" >&2; }

pkg_version() {
  sed -n '1s/^[^ ]* (\([^)]*\)).*/\1/p' "$1/debian/changelog"
}

pkg_arch() {
  awk -F': ' '/^Architecture:/ { print $2; exit }' "$1/debian/control"
}

for pkg in "${PACKAGES[@]}"; do
  if [ "$pkg" = "corbian-tpu-userspace" ]; then
    tpu_cc="${RISCV_CC:-riscv64-linux-gnu-gcc}"
    if ! command -v "$tpu_cc" >/dev/null 2>&1; then
      if [ "${STRICT:-0}" = "1" ]; then
        echo "corbian-tpu-userspace: missing cross compiler $tpu_cc (STRICT=1)" >&2
        exit 1
      fi
      log "SKIP corbian-tpu-userspace: missing $tpu_cc (set STRICT=1 to fail instead)"
      continue
    fi
  fi
  srcdir="$ROOT/packaging/$pkg"
  ver="$(pkg_version "$srcdir")"
  arch="$(pkg_arch "$srcdir")"
  [ -n "$ver" ] || { echo "cannot determine version: $pkg" >&2; exit 1; }
  [ -n "$arch" ] || { echo "cannot determine architecture: $pkg" >&2; exit 1; }

  stage="$(mktemp -d)"
  # shellcheck disable=SC2064
  trap "rm -rf '$stage'" EXIT

  mkdir -p "$stage/DEBIAN"
  chmod 0755 "$stage"

  # Generic documentation/manpage support: $srcdir/man/*.N -> gzip man page,
  # $srcdir/README.md -> /usr/share/doc/<pkg>/README.md (unless installed explicitly).
  if [ -d "$srcdir/man" ]; then
    for m in "$srcdir"/man/*; do
      [ -f "$m" ] || continue
      sec="${m##*.}"
      install -d -m 0755 "$stage/usr/share/man/man$sec"
      gzip -9 -n -c "$m" > "$stage/usr/share/man/man$sec/$(basename "$m").gz"
      chmod 0644 "$stage/usr/share/man/man$sec/$(basename "$m").gz"
    done
  fi
  if [ -f "$srcdir/README.md" ] && ! grep -q 'README.md' "$srcdir/debian/install" 2>/dev/null; then
    install -d -m 0755 "$stage/usr/share/doc/$pkg"
    install -m 0644 "$srcdir/README.md" "$stage/usr/share/doc/$pkg/README.md"
  fi

  # Optional package-specific build hook (writes artefacts into $stage).
  if [ -f "$srcdir/debian/build" ]; then
    bash "$srcdir/debian/build" "$stage" "$srcdir"
  fi

  # Payload per debian/install: "<source> <target> [<mode>]"
  # A source ending in / or a directory is copied recursively into <target>.
  while read -r src dst mode; do
    case "$src" in ''|'#'*) continue ;; esac
    mode="${mode:-644}"
    if [ -d "$srcdir/$src" ]; then
      install -d -m 0755 "$stage/$dst"
      cp -a "$srcdir/$src/." "$stage/$dst/"
      find "$stage/$dst" -type d -exec chmod 0755 {} +
      find "$stage/$dst" -type f -exec chmod "$mode" {} +
    else
      [ -f "$srcdir/$src" ] || { echo "missing file: $srcdir/$src" >&2; exit 1; }
      install -d -m 0755 "$stage/$(dirname "$dst")"
      install -m "$mode" "$srcdir/$src" "$stage/$dst"
    fi
  done < "$srcdir/debian/install"

  if [ -f "$srcdir/debian/postinst" ]; then
    install -m 0755 "$srcdir/debian/postinst" "$stage/DEBIAN/postinst"
  fi
  if [ -f "$srcdir/debian/preinst" ]; then
    install -m 0755 "$srcdir/debian/preinst" "$stage/DEBIAN/preinst"
  fi
  # Register shipped /etc files as dpkg conffiles so local configuration is
  # preserved across upgrades.
  if [ -d "$stage/etc" ]; then
    ( cd "$stage" && find etc -type f | sort | sed 's|^|/|' ) > "$stage/DEBIAN/conffiles"
    [ -s "$stage/DEBIAN/conffiles" ] || rm -f "$stage/DEBIAN/conffiles"
    chmod 0644 "$stage/DEBIAN/conffiles" 2>/dev/null || true
  fi
  find "$stage" -exec touch -h -d "@$SOURCE_DATE_EPOCH" {} +

  # copyright + changelog
  install -d -m 0755 "$stage/usr/share/doc/$pkg"
  install -m 0644 "$srcdir/debian/copyright" "$stage/usr/share/doc/$pkg/copyright"
  gzip -9n -c "$srcdir/debian/changelog" > "$stage/usr/share/doc/$pkg/changelog.Debian.gz"
  chmod 0644 "$stage/usr/share/doc/$pkg/changelog.Debian.gz"

  # md5sums (without DEBIAN/)
  ( cd "$stage" && find . -path ./DEBIAN -prune -o -type f -print | sed 's|^\./||' | sort \
      | xargs -r md5sum > DEBIAN/md5sums )
  chmod 0644 "$stage/DEBIAN/md5sums"

  # control: add Version + Installed-Size
  installed_size="$(du -sk --exclude=DEBIAN "$stage" | awk '{print $1}')"
  {
    awk -v v="$ver" 'NR==1 { print; print "Version: " v; next } { print }' "$srcdir/debian/control"
    printf 'Installed-Size: %s\n' "$installed_size"
  } > "$stage/DEBIAN/control"
  chmod 0644 "$stage/DEBIAN/control"

  outdir="$POOL/main/${pkg:0:1}/$pkg"
  mkdir -p "$outdir"
  chmod 0755 "$POOL" "$POOL/main" "$POOL/main/${pkg:0:1}" "$outdir"
  outfile="$outdir/${pkg}_${ver}_${arch}.deb"
  rm -f -- "$outfile"
  dpkg-deb --root-owner-group -Zxz --build "$stage" "$outfile" >/dev/null
  log "built: ${outfile#"$ROOT"/}"
  sha256sum "$outfile" | sed "s|$ROOT/||"
  rm -rf "$stage"
  trap - EXIT
done
