#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
# Test corbian-update update detection with mocked apt tools.
# Mocks intentionally return localized labels when LC_ALL is not C
# (regression test for the locale bug: corbian-update must force LC_ALL=C).
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPT="$ROOT/packaging/corbian-repo/files/corbian-update"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/bin"

cat > "$tmp/bin/apt-cache" <<'MOCK'
#!/usr/bin/env bash
pkg="${2:-}"
if [ "${LC_ALL:-}" = "C" ]; then
  inst="Installed"; cand="Candidate"; table="Version table"
else
  inst="LOCALIZED_Installed"; cand="LOCALIZED_Candidate"; table="LOCALIZED_VersionTable"
fi
case "$pkg" in
  corbian-pkg)
    cat <<OUT
corbiang-pkg:
  $inst: 0.1.0
  $cand: 0.2.0
  $table:
     0.2.0 900
        900 https://corbian.corcor.org/apt trixie/main riscv64 Packages
 *** 0.1.0 900
        900 https://corbian.corcor.org/apt trixie/main riscv64 Packages
        100 /var/lib/dpkg/status
OUT
    ;;
  debian-pkg)
    cat <<OUT
debian-pkg:
  $inst: 1.0
  $cand: 1.1
  $table:
     1.1 500
        500 https://snapshot.debian.org/archive/debian trixie/main riscv64 Packages
 *** 1.0 500
        500 https://snapshot.debian.org/archive/debian trixie/main riscv64 Packages
        100 /var/lib/dpkg/status
OUT
    ;;
  *) exit 1 ;;
esac
MOCK

cat > "$tmp/bin/apt-get" <<'MOCK'
#!/usr/bin/env bash
if [ "${1:-}" = "-s" ] && [ "${2:-}" = "upgrade" ]; then
  cat <<OUT
NOTE: this is only a simulation!
Inst corbian-pkg [0.1.0] (0.2.0 https://corbian.corcor.org/apt trixie/main riscv64 [riscv64])
Inst debian-pkg [1.0] (1.1 https://snapshot.debian.org/archive/debian trixie/main [riscv64])
Conf corbian-pkg (0.2.0 ...)
Conf debian-pkg (1.1 ...)
OUT
  exit 0
fi
exit 1
MOCK
chmod +x "$tmp/bin/apt-cache" "$tmp/bin/apt-get"

# shellcheck disable=SC1090
source "$SCRIPT"
export PATH="$tmp/bin:$PATH"

if is_corbian_candidate corbian-pkg; then
  echo "OK: corbian-pkg recognized as CorBian candidate"
else
  echo "FAIL: corbian-pkg not recognized" >&2; exit 1
fi
if is_corbian_candidate debian-pkg; then
  echo "FAIL: debian-pkg falsely treated as CorBian candidate" >&2; exit 1
else
  echo "OK: debian-pkg not treated as CorBian candidate"
fi

collect_corbian_upgrades
if [ "${#CORBIAN_UPGRADES[@]}" -eq 1 ] && [ "${CORBIAN_UPGRADES[0]}" = "corbian-pkg" ]; then
  echo "OK: collect_corbian_upgrades -> ${CORBIAN_UPGRADES[*]}"
else
  echo "FAIL: collect_corbian_upgrades -> ${CORBIAN_UPGRADES[*]:-<leer>}" >&2; exit 1
fi

cat > "$tmp/bin/apt-get" <<'MOCK'
#!/usr/bin/env bash
exit 100
MOCK
chmod +x "$tmp/bin/apt-get"
if ( collect_corbian_upgrades ) 2>/dev/null; then
  echo "FAIL: error from apt-get -s upgrade swallowed" >&2; exit 1
else
  echo "OK: apt-get error causes abort"
fi
echo "TESTS OK (corbian-update)"
