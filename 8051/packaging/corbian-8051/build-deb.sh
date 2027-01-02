#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Build reproducible corbian-8051 0.2.1 packages for riscv64 and/or arm64.
#
# Usage: build-deb.sh [riscv64|arm64 ...]     (default: both architectures)
#
# Environment:
#   CORBIAN_8051_SRC   source tree root (default: the repository 8051/ tree,
#                      derived from this script's location)
#   CORBIAN_POOL_DIR   output pool root (default <repo>/apt/pool); packages are
#                      written to $CORBIAN_POOL_DIR/main/c/corbian-8051/
#   SOURCE_DATE_EPOCH  build timestamp (default packaging/SOURCE_DATE_EPOCH,
#                      else 1798374600 = 2026-12-27 12:30:00 UTC)
#
# Required build artifacts in the source tree (not tracked in git; see
# ../../README.md and ../../kernel/README.md for build commands):
#   userspace/corbian-8051/build/corbian-8051
#   userspace/corbian-8051/build/riscv64/corbian-8051
#   build/mod-arm64/corbian-8051.ko
#   build/mod-riscv64/corbian-8051.ko
#   build/mod-riscv64-stable/corbian-8051.ko
#
# Uses only the verified 2027-01-02 Round-2 stage artifacts. Binary and
# firmware SHA-256 values are pinned; any drift aborts the build.
set -euo pipefail
umask 022
export LC_ALL=C TZ=UTC

PKG=corbian-8051
VER=0.2.1
SELF="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SELF/../.." && pwd)"
REPO_ROOT="$(cd "$SELF/../../.." && pwd)"
SRC="${CORBIAN_8051_SRC:-$ROOT}"
OUT_DIR="${CORBIAN_POOL_DIR:-$REPO_ROOT/apt/pool}"

if [ -z "${SOURCE_DATE_EPOCH:-}" ]; then
  if [ -s "$ROOT/packaging/SOURCE_DATE_EPOCH" ]; then
    SOURCE_DATE_EPOCH="$(tr -d '[:space:]' < "$ROOT/packaging/SOURCE_DATE_EPOCH")"
  else
    SOURCE_DATE_EPOCH=1798374600
  fi
fi
export SOURCE_DATE_EPOCH

die() { printf 'corbian-8051: error: %s\n' "$*" >&2; exit 1; }
log() { printf '== %s\n' "$*" >&2; }
sha_check() {
  local got
  got="$(sha256sum "$1" | cut -d' ' -f1)"
  [ "$got" = "$2" ] || die "SHA256 mismatch for $1: got $got expected $2"
}

ARCHES=("$@")
[ "${#ARCHES[@]}" -gt 0 ] || ARCHES=(riscv64 arm64)
for a in "${ARCHES[@]}"; do
  case "$a" in riscv64|arm64) ;; *) die "unsupported architecture: $a" ;; esac
done

# Artifacts pinned to the 2027-01-02 Round-2 board-tested build (same
# binaries and firmware as stage tarball corbian-8051-stage-20270102-r2.tgz,
# 706564 B, sha256 d09de7dc...). Build them into the standard build paths
# from this repository tree; any hash drift aborts the build.
RISCV_TOOL="$SRC/userspace/corbian-8051/build/riscv64/corbian-8051"
RISCV_TOOL_SHA=b2cc1f5f8bf2251e273c1cc15ca46a3d1eb289140d563ba8f6c042cc266f3324
RISCV_MOD_EXP="$SRC/build/mod-riscv64/corbian-8051.ko"
RISCV_MOD_EXP_SHA=819a09f16a2bc3522c69374e405496df49ee2b2568a9a1a038e0763eeb0cd486
RISCV_MOD_STABLE="$SRC/build/mod-riscv64-stable/corbian-8051.ko"
RISCV_MOD_STABLE_SHA=11546b44e6e0b6edd6967008e8f990562514c7d5a0fa13b529d5925be1d13ec5
ARM64_TOOL="$SRC/userspace/corbian-8051/build/corbian-8051"
ARM64_TOOL_SHA=3eabb94875149cea416c4b286944122fe79367242169ab81a2d03eb05fb94b9f
ARM64_MOD="$SRC/build/mod-arm64/corbian-8051.ko"
ARM64_MOD_SHA=5782798653613e8fa81dae823960e1480b0c04d8eb6476abc2c1f6309a356abe
FW_BIN="$SRC/firmware/heartbeat-v2.bin"
FW_BIN_SHA=9b60a340f6bae4c97d765dfd6a6e53e8ac5e8573bd63e7c4018a811b29469a83
FW_HEX="$SRC/firmware/heartbeat-v2.hex"
FW_HEX_SHA=949eb35daaaee7f9b696f29807a707c88f6647647ee868b9878c926928770d6d
FW_A51="$SRC/firmware/heartbeat-v2.a51"
FW_A51_SHA=0b536a37b60d454cabf7a693917b9aff2dfdb8e584766c594642254099068fb3
FW_MANIFEST="$SRC/firmware/heartbeat-v2.manifest.json"
FW_MANIFEST_SHA=51c3a5c27409eb4f475e15cadfe407e1a3dfe7c2cfd130f7ae46b149dab9b26b

