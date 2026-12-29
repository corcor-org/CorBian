# CorBian - Release Status and Manifest

As of 2026-12-29. This page separates **what is published in the public APT
repository**, **what is built locally**, and **what is validated on hardware**.
Package docs, release notes and website statements should refer to this page
wherever versions or status could differ.

## 1. Published in the public APT repository

Repository: `https://corbian.corcor.org/apt/` (suite `trixie`, architecture
`riscv64`, GPG-signed).

| Package | Version | Component | Validation |
| --- | --- | --- | --- |
| `corbian-keyring` | 0.1.1 | `main` | repository signing key |
| `corbian-repo` | 0.1.2 (0.1.1 also in index) | `main` | repository configuration and update helper |
| `corbian-hw-detect` | 0.1.0 | `main` | read-only hardware profile detection |
| `corbian-linux-image-7.3.10-corevo`, `corbian-linux-dtb-7.3.10-corevo` | 1.0.0 | `experimental` (opt-in, Pin-Priority -10) | host-validated and board-validated 2026-12-28 (PASS=38 FAIL=0 SKIP=1) |
| `corbian-linux-image-7.3.10-corevo-xtheadvector-exp`, `corbian-linux-dtb-7.3.10-corevo-xtheadvector-exp` | 1.0.0~exp2 | `experimental` (opt-in, Pin-Priority -10) | board-validated 2026-12-27 and 2026-12-28 (24/24 checks, 32/32 benchmarks) |

Both kernel channels are **opt-in in the `experimental` APT component**. The
stable-channel kernel (`7.3.10-corevo`) is a kernel channel, not an APT
component; it stays in `experimental` until promotion to `main`.

## 2. Built locally, not yet in the public APT repository

These packages exist in the repository source tree (`packaging/`) and were
used in local test builds; they are **not** part of the public APT index as of
2026-12-29.

| Package | Version | Notes |
| --- | --- | --- |
| `corbian-repo` | 0.1.7 | adds `corbian-boot-config` (`/boot` inventory, SHA256 backup/verify, guarded restore) and snapshot-pin configuration; board-tested 2026-12-28 (`evidence/2026-12-28-boot-chain/`) |
| `corbian-platform` | 0.1.6 | platform integration package (network defaults, USB NCM gadget service with fixed host/device MACs and a 4-address DHCP pool, initial SSH password login policy, first-boot helpers, no default non-root user, approved profile.d login MOTD with two-colour ASCII CorBian wordmark, single-column system/hardware/performance sections, per-CPU percentages and GitHub link); 0.1.4/0.1.5 were superseded before release |
| `corbian-firmware-aic8800` | 0.1.0 | AIC8800 WLAN/Bluetooth firmware and driver payload |
| `corbian-update` | 0.2.1 | source version with post-upgrade health checks and file/package rollback; local builds and tests only |
| `corbian-doctor` | (in `corbian-repo` 0.1.7 source) | read-only diagnostics (human/JSON) |

## 3. Images and reproducible builds

- Root filesystem builds from the pinned Debian snapshot
  `20261130T210532Z` are reproducible (bit-identical builds verified).
- SD-card and eMMC install images (CorBian boot script, minimal initramfs,
  media-specific FIP, `udev` present) are built by the P1 image pipeline and
  are **in final validation**; no final image has been released yet.
- Kernel/DTB package rebuilds from fixed artifacts were verified identical
  for the 2026-12-28 validation build; general package reproducibility across
  all packages is being extended.

## 4. Validation evidence

- Board validation: `evidence/2026-12-27-board-validation/`,
  `evidence/2026-12-28-exp2-board-validation/`,
  `evidence/2026-12-28-stable-board-validation/`
- Dual-core, mailbox, TPU and update/recovery evidence: see `evidence/`.
- Hardware compatibility matrix: `docs/HARDWARE-MATRIX.md`

## 5. Open items

- Public APT publication of the local packages above (corbian-repo 0.1.7,
  corbian-platform 0.1.1, corbian-firmware-aic8800 0.1.0).
- Final SD/eMMC image validation and release.
- Boot-level fallback after a failed update/reboot.
- Independent security review of the experimental GhostWrite exemption (see
  `docs/SECURITY.md`).
- Consolidated GPL/FIP source archive (see `docs/GPL-SOURCES.md`).
