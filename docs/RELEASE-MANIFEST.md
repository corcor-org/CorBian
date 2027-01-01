# CorBian - Release Status and Manifest

As of 2027-01-01 (release 0.3.1, build label `final-20261231d`). This page
separates **what is published in the public APT repository**, **what is
published as GitHub release assets**, **what is validated on hardware**, and
**what remains open**.

## 1. Public APT repository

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

## 2. GitHub release 0.3.1 images (build label `final-20261231d`)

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

## 5. Open items

- Bluetooth pairing/audio/SPP with a remote device; USB-NCM gadget data transfer; camera/ISP/VPU support (inventory and plan only).
- ARM64 (aarch64) bring-up: kernel/DTB/FIP/rootfs/packages/Bluetooth, QEMU
  pre-tests and coordinated board test (not started).
- Boot-level fallback after a failed update/reboot; independent security
  review of the experimental GhostWrite exemption (`docs/SECURITY.md`);
  consolidated GPL/FIP source archive (`docs/GPL-SOURCES.md`); legal review of
  licenses; TPU/LMM runtime not packaged in APT; recovery media planned.
- TPU userspace runtime and ARM64 BL31 questions remain open in
  `docs/OPEN-LICENSE-QUESTIONS.md`.
