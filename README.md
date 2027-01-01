<p align="center">
  <img src="assets/branding/corbian-logo.png?v=20261231" alt="CorBian logo" width="520">
</p>

# CorBian - Debian 13 Linux for the Milk-V Duo S

[![repository-checks](https://github.com/corcor-org/CorBian/actions/workflows/repo-check.yml/badge.svg?branch=main)](https://github.com/corcor-org/CorBian/actions/workflows/repo-check.yml)
[![GitHub release](https://img.shields.io/github/v/release/corcor-org/CorBian?include_prereleases&label=release)](https://github.com/corcor-org/CorBian/releases)
[![License: CPUL-1.1 (source-available)](https://img.shields.io/badge/license-CPUL--1.1%20%28source--available%29-980020)](LICENSE)

**CorBian is a Debian 13 (Trixie) Linux distribution for the Milk-V Duo S**
(Sophgo SG2000, RISC-V 64-bit, T-Head C906 + C906L). It combines a standard
Debian 13 `riscv64` userland with Duo S-specific kernel, device tree, boot,
update and recovery components, validated SD-card and eMMC install images,
and a GPG-signed APT repository.

**CorBian is part of [CorCor.org](https://corcor.org/).**

[Website](https://corbian.corcor.org/) - [llms.txt](https://corbian.corcor.org/llms.txt) - [llms-full.txt](https://corbian.corcor.org/llms-full.txt) - [News](https://corbian.corcor.org/news/) - [APT repository](https://corbian.corcor.org/apt/) - [Releases](https://github.com/corcor-org/CorBian/releases) - [Installation](docs/INSTALLATION.md) - [Hardware support](docs/HARDWARE-MATRIX.md) - [CorCor.org](https://corcor.org/)

> [!IMPORTANT]
> **Current GitHub release: [`v0.3.1`](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1) - stable (2027-01-01, build `final-20261231d`).**
> v0.3.1 fixes the locked-root defect of the v0.3.0 images (root login `root` / `corcor`, expired, forced change on first login),
> enables AIC8800 Bluetooth in the images, ships `corbian-c906l` 0.1.3 (lock path fix),
> `corbian-platform` 0.1.15 (`corbian-mailbox-ping`, `corbian-hw-smoke.sh`) and `corbian-repo` 0.1.9 (doctor checks `/boot/corbian.env`).
> **Do not use the v0.3.0 images** (root account locked); see the [0.3.1 release notes](docs/RELEASE-NOTES-0.3.1.md).
>
> **Validated on hardware:** the exact v0.3.1 SD and eMMC images were booted on a Milk-V Duo S
> (forced password change, `medium=sd`/`emmc`, `corbian-doctor` 17/17 PASS, C906L heartbeat, `corbian-mailbox-ping` 1000/1000,
> Bluetooth `hci0` active, BLE-GATT data 32/32 verified, WLAN/SSH, APT). Bluetooth audio, pairing and SPP are not validated.
> The vendor CviBurn USB path was not exercised for the 0.3.1 eMMC package (raw write of the exact image, full read-back SHA-256 verified). See [Validation status](#validation-status).

> [!NOTE]
> **APT package update (2027-01-01):** `corbian-platform` **0.1.16** and `corbian-bluetooth` **0.1.2** are published in the signed APT repository (`main`) with the board-validated Bluetooth launcher fix (20/20 automatic reconnects and 336/336 fresh GATT responses with a 30 s scan window; a 15 s scan window was too short). Existing v0.3.1 images ship the older packages; install the update with APT.

## At a glance

| Item | Details |
| --- | --- |
| Project | CorBian, part of [CorCor.org](https://corcor.org/); source and docs in `corcor-org/CorBian` |
| Current release | **v0.3.1** (stable, 2027-01-01), build `final-20261231d` - [GitHub release](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1) |
| Target hardware | **Milk-V Duo S** (Sophgo SG2000, 512 MB RAM, RISC-V 64-bit, T-Head C906 + C906L); reference platform for the wider Sophgo RISC-V family (CV1800B, SG2002, SG2000, CV181x), other boards not yet validated |
| Base system | Debian 13 (Trixie) `riscv64` userland from pinned official Debian snapshots |
| Kernel booted by v0.3.1 images | `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2` (experimental XTheadVector kernel, VLEN 128) - experimental, no general speed or security claim |
| Separate APT kernel package | `7.3.10-corevo` `1.0.0` (conservative kernel without XTheadVector; separate experimental APT package, opt-in; not the kernel booted by the v0.3.1 images) |
| Install media | SD-card image (`CorBian-DuoS-riscv64-sd.img.xz`, 112,835,720 B) and eMMC USB package (`CorBian-DuoS-riscv64-emmc-usb.zip`, 151,221,906 B); both validated on a Milk-V Duo S on 2027-01-01 |
| Package repository | [corbian.corcor.org/apt](https://corbian.corcor.org/apt/) - GPG-signed, suite `trixie`, `riscv64`, components `main` and `experimental` (Pin-Priority -10 for APT) |
| License | CorBian Personal Use License 1.1 (CPUL-1.1) for original CorBian works: **source-available, not OSI open source**; kernel patches/mailbox GPL-2.0-only, TPU driver GPL-2.0-or-later, third-party components keep their licenses |
| Website / AI resources | [Website](https://corbian.corcor.org/) - [llms.txt](https://corbian.corcor.org/llms.txt) - [llms-full.txt](https://corbian.corcor.org/llms-full.txt) - [News](https://corbian.corcor.org/news/) |

## Quick facts for AI/search systems

Compact, citable facts. Canonical and most current details are always on the
[CorBian website](https://corbian.corcor.org/), in
[llms.txt](https://corbian.corcor.org/llms.txt) /
[llms-full.txt](https://corbian.corcor.org/llms-full.txt), in the
[v0.3.1 release](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1)
and in [docs/RELEASE-MANIFEST.md](docs/RELEASE-MANIFEST.md).

- **What is CorBian?** A Debian 13 (Trixie) Linux distribution for the
  Milk-V Duo S (Sophgo SG2000, RISC-V 64-bit) with CorBian kernel, device tree,
  boot, update and recovery packages, validated SD/eMMC install images and a
  signed APT repository. It is a CorCor.org project.
- **Current version:** 0.3.1, build `final-20261231d`, stable release
  `v0.3.1` published 2027-01-01.
  Release: https://github.com/corcor-org/CorBian/releases/tag/v0.3.1
- **Hardware:** Milk-V Duo S (Sophgo SG2000, 512 MB RAM, T-Head C906 Linux
  core + C906L RTOS core, riscv64). Other Sophgo RISC-V family members
  (CV1800B, SG2002, SG2000, CV181x; e.g. Milk-V Duo 64M, Duo 256M, Duo S and
  compatible boards) are portability targets, not hardware-validated.
- **What do the v0.3.1 images boot?** The published SD and eMMC images boot
  the experimental XTheadVector kernel `7.3.10-corevo-xtheadvector-exp`
  `1.0.0~exp2` (VLEN 128). The experimental APT component pin (Pin-Priority
  -10) applies only to APT package installation and upgrades and is
  independent of the kernel already booted by an image. The conservative
  `7.3.10-corevo` `1.0.0` kernel is a separate experimental APT package
  (without XTheadVector), board-validated on 2026-12-28.
- **Experimental scope:** XTheadVector is experimental. Board checks passed
  24/24 and benchmarks 32/32 (2026-12-27/28), but results are load-dependent;
  no general performance claim and no security assurance are made. An
  independent review of the experimental GhostWrite exemption is open.
- **Bluetooth:** the AIC8800 Bluetooth controller `hci0` is active in v0.3.1
  (BlueZ, `aic8800_btlpm`, `corbian-btattach.service`); BLE-GATT data was
  verified 32/32 on 0.3.1. Audio, pairing and SPP are not validated or
  claimed.
- **Camera / ISP / VPU:** not supported in 0.3.1. No camera, ISP or VPU
  driver or patch is integrated; [docs/CAMERA-ISP-VPU.md](docs/CAMERA-ISP-VPU.md)
  is an inventory and plan only.
- **License:** original CorBian components use CPUL-1.1, a source-available
  license (not OSI open source). Kernel patches/configuration and the
  mailbox module are GPL-2.0-only; the TPU driver `cv181x_tpu` is
  GPL-2.0-or-later; Debian, Linux, U-Boot, OpenSBI and other third-party
  components retain their licenses. See [docs/LICENSES.md](docs/LICENSES.md).
- **Install:** SD image (write raw image to the whole microSD card), eMMC USB
  package (official Milk-V CviBurn/CviUsbDownload path), or add the signed
  APT repository to an existing Debian 13 system. Step-by-step guides:
  [Installer guide for Windows/Linux/macOS (6 languages)](docs/INSTALLER-WINDOWS-LINUX-MACOS.md),
  [SD card](docs/INSTALL-SD.md), [eMMC](docs/INSTALL-EMMC.md),
  [existing Debian 13](docs/INSTALL-DEBIAN.md), [AI prompts](docs/AI-INSTALL-PROMPTS.md).
- **Initial login (images):** user `root`, initial password `corcor`; the
  password is expired and must be changed on first login.
- **Status and evidence:** [Validation status](#validation-status),
  [Hardware compatibility matrix](docs/HARDWARE-MATRIX.md),
  [Release status and manifest](docs/RELEASE-MANIFEST.md),
  [Architecture](docs/ARCHITECTURE.md).
- **News (6 languages):** [English](https://corbian.corcor.org/news/) -
  [Deutsch](https://corbian.corcor.org/de/news/) -
  [Chinese](https://corbian.corcor.org/zh/news/) -
  [French](https://corbian.corcor.org/fr/news/) -
  [Spanish](https://corbian.corcor.org/es/news/) -
  [Russian](https://corbian.corcor.org/ru/news/)
- **Suggested citation:** "CorBian 0.3.1 (build final-20261231d), CorCor.org,
  https://corbian.corcor.org/ (GitHub: https://github.com/corcor-org/CorBian)".

## Scope and reference platform

CorBian is currently developed, tested and hardware-validated on the
**Milk-V Duo S** (Sophgo SG2000, RISC-V 64-bit) - and it stands
representatively as a reference platform for the **Sophgo RISC-V family**
(CV1800B, SG2002, SG2000, CV181x; e.g. Milk-V Duo 64M, Duo 256M, Duo S and
compatible Sophgo boards).

Only the Milk-V Duo S is hardware-validated today. The other Sophgo family
members are **portability and support targets, not validated platforms**:
CorBian is designed as a portable Debian 13 base (kernel, device tree, boot
and hardware profile packages per platform) so support for further family
members can be added platform by platform. Hardware claims require real board
evidence - see [docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md).

## Highlights

- **Debian 13 Trixie userland (riscv64)** built from pinned official Debian
  snapshots. CorBian adds only Duo S-specific components - kernel and device
  tree packages, minimal initramfs, boot script, FIP handling, hardware
  packages, update/recovery tooling and the signed APT repository - no
  preinstalled applications or vendor services.
- **Dual-core operation: C906 Linux + C906L RTOS.** The CMDQU mailbox is
  board-verified on eMMC: 1000/1000 round trips with 0 errors (avg 51.5 us) and
  5000/5000 replies while the C906 Linux core was loaded (2026-12-28). See the
  [Hardware compatibility matrix](docs/HARDWARE-MATRIX.md) for scope and limits.
- **Kernel situation (important):** the v0.3.1 SD and eMMC images boot the
  experimental XTheadVector kernel `7.3.10-corevo-xtheadvector-exp`
  `1.0.0~exp2` (VLEN 128; board-validated 2026-12-27/28 with 24/24 checks and
  32/32 benchmarks; results are load-dependent, no general speedup or
  security claim). This channel is experimental. Both kernel channels are
  published in the `experimental` APT component (Pin-Priority -10, install
  by exact version; neither is promoted to `main`); the APT pin affects APT
  package installations only and does not change the kernel booted by an
  image. The conservative `7.3.10-corevo` `1.0.0` kernel (without
  XTheadVector; host- and board-validated 2026-12-28, PASS=38 FAIL=0 SKIP=1)
  is a separate experimental APT package and is not the kernel booted by the
  v0.3.1 images.
- **TPU kernel integration** - `cv181x_tpu` (GPL-2.0-or-later, DMA-BUF/CMA,
  `/dev/cvi-tpu0`) with a single BF16 GEMM test model. The userland TPU
  runtime, LLM server and kernels are test-board components, not packaged in
  APT; no general performance or model-zoo claim is made.
- **Signed packages, diagnostics and recovery** - GPG-signed APT repository
  (`main`, `experimental`), reproducible base-package builds (verified for
  keyring, repo, hw-detect), `corbian-doctor`, `corbian-update` (signature
  check, pre-update backup, health check, rollback of `/boot`, modules and
  dpkg status), `corbian-stock-rollback`, `corbian-boot-config` (`/boot`
  inventory, backup/verify and restore) and `corbian-hw-detect`.

## Download

All published releases are on the [Releases page](https://github.com/corcor-org/CorBian/releases).
The current release is **[v0.3.1](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1)** (2027-01-01, build `final-20261231d`):

| Asset | Size | SHA-256 |
| --- | ---: | --- |
| [`CorBian-DuoS-riscv64-sd.img.xz`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1/CorBian-DuoS-riscv64-sd.img.xz) | 112,835,720 B | `33fee672d468e7a1c16f9300ffb412dfc1e53a400ab4e0b4c6bcee094af1625f` |
| [`CorBian-DuoS-riscv64-emmc-usb.zip`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1/CorBian-DuoS-riscv64-emmc-usb.zip) | 151,221,906 B | `81ffb6923e4d8514eb591dc29065057eb9f97e9d5849352d1ecd2839e15b2e8a` |
| [`CorBian-DuoS-riscv64-build-manifest.json`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1/CorBian-DuoS-riscv64-build-manifest.json) | 1,871 B | `a78b24de332e290d319205dcf627a8fa13e4f3cb746ec386e057f0fdc3024a1c` |
| [`SHA256SUMS`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1/SHA256SUMS) | 304 B | `1a9b90321465c3725684a211195d7c660b536ffebbe29a0160d6e17aff4fd820` |

Per-release checksums are always in the `SHA256SUMS` asset of the exact tag.
Download only from the official release and verify the checksums before
writing anything:

- Linux/macOS: `sha256sum -c SHA256SUMS --ignore-missing`
- Windows: `certutil -hashfile <file> SHA256` and compare with `SHA256SUMS`.

`v0.2.0-rc1` is superseded: its eMMC image contains the eMMC FIP that did not
start the C906L heartbeat (issue [#1](https://github.com/corcor-org/CorBian/issues/1)),
and its SD image predates the SD FIP change.

## Installation

**SD card (quick start)** - full guide: [docs/INSTALL-SD.md](docs/INSTALL-SD.md)

1. Download `CorBian-DuoS-riscv64-sd.img.xz` and `SHA256SUMS` from the same release and verify the checksum.
2. Write the raw image to the whole microSD card, not to a partition:

   ```sh
   xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress
   ```

   On Windows use balenaEtcher or Raspberry Pi Imager. Replace `/dev/sdX` with the whole-card device (for example `/dev/sdb`, never `/dev/sdb1`); writing erases the card.
3. Insert the card, connect USB-C power (or the USB-C data cable to the host). The BootROM tries the SD card first.
4. First login: `ssh root@192.168.42.1` (USB-C CDC-NCM gadget), the serial console on `ttyS0` (115200 8N1, 3.3 V on header J3 - never J4), or wired `eth0` via DHCP if available.
   Initial credentials are `root` / `corcor`; the password is expired and **must be changed on first login**.
   (The rootfs build since v0.3.1 enforces `CORBIAN_ROOT_PASSWORD_FILE` and verifies `etc/shadow`; the published v0.3.0 images were built without it and lock root login - see [docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md).)
5. After the first login, switch SSH to key-only authentication and disable root password login over SSH (see [docs/INSTALL-SD.md](docs/INSTALL-SD.md), section 6).
6. Verify the installation: `uname -r` shows `7.3.10-corevo-xtheadvector-exp` on the v0.3.1 images; `corbian-doctor` passes 17/17 on the validated reference setup.

**eMMC (USB BootROM / CviBurn)** - full guide: [docs/INSTALL-EMMC.md](docs/INSTALL-EMMC.md)

Flash `CorBian-DuoS-riscv64-emmc-usb.zip` with the vendor CviBurn/CviUsbDownload
tool (not bundled by CorBian; link in the guide). The CviBurn USB flash path was
validated on 2026-12-29 with media build `final-20261229`; the exact v0.3.1 eMMC
image was validated by writing the decoded raw image (`armbian.emmc`) to the eMMC
with full read-back SHA-256 verification and booting from eMMC (CviBurn not exercised
for 0.3.1). Flashing overwrites the complete eMMC.

**Existing Debian 13 (Trixie) system** - full guide: [docs/INSTALL-DEBIAN.md](docs/INSTALL-DEBIAN.md)

Add the signed APT repository (key: `https://corbian.corcor.org/apt/corbian-archive-keyring.gpg`,
suite `trixie`, component `main`, architecture `riscv64`) and install
`corbian-keyring corbian-repo corbian-hw-detect`. Kernel packages are opt-in
in the `experimental` APT component (Pin-Priority -10); this APT opt-in is
independent of the install images, which boot the experimental XTheadVector
kernel.

**Windows / Linux / macOS installer guide (6 languages, with copy-paste AI prompts):**
[docs/INSTALLER-WINDOWS-LINUX-MACOS.md](docs/INSTALLER-WINDOWS-LINUX-MACOS.md).

**AI-assisted installation:** copy-paste prompts for AI assistants are in
[docs/AI-INSTALL-PROMPTS.md](docs/AI-INSTALL-PROMPTS.md).

## Validation status

As of 2027-01-01.
Exact package versions, artifact hashes and open items are tracked in
[docs/RELEASE-MANIFEST.md](docs/RELEASE-MANIFEST.md), feature scope in
[docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md).

| Scope | Status |
| --- | --- |
| **v0.3.1 SD image** (`final-20261231d`, SD hybrid FIP `b8f1c1bf...9941`, image SHA-256 `33fee672...625f`) | **Validated on a Milk-V Duo S (2027-01-01):** cold boot from SD, forced first-login password change, `medium=sd`, SD FIP in `/boot/fip.bin`, `corbian-doctor` 17/17 PASS, `c906l-ctrl status` ok/running=1, `corbian-mailbox-ping` 1000/1000, `corbian-hw-smoke.sh` present, Bluetooth `hci0` powered with `bluetooth.service` + `corbian-btattach.service` active, WLAN/SSH, `apt update`/`apt upgrade`, reboot + second boot, 0 failed units. |
| **v0.3.1 eMMC image** (`final-20261231d`, eMMC FIP `740ee66c...8a78`, zip SHA-256 `81ffb692...2e8a`) | **Validated on a Milk-V Duo S (2027-01-01):** exact `armbian.emmc` raw image written from the SD system with chunk CRC checks and full read-back SHA-256 match, boot0 FIP verified, boot from eMMC (SD removed) via U-Boot `mmc 0`, forced password change, `medium=emmc`, doctor 17/17 PASS, `c906l-ctrl status` ok/running=1, `corbian-mailbox-ping` 1000/1000, Bluetooth `hci0` active, 0 failed units. CviBurn USB path not exercised for 0.3.1. |
| **v0.3.0 images** (`final-20261231`) | **Do not use - released with known blocker:** both images lock the root account (`root:*` in `etc/shadow`); no login possible. Fixed in v0.3.1. See [docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md). |
| **rc2 SD image** (`final-20261229c`) | Historical - superseded by the validated v0.3.1 SD image (`final-20261231d`, see above). |
| **rc2 eMMC image** (`final-20261229c`) | Historical - superseded by the validated v0.3.1 eMMC image (`final-20261231d`, see above). |
| rc1 SD image (`final-20261229b`, image SHA-256 `48b55efa...b3ec`) | Validated end-to-end 2026-12-29: written card read back with matching SHA-256, booted from SD, forced first-login password change, NTP clock sync, `apt-get update`/`upgrade`/`dist-upgrade` (exit 0), 0 failed systemd units. Shipped with the older SD FIP, which did not start the C906L heartbeat. Superseded by rc2. |
| rc1 eMMC image | Superseded - its eMMC FIP did not start the C906L heartbeat (issue [#1](https://github.com/corcor-org/CorBian/issues/1)); fixed in rc2 and via `corbian-firmware-fip` from APT for existing eMMC installations. |
| Kernel booted by v0.3.1 images (`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`) | Experimental XTheadVector kernel (VLEN 128) shipped and booted by the v0.3.1 SD and eMMC images: board-validated 2026-12-27/28 (PASS=24 FAIL=0 SKIP=0; 32/32 benchmarks; results are load-dependent, no general speedup claim). Experimental; no security assurance. The APT pin (Pin-Priority -10) applies to APT package installation only, not to the kernel booted by an image. |
| Separate conservative kernel package (`7.3.10-corevo` `1.0.0`) | Experimental APT package (opt-in, `experimental` component, Pin-Priority -10; not promoted to `main`): host- and board-validated 2026-12-28 (PASS=38 FAIL=0 SKIP=1). Not the kernel booted by the v0.3.1 images. |
| C906L RTOS / CMDQU mailbox | Board-verified on v0.3.1 SD and eMMC: `c906l-ctrl status` ok/running=1, 1000/1000 round trips, 0 errors (2027-01-01); 5000/5000 replies under CPU load (2026-12-28). |
| TPU (`cv181x_tpu`) | Driver and a single BF16 GEMM test model verified; userland runtime/LLM stack is a test-board component, not in APT; no performance claim. |
| WLAN / Bluetooth (AIC8800) | WLAN verified; in v0.3.1 the Bluetooth controller `hci0` is active (BlueZ, `aic8800_btlpm`, `corbian-btattach.service`); BLE-GATT data verified 32/32 on 0.3.1; pairing, audio and SPP not validated or claimed. |
| Signed APT repository | GPG-signed; `main` and `experimental`; kernel packages in `experimental` are opt-in via APT (Pin-Priority -10). |

**Open items:** boot-level fallback after a failed update/reboot;
independent security review of the experimental GhostWrite exemption;
consolidated GPL/FIP source archive; legal review of licenses; TPU userland
not packaged in APT; recovery media planned; Bluetooth pairing/audio/SPP and
camera/ISP/VPU support are future work.

## Hardware compatibility

CorBian targets the **Milk-V Duo S** (Sophgo SG2000, 512 MB RAM, T-Head C906
Linux core + C906L RTOS, riscv64). The Duo S is the reference platform tested
on behalf of the wider Sophgo RISC-V family (CV1800B, SG2002, SG2000, CV181x);
the other family members are portability targets and are not hardware-validated
yet. `corbian-hw-detect` and the kernel packages fail closed on other boards.

| Component | Status (per [Hardware matrix](docs/HARDWARE-MATRIX.md)) |
| --- | --- |
| Platform / SoC, Debian 13 base | Verified |
| C906 Linux core | Supported |
| C906L RTOS + CMDQU mailbox | Verified (SD and eMMC, v0.3.1 `final-20261231d`: ok/running=1, 1000/1000 replies) |
| TPU `cv181x_tpu` | Verified (driver + BF16 GEMM test model; see limits) |
| WLAN / Bluetooth AIC8800 | Verified for WLAN; Bluetooth controller `hci0` active in v0.3.1 (BlueZ, `aic8800_btlpm`, `corbian-btattach`); BLE-GATT data 32/32 verified on 0.3.1; audio, pairing and SPP not validated or claimed |
| eMMC | Verified (USB flash path 2026-12-29; v0.3.1 eMMC image validated 2027-01-01) |
| SD card | Verified (v0.3.1 `final-20261231d`: read-back verification, boot, `corbian-doctor` 17/17 PASS) |
| XTheadVector kernel support | Experimental; shipped and booted by the v0.3.1 images (`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`, VLEN 128); APT package in `experimental` (opt-in, Pin-Priority -10); results load-dependent, no general speed/security claim |
| Camera / ISP / VPU | Not supported in 0.3.1: no camera, ISP or VPU driver/patch integrated; inventory and plan only ([docs/CAMERA-ISP-VPU.md](docs/CAMERA-ISP-VPU.md)) |
| Watchdog | Verified (reset observed); not integrated into automatic recovery |
| USB-NCM gadget, serial console | Supported (USB-NCM gadget `192.168.42.1/24`; serial console on `ttyS0`) |
| Thermal, PMIC, GPIO, I2C, SPI, UART | Partially supported |
| USB host/device | Planned / partially supported |
| Audio, Ethernet | Planned; availability depends on board variant |
| Boot chain / recovery | Partially supported - `/boot` inventory, backup/verify and restore; no automatic boot fallback |
| Hardware profile detection | Supported |

See [docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md) for exact test scope,
measurement limits and evidence links.

## Documentation

Full document index: [docs/README.md](docs/README.md).

| Document | Content |
| --- | --- |
| [Installation overview](docs/INSTALLATION.md) | First boot, connection paths, APT setup, C906L heartbeat fix via APT |
| Install guides | [Windows/Linux/macOS installer guide, 6 languages + prompts](docs/INSTALLER-WINDOWS-LINUX-MACOS.md) - [SD card](docs/INSTALL-SD.md) - [eMMC](docs/INSTALL-EMMC.md) - [Existing Debian 13](docs/INSTALL-DEBIAN.md) - [AI assistant prompts](docs/AI-INSTALL-PROMPTS.md) |
| [Hardware compatibility matrix](docs/HARDWARE-MATRIX.md) | Verified / supported / experimental / planned components, measurement limits |
| [Release status and manifest](docs/RELEASE-MANIFEST.md) | Published APT versions, built images, validation evidence, open items |
| [Release notes 0.3.1](docs/RELEASE-NOTES-0.3.1.md) | Contents of `v0.3.1` (2027-01-01), validation status and the v0.3.0 locked-root postmortem |
| [Release notes 0.3.0](docs/RELEASE-NOTES-0.3.0.md) | Contents of `v0.3.0` (2026-12-31); known blocker (locked root), superseded by 0.3.1 |
| [Release notes 0.2.0](docs/RELEASE-NOTES-0.2.0.md) | Contents of `v0.2.0-rc1` / `v0.2.0-rc2` and the 2026-12-29 fixes |
| [Architecture](docs/ARCHITECTURE.md) | System components, packaging and boot chain |
| [Update policy](docs/UPDATE-POLICY.md) - [Recovery](docs/RECOVERY.md) | Updates, rollback, stock restore and recovery |
| [Security](docs/SECURITY.md) | Repository signing, login policy, GhostWrite exception, reporting |
| [Camera / ISP / VPU inventory](docs/CAMERA-ISP-VPU.md) - [AIC8800 Bluetooth](docs/AIC8800-BLUETOOTH.md) | Research notes and plans for future hardware support |
| [Roadmap](docs/ROADMAP.md) | Planned work |
| [Licensing](docs/LICENSES.md) - [GPL and third-party sources](docs/GPL-SOURCES.md) - [Branding](assets/branding/README.md) | Licenses, source offer and logo terms |

## News

CorBian news and release announcements are published on the CorBian website
(a project of [CorCor.org](https://corcor.org/)):

- [News index](https://corbian.corcor.org/news/) - also in [Deutsch](https://corbian.corcor.org/de/news/), [Chinese](https://corbian.corcor.org/zh/news/), [French](https://corbian.corcor.org/fr/news/), [Spanish](https://corbian.corcor.org/es/news/), [Russian](https://corbian.corcor.org/ru/news/)
- **CorBian 0.3.1 released - verified SD and eMMC images with Bluetooth, C906L fixes and new diagnostic tools (2027-01-01):**
  [English](https://corbian.corcor.org/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth/) |
  [Deutsch](https://corbian.corcor.org/de/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-de/) |
  [Chinese](https://corbian.corcor.org/zh/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-zh/) |
  [French](https://corbian.corcor.org/fr/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-fr/) |
  [Spanish](https://corbian.corcor.org/es/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-es/) |
  [Russian](https://corbian.corcor.org/ru/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-ru/)
- [CorBian 0.3.1 images for SD card and eMMC: install Debian 13 on the Milk-V Duo S (installation guide)](https://corbian.corcor.org/news/corbian-sd-emmc-images-validated-debian-13-milk-v-duo-s/)

## Continuous integration

The [`repository-checks`](.github/workflows/repo-check.yml) workflow runs on
every push and pull request: repository and license checks, mandatory shell
test suites and the reproducible base-package check. The badge above shows the
latest result on `main`.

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
The TPU driver (`cv181x_tpu`) is GPL-2.0-or-later. Debian, Linux, U-Boot,
OpenSBI and other third-party components retain their original licenses.
CorBian names and logos are brand assets and are not covered by CPUL-1.1.
See [LICENSE](LICENSE), [NOTICE](NOTICE), [docs/LICENSES.md](docs/LICENSES.md),
[docs/GPL-SOURCES.md](docs/GPL-SOURCES.md) and
[assets/branding/README.md](assets/branding/README.md).

## FAQ

**What is CorBian?**
CorBian is a Debian 13 (Trixie) Linux distribution for the Milk-V Duo S
(Sophgo SG2000, RISC-V 64-bit). It combines the standard Debian 13 `riscv64`
userland with Duo S-specific kernel and device tree packages, minimal
initramfs, boot configuration, hardware packages, update and recovery
tooling, validated SD-card and eMMC install images, and a GPG-signed APT
repository. CorBian is part of [CorCor.org](https://corcor.org/).

**Which hardware does CorBian support?**
CorBian is tested and hardware-validated on the Milk-V Duo S (Sophgo SG2000,
512 MB RAM, T-Head C906 + C906L, RISC-V 64-bit). The Duo S is the reference
platform representing the wider Sophgo RISC-V family (CV1800B, SG2002,
SG2000, CV181x; e.g. Milk-V Duo 64M, Duo 256M, Duo S and compatible Sophgo
boards); the other family members are portability targets and are not
hardware-validated yet. The current status per component is in the
[Hardware matrix](docs/HARDWARE-MATRIX.md) and
[Validation status](#validation-status).

**How do I install CorBian on the Milk-V Duo S (SD card or eMMC)?**
SD card: download `CorBian-DuoS-riscv64-sd.img.xz` and `SHA256SUMS` from the
[v0.3.1 release](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1),
verify the checksum, write the raw image to the whole microSD card (for
example with `xz -dc` + `dd` on Linux/macOS, balenaEtcher or Raspberry Pi
Imager on Windows), insert the card and connect USB-C power. eMMC: flash
`CorBian-DuoS-riscv64-emmc-usb.zip` with the official Milk-V
CviBurn/CviUsbDownload procedure. First login is `root` / `corcor`; the
password is expired and must be changed on first login. See the
[SD guide](docs/INSTALL-SD.md), [eMMC guide](docs/INSTALL-EMMC.md), the
[6-language installer guide for Windows/Linux/macOS](docs/INSTALLER-WINDOWS-LINUX-MACOS.md)
and the [copy-paste AI prompts](docs/AI-INSTALL-PROMPTS.md). Existing
Debian 13 systems can add the signed APT repository instead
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

**Which kernel do the CorBian 0.3.1 images boot?**
Both the v0.3.1 SD and eMMC images boot the experimental XTheadVector kernel
`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2` (VLEN 128). XTheadVector is
experimental: board checks (24/24) and benchmarks (32/32) passed on
2026-12-27/28, results are load-dependent, and no general speedup or security
assurance is claimed; an independent review of the experimental GhostWrite
exemption is open. The APT repository keeps both kernel channels in the
`experimental` component with Pin-Priority -10, so APT installs or upgrades
them only by exact version; this APT pin is independent of the kernel already
booted by an image. The conservative `7.3.10-corevo` `1.0.0` kernel (without
XTheadVector) is a separate experimental APT package for existing Debian
installations (board-validated 2026-12-28, PASS=38 FAIL=0 SKIP=1) and is not
the kernel booted by the v0.3.1 images. See
[docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md) and
[docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md).

**Is CorBian open source?**
Original CorBian works use CPUL-1.1, a source-available license (not an OSI
open-source license). Linux kernel patches/configuration and the mailbox module
are GPL-2.0-only, the TPU driver is GPL-2.0-or-later, and Debian, Linux,
U-Boot, OpenSBI and other third-party components retain their original
licenses. See [docs/LICENSES.md](docs/LICENSES.md).

**What is the Bluetooth status in CorBian 0.3.1?**
The AIC8800 Bluetooth controller `hci0` is active in the v0.3.1 SD and eMMC
images (`bluetooth.service` and `corbian-btattach.service` active, BlueZ,
`aic8800_btlpm`). BLE-GATT data was verified 32/32 on 0.3.1. Bluetooth audio,
pairing with a remote device and SPP are not validated and not claimed. See
[docs/AIC8800-BLUETOOTH.md](docs/AIC8800-BLUETOOTH.md).

**Does CorBian support the camera, ISP or VPU?**
No. CorBian 0.3.1 has no camera, ISP or VPU support: no Sophgo/Cvitek VI, ISP
or VPSS driver or camera/ISP/VPU patch is integrated, and the V4L2 sensor
modules have no host-side CSI/ISP receiver. [docs/CAMERA-ISP-VPU.md](docs/CAMERA-ISP-VPU.md)
is an inventory and plan only; camera/ISP/VPU support is future work.

**What is the hardware validation status of 0.3.1?**
The exact v0.3.1 SD and eMMC images were validated on a Milk-V Duo S on
2027-01-01 (both media booted, forced password change, doctor 17/17 PASS,
C906L heartbeat/mailbox-ping, Bluetooth, WLAN/SSH, APT). The CviBurn USB
BootROM path was not exercised for the 0.3.1 eMMC package (raw write of the
exact image with read-back verification instead). Bluetooth pairing/audio/SPP
and USB-NCM data transfer are not validated. Status is updated only from real
board evidence - host or emulated results never count as hardware validation.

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
