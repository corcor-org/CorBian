# corbian-update Phase 3 health check and rollback (2026-12-28)

## Scope
- `corbian-repo` 0.1.4 / `corbian-update` 0.2.0 adds configurable post-upgrade
  health checks and automatic rollback of the pre-update backup
  (`/boot`, `/lib/modules`, dpkg status).
- Health configuration: `/etc/corbian/health-check.conf` (default in package).
  Checks: dpkg state, `/boot/Image` and non-empty DTB under `/boot/dtb`,
  `/lib/modules/<release>`, failed systemd units, `/dev/cvi-rtos-cmdqu`,
  `/dev/cvi-tpu0`, `wlan0`, optional custom command.
- Exit codes (upgrade): 0 success; 3 health failure with successful rollback;
  4 rollback failure; 5 upgrade command failure after attempted rollback.
- Tests: `tests/test-corbian-update.sh` includes fake-root health checks,
  pre-update backup, manual rollback and simulated failed upgrade (exit 3) and
  healthy upgrade (exit 0).

## Artifacts
- Built package: `corbian-repo_0.1.4_all.deb` SHA256
  `8da1a67fbed4f650255abd990fd2457665fc1460b29bf77530c3fe31ba479a19`.
- Installed on the board from the locally built package (DPKG status:
  `corbian-repo 0.1.4`); `/usr/bin/corbian-update` SHA256
  `5a661934f57bcaca713a69705591639f1dde716e60d90672e639f0d32c2456fb`,
  `/usr/sbin/corbian-snapshot-pin` SHA256
  `e10c3edb9ca226d60bc6a75ae7b0cb1b5353fb5e4cdbbee1201c26bd054a5f03`,
  `/etc/corbian/health-check.conf` SHA256
  `616f4b5e498fc0483922aba4cf5124f2c1749e04ee75ea01758f42807550ce35`.

## Board validation (safe, no reboot)
- `corbian-update health` on the board: `Health check OK (9 checks)` (RC 0;
  `board-health.log`).
- Controlled rollback path: a mock `apt-get`/`apt-cache` in a temporary PATH
  simulated one CorBian upgrade (`corbian-test-dummy`) without modifying
  packages; the real helper created a pre-update backup under `/tmp`
  (160 MB), the custom health command `false` forced a health failure, and
  the helper restored `boot.tar.gz`, `lib-modules.tar.gz` and dpkg status and
  exited with code 3 (`upgrade-rollback.log`, `upgrade-rollback.rc`).
- Before/after comparison (`before.txt`, `after.txt`): kernel
  `7.3.10-corevo-xtheadvector-exp`, boot_id
  `d0abdff6-9937-4ef9-9b81-5f625285294f`, `/boot/Image` SHA256
  `4518a6b7b565e38f651304662e24a0a4b1f98a926f7fd7e50491f0cd8a136b1d`,
  DTB-tree SHA256 `78d9cdb377eb262121ce96dd2dd0c7ffea74504d1c18b7ba6dcf828fcded14f7`,
  2389 module files - all unchanged; post-test health check passed.
- No boot test or reboot was performed; the board remained on the XTheadVector
  exp2 channel with snapshot pin active.
- Temporary test backup and mocks were removed after the test.

## Limits
- Rollback restores archived files and dpkg status; it does not purge files
  newly created by a failed upgrade and is not a boot-level fallback.
- The board rollback test used a mocked upgrade; a real kernel/package upgrade
  with reboot and recovery was not exercised.
- The built package is installed on the validation board locally; publication
  to the public APT repository is a separate deployment step.
