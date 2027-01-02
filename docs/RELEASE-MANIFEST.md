# CorBian - Release Status and Manifest

As of 2027-01-02. This page separates **what is published in the public APT
repository**, **what is published as GitHub release assets**, **what is
validated on hardware**, and **what remains open**.

## 0. Current state (2027-01-02)

**Current public releases (both published 2027-01-02):**

- **v0.4.0 - RISC-V (`riscv64`)**, build `0.4.0-candidate-20270102`:
  https://github.com/corcor-org/CorBian/releases/tag/v0.4.0
  - Kernel: `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3` (VLEN 128,
    experimental channel; includes SG2000 camera modules; Image
    byte-identical to `1.0.0~exp2` plus camera modules).
  - `CorBian-DuoS-riscv64-sd.img.xz` - 113,041,328 B - SHA-256
    `2ee8655ffb693a1c8c6d280a3c9582a954f9710661f24ad9290bcce919ec7d6d`
  - `CorBian-DuoS-riscv64-emmc-usb.zip` - 151,601,765 B - SHA-256
    `cd9243c0700313306261cefb97f907777e9d35137c3b1042a76d51f49a4640f2`
  - `CorBian-DuoS-riscv64-build-manifest.json` - 1,880 B - SHA-256
    `4dcb8bb07210504222276f86908d9207874897168496b0ac60dd1cfe881736ed`
  - `SHA256SUMS` - 304 B - SHA-256
    `8c68412ac65b06c800ef4a7fe1fcc5f0686ae4577448fb6043f8b9cc654505e8`
  - Board validation 2027-01-02 (Milk-V Duo S): SD + eMMC read-back verified
    and booted; forced root password change; `corbian-doctor` 17/17 PASS;
    C906L `ok/running=1`; `corbian-mailbox-ping` 1000/1000 (avg 48.5 us SD /
    48.8 us eMMC); WLAN + NTP + `apt-get update` RC=0; reboot PASS.
  - Camera (experimental): `corbian-camera` 0.1.0 + `corbian-camera-diag`
    0.1.0 installed; overlay `ov5647-j2.dtbo` opt-in (not enabled in
    `/boot/corbian.env` by default); first 640x480 RAW frame captured;
    quality/calibration/stress tests open.
  - Limits: OS string still reports `0.3.1`; no Wi-Fi configuration
    preinstalled; clock stale (NTP before `apt-get update`); Bluetooth
    `hci0` soft-blocked on very first boot only (`rfkill unblock bluetooth`
    -> UP RUNNING, persists across reboot); BLE pairing/audio/SPP untested.
- **v0.3.1-arm64 - ARM64 (`arm64`)**, build `arm64-full` (Run6):
  https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64
  - Kernel: Linux 7.3.10 arm64 `7.3.10-corevo-arm64` `1.0.1` (Cortex-A53).
  - `CorBian-DuoS-arm64-sd.img.xz` - 97,005,748 B - SHA-256
    `b9be45dffe0353e9cabdb4fda8bb252e14a69147ef8fc17c47026fc77d2f5c1d`
  - `CorBian-DuoS-arm64-emmc-usb.zip` - 143,150,280 B - SHA-256
    `c79a16a441c0fd5db78121df50619c421bc6a5ff3259d5d4da35027f283ebe35`
  - `CorBian-DuoS-arm64-build-manifest.json` - 2,498 B - SHA-256
    `5ddfbd352d9b44d865f40c05a28b6df27a6a0d5c03f1af16294e554a4687aec0`
  - `SHA256SUMS` - 736 B - SHA-256
    `06bcd9935b0686bf748aec533650bf20d9f535bc4ae8c4d25d16db2eb5ea1c4b`
  - Board validation 2027-01-02 (Milk-V Duo S): SD + eMMC read-back verified
    and booted; forced root password change; `corbian-doctor` 17/17 PASS;
    0 failed systemd units; C906L mailbox v2 1000/1000, avg 13.8 us (SD FIP
    `35c0d978...`, eMMC FIP `ccef9ec9...`); OV5647 MIPI RAW 640x480 verified
    (camera DTB `7843c8ee...`; overlay not enabled by default; quality/
    calibration open); TPU runtime 1.4.0 (GPL-2.0) runtime-health PASS,
    INT8 GEMM PASS, bench p50 about 66 us, cvimodel 768x1280 BF16 avg
    0.867 ms; AIC8800 `wlan0` + `hci0` UP RUNNING (Wi-Fi not preconfigured,
    `corbian-btattach` may need one retry on first boot); `apt-get update`
    RC=0 after NTP; reboot PASS.
  - Limits: OS string still reports `0.3.1`; camera quality/calibration and
    BLE pairing/audio open.

