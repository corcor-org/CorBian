# CorBian - Architecture

## Overview
CorBian is a Debian 13 (trixie) environment tailored to the Milk-V Duo S. All
standard software, libraries and tools come from Debian Trixie. The CorBian
repository carries only Duo S-specific components: kernel image and module
packages, base device tree packages, and repository/update/recovery helpers.
Bootloader/FIP flashing and automatic boot configuration/initramfs
generation are not part of CorBian packages. `corbian-boot-config` in
`corbian-repo` 0.1.7 provides `/boot` inventory, SHA256 backup, verify and
safe restore for boot configuration, initramfs, kernel/DTB and FIP files;
see Boot chain.

CorBian contains no end-user applications or application-specific services.

## Scope and reference platform

The reference platform is the **Milk-V Duo S** (Sophgo SG2000). CorBian is
currently tested on the Duo S and stands representatively for the wider
**Sophgo RISC-V family** (CV1800B, SG2002, SG2000, CV181x; e.g. Milk-V Duo
64M, Duo 256M, Duo S and compatible Sophgo boards). Only the Duo S is
hardware-validated; the other family members are portability targets.
Platform specifics stay in separate kernel, device tree and hardware profile
packages so further Sophgo SoCs can be added without changing the CorBian
architecture.

## System components
| Component | Purpose |
|---|---|
| Debian Trixie userland | Base system, libraries and standard packages (standard Debian archives) |
| CorBian kernel packages | Versioned kernel image, configuration, System.map and modules |
| CorBian device tree packages | Base device tree for the Milk-V Duo S |
| Boot support (partial) | `corbian-boot-config` in `corbian-repo` 0.1.7 provides read-only inventory, SHA256 backup/verify and safe restore for `/boot` boot configuration, initramfs, kernel/DTB and FIP files (board-tested 2026-12-28 in `evidence/2026-12-28-boot-chain/`; published in `main` as `corbian-repo` 0.1.7). FIP flashing and automatic boot configuration/initramfs generation remain on the roadmap |
| Update tooling | `corbian-update` 0.2.0: signature check, apt update, optional upgrade with pre-update backup in `/var/backups/corbian/<UTC-TS>/`, configurable post-upgrade health check and automatic restore of `/boot`, `/lib/modules` and dpkg status on failure |
| Hardware detection | `corbian-hw-detect` read-only profile detection with strict whitelist |
| Kernel selection | The v0.3.1 images boot the experimental XTheadVector kernel `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`; `corbian-kernel-select` (APT/package channel selector for existing systems) chooses the conservative `7.3.10-corevo` unless the experimental channel is explicitly enabled; both kernel channels are published in APT `experimental` (Pin-Priority -10, opt-in by exact version; independent of the kernel booted by an image); conservative `7.3.10-corevo` 1.0.0 kernels are host- and board-validated 2026-12-28 and are not the image kernel |
| Recovery tooling | `corbian-stock-rollback` restores the stock image and base DTB; it does not restore a previously installed CorBian kernel |
| APT repository | Signed repository at `https://corbian.corcor.org/apt/` (source and published `corbian-repo` 0.1.9; `main` for stable base packages, `experimental` for opt-in APT kernel packages: both kernel channels; APT pin independent of the kernel booted by an image) |

## Debian-first packaging
- Debian 13 Trixie (riscv64) is the standard package source from the regular
  Debian archives (`deb.debian.org` for `trixie`, `trixie-updates` and
  `trixie-backports`; `security.debian.org` for `trixie-security`).
- `corbian-snapshot-pin` (source in `corbian-repo` 0.1.3) optionally pins the
  Debian APT sources to fixed snapshot.debian.org timestamp `20261130T210532Z`
  (`trixie`, `trixie-updates`, `trixie-backports` and `debian-security`
  `trixie-security`, with `Check-Valid-Until: no`). The validation board has
  this pin active and keeps the previous `debian.sources` backup for
  `corbian-snapshot-pin disable`; see
  `evidence/2026-12-28-snapshot-pin/SUMMARY.md`.
