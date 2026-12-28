# CorBian - Roadmap

## Foundation
- Debian 13 Trixie userland tailored to the Milk-V Duo S (standard Debian
  archives; optional fixed snapshot pin via `corbian-snapshot-pin`, validated
  on the board 2026-12-28).
- Signed APT repository with keyring and repository configuration packages.
- CorBian kernel, device tree and module packaging. Firmware packaging is not
  provided in the current repository/APT package set and would only be added
  if required for boot-chain work.

## Kernel and hardware enablement
- Device tree and kernel fixes for the Milk-V Duo S.
- Main CPU (C906) Linux support.
- Second core (C906L) bring-up and RTOS firmware integration.
- Inter-core mailbox communication.
- TPU integration (`cv181x_tpu`, `/dev/cvi-tpu0`) using the inherited Cvitek
  mainline port (base patch 0064).
- WLAN and Bluetooth support (AIC8800).
- Experimental XTheadVector kernel channel (opt-in, clearly marked).

## Installation and updates
- Reproducible package builds and release artifacts. Status: only the base
  packages (keyring, repository configuration, hardware detection) are
  currently verified with two identical builds; kernel and DTB packages are
  not yet verified reproducible. Host- and board-validation artifacts, build
  manifest and `SHA256SUMS` for the stable kernel are recorded in `evidence/`;
  release evidence is being finalized.
- Controlled update flow with pre-update backup, health checks and rollback.
  Status: `corbian-update` 0.2.0 performs pre-update backup, configurable
  post-upgrade health checks and automatic file/dpkg rollback; board-test
  evidence is recorded. Portable kernel/DTB identity checks before mutation,
  full boot-set verification and post-reboot `corbian-boot-confirm` are
  implemented and board-validated 2026-12-28. Boot-level fallback remains
  planned. Package-aware rollback with manifest/package plan and real
  `dpkg --audit`/`apt-get check` is tested on the board in an isolated root.
- Reproducible install/recovery source bundle and reproducible kernel/DTB
  package builds from fixed artifacts are verified; read-only `corbian-doctor`
  diagnostics are available.
- Boot-chain backup/verify/restore and safe deployment. Status:
  `corbian-boot-config` in `corbian-repo` 0.1.7 provides `/boot` inventory,
  SHA256 manifest backup/verify and guarded restore for boot configuration,
  initramfs, kernel/DTB and FIP files (local build and board test 2026-12-28,
  `evidence/2026-12-28-boot-chain/`; public APT index currently 0.1.2).
  FIP flashing, bootloader packaging and automatic boot configuration/
  initramfs generation remain planned.
- CorBian environment images for installation and recovery.

## Operations
- CI checks for licensing, language and packaging.
- Release evidence and source archives for GPL-covered components (in
  preparation; no source tarball is published yet).

Roadmap items are plans, not commitments; current validated, experimental and
planned status is listed in `docs/HARDWARE-MATRIX.md`.