**Historical release:** `v0.3.1` (RISC-V, 2027-01-01, build
`final-20261231d`) remains published; its assets and evidence are documented
in sections 1-3 below (2027-01-01 snapshot) and in
[RELEASE-NOTES-0.3.1.md](RELEASE-NOTES-0.3.1.md). Other earlier releases
(`v0.3.0`, `v0.2.0-rc2`, `v0.2.0-rc1`) are superseded; v0.3.0 images must not
be used (locked root account).

**Public APT repository (2027-01-02):** https://corbian.corcor.org/apt/ -
multi-arch (`riscv64` + `arm64`), suite `trixie`, components `main` and
`experimental` (Pin-Priority -10 applies only to APT installs), keyring
fingerprint `5ACB75AB65C257A0CBF7B8716DF9DA8B6C860E7F`.

- `main` current: `corbian-repo` 0.1.10, `corbian-platform` 0.1.16
  (`riscv64`/`all`) / 0.1.17 (`arm64`), `corbian-bluetooth` 0.1.2,
  `corbian-c906l` 0.1.3 (`riscv64`), `corbian-tpu-runtime` 1.4.0 +
  `corbian-tpu-userspace` 0.1.1 (`arm64`), `corbian-keyring` 0.1.2,
  `corbian-firmware-fip` 0.1.2, `corbian-firmware-aic8800` 0.1.0,
  `corbian-hw-detect` 0.1.1, `corbian-8051` 0.2.1 (`riscv64`/`arm64`,
  separate Stage 1 package).
- `experimental` (`riscv64`): `corbian-camera` 0.1.0, `corbian-camera-diag`
  0.1.0, `7.3.10-corevo-xtheadvector-exp` `linux-image`/`dtb` 1.0.0~exp2 +
  1.0.0~exp3, `7.3.10-corevo` `linux-image`/`dtb` 1.0.0 + 1.0.1.
- `experimental` (`arm64`): `corbian-c906l` 0.1.4, `7.3.10-corevo-arm64`
  `linux-image`/`dtb` 1.0.1.

**Source:** single branch `main`; RISC-V sources at the root, ARM64 sources
under `arm64/`, 8051 driver/firmware sources and packaging under `8051/`
([REPOSITORY-LAYOUT.md](REPOSITORY-LAYOUT.md),
[ARM64-STATUS-20270102.md](ARM64-STATUS-20270102.md)). The former `arm64`
branch was merged into `main` and removed on 2027-01-02.