- The CorBian repository provides only Duo S-specific additions and does not
  duplicate Debian packages. CorBian packages depend on Debian packages.
- Foreign kernel and boot packages from other repositories are excluded via
  APT pinning. No Armbian package repository is used.
- Apt metadata is GPG-signed; the public key is distributed through
  `corbian-keyring`.
- The `experimental` component is pinned to Pin-Priority -10, so its
  packages are never installed automatically, not upgraded by `apt upgrade`
  and not pulled in as dependencies; details in `docs/UPDATE-POLICY.md`.
- Reproducibility is verified only for two identical builds of the base
  packages (`corbian-keyring`, `corbian-repo`, `corbian-hw-detect`). The
  kernel and device tree packages are not verified reproducible yet.

## Boot chain
CorBian does not replace or flash the platform boot stack. The boot chain is:
- BootROM (platform, not managed by CorBian)
- FIP: FSBL, OpenSBI, U-Boot (platform/stock image; FIP files in `/boot` are
  inventoried/backed up/verified/restored by `corbian-boot-config`, never
  flashed by it)
- boot script and boot environment (`boot.cmd`, `boot.scr`, `corbian.env`;
  inventoried/backed up/verified/restored, not generated automatically)
- kernel image and base device tree (installed by CorBian kernel/device tree
  packages; also captured in the `/boot` backup set)
- initramfs (`uInitrd`, platform/stock image; inventoried/backed up/verified/
  restored, not regenerated automatically)
- root filesystem

`corbian-boot-config` in `corbian-repo` 0.1.7 implements `/boot` inventory,
SHA256 manifest backup, verification and guarded restore (board-tested
2026-12-28, `evidence/2026-12-28-boot-chain/`; published in `main` since
2026-12-29). Automatic boot configuration/initramfs generation, FIP flashing
and bootloader packaging remain on the roadmap.

## Hardware profile and kernel channel selection
- `corbian-hw-detect` reads device tree `model`/`compatible`, every CPU node
  (`compatible`, `riscv,isa-extensions`, optional `riscv,isa` and
  `thead,vlenb`), `/proc/cpuinfo` and an optional `riscv_hwprobe` helper.
- The profile `milkv-duos-sg2000-c906` is reported only for a Milk-V Duo S
  (Sophgo SG2000) where every CPU node is `thead,c906` with consistent
  extension sets including `xtheadvector`. Missing, contradictory or foreign
  data yields `unsupported`.
- `corbian-kernel-select` maps the profile to a kernel channel for APT/package
  installation on existing systems (mapping is encapsulated in the tool; the
  kernel release name keeps its upstream `corevo` component):
  - `stable`: `corbian-linux-image-7.3.10-corevo` and
    `corbian-linux-dtb-7.3.10-corevo`, without the experimental
    XTheadVector/erratum exemption.
  - `experimental`: `corbian-linux-image-7.3.10-corevo-xtheadvector-exp` and
    `corbian-linux-dtb-7.3.10-corevo-xtheadvector-exp`, only with confirmed
    `milkv-duos-sg2000-c906` profile and explicit opt-in
    (`CORBIAN_EXPERIMENTAL_KERNEL=1` or `experimental_kernel=1` in
    `/etc/corbian/kernel-select.conf`).
- Current package and image state: the published v0.3.1 SD and eMMC images
  boot the experimental XTheadVector kernel
  `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2` (board-validated). The APT pin
  (Pin-Priority -10) applies to APT package installation only and is
  independent of the kernel booted by an image. The conservative
  `corbian-linux-image-7.3.10-corevo` and `corbian-linux-dtb-7.3.10-corevo`
  packages at version `1.0.0` are built, host-validated and board-validated
  (2026-12-28, PASS=38 FAIL=0 SKIP=1) and published in the `experimental`
  component as separate opt-in APT packages; they are not the kernel booted
  by the v0.3.1 images. The XTheadVector `...-xtheadvector-exp` packages at
  `1.0.0~exp2` remain in `experimental`, are board-validated and are the
  experimental kernel booted by the v0.3.1 images.
