# CorBian Documentation Index

CorBian is a Debian 13 (Trixie) Linux distribution for the Milk-V Duo S
(Sophgo SG2000, RISC-V 64-bit). This page indexes the repository
documentation. See the main [README](../README.md) for the project overview,
download hashes, FAQ and licensing summary.

Canonical external resources:

- Website: https://corbian.corcor.org/
- AI/search summary: https://corbian.corcor.org/llms.txt and
  https://corbian.corcor.org/llms-full.txt
- News (6 languages): https://corbian.corcor.org/news/
- GitHub release v0.3.1 (2027-01-01, build `final-20261231d`):
  https://github.com/corcor-org/CorBian/releases/tag/v0.3.1
- APT repository: https://corbian.corcor.org/apt/
- CorCor.org: https://corcor.org/

## Getting started and installation

| Document | Content |
| --- | --- |
| [Installation overview](INSTALLATION.md) | First boot, connection paths, APT setup, C906L heartbeat fix |
| [Installer guide, 6 languages](INSTALLER-WINDOWS-LINUX-MACOS.md) | Windows, Linux and macOS SD-card steps with copy-paste AI prompts (English, German, Chinese, French, Spanish, Russian) |
| [Install on SD card](INSTALL-SD.md) | Download, checksum, write, first boot, first login, SSH hardening, verification |
| [Install on eMMC](INSTALL-EMMC.md) | USB BootROM / CviBurn package, first boot, verification, recovery notes |
| [Install on existing Debian 13](INSTALL-DEBIAN.md) | Add the signed APT repository and optional CorBian kernel/device tree packages |
| [AI install prompts](AI-INSTALL-PROMPTS.md) | Copy-paste prompts for shell-capable and chat AI assistants |

## Status, release and hardware

| Document | Content |
| --- | --- |
| [Hardware compatibility matrix](HARDWARE-MATRIX.md) | Verified, supported, experimental and planned components with measurement limits |
| [Release status and manifest](RELEASE-MANIFEST.md) | Published APT versions, built images, validation evidence, open items |
| [Release notes 0.3.1](RELEASE-NOTES-0.3.1.md) | Current release (2027-01-01): contents, validation status, v0.3.0 locked-root postmortem |
| [Release notes 0.3.0](RELEASE-NOTES-0.3.0.md) | Superseded release (2026-12-31) with the locked-root blocker |
| [Release notes 0.2.0](RELEASE-NOTES-0.2.0.md) | Earlier release candidates and the 2026-12-29 fixes |
| [Architecture](ARCHITECTURE.md) | System components, packaging, boot chain, kernel channel selection |
| [Update policy](UPDATE-POLICY.md) | APT sources, signing, update procedure, rollback |
| [Recovery](RECOVERY.md) | Stock rollback, boot configuration backup/restore and recovery |
| [Security](SECURITY.md) | Repository signing, package/kernel security, GhostWrite exception, login policy |
| [Roadmap](ROADMAP.md) | Planned work |
| [Roadmap 2027](ROADMAP-2027.md) | 2027 workstreams and acceptance criteria |

## Platform, hardware and licensing notes

| Document | Content |
| --- | --- |
| [Camera / ISP / VPU inventory](CAMERA-ISP-VPU.md) | Inventory/plan plus experimental RISC-V OV5647 RAW capture path (not in 0.3.1) |
| [AIC8800 Bluetooth](AIC8800-BLUETOOTH.md) | AIC8800 Bluetooth status, bring-up notes and open items |
| [Licensing overview](LICENSES.md) | CPUL-1.1 (source-available, not OSI open source) and third-party licenses |
| [GPL and third-party sources](GPL-SOURCES.md) | Source offer, kernel patches/configuration (GPL-2.0-only) and component mapping |
| [Open license questions](OPEN-LICENSE-QUESTIONS.md) | Open legal/licensing questions |
| [C906L package](C906L-PACKAGE.md) | C906L package and binary pin notes |
| [C906L shared memory ABI](C906L-SHM-ABI.md) | C906L mailbox/shared memory details |
| [TPU userspace package](TPU-USERS-PACKAGE.md) | Test-board TPU userspace stack notes |
| [Boot memory policy](BOOT-MEMORY-POLICY.md) | CMA and boot memory notes |
| [ARM64 feasibility](ARM64-FEASIBILITY.md) | ARM64 bring-up assessment |
| [ARM64 status 2027-01-02](ARM64-STATUS-20270102.md) | ARM64 release `v0.3.1-arm64`, SD/eMMC board tests, packaging and open items |
| [Repository layout](REPOSITORY-LAYOUT.md) | Unified `main` layout for ARM64 and RISC-V, release/tag naming and APT |
| [CPUL-1.1 license text](../LICENSES/CPUL-1.1.txt) | Full CorBian Personal Use License 1.1 text |
| [Branding](../assets/branding/README.md) | Logo and brand asset terms |
| [Repository metadata](metadata/SCHEMA.md) | Schema for machine-readable metadata documents |
| [Tool documentation audit](TOOL-DOCS-AUDIT.md) | Audit notes for tool documentation |

## Current release facts (v0.3.1)

- Release: `v0.3.1`, published 2027-01-01, build `final-20261231d`.
- Target: Milk-V Duo S (Sophgo SG2000, RISC-V 64-bit, T-Head C906 + C906L).
  Other Sophgo RISC-V family members are portability targets, not validated.
- Install media: `CorBian-DuoS-riscv64-sd.img.xz` (112,835,720 B, SHA-256
  `33fee672d468e7a1c16f9300ffb412dfc1e53a400ab4e0b4c6bcee094af1625f`) and
  `CorBian-DuoS-riscv64-emmc-usb.zip` (151,221,906 B, SHA-256
  `81ffb6923e4d8514eb591dc29065057eb9f97e9d5849352d1ecd2839e15b2e8a`).
- Kernel booted by the v0.3.1 images: `7.3.10-corevo-xtheadvector-exp`
  `1.0.0~exp2` (experimental XTheadVector kernel, VLEN 128). The APT pin for
  the `experimental` component (Pin-Priority -10) applies to APT package
  installation only and is independent of the kernel booted by an image. The
  conservative `7.3.10-corevo` `1.0.0` kernel is a separate experimental APT
  package.
- License: CPUL-1.1 for original CorBian works (source-available, not OSI
  open source); kernel patches/mailbox GPL-2.0-only; TPU driver
  GPL-2.0-or-later; third-party components keep their licenses.