sha_check "$RISCV_TOOL" "$RISCV_TOOL_SHA"
sha_check "$RISCV_MOD_EXP" "$RISCV_MOD_EXP_SHA"
sha_check "$RISCV_MOD_STABLE" "$RISCV_MOD_STABLE_SHA"
sha_check "$ARM64_TOOL" "$ARM64_TOOL_SHA"
sha_check "$ARM64_MOD" "$ARM64_MOD_SHA"
sha_check "$FW_BIN" "$FW_BIN_SHA"
sha_check "$FW_HEX" "$FW_HEX_SHA"
sha_check "$FW_A51" "$FW_A51_SHA"
sha_check "$FW_MANIFEST" "$FW_MANIFEST_SHA"
for f in "$SRC/README.md" "$SRC/NOTICE" "$SRC/PROVENANCE.md" \
         "$SRC/docs/8051-SPEC.md" "$SRC/docs/8051-REGISTER-MAP.md" \
         "$SRC/docs/8051-TESTPLAN-COM13.md" \
         "$SRC/LICENSES/CPUL-1.1.txt" "$SRC/LICENSES/GPL-2.0.txt" \
         "$SRC/stage/MANIFEST.sha256" \
         "$SELF/PACKAGING.md" "$SELF/debian/copyright" \
         "$SELF/debian/changelog" "$SELF/debian/postinst" \
         "$SELF/debian/postrm" "$SELF/debian/control.riscv64" \
         "$SELF/debian/control.arm64"; do
  [ -f "$f" ] || die "missing source file: $f"
done

