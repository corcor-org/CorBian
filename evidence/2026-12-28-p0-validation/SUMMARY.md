# P0/P1 validation on Milk-V Duo S - 2026-12-28

Board: Milk-V Duo S, kernel `7.3.10-corevo-xtheadvector-exp #2`, XTheadVector
packages `1.0.0~exp2`, `corbian-repo` 0.1.7 (built locally from source; public
APT index still lists 0.1.2; no APT promotion or channel switch).

## P0.2 package-aware rollback (real dpkg/apt in isolated root on board)

`tests/test-package-rollback.sh` ran on the board with real `dpkg-deb`,
`dpkg --root` and `apt-get` in a temporary root (no active root/boot changes).
It built real v1/v2 test packages (`rollback-demo` 1.0/2.0) with changed,
new and deleted files, installed v2 over v1, ran `rollback_from_backup` with
the manifest/package-plan/old .deb backup and verified:
- v1 files restored, v2-only file removed, boot file restored, package
  version back at 1.0;
- `dpkg --audit` clean and `apt-get check` clean;
- missing manifest, empty manifest, missing package archive and missing
  planned version all rejected explicitly.
Raw output: `board-package-rollback.txt` (`test-package-rollback: OK`).
Host: the same suite and all 11 mandatory suites pass.

## P0.1/P0.3 kernel package install, boot confirmation and reboot

Locally rebuilt XTheadVector packages were installed on the board
(`board-install-p0.txt`): portable hardware/mount check passed (Milk-V Duo S,
`root=/dev/mmcblk1p2`, `/boot=/dev/mmcblk1p1`, eMMC device `8GTF4R`), local
`/etc/corbian/install-profile` was created and matched on the second package,
active user overlays were verified, boot set verified and pending state
written. The first reboot (boot_id `c9269f32-...` -> `0346fc15-...`) showed
`corbian-boot-confirm.service` failing because systemd still reported
`starting`; the check was fixed to accept the transient starting state.
After reinstalling the local packages and a second regular reboot
(`0346fc15-...` -> `208f7aae-...`), `corbian-boot-confirm.service` is active,
`/var/lib/corbian/boot-confirmed` records `status=confirmed`,
`target_kver=7.3.10-corevo-xtheadvector-exp`, `target_version=1.0.0~exp2`,
matching Image/DTB/uInitrd hashes and changed boot IDs; pending state is
removed (`board-boot-confirm.txt`). SSH active, `wlan0` up, CMDQU and TPU
devices present. Board remains on XTheadVector exp2 with services active.
No destructive negative tests were run on the active root/boot media; no
second Duo S was available, so cross-device installation with another UUID
is host-fixture-tested only (`tests/test-hardware-profile.sh`).

## P0.4 / P1 milestones (host checks)

- `tests/run-all.sh`: 11 mandatory suites passed; CI workflow updated to
  require every listed suite and fail on missing files.
- `tests/test-boot-config.sh` and `tests/test-snapshot-pin.sh` are executed in
  the mandatory CI list; `test-hardware-profile.sh`, `test-boot-set.sh`,
  `test-package-rollback.sh`, `test-corbian-doctor.sh` included.
- Reproducible kernel/DTB packages: `scripts/check-kernel-reproducible.sh`
  produced identical package hashes from two builds using the same artifacts:
  image `8226efce14d69d2a767ae211572aa2c6cc3a0c80dbba7a2338cc40a6e7b7e7c3`,
  DTB `0cbf11ef410183064ea9e542a487abee4263d29b6dbdebc1aa0ec13256c3f658`; package version remains
  `1.0.0~exp2` local rebuild (public APT still has original published files).
  See `evidence/2026-12-28-p1-reproducible/`.
- Reproducible install/recovery source bundle:
  `scripts/build-install-bundle.sh` output SHA256
  `b6f96e51551630ab65fbb1a36aae5e9fb1c22e59d687e19ecb0193b78418d289`
  (two identical builds via `scripts/check-install-bundle-reproducible.sh`).
- `corbian-doctor` read-only on board with `--json`: 0 failures, 0 warnings,
  17 checks (boot set, APT pin/source/snapshot, CMDQU, TPU, WLAN, memory/CMA,
  space, temperature, boot confirmation); `board-doctor.json`.
- Public APT publication of newer local packages (`corbian-repo` 0.1.7,
  rebuilt kernel/DTB) is not performed here; no `experimental -> main`
  promotion and no default channel switch.

## Limits

- Only one physical board was available; second-device/fresh-medium install
  is not hardware-validated.
- FIP/boot0/boot1 flashing, disk formatting, watchdog reset experiments and
  destructive negative tests were not performed.
- Local rebuilt kernel/DTB package hashes differ from the published original
  packages despite the same version string; Git source, board local package
  and public APT states must be distinguished.