**Stage 1 development (source published on GitHub under `8051/`, Debian
package `corbian-8051` 0.2.1 live in the signed multi-arch APT repository
`main` for `riscv64` and `arm64`; not part of image releases, not a supported
feature):** 8051 driver project - ABI v2 kernel module `corbian-8051.ko`
GPL-2.0-only
(uses the GPL-only kernel export `syscon_regmap_lookup_by_compatible`),
firmware heartbeat-v2 270 B, unchanged (SHA-256
`9b60a340f6bae4c97d765dfd6a6e53e8ac5e8573bd63e7c4018a811b29469a83`), tool,
firmware and docs CPUL-1.1, host tests 100 PASS / 0 FAIL, no auto-load,
read-only default (`allow_write=0`, `owner_confirmed=0`), explicit opt-in
write path. Debian package `corbian-8051` 0.2.1 is live in APT `main`
(suite `trixie`, pool `pool/main/c/corbian-8051/`): `riscv64` 309,296 B
SHA-256
`a48ec5d69c5bed7bb54fa679fbb0adaa7d01df540ee92450b90d7099fbb016f9`;
`arm64` 317,132 B SHA-256
`acbd6faa5063092809309a074406d34e5582ad55c4b78bcbdd127a5b58509d48`;
`Depends: kmod`; installs `/usr/bin/corbian-8051`, firmware under
`/usr/share/corbian/8051/`, kernel modules under
`/lib/modules/<kver>/extra/corbian-8051.ko` (RISC-V exp + stable, ARM64) and
docs/licenses; no autoload, default read-only (`allow_write=0`,
`owner_confirmed=0`), write path explicit opt-in. Packaging metadata:
`8051/packaging/corbian-8051/`. Isolated APT install tests passed for both
architectures and existing packages were preserved. **Board tests on Milk-V
Duo S (2027-01-02): RISC-V v0.4.0 SD
Round 2 PASS and ARM64 v0.3.1-arm64 SD PASS.** Preflight fixes accept the
reset-default CTRL0 `0x0520000c` as loadable and write the final profile
`0x05200084` masked under held reset; PMU bit 29 idle gate and SRAM_CTRL
override bits no longer false blockers; read-only diagnostic reads work on a
non-foreign held-reset core; both boards report read-only probe flags
`0x03cb3ee7`; with `allow_write=1`/`owner_confirmed=1` the module loaded
heartbeat-v2 (state loaded, SRAM readback OK); `start` with bootkey ran
heartbeat-v2 and `stop` froze counter/seq and held reset; 20/20 repeated
start/stop rounds PASS per architecture; clean `rmmod`, no
Call Trace/WARNING/BUG/Oops/panic. RISC-V: 122 coherent samples over 2.5 s,
Magic CB51, Version 2, Hostkey=Echo=0xC0B18051, State 1, Counter 9->324,
Seq 18->648, low-byte carry crossings 254->258 and 508->514 observed, `stop`
froze 338/676. ARM64: 229 coherent samples over 2.5 s, Counter 6->320, Seq
12->640, low-byte carry crossings 254->256 and 510->512 observed, `stop`
froze 325/650, dmesg clean, health OK. Stage tarball r2 706,564 B SHA-256
`d09de7dc3f494a991136b519eb051c404a700bcf4938756278ed4baa1ee950f2`;
riscv64 tool `b2cc1f5f8bf2251e273c1cc15ca46a3d1eb289140d563ba8f6c042cc266f3324`,
riscv64 exp module
`819a09f16a2bc3522c69374e405496df49ee2b2568a9a1a038e0763eeb0cd486`,
riscv64 stable module
`11546b44e6e0b6edd6967008e8f990562514c7d5a0fa13b529d5925be1d13ec5`,
aarch64 tool `3eabb94875149cea416c4b286944122fe79367242169ab81a2d03eb05fb94b9f`,
aarch64 module
`5782798653613e8fa81dae823960e1480b0c04d8eb6476abc2c1f6309a356abe`.
Remaining limits: full 32-bit counter wrap is simulator-only (low-byte carry
crossings observed on hardware); RTC/alarm, SDIO and C906L-mailbox regression
tests are open. Source: `8051/`; packaging: `8051/packaging/`; board test
summary: `8051/docs/BOARD-TEST-20270102.md`; raw logs in the lab evidence
archive (outside the repository).

**Metadata note:** `docs/metadata/release.json`, `version.json` and
`hardware-status.json` still describe the 2027-01-01 v0.3.1 snapshot and are
updated separately from this page.

## 1. Public APT repository (2027-01-01 v0.3.1 snapshot)

Historical snapshot as of 2027-01-01 (release 0.3.1, build label
`final-20261231d`):

Repository: `https://corbian.corcor.org/apt/` (suite `trixie`, architecture
`riscv64`, GPG-signed).

The 0.3.1 repository is rebuilt and signed from this tree:

