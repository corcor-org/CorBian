# CorBian 0.2.0 - Release Notes (Release Candidate, 2026-12-27)

Status: release candidate, feature freeze. These notes describe the packages
published in the signed APT repository on 2026-12-27.

## Overview
0.2.0 bundles the CorBian package set (keyring, signed repository, updater,
hardware detection) together with an opt-in experimental RISC-V kernel with
XTheadVector support for the Milk-V Duo S. Hardware validation covers the
experimental vector kernel; a stable kernel package is not part of this
release.

## Packages and versions
| Package | Version |
| --- | --- |
| `corbian-keyring` | 0.1.1 |
| `corbian-repo` (Components `main` + `experimental`, `experimental` Pin-Priority -10) | 0.1.2 |
| `corbian-update` | 0.1.2 |
| `corbian-hw-detect` | 0.1.0 |
| `corbian-linux-image-7.3.10-corevo-xtheadvector-exp` | 1.0.0~exp2 |
| `corbian-linux-dtb-7.3.10-corevo-xtheadvector-exp` | 1.0.0~exp2 |

## Validated hardware (2026-12-27)
Board: Milk-V Duo S, kernel `7.3.10-corevo-xtheadvector-exp` #2.
- Verification suite: PASS=24 FAIL=0 SKIP=0.
- XTheadVector (VLEN 128): vector regression 8/8 cases, context switching 4/4,
  vector benchmarks 32/32.
- C906L coprocessor via CMDQU mailbox: 1000/1000 replies, average 106 us; no
  separate rpmsg/remoteproc nodes.
- TPU: BF16 GEMM `model_runner` 1.232 ms per run; no model zoo bundled.
- WLAN AIC8800 active (`wlan0`, SSH over WLAN).
- Boot time: 1 min 52 s after disabling two unrelated services.

## XTheadVector (opt-in, experimental)
- Provided by the `-xtheadvector-exp` kernel and DTB packages in the
  `experimental` repository component with Pin-Priority -10; not installed or
  upgraded automatically.
- `corbian-kernel-select` defaults to `7.3.10-corevo`, which is not built or
  published yet; the experimental package must be selected explicitly.

## Known limitations and open items
- No stable kernel package (`7.3.10-corevo`) built or published; the default
  `corbian-kernel-select` target is not available in the repository.
- `corbian-update` 0.1.1/0.1.2 verifies signatures, runs `apt update` and
  installs the upgrade with a pre-update backup, but has no automatic
  health check and no rollback on failure (Phase 3, planned).
- Boot chain (bootloader/FIP, boot configuration, initramfs) is not managed by
  CorBian packages (roadmap).
- The package upgrade of the experimental kernel/DTB packages from
  `1.0.0~exp1` to `1.0.0~exp2` succeeded on the board. Rollback was tested
  only in an isolated fake root, not on the board.
- Bluetooth was not tested.
- Legal review is still open (CPUL-1.0 terms, GPL compatibility of the mailbox
  module, vendor firmware and driver licenses).
- Recovery media / recovery image is planned, not delivered.

## Verification and evidence
- Board validation 2026-12-27:
  `evidence/2026-12-27-board-validation/SUMMARY.md`
- Recovery and rollback scope: `docs/RECOVERY.md`
- Update policy: `docs/UPDATE-POLICY.md`
- Licensing: `docs/LICENSES.md`

## Licensing
- CorBian original works are licensed under the CorBian Personal Use License 1.0
  (CPUL-1.0), `SPDX-License-Identifier: LicenseRef-CPUL-1.0`.
- Kernel code, the mailbox kernel module and third-party components remain under
  their original licenses, GPL-2.0-only for the kernel and mailbox module
  (GPL-2.0-or-later for third-party drivers/firmware), unchanged.
- Details and full text: `docs/LICENSES.md` and `LICENSES/CPUL-1.0.txt`.
