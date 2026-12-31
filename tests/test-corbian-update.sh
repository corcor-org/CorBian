#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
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

# --- Phase 3 health check / rollback tests with a fake root ---
echo "== Phase 3 fake-root tests"
fake="$tmp/fakeroot"
mkdir -p "$fake/boot/dtb/sophgo" "$fake/lib/modules/$(uname -r)" "$fake/dev" \
  "$fake/sys/class/net/wlan0" "$fake/var/lib/dpkg" "$fake/var/log"
printf 'image-v1\n' > "$fake/boot/Image"
printf 'dtb-v1\n' > "$fake/boot/dtb/sophgo/test.dtb"
printf 'modules-v1\n' > "$fake/lib/modules/$(uname -r)/modules.dep"
printf 'status-v1\n' > "$fake/var/lib/dpkg/status"
: > "$fake/dev/cvi-rtos-cmdqu"
: > "$fake/dev/cvi-tpu0"
export CORBIAN_ROOT="$fake"
export CORBIAN_KERNEL_RELEASE="$(uname -r)"
export CORBIAN_HEALTH_SYSTEMD=0
export CORBIAN_HEALTH_CUSTOM_CMD=""
HEALTH_CONFIG="$tmp/no-health.conf"
BACKUP_ROOT="$tmp/backups"
LOG_FILE="$tmp/corbian-update.log"

if run_health_checks >/dev/null; then echo "OK: health checks pass in healthy fake root"; else
  echo "FAIL: health checks failed in healthy fake root" >&2; exit 1
fi
rm -f "$fake/dev/cvi-tpu0"
if run_health_checks >/dev/null 2>&1; then
  echo "FAIL: health checks passed without TPU device" >&2; exit 1
else
  echo "OK: missing TPU device fails health check"
fi
: > "$fake/dev/cvi-tpu0"

CORBIAN_UPGRADES=()
pre_update_backup >/dev/null
[ -f "$BACKUP_DIR/boot.tar.gz" ] && [ -f "$BACKUP_DIR/lib-modules.tar.gz" ] && [ -f "$BACKUP_DIR/dpkg-status" ] && [ -f "$BACKUP_DIR/manifest.sha256" ] && [ -f "$BACKUP_DIR/package-plan.txt" ]
echo "OK: pre-update backup created in fake root"
printf 'image-broken\n' > "$fake/boot/Image"
printf 'status-broken\n' > "$fake/var/lib/dpkg/status"
rm -f "$fake/lib/modules/$(uname -r)/modules.dep"
if rollback_from_backup >/dev/null; then
  grep -q 'image-v1' "$fake/boot/Image" && grep -q 'status-v1' "$fake/var/lib/dpkg/status" \
    && [ -f "$fake/lib/modules/$(uname -r)/modules.dep" ]
  echo "OK: rollback restores boot, modules and dpkg status"
else
  echo "FAIL: rollback command failed" >&2; exit 1
fi

# Simulated upgrade: mock install changes boot/status, custom check fails,
# health check must trigger rollback and exit 3.
mkdir -p "$tmp/bin2"
cat > "$tmp/bin2/dpkg-query" <<'MOCK'
#!/usr/bin/env bash
printf '0.1.0\n'
MOCK
cat > "$tmp/bin2/dpkg" <<'MOCK'
#!/usr/bin/env bash
exit 0
MOCK
cat > "$tmp/bin2/apt-get" <<'MOCK'
#!/usr/bin/env bash
if [ "${1:-}" = "download" ]; then
  p="${2:-pkg}"; : > "${p%%=*}_0.1.0_all.deb"
  exit 0
fi
if [ "${1:-}" = "install" ]; then
  printf 'image-v2\n' > "$FAKE_ROOT/boot/Image"
  printf 'status-v2\n' > "$FAKE_ROOT/var/lib/dpkg/status"
  exit 0
fi
exit 0
MOCK
chmod +x "$tmp/bin2/apt-get" "$tmp/bin2/dpkg-query" "$tmp/bin2/dpkg"
export PATH="$tmp/bin2:$PATH"
export FAKE_ROOT="$fake"
export CORBIAN_HEALTH_CUSTOM_CMD="false"
need_root() { return 0; }
verify_inrelease() { return 0; }
cmd_update() { return 0; }
collect_corbian_upgrades() { CORBIAN_UPGRADES=(fake-pkg); }
BACKUP_ROOT="$tmp/backups-cmd"
ASSUME_YES=1
set +e
( cmd_upgrade ) > "$tmp/cmd-upgrade.out" 2>&1
rc=$?
set -e
if [ "$rc" -eq 3 ] && grep -q 'image-v1' "$fake/boot/Image"; then
  echo "OK: failed health check triggers rollback, exit 3"
else
  echo "FAIL: automatic rollback path rc=$rc" >&2; cat "$tmp/cmd-upgrade.out" >&2; exit 1
fi
export CORBIAN_HEALTH_CUSTOM_CMD=""
set +e
( cmd_upgrade ) > "$tmp/cmd-upgrade-ok.out" 2>&1
rc=$?
set -e
if [ "$rc" -eq 0 ] && grep -q 'image-v2' "$fake/boot/Image"; then
  echo "OK: healthy upgrade completes, exit 0"
else
  echo "FAIL: healthy upgrade path rc=$rc" >&2; cat "$tmp/cmd-upgrade-ok.out" >&2; exit 1
fi
echo "TESTS PHASE3 OK (corbian-update)"
