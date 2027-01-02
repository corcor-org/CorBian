# CorBian Documentation Index

CorBian is a Debian 13 (Trixie) Linux distribution for the Milk-V Duo S
(Sophgo SG2000) supporting both RISC-V 64-bit (T-Head C906 + C906L) and
ARM64 (Cortex-A53). This page indexes the repository documentation. See the
main [README](../README.md) for the project overview, download hashes, FAQ and
licensing summary.

Canonical external resources:

- Website: https://corbian.corcor.org/
- AI/search summary: https://corbian.corcor.org/llms.txt and
  https://corbian.corcor.org/llms-full.txt
- News (6 languages): https://corbian.corcor.org/news/
- GitHub release v0.4.0 (RISC-V, 2027-01-02, build `0.4.0-candidate-20270102`):
  https://github.com/corcor-org/CorBian/releases/tag/v0.4.0
- GitHub release v0.3.1-arm64 (ARM64, 2027-01-02, build `arm64-full` / Run6):
  https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64
- GitHub release v0.3.1 (RISC-V, historical, 2027-01-01, build
  `final-20261231d`): https://github.com/corcor-org/CorBian/releases/tag/v0.3.1
- APT repository (multi-arch riscv64 + arm64): https://corbian.corcor.org/apt/
- CorCor.org: https://corcor.org/
- Repository: single branch `main` (RISC-V sources at the root, ARM64 sources
  under `arm64/`, 8051 driver/firmware sources under `8051/`); see
  [REPOSITORY-LAYOUT.md](REPOSITORY-LAYOUT.md).

## Getting started and installation

| Document | Content |
| --- | --- |
| [Installation overview](INSTALLATION.md) | First boot, connection paths, APT setup, C906L heartbeat fix |
| [Installer guide, 6 languages](INSTALLER-WINDOWS-LINUX-MACOS.md) | Windows, Linux and macOS SD-card steps with copy-paste AI prompts (English, German, Chinese, French, Spanish, Russian) |
| [Install on SD card](INSTALL-SD.md) | Download, checksum, write, first boot, first login, SSH hardening, verification |
| [Install on eMMC](INSTALL-EMMC.md) | USB BootROM / CviBurn package, first boot, verification, recovery notes |
| [Install on existing Debian 13](INSTALL-DEBIAN.md) | Add the signed APT repository (riscv64 or arm64) and optional CorBian kernel/device tree packages |
| [AI install prompts](AI-INSTALL-PROMPTS.md) | Copy-paste prompts for shell-capable and chat AI assistants |

## Status, release and hardware

| Document | Content |
| --- | --- |
| [Hardware compatibility matrix](HARDWARE-MATRIX.md) | Verified, supported, experimental and planned components with measurement limits |
| [Release status and manifest](RELEASE-MANIFEST.md) | Current releases (v0.4.0, v0.3.1-arm64), published APT versions, built images, validation evidence, open items |
| [Release notes 0.3.1](RELEASE-NOTES-0.3.1.md) | Historical release `v0.3.1` (2027-01-01): contents, validation status, v0.3.0 locked-root postmortem |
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
| [Repository layout](REPOSITORY-LAYOUT.md) | Single branch `main`: RISC-V sources at the root, ARM64 sources under `arm64/`, release/tag naming and multi-arch APT |
| [ARM64 status 2027-01-02](ARM64-STATUS-20270102.md) | ARM64 release `v0.3.1-arm64`, SD/eMMC board tests, TPU runtime, camera, packaging and open items |
| [ARM64 sources](../arm64/README.md) | ARM64 install pipeline, camera tools and release assets |
| [RISC-V sources](../riscv/README.md) | RISC-V entry point (sources at the repository root) |
| [8051 driver and firmware sources](../8051/README.md) | Stage 1 8051 driver, firmware heartbeat-v2, userspace tool, tests, docs and packaging (`8051/`); RISC-V and ARM64 board tests PASS, installable from APT `main` (`corbian-8051` 0.2.1), not in image releases |
| [8051 packaging](../8051/packaging/corbian-8051/PACKAGING.md) | Reproducible Debian packaging for `corbian-8051` 0.2.1 (riscv64/arm64): installed files, safety defaults, apt install and rebuild notes |
| [8051 board test results](../8051/docs/BOARD-TEST-20270102.md) | Summary of the 2027-01-02 RISC-V Round 2 and ARM64 board tests (both PASS) and verified artifact hashes |
| [ARM64 feasibility](ARM64-FEASIBILITY.md) | Historical ARM64 bring-up assessment |
| [Camera / ISP / VPU inventory](CAMERA-ISP-VPU.md) | Inventory/plan, experimental RISC-V OV5647 RAW path (v0.4.0) and open camera items |
| [AIC8800 Bluetooth](AIC8800-BLUETOOTH.md) | AIC8800 Bluetooth status, bring-up notes and open items |
| [Licensing overview](LICENSES.md) | CPUL-1.1 (source-available, not OSI open source) and third-party licenses |
| [GPL and third-party sources](GPL-SOURCES.md) | Source offer, kernel patches/configuration (GPL-2.0-only) and component mapping |
| [Open license questions](OPEN-LICENSE-QUESTIONS.md) | Open legal/licensing questions |
| [C906L package](C906L-PACKAGE.md) | C906L package and binary pin notes |
| [C906L shared memory ABI](C906L-SHM-ABI.md) | C906L mailbox/shared memory details |
| [TPU userspace package](TPU-USERS-PACKAGE.md) | TPU userspace stack notes (ARM64 packages in APT `main`) |
| [Boot memory policy](BOOT-MEMORY-POLICY.md) | CMA and boot memory notes |
| [CPUL-1.1 license text](../LICENSES/CPUL-1.1.txt) | Full CorBian Personal Use License 1.1 text |
| [Branding](../assets/branding/README.md) | Logo and brand asset terms |
| [Repository metadata](metadata/SCHEMA.md) | Schema for machine-readable metadata documents |
| [Tool documentation audit](TOOL-DOCS-AUDIT.md) | Audit notes for tool documentation |

