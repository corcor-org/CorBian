# CorBian stable kernel host validation (2026-12-28)

Scope: **host-side validation only**. No board installation, boot or hardware
test of `7.3.10-corevo` is included here.

## Automated checks (passed)

| Check | Result |
| --- | --- |
| `bash scripts/repo-check.sh` | OK |
| `bash scripts/license-check.sh` | OK |
| `bash tests/test-corbian-update.sh` | OK |
| `bash tests/test-hw-detect.sh` | OK (19 checks) |
| `bash tests/test-kernel-select.sh` | OK (13 checks) |
| `bash tests/test-kernel-packages.sh` | OK (experimental + stable) |
| `bash tests/test-kernel-dual-channel.sh` | OK |
| `bash scripts/check-reproducible.sh` | OK (base packages only) |

The kernel-package and dual-channel tests use dummy artifacts in isolated
temporary roots and directories. They cover package metadata, file layout,
modifier helper defaults, installation/backup/rollback maintainer scripts,
explicit channel conflicts (stable packages conflict with both experimental
channel packages), dpkg conflict enforcement and switching channel after
removal of the other channel packages.

## Repository validation

- Local and live HTTPS verification with `bash apt/verify-repo.sh`:
  **VERIFICATION OK**, 16 OK checks for the repository state containing both
  kernel channels in `experimental` and the stable base packages in `main`.
  Covered: GPG signatures (`InRelease`, `Release.gpg`), hash checks,
  channel separation, Pin-Priority -10, no candidate without opt-in, no
  automatic upgrade, explicit opt-in by exact version, fake-root
  install/backup/rollback, and rejection of modified `InRelease`.
- Live `InRelease` SHA256:
  `f6f1b874ecf81e356728b28192869f9d3a2cd8a749906b23a44db0d1e81d0833`.

## Boundaries

- Reproducibility is verified only for the base packages; kernel and DTB
  packages are not verified reproducible.
- Board validation of `7.3.10-corevo` is recorded separately in
  `evidence/2026-12-28-stable-board-validation/` (2026-12-28, PASS=38
  FAIL=0 SKIP=1; cold boot via U-Boot). Rollback/recovery on the board was not
  exercised in that run; promotion to `main` was not performed (the packages
  remain opt-in in `experimental`).
