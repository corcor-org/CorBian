# CorBian - Roadmap

> Current published, locally built and validated state: see [RELEASE-MANIFEST.md](RELEASE-MANIFEST.md).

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
- Experimental XTheadVector kernel channel (clearly marked as experimental;
  booted by the v0.3.1 images; APT packages in `experimental`, opt-in by
  exact version).

## Installation and updates
- Reproducible package builds and release artifacts. Status: base packages
  (keyring, repository configuration, hardware detection) and root filesystem
  builds from the pinned Debian snapshot are verified with identical builds;
  kernel/DTB rebuilds from fixed artifacts were verified identical for the
  2026-12-28 validation build, full package reproducibility is being extended.
  Host- and board-validation artifacts, build manifest and `SHA256SUMS` for
  the stable kernel are recorded in `evidence/`.
- Controlled update flow with pre-update backup, health checks and rollback.
  Status: `corbian-update` 0.2.1 (local build) performs pre-update backup, configurable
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
  `evidence/2026-12-28-boot-chain/`; published in public APT as `corbian-repo`
  0.1.7).
  FIP flashing, bootloader packaging and automatic boot configuration/
  initramfs generation remain planned.
- CorBian environment images for installation and recovery.

## Operations
- CI checks for licensing, language and packaging.
- Release evidence, written source offer and consolidated GPL/FIP source
  archive (see `docs/GPL-SOURCES.md`; consolidated archive in preparation).

Roadmap items are plans, not commitments; current validated, experimental and
planned status is listed in `docs/HARDWARE-MATRIX.md`.

## Programme 2027
See [ROADMAP-2027.md](ROADMAP-2027.md) for the 2027 workstreams and acceptance criteria.
