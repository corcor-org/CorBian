# CorBian - Release Status and Manifest

As of 2026-12-31 (release 0.3.0, build label `final-20261231`). This page
separates **what is published in the public APT repository**, **what is
published as GitHub release assets**, **what is validated on hardware**, and
**what remains open**.

## 1. Public APT repository

Repository: `https://corbian.corcor.org/apt/` (suite `trixie`, architecture
`riscv64`, GPG-signed).

The **local** 0.3.0 repository is rebuilt and signed from this tree with:

| Package | Version | Component |
| --- | --- | --- |
| `corbian-keyring` | 0.1.2 | `main` |
| `corbian-repo` | 0.1.8 | `main` |
| `corbian-hw-detect` | 0.1.1 | `main` |
| `corbian-platform` | 0.1.12 | `main` |
| `corbian-firmware-aic8800` | 0.1.0 | `main` |
| `corbian-firmware-fip` | 0.1.2 | `main` |
| `corbian-c906l` | 0.1.2 | `main` |
| `corbian-linux-image/dtb-7.3.10-corevo` | 1.0.0 | `experimental` (opt-in, Pin-Priority -10) |
| `corbian-linux-image/dtb-7.3.10-corevo-xtheadvector-exp` | 1.0.0~exp2 | `experimental` (opt-in) |

**Deployment state:** `CORBIAN_DEPLOY_HOST` / `CORBIAN_DEPLOY_DIR` are not
configured on the build host, so the public APT host still serves the previous
snapshot (2026-12-29). Until deployment, the public APT does not yet contain
`corbian-c906l` or `corbian-platform` 0.1.12. Machine-readable state:
`docs/metadata/release.json`, `version.json`, `hardware-status.json`.

## 2. GitHub release 0.3.0 images (build label `final-20261231`)

Built from rootfs tarball SHA-256
`966590a04cc0e89cb6b5a5d226aa8f03b7ee707d6b6501b31d7550c2a86f5ba6`
(346,211,840 bytes) with kernel `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`,
source date epoch `1798374600`, `cma=192M`, and the pinned packages above
including `corbian-c906l` 0.1.2. Only the `root` login account is present
(initial password `corcor`, expired, forced change on first login); no Wi-Fi
credentials or SSH keys are in the images.

| Artifact | Size | SHA-256 |
| --- | ---: | --- |
| `CorBian-DuoS-riscv64-sd.img.xz` | 109,624,908 B | `3280b5f5c5f172531ba1fc696928b7471b5b4886b206fa1eddbd4c2eeb4babfe` |
| `CorBian-DuoS-riscv64-emmc-usb.zip` | 146,513,879 B | `affe0a83803bcb0a52eb76ebf38d543b86a0dbbbb05e37161176034b6dd68db0` |
| `CorBian-DuoS-riscv64-build-manifest.json` | 1,870 B | `ca1b66a97fa80635365abdcce0f6bafde23823fac6593c7bb0e150b2715f8a6e` |
| `SHA256SUMS` | 304 B | `a69504a22c2ebc461083a7697845931eeb0e4fc56fa3c8ca041fabc45704f62c` |

Raw image details from the build manifest:

- SD: raw SHA-256 `368fecdb4a5db0bcaa422d7f61f5b5d725ae60f79466907fed9f61d39f922a74`,
  raw size 1,611,661,312 B, root UUID `c0b1a001-0000-4000-8000-000000000001`,
  `/boot` FAT UUID `4342-3031`, SD hybrid FIP
  `b8f1c1bfe479b3d88b625d73b37dd361fcd58b892df404b348f5052854e09941`.
- eMMC: raw SHA-256 `3d0c4d10a150b1d3536f0f01a86ba59d9ed52cc80f7f846a8e6e7450aaa04cf5`,
  raw size 1,611,661,312 B, root UUID `c0b1a002-0000-4000-8000-000000000002`,
  `/boot` FAT UUID `4342-3032`, eMMC FIP
  `740ee66ce188cd6ba9bb10e9d3633f9e4fdad067aa8d94dfd5ed279de92e8a78`,
  CIMG container SHA-256
  `dfaa93ae9e612d94236b63355cc9e3a86e6c43d3dde831be5dce780412423cc3`
  (97 chunks, label `ROOTFS`, payload `armbian.emmc`).