| Package | Version | Component |
| --- | --- | --- |
| `corbian-keyring` | 0.1.2 | `main` |
| `corbian-repo` | 0.1.9 | `main` |
| `corbian-hw-detect` | 0.1.1 | `main` |
| `corbian-platform` | 0.1.15 | `main` |
| `corbian-bluetooth` | 0.1.1 | `main` |
| `corbian-firmware-aic8800` | 0.1.0 | `main` |
| `corbian-firmware-fip` | 0.1.2 | `main` |
| `corbian-c906l` | 0.1.3 | `main` |
| `corbian-linux-image/dtb-7.3.10-corevo` | 1.0.0 | `experimental` (opt-in, Pin-Priority -10) |
| `corbian-linux-image/dtb-7.3.10-corevo-xtheadvector-exp` | 1.0.0~exp2 | `experimental` (opt-in) |

**Deployment state:** deployed live since 2027-01-01. The public
`InRelease` (`sha256
26df19d0240e808c4af06e84b851f9ffd942424807277a5915b7de1f91302e2f`) matches
the local signed repository, and the public `Packages` index lists the
versions above (including `corbian-bluetooth` 0.1.1, `corbian-c906l` 0.1.3,
`corbian-platform` 0.1.15 and `corbian-repo` 0.1.9). The previous public
snapshot is kept as a timestamped `apt.prev.*` backup directory on the host.
`apt/verify-repo.sh` passes against the local repository. Machine-readable
state: `docs/metadata/release.json`, `version.json`, `hardware-status.json`
(metadata documents are updated separately from this page).

## 2. GitHub release 0.3.1 images (historical, build label `final-20261231d`)

Built from rootfs tarball SHA-256
`a68646f781904d9f1c5209c8f045c2d307b5e3750afed2158a72c05d8e213ef1`
(356,976,640 bytes) with kernel `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`,
source date epoch `1798374600`, `cma=192M`, and the pinned packages above
including `corbian-c906l` 0.1.3, `corbian-platform` 0.1.15,
`corbian-repo` 0.1.9 and `corbian-bluetooth` 0.1.1. Only the `root` login
account is present (initial password `corcor`, expired, forced change on
first login); no Wi-Fi credentials or SSH keys are in the images. Bluetooth
(AIC8800) is enabled in the images (`corbian-btattach.service` active). The
images boot the experimental XTheadVector kernel
`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`. The APT Pin-Priority -10 for
`experimental` applies to APT package installation only and is independent of
the kernel booted by an image; the conservative `7.3.10-corevo` `1.0.0`
kernel is a separate experimental APT package.

| Artifact | Size | SHA-256 |
| --- | ---: | --- |
| `CorBian-DuoS-riscv64-sd.img.xz` | 112,835,720 B | `33fee672d468e7a1c16f9300ffb412dfc1e53a400ab4e0b4c6bcee094af1625f` |
| `CorBian-DuoS-riscv64-emmc-usb.zip` | 151,221,906 B | `81ffb6923e4d8514eb591dc29065057eb9f97e9d5849352d1ecd2839e15b2e8a` |
| `CorBian-DuoS-riscv64-build-manifest.json` | 1,871 B | `a78b24de332e290d319205dcf627a8fa13e4f3cb746ec386e057f0fdc3024a1c` |
| `SHA256SUMS` | 304 B | `1a9b90321465c3725684a211195d7c660b536ffebbe29a0160d6e17aff4fd820` |

Raw image details from the build manifest:

- SD: raw SHA-256 `4f6c10ea7a07003668d18dac9fe33d33f25cec01827e5c8a1e15078c7251c994`,
  raw size 1,611,661,312 B, root UUID `c0b1a001-0000-4000-8000-000000000001`,
  `/boot` FAT UUID `4342-3031`, SD hybrid FIP
  `b8f1c1bfe479b3d88b625d73b37dd361fcd58b892df404b348f5052854e09941`.