build_arch() {
  local arch="$1" work stage doc fw kver kvers
  work="$(mktemp -d)"
  trap 'rm -rf "$work"' RETURN
  stage="$work/stage"
  doc="$stage/usr/share/doc/$PKG"
  fw="$stage/usr/share/corbian/8051"
  mkdir -p "$stage/DEBIAN" "$stage/usr/bin" "$doc" "$fw"

  # userspace tool (static ELF, shipped unstripped to preserve pinned hash)
  if [ "$arch" = riscv64 ]; then
    install -m 0755 "$RISCV_TOOL" "$stage/usr/bin/$PKG"
  else
    install -m 0755 "$ARM64_TOOL" "$stage/usr/bin/$PKG"
  fi

  # firmware and source/manifest
  install -m 0644 "$FW_BIN" "$fw/heartbeat-v2.bin"
  install -m 0644 "$FW_HEX" "$fw/heartbeat-v2.hex"
  install -m 0644 "$FW_A51" "$fw/heartbeat-v2.a51"
  install -m 0644 "$FW_MANIFEST" "$fw/heartbeat-v2.manifest.json"

  # kernel modules: directory must match the kernel's uname -r / vermagic.
  if [ "$arch" = riscv64 ]; then
    kvers="7.3.10-corevo-xtheadvector-exp 7.3.10-corevo"
    install -d -m 0755 "$stage/lib/modules/7.3.10-corevo-xtheadvector-exp/extra"
    install -d -m 0755 "$stage/lib/modules/7.3.10-corevo/extra"
    install -m 0644 "$RISCV_MOD_EXP" \
      "$stage/lib/modules/7.3.10-corevo-xtheadvector-exp/extra/$PKG.ko"
    install -m 0644 "$RISCV_MOD_STABLE" \
      "$stage/lib/modules/7.3.10-corevo/extra/$PKG.ko"
  else
    kvers="7.3.10"
    install -d -m 0755 "$stage/lib/modules/7.3.10/extra"
    install -m 0644 "$ARM64_MOD" "$stage/lib/modules/7.3.10/extra/$PKG.ko"
  fi

  # documentation, license texts, provenance
  install -m 0644 "$SRC/README.md" "$doc/README.md"
  install -m 0644 "$SELF/PACKAGING.md" "$doc/PACKAGING.md"
  install -m 0644 "$SRC/NOTICE" "$doc/NOTICE"
  install -m 0644 "$SRC/PROVENANCE.md" "$doc/PROVENANCE.md"
  install -m 0644 "$SRC/docs/8051-SPEC.md" "$doc/8051-SPEC.md"
  install -m 0644 "$SRC/docs/8051-REGISTER-MAP.md" "$doc/8051-REGISTER-MAP.md"
  install -m 0644 "$SRC/docs/8051-TESTPLAN-COM13.md" "$doc/8051-TESTPLAN-COM13.md"
  install -m 0644 "$SRC/LICENSES/CPUL-1.1.txt" "$doc/CPUL-1.1.txt"
  install -m 0644 "$SRC/LICENSES/GPL-2.0.txt" "$doc/GPL-2.0.txt"
  install -m 0644 "$SRC/stage/MANIFEST.sha256" "$doc/MANIFEST.sha256"
  install -m 0644 "$SELF/debian/copyright" "$doc/copyright"
  gzip -9n -c "$SELF/debian/changelog" > "$doc/changelog.Debian.gz"
  chmod 0644 "$doc/changelog.Debian.gz"

  # SHA256SUMS of the runtime payload (paths relative to /)
  ( cd "$stage" && find usr/bin usr/share/corbian lib/modules -type f -print \
      | LC_ALL=C sort | xargs sha256sum ) > "$doc/SHA256SUMS"
  chmod 0644 "$doc/SHA256SUMS"

  # maintainer scripts (arch-specific kernel version list)
  sed "s/@KVERS@/$kvers/g" "$SELF/debian/postinst" > "$stage/DEBIAN/postinst"
  sed "s/@KVERS@/$kvers/g" "$SELF/debian/postrm" > "$stage/DEBIAN/postrm"
  chmod 0755 "$stage/DEBIAN/postinst" "$stage/DEBIAN/postrm"

  # md5sums of every payload file (without DEBIAN/)
  ( cd "$stage" && find . -path ./DEBIAN -prune -o -type f -print \
      | sed 's|^\./||' | LC_ALL=C sort | xargs md5sum ) > "$stage/DEBIAN/md5sums"

  # control with Version and Installed-Size substituted
  local installed_size
  installed_size="$(du -sk --exclude=DEBIAN "$stage" | awk '{print $1}')"
  sed -e "s/@VERSION@/$VER/g" -e "s/@INSTALLED_SIZE@/$installed_size/g" \
    "$SELF/debian/control.$arch" > "$stage/DEBIAN/control"

  # normalize modes, ownership-ready root:root, deterministic mtimes
  find "$stage" -type d -exec chmod 0755 {} +
  find "$stage" -type f -exec chmod 0644 {} +
  chmod 0755 "$stage/usr/bin/$PKG" "$stage/DEBIAN/postinst" "$stage/DEBIAN/postrm"
  find "$stage" -exec touch -h -d "@$SOURCE_DATE_EPOCH" {} +

  local outdir out
  outdir="$OUT_DIR/main/c/$PKG"
  install -d -m 0755 "$OUT_DIR" "$OUT_DIR/main" "$OUT_DIR/main/c" "$outdir"
  chmod 0755 "$OUT_DIR" "$OUT_DIR/main" "$OUT_DIR/main/c" "$outdir"
  out="$outdir/${PKG}_${VER}_${arch}.deb"
  rm -f -- "$out"
  dpkg-deb --root-owner-group -Zxz -z9 --build "$stage" "$out" >/dev/null
  chmod 0644 "$out"
  log "built ($arch, SOURCE_DATE_EPOCH=$SOURCE_DATE_EPOCH): $out"
  sha256sum "$out"
}

for arch in "${ARCHES[@]}"; do
  build_arch "$arch"
done