## 3. Validation on hardware (honest status)

| Scope | Status |
| --- | --- |
| **v0.3.0 SD image** (`final-20261231`, FIP `b8f1c1bf...9941`) | **Released with known blocker.** No hardware run for this exact image; SD hybrid FIP `b8f1c1bf...9941` is still pending re-validation (issue #2). Board test 2026-12-31: image writes and boots from SD, but root login is locked (`root:*` in `etc/shadow`, no password login path) - see `evidence/2026-12-31-sd-install/SUMMARY.md`. |
| **v0.3.0 eMMC image** (`final-20261231`, FIP `740ee66c...8a78`) | **Released with known blocker.** eMMC FIP and C906L heartbeat/mailbox path board-validated on earlier builds (issue #1); the exact v0.3.0 USB package was not separately re-flashed. The CIMG rootfs carries the same locked root entry (`root:*`), see `evidence/2026-12-31-sd-install/SUMMARY.md`. |
| v0.2.0-rc2 SD image (`final-20261229c`, FIP `b8f1c1bf...9941`) | Pending hardware re-validation (shipped as assumed working). |
| v0.2.0-rc2 eMMC image (`final-20261229c`, FIP `740ee66c...8a78`) | Partial: eMMC FIP/heartbeat validated; exact package not separately re-flashed. |
| v0.2.0-rc1 SD image (`final-20261229b`, FIP `6b8c9a36...22b6`) | Validated end-to-end 2026-12-29 (written card SHA read-back, boot from SD, forced password change, NTP sync, apt update/upgrade/dist-upgrade exit 0, 0 failed units). Older FIP did not start C906L heartbeat; superseded. |
| C906L RTOS / CMDQU mailbox | Board-verified on eMMC (1000/1000 round trips; 5000/5000 replies under load; heartbeat fix verified 2026-12-29). |
| XTheadVector kernel channel (`1.0.0~exp2`) | Experimental, opt-in; board-validated 2026-12-27/28 (24/24 checks, 32/32 benchmarks; load-dependent, no general speed claim). |
| Kernel `7.3.10-corevo` (`1.0.0`) | Board-validated 2026-12-28 (PASS=38 FAIL=0 SKIP=1). |

Evidence: `evidence/2026-12-29-final-images/`,
`evidence/2026-12-27-board-validation/`,
`evidence/2026-12-28-exp2-board-validation/`,
`evidence/2026-12-28-stable-board-validation/`; detailed matrix in
`docs/metadata/hardware-status.json` and `docs/HARDWARE-MATRIX.md`.

## 4. Reproducible builds and checks

- Rootfs builds from pinned Debian snapshot `20261130T210532Z` are
  reproducible (bit-identical).
- Package rebuilds were checked identical (`tests/check-reproducible.sh`).
- Tests: `repo-check`, `license-check`, `tests/run-all.sh`,
  `tests/test-corbian-c906l.sh`, `tests/test-docs-man.sh`,
  `tests/test-boot-cma.sh`, `tests/test-seo-check.sh`,
  `apt/verify-repo.sh "$PWD/apt/repo"`.

## 5. Open items

- Deploy the local 0.3.0 APT repository to the public APT host (needs
  `CORBIAN_DEPLOY_HOST` / `CORBIAN_DEPLOY_DIR`).
- SD hybrid FIP `b8f1c1bf...9941` hardware re-validation on a physical
  Duo S (cold boot + C906L heartbeat) before calling any SD image validated.
- eMMC re-flash of the exact v0.3.0 USB package (CviBurn path was validated
  on `final-20261229`).
- Boot-level fallback after a failed update/reboot; independent security
  review of the experimental GhostWrite exemption (`docs/SECURITY.md`);
  consolidated GPL/FIP source archive (`docs/GPL-SOURCES.md`); legal review of
  licenses; Bluetooth not available in the current AIC8800 stack; TPU/LMM
  runtime not packaged in APT; recovery media planned.