- eMMC: raw SHA-256 `0397729c420c0eb06ec49dd158fef7f9cc6df65cc6f2bf17c8606a8deb608628`,
  raw size 1,611,661,312 B, root UUID `c0b1a002-0000-4000-8000-000000000002`,
  `/boot` FAT UUID `4342-3032`, eMMC FIP
  `740ee66ce188cd6ba9bb10e9d3633f9e4fdad067aa8d94dfd5ed279de92e8a78`,
  CIMG container SHA-256
  `3de471cff7486b6d70f9f259ee14ab5418aa350022b5fd4ab5a1617234e72e71`
  (97 chunks, label `ROOTFS`, payload `armbian.emmc`).

Build incident (transparent note): the build host shows sporadic single-bit
flips (bit `0x10`) in large files (page cache/RAM). One flip hit chunk 74 of
the eMMC CIMG in the first `final-20261231d` media build and one hit the
kernel Image in an earlier rootfs build. Both were caught by the post-build
gates, repaired from verified content and re-verified (chunk CRCs, raw and
file SHA-256 match the build manifest). An intermediate eMMC zip
(`c9916e4e...`, 151,221,811 B) was never published.

The previous v0.3.0 release (build `final-20261231`) remains published for
transparency with a warning banner: its images shipped a locked root account
(`root:*` in `/etc/shadow`) and must not be used. Full postmortem:
`docs/RELEASE-NOTES-0.3.1.md`.

## 3. Validation on hardware (honest status)

| Scope | Status |
| --- | --- |
| **v0.3.1 SD image** (`final-20261231d`, FIP `b8f1c1bf...9941`) | **Validated on a Milk-V Duo S** (2027-01-01): written from the board eMMC system, cold boot from SD, forced first-login password change, `medium=sd`, SD FIP in `/boot/fip.bin`, `corbian-doctor` 17/17 PASS, `c906l-ctrl status` ok/running=1, `corbian-mailbox-ping` 1000/1000, `corbian-hw-smoke.sh` present, `bluetooth.service` + `corbian-btattach.service` active, `hci0` powered, `rfkill` unblocked, scan on starts discovery, WLAN/SSH ok, `apt update`/`apt upgrade` ok, reboot + second boot, 0 failed units. Evidence: `evidence/2027-01-01-v0.3.1-board/SUMMARY.md`. |
| **v0.3.1 eMMC image** (`final-20261231d`, FIP `740ee66c...8a78`) | **Validated on a Milk-V Duo S** (2027-01-01): exact `armbian.emmc` raw image written from the SD system to `/dev/mmcblk1`, full read-back SHA-256 matches the manifest, boot0 FIP sectors 0+2048 verified, SD card removed, boot from eMMC via U-Boot `mmc 0`, forced first-login password change, `medium=emmc`, `corbian-doctor` 17/17 PASS, `c906l-ctrl status` ok/running=1, `corbian-mailbox-ping` 1000/1000 (avg 51.8 us), `bluetooth.service` + `corbian-btattach.service` active, `hci0` active, 0 failed units. Vendor USB BootROM/CviBurn path not exercised for this package (raw write of the exact image; CviBurn path validated earlier for `final-20261229`). Evidence: `evidence/2027-01-01-v0.3.1-board/SUMMARY.md`. |
| **v0.3.0 SD image** (`final-20261231`, FIP `b8f1c1bf...9941`) | **Released with known blocker - do not use.** Root locked (`root:*` in `etc/shadow`); booted but no login possible. See `evidence/2026-12-31-sd-install/SUMMARY.md` and the 0.3.1 postmortem. |
| **v0.3.0 eMMC image** (`final-20261231`, FIP `740ee66c...8a78`) | **Released with known blocker - do not use.** Same locked root entry. |
| v0.2.0-rc2 SD image (`final-20261229c`, FIP `b8f1c1bf...9941`) | Superseded; SD FIP hardware re-validation completed with the v0.3.1 SD image above. |
| v0.2.0-rc2 eMMC image (`final-20261229c`, FIP `740ee66c...8a78`) | Partial: eMMC FIP/heartbeat validated; exact package not separately re-flashed. |
| v0.2.0-rc1 SD image (`final-20261229b`, FIP `6b8c9a36...22b6`) | Validated end-to-end 2026-12-29 (written card SHA read-back, boot from SD, forced password change, NTP sync, apt update/upgrade/dist-upgrade exit 0, 0 failed units). Older FIP did not start C906L heartbeat; superseded. |
| C906L RTOS / CMDQU mailbox | Board-verified on eMMC and SD (1000/1000 round trips; 5000/5000 replies under load; heartbeat fix verified 2026-12-29; 1000/1000 in v0.3.1 SD and eMMC runs). |
| Bluetooth (AIC8800, `corbian-btattach`) | Board-verified in v0.3.1 SD and eMMC images: `bluetooth.service` + `corbian-btattach.service` active after boot and reboot, `hci0` powered, `rfkill` unblocked, `bluetoothctl show` ok, `scan on` starts discovery. BLE-GATT data verified 32/32 on 0.3.1. Pairing, audio and SPP with a remote device not validated. |
| XTheadVector kernel channel (`1.0.0~exp2`) | Experimental; shipped and booted by the v0.3.1 images (`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`); APT package in `experimental` (opt-in, Pin-Priority -10; independent of the kernel booted by an image); board-validated 2026-12-27/28 (24/24 checks, 32/32 benchmarks; load-dependent, no general speed claim). |
| Kernel `7.3.10-corevo` (`1.0.0`) | Board-validated 2026-12-28 (PASS=38 FAIL=0 SKIP=1); separate experimental APT package (not the kernel booted by the v0.3.1 images). |

