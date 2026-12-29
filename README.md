<p align="center">
  <img src="assets/branding/corbian-logo.png?v=20261229" alt="CorBian logo" width="560">
</p>

# CorBian

**Unlock the potential of your Milk-V Duo S.**

Debian 13. RISC-V 64-bit. Dual-core operation. Hardware acceleration.

CorBian combines the Debian 13 (Trixie) ecosystem with dedicated hardware
integration for the Milk-V Duo S and its Sophgo SG2000 SoC.

- **Debian 13 Trixie userland** - built from pinned official Debian snapshots;
  CorBian adds only Duo S-specific kernel, device tree, initramfs, boot and
  recovery components (no preinstalled apps or vendor services).
- **Dual-core operation on Linux 7.3.10** - C906 Linux and C906L RTOS run
  simultaneously; the CMDQU mailbox is verified with 1000/1000 round trips
  (0 errors) and 5000/5000 replies under load.
- **Hardware acceleration** - TPU kernel integration (`cv181x_tpu`,
  DMA-BUF/CMA) and the experimental opt-in XTheadVector kernel channel
  (VLEN 128; 24/24 board checks, 32/32 benchmarks).
- **Signed packages, diagnostics and recovery** - GPG-signed APT repository,
  reproducible base packages, `corbian-doctor`, `corbian-update` with
  pre-update backup and file/package rollback, `corbian-stock-rollback`, and
  `corbian-boot-config` for `/boot` inventory, backup/verify and restore.

## Get started

- [Download install images and checksums (GitHub release)](https://github.com/corcor-org/CorBian/releases/latest)
- [Installation overview](docs/INSTALLATION.md)
- Install guides: [SD card](docs/INSTALL-SD.md) | [eMMC](docs/INSTALL-EMMC.md) | [From Debian 13](docs/INSTALL-DEBIAN.md)
- AI assistant install prompts: [SD card / eMMC / Debian](docs/AI-INSTALL-PROMPTS.md)
- [Hardware support](docs/HARDWARE-MATRIX.md)
- [Release notes](docs/RELEASE-NOTES-0.2.0.md)
- [Release status and manifest](docs/RELEASE-MANIFEST.md)
- [Website](https://corbian.corcor.org/) | [APT repository](https://corbian.corcor.org/apt/)

Install CorBian on a Milk-V Duo S from the validated SD-card or eMMC image
([downloads and checksums](https://github.com/corcor-org/CorBian/releases/latest)),
or add CorBian to an existing Debian 13 (Trixie) `riscv64` system.

**Release candidate (project v0.2.0).** Both kernel channels are currently
**opt-in in the `experimental` APT component** (Pin-Priority -10, install by
exact version): the stable-channel kernel/device tree `7.3.10-corevo` `1.0.0`
and the XTheadVector test channel `7.3.10-corevo-xtheadvector-exp`
`1.0.0~exp2`. The `main` component carries repository, platform and firmware
packages. See
[Release status and manifest](docs/RELEASE-MANIFEST.md) for the exact
published, locally built and validated versions.

Personal, non-commercial use is free under CPUL-1.0 for covered components;
GPL components retain their licenses. Source-available, not OSI open source.

**Languages:** [English](README.md) | [Deutsch](README.de.md) | [Chinese](README.zh.md) | [French](README.fr.md) | [Spanish](README.es.md) | [Russian](README.ru.md)

## Documentation

- [Architecture](docs/ARCHITECTURE.md)
- [Installation](docs/INSTALLATION.md)
- [Hardware support and compatibility matrix](docs/HARDWARE-MATRIX.md)
- [Release status and manifest](docs/RELEASE-MANIFEST.md)
- [Update policy](docs/UPDATE-POLICY.md)
- [Recovery](docs/RECOVERY.md)
- [Security](docs/SECURITY.md)
- [Roadmap](docs/ROADMAP.md)
- [Licensing](docs/LICENSES.md) | [GPL and third-party sources](docs/GPL-SOURCES.md)

## Licensing

Original CorBian components covered by the CorBian Personal Use License 1.0
(CPUL-1.0) are available under a dual licensing model. CPUL-1.0 is
source-available, not OSI open source: it keeps CorBian open for private use
by individuals while protecting the value of the self-developed technology
for organizations and commercial use.

- **Personal Edition:** free for private, non-commercial use by individuals.
- **Professional Edition:** separate written license for commercial and
  organizational use of CPUL-covered components.

The CorBian mailbox kernel module (`kernel/mailbox/`) and kernel patches and
configuration are licensed under GPL-2.0-only for Linux kernel compatibility.
The TPU driver (`cv181x_tpu`) is GPL-2.0-or-later. Debian, Linux, U-Boot,
OpenSBI and other third-party components retain their original licenses.
See [LICENSE](LICENSE), [NOTICE](NOTICE), [docs/LICENSES.md](docs/LICENSES.md)
and [docs/GPL-SOURCES.md](docs/GPL-SOURCES.md).

## Contact

Security reports and GPL source requests: `apt@corcor.org`