## Current release facts (2027-01-02)

- Current releases (both published 2027-01-02):
  - RISC-V: `v0.4.0`, build `0.4.0-candidate-20270102`
    (https://github.com/corcor-org/CorBian/releases/tag/v0.4.0).
    SD image `CorBian-DuoS-riscv64-sd.img.xz` (113,041,328 B, SHA-256
    `2ee8655ffb693a1c8c6d280a3c9582a954f9710661f24ad9290bcce919ec7d6d`) and
    eMMC USB package `CorBian-DuoS-riscv64-emmc-usb.zip` (151,601,765 B,
    SHA-256
    `cd9243c0700313306261cefb97f907777e9d35137c3b1042a76d51f49a4640f2`).
    Boots experimental `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3`
    (VLEN 128, includes SG2000 camera modules; Image byte-identical to
    `1.0.0~exp2` plus camera modules).
  - ARM64: `v0.3.1-arm64`, build `arm64-full` (Run6)
    (https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64).
    SD image `CorBian-DuoS-arm64-sd.img.xz` (97,005,748 B, SHA-256
    `b9be45dffe0353e9cabdb4fda8bb252e14a69147ef8fc17c47026fc77d2f5c1d`) and
    eMMC USB package `CorBian-DuoS-arm64-emmc-usb.zip` (143,150,280 B,
    SHA-256
    `c79a16a441c0fd5db78121df50619c421bc6a5ff3259d5d4da35027f283ebe35`).
    Boots Linux 7.3.10 arm64 `7.3.10-corevo-arm64` `1.0.1` (Cortex-A53).
- Historical release: `v0.3.1` (RISC-V, 2027-01-01, build
  `final-20261231d`) remains available; see
  [RELEASE-NOTES-0.3.1.md](RELEASE-NOTES-0.3.1.md). v0.3.0 images must not be
  used (locked root account).
- Target: Milk-V Duo S (Sophgo SG2000); validated only on this board, for
  both RISC-V (T-Head C906 + C906L) and ARM64 (Cortex-A53). Other Sophgo
  chips/boards are portability targets, not validated.
- Board validation 2027-01-02: both releases SD + eMMC read-back verified and
  booted; forced root password change; `corbian-doctor` 17/17 PASS; C906L
  running; WLAN/NTP/`apt-get update` RC=0; reboot PASS. Details and limits in
  [ARM64-STATUS-20270102.md](ARM64-STATUS-20270102.md) and the main README.
- APT: https://corbian.corcor.org/apt/ - multi-arch (`riscv64` + `arm64`),
  suite `trixie`, components `main` and `experimental` (Pin-Priority -10
  applies to APT installs only). `main` current: `corbian-repo` 0.1.10,
  `corbian-platform` 0.1.16 (`riscv64`/`all`) / 0.1.17 (`arm64`),
  `corbian-bluetooth` 0.1.2, `corbian-c906l` 0.1.3 (`riscv64`),
  `corbian-tpu-runtime` 1.4.0 + `corbian-tpu-userspace` 0.1.1 (`arm64`),
  `corbian-keyring` 0.1.2, `corbian-firmware-fip` 0.1.2,
  `corbian-firmware-aic8800` 0.1.0, `corbian-hw-detect` 0.1.1,
  `corbian-8051` 0.2.1 (`riscv64`/`arm64`, separate Stage 1 package).
  `experimental` (`riscv64`): `corbian-camera` 0.1.0,
  `corbian-camera-diag` 0.1.0, `7.3.10-corevo-xtheadvector-exp`
  `linux-image`/`dtb` 1.0.0~exp2 + 1.0.0~exp3, `7.3.10-corevo`
  `linux-image`/`dtb` 1.0.0 + 1.0.1. `experimental` (`arm64`): `corbian-c906l`
  0.1.4, `7.3.10-corevo-arm64` `linux-image`/`dtb` 1.0.1.
- Known limits: OS string still reports `0.3.1`; no Wi-Fi configuration
  preinstalled; clock starts stale (NTP before `apt-get update`); camera
  overlay opt-in and not enabled by default; camera quality/calibration/stress
  open; BLE pairing/audio/SPP untested (RISC-V) and BLE pairing/audio open
  (ARM64).
- Stage 1 development (source published on GitHub under `8051/`; Debian
  package `corbian-8051` 0.2.1 live in the signed multi-arch APT repository
  `main` for `riscv64` and `arm64`, packaging in `8051/packaging/`; not part
  of image releases v0.4.0/v0.3.1-arm64, not a supported feature): 8051
  driver project
  (ABI v2 module `corbian-8051.ko` GPL-2.0-only because it uses a GPL-only
  kernel symbol; firmware heartbeat-v2 270 B, SHA-256
  `9b60a340f6bae4c97d765dfd6a6e53e8ac5e8573bd63e7c4018a811b29469a83`; tool,
  firmware and docs CPUL-1.1; host tests 100 PASS / 0 FAIL; no auto-load,
  read-only default `allow_write=0`, `owner_confirmed=0`, explicit opt-in
  write path). **Board tests on Milk-V Duo S (2027-01-02): RISC-V v0.4.0 SD
  Round 2 PASS and ARM64 v0.3.1-arm64 SD PASS.** RISC-V: preflight accepts
  reset-default CTRL0 `0x0520000c`, LOAD writes final profile `0x05200084`
  masked under held reset with SRAM readback; `start` with bootkey ran
  heartbeat-v2 (122 coherent samples over 2.5 s: Magic CB51, Version 2,
  Hostkey=Echo=0xC0B18051, State 1, Counter 9->324, Seq 18->648; low-byte
  carry crossings 254->258 and 508->514 observed); `stop` froze counter/seq at
  338/676; 20/20 repeated start/stop rounds PASS; clean `rmmod`, no Call
  Trace/WARNING/BUG/Oops/panic. ARM64: read-only flags `0x03cb3ee7`; LOAD OK
  (`CTRL0=0x05200084`, SRAM readback); `start` running (229 coherent samples
  over 2.5 s: Counter 6->320, Seq 12->640; low-byte carry crossings 254->256
  and 510->512 observed); `stop` froze counter/seq at 325/650; 20/20 repeated
  rounds PASS; clean `rmmod`, dmesg clean, health OK. Stage tarball r2
  706,564 B, SHA-256
  `d09de7dc3f494a991136b519eb051c404a700bcf4938756278ed4baa1ee950f2`.
  Remaining limits: full 32-bit counter wrap is simulator-only (low-byte
  carry crossings observed on hardware); RTC/alarm, SDIO and C906L-mailbox
  regression tests are open. **APT package:** `corbian-8051` 0.2.1 is live in
  `main` (`trixie`, signed multi-arch repository, pool
  `pool/main/c/corbian-8051/`): `riscv64` 309,296 B SHA-256
  `a48ec5d69c5bed7bb54fa679fbb0adaa7d01df540ee92450b90d7099fbb016f9`;
  `arm64` 317,132 B SHA-256
  `acbd6faa5063092809309a074406d34e5582ad55c4b78bcbdd127a5b58509d48`;
  `Depends: kmod`; no autoload, default read-only, write path explicit
  opt-in. Evidence summary: `8051/docs/BOARD-TEST-20270102.md`; raw logs in
  the lab evidence archive.
- License: CPUL-1.1 for original CorBian works (source-available, not OSI
  open source); kernel patches/mailbox GPL-2.0-only; TPU driver
  `cv181x_tpu` GPL-2.0-or-later; TPU runtime 1.4.0 GPL-2.0; ARM64 camera
  modules/tools GPL-2.0-only where applicable; AIC8800 firmware under vendor
  terms; Debian packages keep their own licenses.
- Machine-readable metadata: `docs/metadata/release.json`,
  `version.json`, `hardware-status.json` still hold the 2027-01-01 v0.3.1
  snapshot and are updated separately from this index.