Evidence: `evidence/2027-01-01-v0.3.1-board/`,
`evidence/2026-12-31-sd-install/`,
`evidence/2026-12-29-final-images/`,
`evidence/2026-12-27-board-validation/`,
`evidence/2026-12-28-exp2-board-validation/`,
`evidence/2026-12-28-stable-board-validation/`; detailed matrix in
`docs/metadata/hardware-status.json` and `docs/HARDWARE-MATRIX.md`.

## 4. Reproducible builds and checks

- Rootfs builds from pinned Debian snapshot `20261130T210532Z` are
  reproducible (bit-identical).
- Package rebuilds are checked identical (`scripts/check-reproducible.sh`).
- Tests: `repo-check`, `license-check`, `tests/run-all.sh` (24 suites; CI
  repository-checks green, reference cross toolchain builds `c906l-ctrl` to
  the pinned SHA), `tests/test-corbian-c906l.sh`, `tests/test-docs-man.sh`,
  `tests/test-boot-cma.sh`, `tests/test-seo-check.sh`,
  `apt/verify-repo.sh "$PWD/apt/repo"`.

## 5. Open items (updated 2027-01-02)

- Camera: image quality/calibration/stress tests open on RISC-V and ARM64;
  camera overlay not enabled by default. ISP/VPU beyond the camera bring-up
  is not claimed; see `docs/CAMERA-ISP-VPU.md`.
- Bluetooth: BLE pairing/audio/SPP untested on RISC-V; BLE pairing/audio and
  ARM64 WLAN association matrix open. USB-NCM gadget data transfer.
- Current releases: OS string still reports `0.3.1`; no Wi-Fi configuration
  preinstalled; clock stale (NTP before `apt-get update`).
- 8051 driver (Stage 1 development; source published under `8051/`,
  `corbian-8051` 0.2.1 live in signed APT `main` for `riscv64` + `arm64`,
  packaging under `8051/packaging/`, not in image releases
  v0.4.0/v0.3.1-arm64, not supported): RISC-V Round 2 and ARM64 board tests
  PASS (20/20 start/stop rounds each); remaining: full 32-bit counter wrap is
  simulator-only, RTC/alarm, SDIO and C906L-mailbox regression tests.
- Boot-level fallback after a failed update/reboot; independent security
  review of the experimental GhostWrite exemption (`docs/SECURITY.md`);
  consolidated GPL/FIP source archive (`docs/GPL-SOURCES.md`); legal review of
  licenses; RISC-V TPU userland/LLM runtime not packaged in APT; recovery
  media planned.
- Legal/licensing questions (BL31/FIP provenance, Cvitek source licensing)
  remain open in `docs/OPEN-LICENSE-QUESTIONS.md`.
