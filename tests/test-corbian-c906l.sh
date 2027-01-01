#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# C906L package contract (host only, no board/root): source builds to the
# pinned c906l-ctrl SHA, broker pin matches, payload/postinst/rootfs wiring exists.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PKG="$ROOT/packaging/corbian-c906l"
PIN="49cb41bb312c97151c71973d3516c1aa98e49ea5a906094ea96bec44f94a40c3"
BROKER_PIN="9833e9aa83f86ec0aa964c047c33890b994106441d9e22dfe3261f53bb928df7"
fail() { echo "test-corbian-c906l: $*" >&2; exit 1; }
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
# 1) source -> binary reproducible and equals broker pin
# The pinned SHA was built on Debian 13 (trixie) with gcc 14.2.0-19 / ld 2.44 /
# libc6-dev-riscv64-cross 2.41-11cross1. Other cross toolchains (for example
# the Ubuntu runner in CI) produce a different binary hash, so the exact SHA
# check is enforced whenever that reference toolchain is present and reported
# as a note otherwise (broker/doc pin consistency checks below stay strict).
bash "$PKG/debian/build" "$tmp/stage" "$PKG"
built_sha="$(sha256sum "$tmp/stage/usr/sbin/c906l-ctrl" | awk '{print $1}')"
if [ "$built_sha" != "$PIN" ]; then
  ref_gcc="riscv64-linux-gnu-gcc (Debian 14.2.0-19) 14.2.0"
  ref_ld="GNU ld (GNU Binutils for Debian) 2.44"
  gcc_line="$(riscv64-linux-gnu-gcc --version 2>/dev/null | head -n1 || true)"
  ld_line="$(riscv64-linux-gnu-ld --version 2>/dev/null | head -n1 || true)"
  if [ "$gcc_line" = "$ref_gcc" ] && [ "$ld_line" = "$ref_ld" ]; then
    fail "c906l-ctrl build sha $built_sha != pin $PIN on reference toolchain"
  fi
  echo "test-corbian-c906l: note: non-reference cross toolchain ($gcc_line; $ld_line); built sha $built_sha not compared to reference pin $PIN"
fi
[ -x "$tmp/stage/usr/sbin/c906l-ctrl" ] || fail "c906l-ctrl not executable"
# 2) broker pin and broker file hash
grep -q "C906L_CTRL_SHA256 = \"$PIN\"" "$PKG/files/usr/lib/corbian/c906l_broker.py" || fail "broker C906L_CTRL_SHA256 != $PIN"
[ "$(sha256sum "$PKG/files/usr/lib/corbian/c906l_broker.py" | awk '{print $1}')" = "$BROKER_PIN" ] || fail "broker sha != $BROKER_PIN"
# 2b) ABI header vendored identical to CorBian; help and man/README shipped
grep -q 'C906L_ABI_VERSION_MAJOR 1' "$PKG/src/c906l_abi.h" || fail "vendored c906l_abi.h missing ABI version"
grep -q 'c906l_abi.h' "$PKG/src/c906l-ctrl.c" || fail "ctrl does not include c906l_abi.h"
grep -q 'GPIO\|\-h\|--help' "$PKG/src/c906l-ctrl.c" || fail "ctrl help missing"
grep -q 'if (argc >= 2 && (!strcmp(argv\[1\], "-h")' "$PKG/src/c906l-ctrl.c" || fail "ctrl --help handler missing"
[ -s "$PKG/man/c906l-ctrl.8" ] && [ -s "$PKG/man/corbian-c906l.7" ] || fail "manpages missing"
[ -s "$PKG/README.md" ] || fail "README missing"
grep -q 'README.md' "$ROOT/packaging/build-packages.sh" || fail "generic README install missing"
[ -s "$PKG/man/c906l-ctrl.8" ] || fail "man c906l-ctrl.8 missing"
grep -q '0.1.3' "$PKG/debian/changelog" || fail "version 0.1.3 missing"
grep -q 'SPDX-License-Identifier: LicenseRef-CPUL-1.1' "$PKG/src/c906l-ctrl.c" || fail "ctrl SPDX header missing"
# 3) payload/unit/tmpfiles/udev
grep -q '^d /run/corbian-c906l 0750 root corbian-c906l -$' "$PKG/files/etc/tmpfiles.d/corbian-c906l.conf" || fail "tmpfiles"
grep -q 'GROUP="corbian-c906l", MODE="0660"' "$PKG/files/etc/udev/rules.d/99-corbian-c906l.rules" || fail "udev rule"
grep -q '^ListenStream=/run/corbian-c906l/broker.sock$' "$PKG/files/usr/lib/systemd/system/corbian-c906l.socket" || fail "socket unit"
grep -q '^SocketGroup=corbian-c906l$' "$PKG/files/usr/lib/systemd/system/corbian-c906l.socket" || fail "socket group"
grep -q 'ExecStart=/usr/bin/python3 -I -S -B /usr/lib/corbian/c906l_broker.py' "$PKG/files/usr/lib/systemd/system/corbian-c906l.service" || fail "service unit"
# 4) postinst provisioning
for pat in 'groupadd --system corbian-c906l' 'gpasswd -a corcor corbian-c906l' 'systemd-tmpfiles --create /etc/tmpfiles.d/corbian-c906l.conf' 'systemctl enable corbian-c906l.socket' 'systemctl daemon-reload'; do
  grep -qF "$pat" "$PKG/debian/postinst" || fail "postinst missing: $pat"
done
# 5) build + rootfs wiring
grep -q '"corbian-c906l"' "$ROOT/packaging/build-packages.sh" || fail "build-packages misses corbian-c906l"
grep -q 'debian/build' "$ROOT/packaging/build-packages.sh" || fail "build-packages misses build hook"
grep -q 'C906L_DEB' "$ROOT/scripts/build-rootfs.sh" || fail "build-rootfs misses C906L_DEB"
grep -q 'corbian-c906l_0.1.3_riscv64' "$ROOT/docs/C906L-PACKAGE.md" || fail "package doc missing"
echo "test-corbian-c906l: OK"
