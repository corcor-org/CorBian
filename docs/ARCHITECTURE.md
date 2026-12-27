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
| Hardware detection | `corbian-hw-detect` read-only profile detection with strict whitelist |
| Kernel selection | `corbian-kernel-select` conservative default and opt-in experimental channel |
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

## Hardware profile and kernel channel selection
- `corbian-hw-detect` reads device tree `model`/`compatible`, every CPU node
  (`compatible`, `riscv,isa-extensions`, optional `riscv,isa` and
  `thead,vlenb`), `/proc/cpuinfo` and an optional `riscv_hwprobe` helper.
- The profile `milkv-duos-sg2000-c906` is reported only for a Milk-V Duo S
  (Sophgo SG2000) where every CPU node is `thead,c906` with consistent
  extension sets including `xtheadvector`. Missing, contradictory or foreign
  data yields `unsupported`.
- `corbian-kernel-select` maps the profile to a kernel channel (mapping is
  encapsulated in the tool; the kernel release name keeps its upstream
  `corevo` component):
  - `stable` (default): `corbian-linux-image-7.3.10-corevo` and
    `corbian-linux-dtb-7.3.10-corevo`, without experimental erratum exemption.
  - `experimental`: `corbian-linux-image-7.3.10-corevo-xtheadvector-exp` and
    `corbian-linux-dtb-7.3.10-corevo-xtheadvector-exp`, only with confirmed
    `milkv-duos-sg2000-c906` profile and explicit opt-in
    (`CORBIAN_EXPERIMENTAL_KERNEL=1` or `experimental_kernel=1` in
    `/etc/corbian/kernel-select.conf`).
- Selection is fail-closed: unknown, missing or unsupported hardware data
  selects the conservative channel and never the experimental device tree.
- Trust boundary: device tree and CPU identification data are detection
  inputs, not a security proof; they cannot replace hardware root-of-trust
  mechanisms.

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
