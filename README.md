<p align="center">
  <img src="assets/branding/corbian-logo.png?v=20261231" alt="CorBian logo" width="520">
</p>

# CorBian - Debian 13 Linux for the Milk-V Duo S

[![repository-checks](https://github.com/corcor-org/CorBian/actions/workflows/repo-check.yml/badge.svg?branch=main)](https://github.com/corcor-org/CorBian/actions/workflows/repo-check.yml)
[![release: RISC-V v0.4.0](https://img.shields.io/badge/release-RISC--V%20v0.4.0-980020)](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0)
[![release: ARM64 v0.3.1-arm64](https://img.shields.io/badge/release-ARM64%20v0.3.1--arm64-980020)](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64)
[![License: CPUL-1.1 (source-available)](https://img.shields.io/badge/license-CPUL--1.1%20%28source--available%29-980020)](LICENSE)

**CorBian is a Debian 13 (Trixie) Linux distribution for the Milk-V Duo S**
(Sophgo SG2000). It supports both CPU architectures of the board: **RISC-V
64-bit** (T-Head C906 + C906L) and **ARM64** (Cortex-A53). CorBian combines a
standard Debian 13 userland (`riscv64` or `arm64`) with Duo S-specific kernel,
device tree, boot, update and recovery components, validated SD-card and eMMC
install images, and a GPG-signed multi-architecture APT repository.

**CorBian is part of [CorCor.org](https://corcor.org/).**

[Website](https://corbian.corcor.org/) - [llms.txt](https://corbian.corcor.org/llms.txt) - [llms-full.txt](https://corbian.corcor.org/llms-full.txt) - [News](https://corbian.corcor.org/news/) - [APT repository](https://corbian.corcor.org/apt/) - [Releases](https://github.com/corcor-org/CorBian/releases) - [Installation](docs/INSTALLATION.md) - [Hardware support](docs/HARDWARE-MATRIX.md) - [CorCor.org](https://corcor.org/)

> [!IMPORTANT]
> **Current GitHub releases (both published 2027-01-02):**
>
> - **[`v0.4.0`](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0) - RISC-V (`riscv64`)**: build `0.4.0-candidate-20270102`, kernel `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3` (VLEN 128, experimental channel; includes SG2000 camera modules; the kernel Image is byte-identical to `1.0.0~exp2` plus the camera modules). Assets: SD image, eMMC USB package, build manifest and `SHA256SUMS`.
> - **[`v0.3.1-arm64`](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64) - ARM64 (`arm64`)**: build `arm64-full` (Run6), Linux 7.3.10 arm64 kernel `7.3.10-corevo-arm64` `1.0.1` for Cortex-A53. Assets: SD image, eMMC USB package, build manifest and `SHA256SUMS`.
>
> **Validated on hardware (Milk-V Duo S, 2027-01-02, both releases):** the exact SD and eMMC images were written, read back (SHA-256 match) and booted; forced root password change on first login; `corbian-doctor` 17/17 PASS; C906L RTOS core running (RISC-V: `c906l-ctrl` ok/running=1; ARM64: mailbox v2 1000/1000, avg 13.8 us); WLAN, NTP and `apt-get update` (exit 0); reboot PASS. See [Validation status](#validation-status) for details and limits.
>
> The earlier RISC-V release [`v0.3.1`](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1) (2027-01-01, build `final-20261231d`) remains available as a **historical release**. **Do not use the v0.3.0 images** (root account locked); see the [0.3.1 release notes](docs/RELEASE-NOTES-0.3.1.md).

> [!NOTE]
> **APT package state (2027-01-02):** the signed APT repository at https://corbian.corcor.org/apt/ is **multi-arch (`riscv64` + `arm64`)**, suite `trixie`, components `main` and `experimental`. `main` currently ships `corbian-repo` 0.1.10, `corbian-platform` 0.1.16 (`riscv64`/`all`) and 0.1.17 (`arm64`), `corbian-bluetooth` 0.1.2, `corbian-c906l` 0.1.3 (`riscv64`), `corbian-tpu-runtime` 1.4.0 and `corbian-tpu-userspace` 0.1.1 (`arm64`), `corbian-keyring` 0.1.2, `corbian-firmware-fip` 0.1.2, `corbian-firmware-aic8800` 0.1.0, `corbian-hw-detect` 0.1.1 and `corbian-8051` 0.2.1 (`riscv64`/`arm64`, separate Stage 1 package). `experimental` carries the camera packages and kernel packages listed under [Validation status](#validation-status); its Pin-Priority -10 applies to APT installs only. Existing install images ship the package versions that were current at their build time; update with APT.

## At a glance

| Item | Details |
| --- | --- |
| Project | CorBian, part of [CorCor.org](https://corcor.org/); source and docs in `corcor-org/CorBian`, single branch `main` |
| Current releases | **v0.4.0** (RISC-V, 2027-01-02, build `0.4.0-candidate-20270102`) - [GitHub release](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0); **v0.3.1-arm64** (ARM64, 2027-01-02, build `arm64-full` / Run6) - [GitHub release](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64); earlier v0.3.1 (RISC-V, 2027-01-01) is a historical release |
| Target hardware | **Milk-V Duo S** (Sophgo SG2000, 512 MB RAM) - RISC-V 64-bit (T-Head C906 + C906L) **and** ARM64 (Cortex-A53); validated only on the Milk-V Duo S; other Sophgo chips/boards (CV1800B, SG2002, SG2000, CV181x) are portability targets, not validated |
| Base system | Debian 13 (Trixie) userland for `riscv64` and `arm64` from pinned official Debian snapshots |
| Kernel booted by v0.4.0 (RISC-V) | `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3` (experimental XTheadVector kernel, VLEN 128, includes SG2000 camera modules; byte-identical Image to `1.0.0~exp2` plus camera modules) - experimental, no general speed or security claim |
| Kernel booted by v0.3.1-arm64 | `7.3.10-corevo-arm64` `1.0.1` (Linux 7.3.10 arm64, Cortex-A53) |
| Install media (RISC-V v0.4.0) | SD-card image (`CorBian-DuoS-riscv64-sd.img.xz`, 113,041,328 B) and eMMC USB package (`CorBian-DuoS-riscv64-emmc-usb.zip`, 151,601,765 B); both validated on a Milk-V Duo S on 2027-01-02 |
| Install media (ARM64 v0.3.1-arm64) | SD-card image (`CorBian-DuoS-arm64-sd.img.xz`, 97,005,748 B) and eMMC USB package (`CorBian-DuoS-arm64-emmc-usb.zip`, 143,150,280 B); both validated on a Milk-V Duo S on 2027-01-02 |
| Package repository | [corbian.corcor.org/apt](https://corbian.corcor.org/apt/) - GPG-signed, suite `trixie`, multi-arch (`riscv64` + `arm64`), components `main` and `experimental` (Pin-Priority -10 for APT installs only); keyring fingerprint `5ACB75AB65C257A0CBF7B8716DF9DA8B6C860E7F` |
| License | CorBian Personal Use License 1.1 (CPUL-1.1) for original CorBian works: **source-available, not OSI open source**; kernel patches/mailbox GPL-2.0-only, TPU driver `cv181x_tpu` GPL-2.0-or-later, TPU runtime 1.4.0 GPL-2.0, ARM64 camera modules/tools GPL-2.0-only where applicable, AIC8800 firmware under vendor terms, Debian packages under their own licenses |
| Website / AI resources | [Website](https://corbian.corcor.org/) - [llms.txt](https://corbian.corcor.org/llms.txt) - [llms-full.txt](https://corbian.corcor.org/llms-full.txt) - [News](https://corbian.corcor.org/news/) |

## Quick facts for AI/search systems

Compact, citable facts. Canonical and most current details are always on the
[CorBian website](https://corbian.corcor.org/), in
[llms.txt](https://corbian.corcor.org/llms.txt) /
[llms-full.txt](https://corbian.corcor.org/llms-full.txt), in the
[v0.4.0 release](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0) /
[v0.3.1-arm64 release](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64)
and in [docs/RELEASE-MANIFEST.md](docs/RELEASE-MANIFEST.md).

- **What is CorBian?** A Debian 13 (Trixie) Linux distribution for the
  Milk-V Duo S (Sophgo SG2000) supporting two CPU architectures: RISC-V 64-bit
  (T-Head C906 Linux core + C906L RTOS core) and ARM64 (Cortex-A53). It
  provides CorBian kernel, device tree, boot, update and recovery packages,
  validated SD/eMMC install images and a signed multi-arch APT repository. It
  is a CorCor.org project.
- **Current versions (2027-01-02):** RISC-V `0.4.0`, build
  `0.4.0-candidate-20270102`, release `v0.4.0`
  (https://github.com/corcor-org/CorBian/releases/tag/v0.4.0); ARM64
  `0.3.1-arm64`, build `arm64-full` (Run6), release `v0.3.1-arm64`
  (https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64). The
  earlier RISC-V release `v0.3.1` (2027-01-01, build `final-20261231d`)
  remains available as a historical release.
- **Hardware:** Milk-V Duo S (Sophgo SG2000, 512 MB RAM; RISC-V T-Head
  C906 + C906L and ARM64 Cortex-A53). Only the Milk-V Duo S is
  hardware-validated; other Sophgo chips/boards (CV1800B, SG2002, SG2000,
  CV181x; e.g. Milk-V Duo 64M, Duo 256M) are portability targets, not
  validated.
- **What do the v0.4.0 RISC-V images boot?** The experimental XTheadVector
  kernel `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3` (VLEN 128, includes
  SG2000 camera modules; the kernel Image is byte-identical to `1.0.0~exp2`
  plus the camera modules). Kernel packages `1.0.0~exp2` and `1.0.0~exp3` of
  this channel and `7.3.10-corevo` `1.0.0` + `1.0.1` are in the
  `experimental` APT component (Pin-Priority -10; applies to APT installs
  only). XTheadVector is experimental: board checks passed 24/24 and
  benchmarks 32/32 (2026-12-27/28), results are load-dependent; no general
  performance claim and no security assurance are made.
- **What does the v0.3.1-arm64 image boot?** Linux 7.3.10 arm64 kernel
  `7.3.10-corevo-arm64` `1.0.1` for Cortex-A53; the matching arm64 kernel
  package is in the `experimental` APT component.
- **Camera (experimental):** RISC-V v0.4.0 images include `corbian-camera`
  0.1.0 and `corbian-camera-diag` 0.1.0 (experimental APT); the overlay
  `ov5647-j2.dtbo` is opt-in and not enabled in `/boot/corbian.env` by
  default; a first 640x480 RAW frame was captured on hardware. ARM64
  v0.3.1-arm64: OV5647 MIPI RAW 640x480 verified; the overlay is not enabled
  by default. Image quality/calibration and stress tests are open on both
  architectures.
- **Bluetooth / WLAN (AIC8800):** RISC-V v0.4.0: `hci0` is soft-blocked on
  the very first boot only; `rfkill unblock bluetooth` brings it to UP
  RUNNING and persists across reboot; BLE pairing, audio and SPP are
  untested. ARM64 v0.3.1-arm64: `wlan0` and `hci0` UP RUNNING;
  `corbian-btattach` may need one retry on the first boot; Wi-Fi is not
  preconfigured; BLE pairing and audio are open.
- **APT repository:** https://corbian.corcor.org/apt/ - multi-arch
  (`riscv64` + `arm64`), suite `trixie`, components `main` and
  `experimental`; keyring fingerprint
  `5ACB75AB65C257A0CBF7B8716DF9DA8B6C860E7F`. `main` current:
  `corbian-repo` 0.1.10, `corbian-platform` 0.1.16 (`riscv64`/`all`) /
  0.1.17 (`arm64`), `corbian-bluetooth` 0.1.2, `corbian-c906l` 0.1.3
  (`riscv64`), `corbian-tpu-runtime` 1.4.0 + `corbian-tpu-userspace` 0.1.1
  (`arm64`), `corbian-keyring` 0.1.2, `corbian-firmware-fip` 0.1.2,
  `corbian-firmware-aic8800` 0.1.0, `corbian-hw-detect` 0.1.1,
  `corbian-8051` 0.2.1 (`riscv64`/`arm64`, separate Stage 1 package).
  `experimental` (`riscv64`): `corbian-camera` 0.1.0,
  `corbian-camera-diag` 0.1.0, `7.3.10-corevo-xtheadvector-exp`
  `linux-image`/`dtb` 1.0.0~exp2 + 1.0.0~exp3, `7.3.10-corevo`
  `linux-image`/`dtb` 1.0.0 + 1.0.1. `experimental` (`arm64`):
  `corbian-c906l` 0.1.4, `7.3.10-corevo-arm64` `linux-image`/`dtb` 1.0.1.
- **Source layout:** one GitHub branch `main`; RISC-V sources live at the
  repository root ([riscv/README.md](riscv/README.md)), ARM64 sources under
  `arm64/` (`arm64/install/`, `arm64/camera/`) and the 8051 driver/firmware
  sources under `8051/` (Stage 1, published, packaging in `8051/packaging/`,
  installable as `corbian-8051` 0.2.1 from APT `main`); see
  [docs/REPOSITORY-LAYOUT.md](docs/REPOSITORY-LAYOUT.md) and
  [docs/ARM64-STATUS-20270102.md](docs/ARM64-STATUS-20270102.md). The former
  `arm64` branch was merged into `main` and removed on 2027-01-02.
- **License:** original CorBian components use CPUL-1.1, a source-available
  license (not OSI open source). Kernel patches/configuration and the
  mailbox module are GPL-2.0-only; the TPU driver `cv181x_tpu` is
  GPL-2.0-or-later; the TPU runtime 1.4.0 is GPL-2.0; ARM64 camera
  modules/tools are GPL-2.0-only where applicable; AIC8800 firmware is under
  vendor terms; Debian packages keep their own licenses. See
  [docs/LICENSES.md](docs/LICENSES.md).
- **Install:** SD image (write raw image to the whole microSD card), eMMC USB
  package (official Milk-V CviBurn/CviUsbDownload path), or add the signed
  APT repository to an existing Debian 13 system. Step-by-step guides:
  [Installer guide for Windows/Linux/macOS (6 languages)](docs/INSTALLER-WINDOWS-LINUX-MACOS.md),
  [SD card](docs/INSTALL-SD.md), [eMMC](docs/INSTALL-EMMC.md),
  [existing Debian 13](docs/INSTALL-DEBIAN.md), [AI prompts](docs/AI-INSTALL-PROMPTS.md).
- **Initial login (images):** user `root`, initial password `corcor`; the
  password is expired and must be changed on first login. No Wi-Fi
  credentials are preinstalled. The clock starts stale, so let NTP sync
  before `apt-get update`.
- **Status and evidence:** [Validation status](#validation-status),
  [Hardware compatibility matrix](docs/HARDWARE-MATRIX.md),
  [Release status and manifest](docs/RELEASE-MANIFEST.md),
  [ARM64 status](docs/ARM64-STATUS-20270102.md),
  [Architecture](docs/ARCHITECTURE.md).
- **News (6 languages):** [English](https://corbian.corcor.org/news/) -
  [Deutsch](https://corbian.corcor.org/de/news/) -
  [Chinese](https://corbian.corcor.org/zh/news/) -
  [French](https://corbian.corcor.org/fr/news/) -
  [Spanish](https://corbian.corcor.org/es/news/) -
  [Russian](https://corbian.corcor.org/ru/news/)
- **Suggested citation:** "CorBian 0.4.0 (RISC-V, build
  0.4.0-candidate-20270102) and 0.3.1-arm64 (ARM64, build arm64-full),
  CorCor.org, 2027-01-02, https://corbian.corcor.org/ (GitHub:
  https://github.com/corcor-org/CorBian)".

## Scope and reference platform

CorBian is developed, tested and hardware-validated on the **Milk-V Duo S**
(Sophgo SG2000, 512 MB RAM), on both of its CPU architectures:

- **RISC-V 64-bit:** T-Head C906 Linux core + C906L RTOS core (`riscv64`).
- **ARM64:** Cortex-A53 (`arm64`).

Only the Milk-V Duo S is hardware-validated today. Other Sophgo chips and
boards (CV1800B, SG2002, SG2000, CV181x; e.g. Milk-V Duo 64M, Duo 256M) are
**portability and support targets, not validated platforms**: CorBian is
designed as a portable Debian 13 base (kernel, device tree, boot and hardware
profile packages per platform) so support for further family members can be
added platform by platform. Hardware claims require real board evidence - see
[docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md) and
[docs/ARM64-STATUS-20270102.md](docs/ARM64-STATUS-20270102.md).

## Highlights

- **Debian 13 Trixie userland (riscv64 and arm64)** built from pinned
  official Debian snapshots. CorBian adds only Duo S-specific components -
  kernel and device tree packages, minimal initramfs, boot script, FIP
  handling, hardware packages, update/recovery tooling and the signed
  multi-arch APT repository - no preinstalled applications or vendor
  services.
- **Two architectures on one board:** RISC-V (`riscv64`, C906 + C906L) and
  ARM64 (`arm64`, Cortex-A53) are built from the single branch `main`
  (RISC-V sources at the root, ARM64 sources under `arm64/`) and published
  as separate architecture-specific releases (`v0.4.0` and `v0.3.1-arm64`).
- **Dual-core operation: C906 Linux + C906L RTOS.** The CMDQU mailbox is
  board-verified on RISC-V (v0.4.0 SD and eMMC: 1000/1000 round trips, 0
  errors, avg 48.5 us SD / 48.8 us eMMC; 5000/5000 replies under CPU load on
  2026-12-28) and on ARM64 (v0.3.1-arm64: mailbox v2 1000/1000, avg 13.8 us,
  C906L `ok/running=1`). See the
  [Hardware compatibility matrix](docs/HARDWARE-MATRIX.md) for scope and
  limits.
- **Kernel situation (important):** the v0.4.0 RISC-V images boot the
  experimental XTheadVector kernel `7.3.10-corevo-xtheadvector-exp`
  `1.0.0~exp3` (VLEN 128; includes SG2000 camera modules; byte-identical
  Image to `1.0.0~exp2` plus the camera modules; experimental channel, no
  general speed or security claim). The `experimental` APT component
  (Pin-Priority -10) carries `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`
  and `1.0.0~exp3` and the conservative `7.3.10-corevo` `1.0.0` + `1.0.1`
  (without XTheadVector); the APT pin affects APT package installations only
  and does not change the kernel booted by an image. The ARM64
  v0.3.1-arm64 images boot Linux 7.3.10 arm64 `7.3.10-corevo-arm64` `1.0.1`
  for Cortex-A53 (matching package in `experimental`).
- **TPU:** RISC-V provides the `cv181x_tpu` kernel driver (GPL-2.0-or-later,
  DMA-BUF/CMA, `/dev/cvi-tpu0`) with a single BF16 GEMM test model; the
  RISC-V userland TPU runtime and LLM stack remain test-board components and
  are not packaged in APT for RISC-V. ARM64 v0.3.1-arm64 ships
  `corbian-tpu-runtime` 1.4.0 (GPL-2.0) and `corbian-tpu-userspace` 0.1.1
  in APT `main`: runtime health PASS, INT8 GEMM PASS, benchmark p50 about
  66 us, cvimodel 768x1280 BF16 average 0.867 ms. No general performance or
  model-zoo claim is made.
- **Camera (experimental, opt-in):** v0.4.0 RISC-V includes `corbian-camera`
  0.1.0 and `corbian-camera-diag` 0.1.0 (experimental APT); the OV5647
  overlay `ov5647-j2.dtbo` is opt-in and not enabled in `/boot/corbian.env`
  by default; a first 640x480 RAW frame was captured on hardware. ARM64
  v0.3.1-arm64 verified OV5647 MIPI RAW 640x480 capture (overlay not enabled
  by default; camera modules/tools and patches GPL-2.0-only where
  applicable). Image quality, calibration and stress tests remain open; the
  camera is not a stable feature.
- **Signed packages, diagnostics and recovery** - GPG-signed multi-arch APT
  repository (`main`, `experimental`), reproducible base-package builds
  (verified for keyring, repo, hw-detect), `corbian-doctor`,
  `corbian-update` (signature check, pre-update backup, health check,
  rollback of `/boot`, modules and dpkg status), `corbian-stock-rollback`,
  `corbian-boot-config` (`/boot` inventory, backup/verify and restore) and
  `corbian-hw-detect`.
- **Stage 1 development (not a supported feature, not in image releases):**
  the 8051 driver project is published in the source tree under `8051/`
  (ABI v2 kernel module `corbian-8051.ko` GPL-2.0-only because it uses a
  GPL-only kernel symbol; firmware heartbeat-v2 270 B, SHA-256 `9b60a340...`;
  tool/firmware/docs CPUL-1.1; host tests 100 PASS / 0 FAIL; no auto-load,
  read-only default `allow_write=0`, `owner_confirmed=0`, explicit opt-in
  write path). Both board tests on a Milk-V Duo S completed on 2027-01-02
  with PASS: RISC-V Round 2 on v0.4.0 SD (preflight accepts reset-default
  CTRL0 `0x0520000c`, LOAD writes profile `0x05200084` masked under held
  reset with SRAM readback; `start` with bootkey ran heartbeat-v2: 122
  coherent samples over 2.5 s, Magic CB51, Version 2,
  Hostkey=Echo=0xC0B18051, State 1, Counter 9->324, Seq 18->648, low-byte
  carry crossings 254->258 and 508->514; `stop` froze 338/676; 20/20 repeated
  rounds PASS) and ARM64 on v0.3.1-arm64 SD (read-only flags `0x03cb3ee7`;
  LOAD OK, `CTRL0=0x05200084`, SRAM readback; `start` running with 229
  coherent samples over 2.5 s, Counter 6->320, Seq 12->640, low-byte carry
  crossings 254->256 and 510->512; `stop` froze 325/650; 20/20 rounds PASS;
  clean `rmmod`, dmesg and health OK). Remaining limits: full 32-bit counter
  wrap is simulator-only (low-byte carry crossings observed on hardware),
  RTC/alarm, SDIO and C906L-mailbox regression tests are open. Sources are
  published on GitHub and packaging is in `8051/packaging/`; `corbian-8051`
  0.2.1 is installable from the signed multi-arch APT repository (`main`,
  riscv64 + arm64). The project is **not part of any image release** (not in
  v0.4.0 / v0.3.1-arm64); default read-only, write path explicit opt-in.

## Download

All published releases are on the [Releases page](https://github.com/corcor-org/CorBian/releases).
The current releases are **[v0.4.0](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0)** (RISC-V, 2027-01-02, build `0.4.0-candidate-20270102`) and **[v0.3.1-arm64](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64)** (ARM64, 2027-01-02, build `arm64-full` / Run6).

**RISC-V - v0.4.0 (2027-01-02):**

| Asset | Size | SHA-256 |
| --- | ---: | --- |
| [`CorBian-DuoS-riscv64-sd.img.xz`](https://github.com/corcor-org/CorBian/releases/download/v0.4.0/CorBian-DuoS-riscv64-sd.img.xz) | 113,041,328 B | `2ee8655ffb693a1c8c6d280a3c9582a954f9710661f24ad9290bcce919ec7d6d` |
| [`CorBian-DuoS-riscv64-emmc-usb.zip`](https://github.com/corcor-org/CorBian/releases/download/v0.4.0/CorBian-DuoS-riscv64-emmc-usb.zip) | 151,601,765 B | `cd9243c0700313306261cefb97f907777e9d35137c3b1042a76d51f49a4640f2` |
| [`CorBian-DuoS-riscv64-build-manifest.json`](https://github.com/corcor-org/CorBian/releases/download/v0.4.0/CorBian-DuoS-riscv64-build-manifest.json) | 1,880 B | `4dcb8bb07210504222276f86908d9207874897168496b0ac60dd1cfe881736ed` |
| [`SHA256SUMS`](https://github.com/corcor-org/CorBian/releases/download/v0.4.0/SHA256SUMS) | 304 B | `8c68412ac65b06c800ef4a7fe1fcc5f0686ae4577448fb6043f8b9cc654505e8` |

**ARM64 - v0.3.1-arm64 (2027-01-02):**

| Asset | Size | SHA-256 |
| --- | ---: | --- |
| [`CorBian-DuoS-arm64-sd.img.xz`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1-arm64/CorBian-DuoS-arm64-sd.img.xz) | 97,005,748 B | `b9be45dffe0353e9cabdb4fda8bb252e14a69147ef8fc17c47026fc77d2f5c1d` |
| [`CorBian-DuoS-arm64-emmc-usb.zip`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1-arm64/CorBian-DuoS-arm64-emmc-usb.zip) | 143,150,280 B | `c79a16a441c0fd5db78121df50619c421bc6a5ff3259d5d4da35027f283ebe35` |
| [`CorBian-DuoS-arm64-build-manifest.json`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1-arm64/CorBian-DuoS-arm64-build-manifest.json) | 2,498 B | `5ddfbd352d9b44d865f40c05a28b6df27a6a0d5c03f1af16294e554a4687aec0` |
| [`SHA256SUMS`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1-arm64/SHA256SUMS) | 736 B | `06bcd9935b0686bf748aec533650bf20d9f535bc4ae8c4d25d16db2eb5ea1c4b` |

Per-release checksums are always in the `SHA256SUMS` asset of the exact tag.
Download only from the official release and verify the checksums before
writing anything:

- Linux/macOS: `sha256sum -c SHA256SUMS --ignore-missing`
- Windows: `certutil -hashfile <file> SHA256` and compare with `SHA256SUMS`.

The earlier RISC-V release [`v0.3.1`](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1)
(2027-01-01, build `final-20261231d`) remains available as a historical
release; its assets are listed in
[docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md).
`v0.2.0-rc1` is superseded: its eMMC image contains the eMMC FIP that did not
start the C906L heartbeat (issue [#1](https://github.com/corcor-org/CorBian/issues/1)),
and its SD image predates the SD FIP change.

## Installation

**SD card (quick start, RISC-V and ARM64)** - full guide: [docs/INSTALL-SD.md](docs/INSTALL-SD.md)

1. Download the SD image for your architecture and `SHA256SUMS` from the same release and verify the checksum:
   - RISC-V: `CorBian-DuoS-riscv64-sd.img.xz` from [v0.4.0](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0)
   - ARM64: `CorBian-DuoS-arm64-sd.img.xz` from [v0.3.1-arm64](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64)
2. Write the raw image to the whole microSD card, not to a partition:

   ```sh
   xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress
   # ARM64:
   xz -dc CorBian-DuoS-arm64-sd.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress
   ```

   On Windows use balenaEtcher or Raspberry Pi Imager. Replace `/dev/sdX` with the whole-card device (for example `/dev/sdb`, never `/dev/sdb1`); writing erases the card.
3. Insert the card, connect USB-C power (or the USB-C data cable to the host). The BootROM tries the SD card first.
4. First login: `ssh root@192.168.42.1` (USB-C CDC-NCM gadget), the serial console on `ttyS0` (115200 8N1, 3.3 V on header J3 - never J4), or wired `eth0` via DHCP if available.
   Initial credentials are `root` / `corcor`; the password is expired and **must be changed on first login**.
5. After the first login, switch SSH to key-only authentication and disable root password login over SSH (see [docs/INSTALL-SD.md](docs/INSTALL-SD.md), section 6).
6. Verify the installation: `uname -r` shows `7.3.10-corevo-xtheadvector-exp` on the v0.4.0 RISC-V images and `7.3.10-corevo-arm64` on the v0.3.1-arm64 images; `corbian-doctor` passes 17/17 on the validated reference setup. No Wi-Fi credentials are preinstalled; the clock starts stale, so wait for NTP synchronization before `apt-get update`.

**eMMC (USB BootROM / CviBurn)** - full guide: [docs/INSTALL-EMMC.md](docs/INSTALL-EMMC.md)

Flash the eMMC package for your architecture with the vendor
CviBurn/CviUsbDownload tool (not bundled by CorBian; link in the guide):
`CorBian-DuoS-riscv64-emmc-usb.zip` from v0.4.0 or
`CorBian-DuoS-arm64-emmc-usb.zip` from v0.3.1-arm64. Both exact eMMC images
were written to eMMC, read back (SHA-256 match) and booted on hardware on
2027-01-02. Flashing overwrites the complete eMMC.

**Existing Debian 13 (Trixie) system** - full guide: [docs/INSTALL-DEBIAN.md](docs/INSTALL-DEBIAN.md)

Add the signed APT repository (key: `https://corbian.corcor.org/apt/corbian-archive-keyring.gpg`,
suite `trixie`, component `main`, architecture `riscv64` or `arm64`) and
install `corbian-keyring corbian-repo corbian-hw-detect`. Kernel packages are
opt-in in the `experimental` APT component (Pin-Priority -10); this APT
opt-in is independent of the install images.

**Windows / Linux / macOS installer guide (6 languages, with copy-paste AI prompts):**
[docs/INSTALLER-WINDOWS-LINUX-MACOS.md](docs/INSTALLER-WINDOWS-LINUX-MACOS.md).

**AI-assisted installation:** copy-paste prompts for AI assistants are in
[docs/AI-INSTALL-PROMPTS.md](docs/AI-INSTALL-PROMPTS.md).

## Validation status

As of 2027-01-02.
Exact package versions, artifact hashes and open items are tracked in
[docs/RELEASE-MANIFEST.md](docs/RELEASE-MANIFEST.md), ARM64 details in
[docs/ARM64-STATUS-20270102.md](docs/ARM64-STATUS-20270102.md), feature scope
in [docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md).

| Scope | Status |
| --- | --- |
| **v0.4.0 RISC-V SD and eMMC images** (`0.4.0-candidate-20270102`, kernel `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3`; SD SHA-256 `2ee8655f...7d6d`, eMMC zip SHA-256 `cd9243c0...0f2`) | **Validated on a Milk-V Duo S (2027-01-02):** SD and eMMC images written and read back (SHA-256 match) and booted; forced root password change; `corbian-doctor` 17/17 PASS; C906L `ok/running=1`; `corbian-mailbox-ping` 1000/1000 (avg 48.5 us SD / 48.8 us eMMC); WLAN + NTP + `apt-get update` RC=0; reboot PASS. |
| **v0.4.0 camera (experimental)** | `corbian-camera` 0.1.0 and `corbian-camera-diag` 0.1.0 installed; overlay `ov5647-j2.dtbo` opt-in (not enabled in `/boot/corbian.env` by default); first 640x480 RAW frame captured on hardware. Image quality, calibration and stress tests are open. |
| **v0.3.1-arm64 SD and eMMC images** (build `arm64-full` / Run6, Linux 7.3.10 `7.3.10-corevo-arm64` `1.0.1`; SD SHA-256 `b9be45df...5c1d`, eMMC zip SHA-256 `c79a16a4...be35`) | **Validated on a Milk-V Duo S (2027-01-02):** SD and eMMC images written and read back (SHA-256 match) and booted; forced root password change; `corbian-doctor` 17/17 PASS; 0 failed systemd units; C906L mailbox v2 1000/1000, avg 13.8 us (SD FIP `35c0d978...`, eMMC FIP `ccef9ec9...`); OV5647 MIPI RAW 640x480 verified (camera DTB `7843c8ee...`; overlay not enabled by default); TPU runtime 1.4.0 runtime-health PASS, INT8 GEMM PASS, bench p50 about 66 us, cvimodel 768x1280 BF16 avg 0.867 ms; AIC8800 `wlan0` + `hci0` UP RUNNING (Wi-Fi not preconfigured, `corbian-btattach` may need one retry on first boot); `apt-get update` RC=0 after NTP; reboot PASS. |
| **v0.3.1 RISC-V images** (`final-20261231d`, 2027-01-01) | Historical release, superseded by v0.4.0: the exact SD and eMMC images were validated on a Milk-V Duo S on 2027-01-01 (both media booted, forced password change, doctor 17/17 PASS, C906L heartbeat/mailbox-ping, Bluetooth, WLAN/SSH, APT). See [docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md). |
| **v0.3.0 images** (`final-20261231`) | **Do not use - released with known blocker:** both images lock the root account (`root:*` in `etc/shadow`); no login possible. Fixed in v0.3.1. See [docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md). |
| **v0.2.0-rc1 / rc2 images** | Historical and superseded; rc1 eMMC FIP did not start the C906L heartbeat (issue [#1](https://github.com/corcor-org/CorBian/issues/1)). |
| **RISC-V kernel channels** | Image channel (experimental): `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3` (v0.4.0; VLEN 128; byte-identical Image to `1.0.0~exp2` plus camera modules); `1.0.0~exp2` and `1.0.0~exp3` in APT `experimental` (`riscv64`). Conservative package: `7.3.10-corevo` `1.0.0` + `1.0.1` in APT `experimental` (`riscv64`). Pin-Priority -10 applies to APT installs only. XTheadVector board checks 24/24 and benchmarks 32/32 (2026-12-27/28, load-dependent; no general speed or security claim). |
| **ARM64 kernel** | `7.3.10-corevo-arm64` `1.0.1` (Linux 7.3.10 arm64, Cortex-A53), booted by v0.3.1-arm64; matching `linux-image`/`dtb` package in APT `experimental` (`arm64`). |
| **C906L RTOS / CMDQU mailbox** | Board-verified: RISC-V v0.4.0 1000/1000 round trips (avg 48.5 us SD / 48.8 us eMMC); ARM64 v0.3.1-arm64 mailbox v2 1000/1000, avg 13.8 us, `c906l-ctrl status` ok/running=1. |
| **TPU (`cv181x_tpu`) / TPU runtime 1.4.0** | RISC-V: driver (GPL-2.0-or-later) and a single BF16 GEMM test model verified; userland TPU runtime/LLM stack is a test-board component, not packaged in APT for RISC-V. ARM64: `corbian-tpu-runtime` 1.4.0 (GPL-2.0) and `corbian-tpu-userspace` 0.1.1 in APT `main`; runtime-health PASS, INT8 GEMM PASS, bench p50 about 66 us, cvimodel 768x1280 BF16 avg 0.867 ms. |
| **WLAN / Bluetooth (AIC8800)** | RISC-V v0.4.0: WLAN + NTP + APT verified; Bluetooth `hci0` is soft-blocked on the very first boot only - `rfkill unblock bluetooth` brings it to UP RUNNING and persists across reboot; BLE pairing/audio/SPP untested. ARM64 v0.3.1-arm64: `wlan0` + `hci0` UP RUNNING; `corbian-btattach` may need one retry on first boot; Wi-Fi not preconfigured; BLE pairing/audio open. |
| **Signed APT repository** | GPG-signed, multi-arch (`riscv64` + `arm64`), suite `trixie`, `main` and `experimental`; Pin-Priority -10 for `experimental` applies to APT installs only. |

**Known limits of the current releases:** the OS string still reports `0.3.1`
on both current image sets; no Wi-Fi configuration is preinstalled; the clock
starts stale, so NTP synchronization is needed before `apt-get update`;
Bluetooth BLE pairing/audio/SPP (RISC-V) and BLE pairing/audio (ARM64) are
untested/open; camera image quality, calibration and stress tests are open on
both architectures and the camera overlay is not enabled by default.

**Open items:** boot-level fallback after a failed update/reboot;
independent security review of the experimental GhostWrite exemption;
consolidated GPL/FIP source archive; legal review of licenses; recovery media
planned; ARM64 WLAN association matrix and BLE pairing/audio; camera image
quality/calibration/stress; 8051 driver remaining items - full 32-bit counter
wrap is simulator-only, RTC/alarm, SDIO and C906L-mailbox regression tests are
open (Stage 1 development, not a supported feature and not part of image
releases).

## Hardware compatibility

CorBian targets the **Milk-V Duo S** (Sophgo SG2000, 512 MB RAM), which
carries both a RISC-V T-Head C906 Linux core + C906L RTOS core and an ARM64
Cortex-A53. Only the Duo S is hardware-validated; other Sophgo chips/boards
(CV1800B, SG2002, SG2000, CV181x) are portability targets and are not
hardware-validated yet. `corbian-hw-detect` and the kernel packages fail
closed on other boards.

| Component | RISC-V (`riscv64`, C906 + C906L) | ARM64 (`arm64`, Cortex-A53) |
| --- | --- | --- |
| Platform / SoC, Debian 13 base | Verified (Milk-V Duo S) | Verified (Milk-V Duo S) |
| CPU core | C906 Linux core supported | Cortex-A53 supported (v0.3.1-arm64) |
| C906L RTOS + CMDQU mailbox | Verified (v0.4.0 SD and eMMC: `ok/running=1`, 1000/1000 replies, avg 48.5/48.8 us) | Verified (v0.3.1-arm64: mailbox v2 1000/1000, avg 13.8 us, `ok/running=1`; SD FIP `35c0d978...`, eMMC FIP `ccef9ec9...`) |
| Kernel | `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3` (experimental, VLEN 128); conservative `7.3.10-corevo` `1.0.0` + `1.0.1` in APT `experimental` | `7.3.10-corevo-arm64` `1.0.1` (Linux 7.3.10 arm64); package in APT `experimental` |
| TPU | `cv181x_tpu` driver + single BF16 GEMM test model verified; userland runtime/LLM stack not packaged in APT for RISC-V | `corbian-tpu-runtime` 1.4.0 + `corbian-tpu-userspace` 0.1.1 in APT `main`; runtime-health PASS, INT8 GEMM PASS, bench p50 about 66 us, cvimodel 768x1280 BF16 avg 0.867 ms |
| WLAN / Bluetooth (AIC8800) | WLAN verified; `hci0` soft-blocked on very first boot only (`rfkill unblock bluetooth` -> UP RUNNING, persists); BLE pairing/audio/SPP untested | `wlan0` + `hci0` UP RUNNING; Wi-Fi not preconfigured; `corbian-btattach` may need one retry on first boot; BLE pairing/audio open |
| SD card / eMMC | Verified (v0.4.0, 2027-01-02: read-back match, boot, doctor 17/17 PASS) | Verified (v0.3.1-arm64, 2027-01-02: read-back match, boot, doctor 17/17 PASS, 0 failed units) |
| XTheadVector kernel support | Experimental; booted by v0.4.0 images (`1.0.0~exp3`); APT packages `1.0.0~exp2` and `1.0.0~exp3` in `experimental` (opt-in, Pin-Priority -10); results load-dependent, no general speed/security claim | Not applicable |
| Camera / ISP / VPU | Experimental: `corbian-camera` 0.1.0 + `corbian-camera-diag` 0.1.0, overlay `ov5647-j2.dtbo` opt-in (not enabled by default), first 640x480 RAW frame captured; quality/calibration/stress open | Experimental: OV5647 MIPI RAW 640x480 verified (camera DTB `7843c8ee...`); camera modules/tools GPL-2.0-only where applicable; overlay not enabled by default; quality/calibration open |
| Watchdog | Verified (reset observed); not integrated into automatic recovery | Not separately validated |
| USB-NCM gadget, serial console | Supported (USB-NCM gadget `192.168.42.1/24`; serial console on `ttyS0`) | Serial console supported (bring-up); USB-NCM not separately reported |
| Thermal, PMIC, GPIO, I2C, SPI, UART | Partially supported | Partially supported |
| USB host/device | Planned / partially supported | Not separately validated |
| Audio, Ethernet | Planned; availability depends on board variant | Not separately validated |
| Boot chain / recovery | Partially supported - `/boot` inventory, backup/verify and restore; no automatic boot fallback | Partially supported - same tooling; no automatic boot fallback |
| Hardware profile detection | Supported | Supported |

See [docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md) for exact test scope,
measurement limits and evidence links; ARM64 details are in
[docs/ARM64-STATUS-20270102.md](docs/ARM64-STATUS-20270102.md).

## Documentation

Full document index: [docs/README.md](docs/README.md).

| Document | Content |
| --- | --- |
| [Installation overview](docs/INSTALLATION.md) | First boot, connection paths, APT setup, C906L heartbeat fix via APT |
| Install guides | [Windows/Linux/macOS installer guide, 6 languages + prompts](docs/INSTALLER-WINDOWS-LINUX-MACOS.md) - [SD card](docs/INSTALL-SD.md) - [eMMC](docs/INSTALL-EMMC.md) - [Existing Debian 13](docs/INSTALL-DEBIAN.md) - [AI assistant prompts](docs/AI-INSTALL-PROMPTS.md) |
| [Repository layout](docs/REPOSITORY-LAYOUT.md) | Single branch `main`: RISC-V sources at the root, ARM64 sources under `arm64/`, release/tag naming, multi-arch APT |
| [ARM64 status 2027-01-02](docs/ARM64-STATUS-20270102.md) | ARM64 release `v0.3.1-arm64`, SD/eMMC board tests, TPU runtime, camera and open items |
| [ARM64 sources](arm64/README.md) | ARM64 install pipeline, camera tools and release assets |
| [8051 sources](8051/README.md) | Stage 1 8051 driver, firmware, tool, tests, docs and packaging (`8051/`); RISC-V and ARM64 board tests PASS, installable from APT `main` (`corbian-8051` 0.2.1), not in image releases |
| [Hardware compatibility matrix](docs/HARDWARE-MATRIX.md) | Verified / supported / experimental / planned components, measurement limits |
| [Release status and manifest](docs/RELEASE-MANIFEST.md) | Published APT versions, built images, validation evidence, open items |
| [Release notes 0.3.1](docs/RELEASE-NOTES-0.3.1.md) | Historical release `v0.3.1` (2027-01-01), validation status and the v0.3.0 locked-root postmortem |
| [Release notes 0.3.0](docs/RELEASE-NOTES-0.3.0.md) | Superseded release `v0.3.0` (2026-12-31); known blocker (locked root) |
| [Release notes 0.2.0](docs/RELEASE-NOTES-0.2.0.md) | Earlier release candidates `v0.2.0-rc1` / `v0.2.0-rc2` and the 2026-12-29 fixes |
| [Architecture](docs/ARCHITECTURE.md) | System components, packaging and boot chain |
| [Update policy](docs/UPDATE-POLICY.md) - [Recovery](docs/RECOVERY.md) | Updates, rollback, stock restore and recovery |
| [Security](docs/SECURITY.md) | Repository signing, login policy, GhostWrite exception, reporting |
| [Camera / ISP / VPU inventory](docs/CAMERA-ISP-VPU.md) - [AIC8800 Bluetooth](docs/AIC8800-BLUETOOTH.md) | Camera inventory/plan and experimental status; AIC8800 Bluetooth status and open items |
| [Roadmap](docs/ROADMAP.md) | Planned work |
| [Licensing](docs/LICENSES.md) - [GPL and third-party sources](docs/GPL-SOURCES.md) - [Branding](assets/branding/README.md) | Licenses, source offer and logo terms |

## News

CorBian news and release announcements are published on the CorBian website
(a project of [CorCor.org](https://corcor.org/)):

- [News index](https://corbian.corcor.org/news/) - also in [Deutsch](https://corbian.corcor.org/de/news/), [Chinese](https://corbian.corcor.org/zh/news/), [French](https://corbian.corcor.org/fr/news/), [Spanish](https://corbian.corcor.org/es/news/), [Russian](https://corbian.corcor.org/ru/news/)
- **CorBian 0.3.1 released - verified SD and eMMC images with Bluetooth, C906L fixes and new diagnostic tools (2027-01-01, historical):**
  [English](https://corbian.corcor.org/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth/) |
  [Deutsch](https://corbian.corcor.org/de/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-de/) |
  [Chinese](https://corbian.corcor.org/zh/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-zh/) |
  [French](https://corbian.corcor.org/fr/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-fr/) |
  [Spanish](https://corbian.corcor.org/es/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-es/) |
  [Russian](https://corbian.corcor.org/ru/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-ru/)
- [CorBian 0.3.1 images for SD card and eMMC: install Debian 13 on the Milk-V Duo S (installation guide)](https://corbian.corcor.org/news/corbian-sd-emmc-images-validated-debian-13-milk-v-duo-s/)

## Continuous integration

The [`repository-checks`](.github/workflows/repo-check.yml) workflow runs on
every push and pull request to `main`: repository and license checks,
mandatory shell test suites and the reproducible base-package check. The
badge above shows the latest result on `main`. `main` is the single branch of
the repository.

## Licensing

Original CorBian components covered by the CorBian Personal Use License 1.1
(CPUL-1.1) are available under a dual licensing model. CPUL-1.1 is
source-available, not OSI open source: it keeps CorBian open for private
individuals, research work and prototype development while protecting the
value of the self-developed technology for production and commercial use.

- **Personal Edition:** free for private, non-commercial use by individuals.
- **Research and Prototype Use:** free and granted automatically (no prior
  approval needed) for natural persons and organizations (including
  universities, research institutions, schools and companies) for
  non-commercial research, teaching, student work, evaluation and the
  development of prototypes and proof-of-concepts.
- **Professional Edition:** separate written license, due when devices, images
  or products with CorBian components are sold, rented or delivered to third
  parties, when the Software or a prototype is operated productively, or for
  any other production or commercial use.

Non-commercial forks, patches and test builds created under Personal Use or
Research and Prototype Use may be published (e.g. on GitHub or for a thesis)
with clear credit to CorBian, this license included and modifications marked.
Commercial resale, redistribution, or re-publication outside Personal or
Research and Prototype Use requires prior written permission.

The CorBian mailbox kernel module (`kernel/mailbox/`) and kernel patches and
configuration are licensed under GPL-2.0-only for Linux kernel compatibility.
The TPU driver (`cv181x_tpu`) is GPL-2.0-or-later. The TPU runtime 1.4.0
(`corbian-tpu-runtime`, derived from Sophgo/Cvitek sources) is GPL-2.0 per
project owner decision; ARM64 camera modules, tools and patches are
GPL-2.0-only where applicable. The AIC8800 firmware is distributed under
vendor terms as documented in its package. Debian packages keep their own
licenses; Debian, Linux, U-Boot, OpenSBI and other third-party components
retain their original licenses. CorBian names and logos are brand assets and
are not covered by CPUL-1.1. See [LICENSE](LICENSE), [NOTICE](NOTICE),
[docs/LICENSES.md](docs/LICENSES.md), [docs/GPL-SOURCES.md](docs/GPL-SOURCES.md)
and [assets/branding/README.md](assets/branding/README.md).

## FAQ

**What is CorBian?**
CorBian is a Debian 13 (Trixie) Linux distribution for the Milk-V Duo S
(Sophgo SG2000). It supports RISC-V 64-bit (T-Head C906 + C906L) and ARM64
(Cortex-A53). It combines the standard Debian 13 userland (`riscv64` or
`arm64`) with Duo S-specific kernel and device tree packages, minimal
initramfs, boot configuration, hardware packages, update and recovery
tooling, validated SD-card and eMMC install images, and a GPG-signed
multi-arch APT repository. CorBian is part of [CorCor.org](https://corcor.org/).

**Where is the current release?**
Two current releases were published on 2027-01-02:
[`v0.4.0`](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0) for
RISC-V (build `0.4.0-candidate-20270102`) and
[`v0.3.1-arm64`](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64)
for ARM64 (build `arm64-full` / Run6). The earlier RISC-V release `v0.3.1`
(2027-01-01, build `final-20261231d`) remains available as a historical
release. The v0.3.0 images must not be used (locked root account).

**Which hardware does CorBian support?**
CorBian is tested and hardware-validated only on the Milk-V Duo S (Sophgo
SG2000, 512 MB RAM) with its RISC-V T-Head C906 + C906L and ARM64
Cortex-A53. Other Sophgo family members (CV1800B, SG2002, SG2000, CV181x;
e.g. Milk-V Duo 64M, Duo 256M) are portability targets and are not
hardware-validated. See the [Hardware matrix](docs/HARDWARE-MATRIX.md) and
[Validation status](#validation-status).

**Does CorBian support ARM64?**
Yes. ARM64 (Cortex-A53) support is integrated in the single branch `main`
under `arm64/` (`arm64/install/`, `arm64/camera/`) and was published on
2027-01-02 as release `v0.3.1-arm64` (SD image, eMMC USB package, build
manifest, `SHA256SUMS`) with Linux 7.3.10 arm64 `7.3.10-corevo-arm64` `1.0.1`.
SD and eMMC images were validated on a Milk-V Duo S on 2027-01-02; see
[docs/ARM64-STATUS-20270102.md](docs/ARM64-STATUS-20270102.md).

**How do I install CorBian on the Milk-V Duo S (SD card or eMMC)?**
RISC-V: download `CorBian-DuoS-riscv64-sd.img.xz` and `SHA256SUMS` from the
[v0.4.0 release](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0)
or `CorBian-DuoS-riscv64-emmc-usb.zip` for eMMC. ARM64: download
`CorBian-DuoS-arm64-sd.img.xz` or `CorBian-DuoS-arm64-emmc-usb.zip` from the
[v0.3.1-arm64 release](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64).
Verify the checksum, write the raw image to the whole microSD card (for
example with `xz -dc` + `dd` on Linux/macOS, balenaEtcher or Raspberry Pi
Imager on Windows), insert the card and connect USB-C power; eMMC images are
flashed with the official Milk-V CviBurn/CviUsbDownload procedure. First
login is `root` / `corcor`; the password is expired and must be changed on
first login. See the [SD guide](docs/INSTALL-SD.md),
[eMMC guide](docs/INSTALL-EMMC.md), the
[6-language installer guide for Windows/Linux/macOS](docs/INSTALLER-WINDOWS-LINUX-MACOS.md)
and the [copy-paste AI prompts](docs/AI-INSTALL-PROMPTS.md). Existing Debian
13 systems can add the signed multi-arch APT repository instead
([Debian guide](docs/INSTALL-DEBIAN.md)).

**What is the difference between CorBian and Armbian?**
CorBian is an independent Debian 13 (Trixie) distribution for the Milk-V Duo
S and is not an Armbian remix: it uses no Armbian package repository, runtime
layer or package feed, builds its userland from pinned official Debian
snapshots, and carries its own kernel and device tree packages, complete
SD/eMMC images, signed APT repository and update/recovery tooling. Kernel work
starts from Linux 7.3.10 plus the Sophgo/Armbian patch set, which remains
GPL-2.0 and is credited in [docs/GPL-SOURCES.md](docs/GPL-SOURCES.md).
Armbian is a separate community distribution with its own images, packages
and support channels.

**Which kernel do the current images boot?**
The v0.4.0 RISC-V images boot the experimental XTheadVector kernel
`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3` (VLEN 128, includes SG2000
camera modules; the kernel Image is byte-identical to `1.0.0~exp2` plus the
camera modules). XTheadVector is experimental: board checks (24/24) and
benchmarks (32/32) passed on 2026-12-27/28, results are load-dependent, and
no general speedup or security assurance is claimed; an independent review
of the experimental GhostWrite exemption is open. The APT repository keeps
`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2` + `1.0.0~exp3` and the
conservative `7.3.10-corevo` `1.0.0` + `1.0.1` in the `experimental`
component with Pin-Priority -10, so APT installs or upgrades them only by
exact version; this APT pin is independent of the kernel already booted by
an image. The ARM64 v0.3.1-arm64 images boot Linux 7.3.10 arm64
`7.3.10-corevo-arm64` `1.0.1` for Cortex-A53 (matching package in
`experimental`). See [docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md).

**Which Debian release does CorBian use?**
CorBian is based on Debian 13 (Trixie), built from pinned official Debian
snapshots, for both `riscv64` and `arm64`.

**What does the APT repository contain?**
The GPG-signed repository at https://corbian.corcor.org/apt/ is multi-arch
(`riscv64` + `arm64`), suite `trixie`, components `main` and `experimental`
(Pin-Priority -10 applies only to APT installs). `main` currently ships
`corbian-repo` 0.1.10, `corbian-platform` 0.1.16 (`riscv64`/`all`) / 0.1.17
(`arm64`), `corbian-bluetooth` 0.1.2, `corbian-c906l` 0.1.3 (`riscv64`),
`corbian-tpu-runtime` 1.4.0 + `corbian-tpu-userspace` 0.1.1 (`arm64`),
`corbian-keyring` 0.1.2, `corbian-firmware-fip` 0.1.2,
`corbian-firmware-aic8800` 0.1.0, `corbian-hw-detect` 0.1.1 and
`corbian-8051` 0.2.1 (`riscv64`/`arm64`, separate Stage 1 package). The
`experimental` component carries `corbian-camera` 0.1.0,
`corbian-camera-diag` 0.1.0, the RISC-V kernel packages
(`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2` + `1.0.0~exp3`,
`7.3.10-corevo` `1.0.0` + `1.0.1`), `corbian-c906l` 0.1.4 (`arm64`) and
`7.3.10-corevo-arm64` `1.0.1` (`arm64`). Keyring fingerprint:
`5ACB75AB65C257A0CBF7B8716DF9DA8B6C860E7F`.

**Is CorBian open source?**
Original CorBian works use CPUL-1.1, a source-available license (not an OSI
open-source license). Linux kernel patches/configuration and the mailbox
module are GPL-2.0-only, the TPU driver is GPL-2.0-or-later, the TPU runtime
1.4.0 is GPL-2.0, ARM64 camera modules/tools are GPL-2.0-only where
applicable, AIC8800 firmware is under vendor terms, and Debian, Linux,
U-Boot, OpenSBI and other third-party components retain their original
licenses. See [docs/LICENSES.md](docs/LICENSES.md).

**What is the Bluetooth status?**
RISC-V v0.4.0: the AIC8800 controller `hci0` is soft-blocked on the very
first boot only; after `rfkill unblock bluetooth` it is UP RUNNING and this
persists across reboot. BLE pairing, audio and SPP are untested. ARM64
v0.3.1-arm64: `wlan0` and `hci0` are UP RUNNING (Wi-Fi not preconfigured);
`corbian-btattach` may need one retry on first boot; BLE pairing and audio
remain open. See [docs/AIC8800-BLUETOOTH.md](docs/AIC8800-BLUETOOTH.md).

**Does CorBian support the camera, ISP or VPU?**
Camera support is experimental and opt-in, not a stable feature. RISC-V
v0.4.0 images install `corbian-camera` 0.1.0 and `corbian-camera-diag` 0.1.0
(experimental APT); the overlay `ov5647-j2.dtbo` is not enabled in
`/boot/corbian.env` by default and a first 640x480 RAW frame was captured.
ARM64 v0.3.1-arm64 verified OV5647 MIPI RAW 640x480 capture (camera DTB
`7843c8ee...`; overlay not enabled by default). Image quality, calibration
and stress tests are open on both architectures. ISP/VPU support beyond this
bring-up is not claimed; [docs/CAMERA-ISP-VPU.md](docs/CAMERA-ISP-VPU.md)
remains an inventory and plan.

**What is the hardware validation status of the current releases?**
Both current releases were validated on a Milk-V Duo S on 2027-01-02: v0.4.0
(RISC-V) SD and eMMC images read back (SHA-256 match) and booted, forced
password change, doctor 17/17 PASS, C906L `ok/running=1`, mailbox-ping
1000/1000 (avg 48.5 us SD / 48.8 us eMMC), WLAN + NTP + `apt-get update`
RC=0, reboot PASS; v0.3.1-arm64 SD and eMMC images read back and booted,
forced password change, doctor 17/17 PASS, 0 failed systemd units, C906L
mailbox v2 1000/1000 (avg 13.8 us), OV5647 RAW 640x480 verified, TPU runtime
1.4.0 runtime-health/INT8 GEMM PASS, AIC8800 `wlan0` + `hci0` UP RUNNING,
`apt-get update` RC=0 after NTP, reboot PASS. The earlier v0.3.1 RISC-V
images were validated on 2027-01-01. Status is updated only from real board
evidence - host or emulated results never count as hardware validation.

**What about the 8051 driver?**
The 8051 driver project is published in this repository under `8051/` (ABI v2
kernel module `corbian-8051.ko` GPL-2.0-only because it uses a GPL-only kernel
symbol; firmware heartbeat-v2 270 B, SHA-256
`9b60a340f6bae4c97d765dfd6a6e53e8ac5e8573bd63e7c4018a811b29469a83`; tool,
firmware and docs CPUL-1.1; host tests 100 PASS / 0 FAIL; no auto-load,
read-only default with `allow_write=0` and `owner_confirmed=0`, explicit
opt-in write path). Both board tests on a Milk-V Duo S completed on 2027-01-02
with PASS:
- RISC-V Round 2 (v0.4.0 SD): preflight fixes accept the reset-default CTRL0
  `0x0520000c` as loadable and write the final profile `0x05200084` masked
  under held reset; with `allow_write=1`/`owner_confirmed=1` the module loaded
  heartbeat-v2 (state loaded, SRAM readback OK), `start` with bootkey ran the
  firmware (state running; 122 coherent samples over 2.5 s: Magic CB51,
  Version 2, Hostkey=Echo=0xC0B18051, State 1, Counter 9->324, Seq 18->648;
  low-byte carry crossings 254->258 and 508->514 observed) and `stop` froze
  counter/seq at 338/676 and held reset; 20/20 repeated start/stop rounds
  PASS, clean `rmmod`, no Call Trace/WARNING/BUG/Oops/panic.
- ARM64 (v0.3.1-arm64 SD): read-only probe flags `0x03cb3ee7`; LOAD OK
  (`CTRL0=0x05200084`, SRAM readback OK); `start` running (229 coherent
  samples over 2.5 s: Counter 6->320, Seq 12->640; low-byte carry crossings
  254->256 and 510->512 observed) and `stop` froze counter/seq at 325/650 and
  held reset; 20/20 repeated rounds PASS, clean `rmmod`, dmesg clean, health
  OK.
Remaining limits: full 32-bit counter wrap is simulator-only (low-byte carry
crossings observed on hardware), and RTC/alarm, SDIO and C906L-mailbox
regression tests are open. The driver is not part of any image release (not
in v0.4.0 or v0.3.1-arm64); source is published on GitHub and packaging is in
`8051/packaging/`. `corbian-8051` 0.2.1 is installable from the signed
multi-arch APT repository (`main`, riscv64 + arm64); default read-only,
write path explicit opt-in. It remains a Stage 1 development component and
is not a supported feature.

**Can I use CorBian for research, teaching or prototypes for free?**
Yes. CPUL-1.1 includes the free Research and Prototype Use, granted
automatically by the license text - no prior approval, registration or written
agreement is needed. It covers natural persons and organizations (including
universities, research institutions, schools, associations and companies) for
non-commercial research, teaching, student work and theses, evaluation,
testing, feasibility studies, and the development, modification and testing of
prototypes and proof-of-concepts (including internal prototyping in companies).

**When do I need the Professional Edition?**
A separate paid written license is required once a device, image or product
with CorBian components is sold, rented or otherwise delivered to third
parties, when the Software or a prototype is operated productively (for example
as a server, gateway or customer service), or for any other production or
commercial use - see [LICENSES/CPUL-1.1.txt](LICENSES/CPUL-1.1.txt).

**May I publish my fork, patches or a test image?**
Yes - non-commercial forks, patches, modified versions and experimental or
test builds (including reproducible test images) created under Personal Use or
Research and Prototype Use may be published (e.g. in a public repository or for
a thesis) provided that CorBian and the CorBian Project are clearly credited,
the CPUL-1.1 license is included, modified files remain under CPUL-1.1 and the
publication stays within Personal Use or Research and Prototype Use. Commercial
resale, redistribution, or re-publication outside these free uses requires
prior written permission.

## Contact

Security reports and GPL source requests: `apt@corcor.org`

**Languages:** [English](README.md) | [Deutsch](README.de.md) | [Chinese](README.zh.md) | [French](README.fr.md) | [Spanish](README.es.md) | [Russian](README.ru.md)