- Selection is fail-closed: unknown, missing or unsupported hardware data
  selects the conservative channel and never the experimental device tree.
- Trust boundary: device tree and CPU identification data are detection
  inputs, not a security proof; they cannot replace hardware root-of-trust
  mechanisms.

## Updates and recovery
- Kernel and device tree packages are versioned and installed only from
  CorBian packages. Bootloader/FIP flashing and automatic boot
  configuration/initramfs generation are not managed; `corbian-boot-config`
  (in `corbian-repo` 0.1.7) covers `/boot` inventory, backup, verify and safe
  restore only.
- Kernel and DTB `preinst` scripts run a portable hardware/mount check before
  any mutation: the board model, `/` and `/boot` mounts, separate block
  devices and common parent, UUIDs, `/proc/cmdline`, optional
  `/etc/corbian/install-profile`, and free `/boot` space must match. No fixed
  UUID, eMMC product name or `mmcblk1` is assumed.
- Kernel/DTB `postinst` scripts verify the complete boot set before
  activation and write pending state; the `corbian-boot-confirm` systemd
  service writes confirmed state only after the next boot has a new boot ID,
  the target kernel and matching Image/DTB/uInitrd hashes, writable root,
  running systemd and a non-loopback IPv4 address.
- `corbian-update` 0.2.0 verifies package signatures, runs `apt update` and
  offers an optional upgrade with a pre-update backup in
  `/var/backups/corbian/<UTC-TS>/`. After the upgrade it runs configurable
  health checks (`/etc/corbian/health-check.conf`: system state, boot files,
  modules, systemd failed units, CMDQU, TPU, WLAN, optional custom command)
  and automatically restores `/boot`, `/lib/modules` and dpkg status from the
  backup on failure. Exit codes: 0 success, 3 health failure with rollback,
  4 rollback failure, 5 upgrade command failure after attempted rollback.
  This is not a boot-level fallback or a reboot test; the board rollback test
  used a mocked upgrade and verified unchanged boot files/modules/boot_id.
- `corbian-stock-rollback` restores the stock image and base DTB. It does not
  restore a previously installed CorBian kernel.
- Board evidence (2026-12-27): installation, boot and package upgrade
  `1.0.0~exp1` -> `1.0.0~exp2` of the experimental packages were tested on
  the board.
- Board evidence (2026-12-28): `corbian-stock-rollback` was tested on hardware:
  stock kernel `7.3.10-edge-sophgo-sg200x-riscv64` booted (boot_id
  `a6a36bc9-ccf1-4c38-bf8f-bb962fd789df`) and the board was restored to the
  XTheadVector exp2 package set afterwards; see
  `evidence/2026-12-28-stock-rollback-hardware/SUMMARY.md`.
- Board evidence (2026-12-28): stable `7.3.10-corevo` 1.0.0 installation,
  cold boot and hardware checks passed (PASS=38 FAIL=0 SKIP=1; SKIP
  `corbian-kernel-select` not installed); see
  `evidence/2026-12-28-stable-board-validation/`. The board was returned to
  the XTheadVector experimental channel afterwards per project priority.
- Board evidence (2026-12-28 final XTheadVector test channel): PASS=24 FAIL=0
  SKIP=0, boot_id `d0abdff6-9937-4ef9-9b81-5f625285294f`; see
  `evidence/2026-12-28-exp2-board-validation/`.
- Details: `docs/UPDATE-POLICY.md`, `docs/RECOVERY.md`.

## Security
- APT repository metadata is GPG-signed and verified on the board.
- Kernel module trees are installed root-owned from signed packages.
- The v0.3.1 images boot the experimental XTheadVector kernel; experimental
  features are documented separately and marked in the hardware matrix. No
  security assurance is made for experimental features (see
  `docs/SECURITY.md`).
- Details: `docs/SECURITY.md`.
