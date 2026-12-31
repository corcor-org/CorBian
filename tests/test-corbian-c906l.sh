#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
# C906L package contract (host only, no board/root): source builds to the
# pinned c906l-ctrl SHA, broker pin matches, payload/postinst/rootfs wiring exists.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PKG="$ROOT/packaging/corbian-c906l"
PIN="fdb0748ab231232d275b5cd2031d2df300fb2fe028b623ec700e88acc4e6c370"
BROKER_PIN="262f2dd69efe6395849bfe9ba6fa3e49286a7704bcd839ee0b24e10f99356671"
fail() { echo "test-corbian-c906l: $*" >&2; exit 1; }
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
# 1) source -> binary reproducible and equals broker pin
bash "$PKG/debian/build" "$tmp/stage" "$PKG"
[ "$(sha256sum "$tmp/stage/usr/sbin/c906l-ctrl" | awk '{print $1}')" = "$PIN" ] || fail "c906l-ctrl build sha != pin $PIN"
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
grep -q '0.1.2' "$PKG/debian/changelog" || fail "version 0.1.2 missing"
grep -q 'SPDX-License-Identifier: LicenseRef-CPUL-1.0' "$PKG/src/c906l-ctrl.c" || fail "ctrl SPDX header missing"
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
grep -q 'corbian-c906l_0.1.2_riscv64' "$ROOT/docs/C906L-PACKAGE.md" || fail "package doc missing"
echo "test-corbian-c906l: OK"
