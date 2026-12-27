# CorBian - Architecture

## Overview
CorBian is a Debian 13 (trixie) environment tailored to the Milk-V Duo S. All
standard software, libraries and tools come from Debian Trixie. The CorBian
repository carries only Duo S-specific components: kernel, device tree, kernel
modules, firmware, boot support and repository/update helpers.

CorBian contains no end-user applications or application-specific services.

## System components
| Component | Purpose |
|---|---|
| Debian Trixie userland | Base system, libraries and standard packages (pinned to a Debian snapshot) |
| CorBian kernel packages | Versioned kernel image, configuration, System.map and modules |
| CorBian device tree packages | Base device tree and overlays for the Milk-V Duo S |
| Boot support | Boot configuration and controlled installation of kernel/DTB files |
| Update tooling | `corbian-update` wrapper with pre-update backup and verification |
| Recovery tooling | CorBian stock baseline and rollback of replaced boot files/modules |
| APT repository | Signed repository at `https://corbian.corcor.org/apt/` |

## Debian-first packaging
- Debian 13 Trixie (riscv64) is the standard package source, pinned to a
  `snapshot.debian.org` timestamp.
- The CorBian repository provides only Duo S-specific additions and does not
  duplicate Debian packages. CorBian packages depend on Debian packages.
- Foreign kernel and boot packages from other repositories are excluded via
  APT pinning. No Armbian package repository is used.
- Apt metadata is GPG-signed; the public key is distributed through
  `corbian-keyring`.

## Boot chain
CorBian manages the complete boot stack for the Milk-V Duo S:
- BootROM
- FIP (FSBL, OpenSBI, U-Boot bootloader)
- boot script and boot environment
- kernel image, base device tree, overlays and initramfs (`uInitrd`)
- root filesystem

The current kernel and device tree packages install the kernel image and base
device tree. Bootloader/FIP, boot configuration and initramfs are part of the
CorBian boot package roadmap and follow the same versioned packaging, backup
and recovery model as the kernel packages.

## Updates and recovery
- Kernel and boot components are versioned and installed only from CorBian
  packages.
- Updates follow a controlled flow: metadata verification, pre-update backup,
  installation, health check and rollback on failure.
- A CorBian-owned stock baseline and rollback command allow restoration of the
  replaced boot files and module directories.
- Details: `docs/UPDATE-POLICY.md`, `docs/RECOVERY.md`.

## Security
- APT repository metadata is GPG-signed and verified on the board.
- Kernel module trees are installed root-owned from signed packages.
- Security-sensitive kernel options use conservative defaults in the stable
  channel; experimental features are documented separately and marked in the
  hardware matrix.
- Details: `docs/SECURITY.md`.
