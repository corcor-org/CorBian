# CorBian - Release Status and Manifest

As of 2026-12-29. This page separates **what is published in the public APT
repository**, **what is available as validated install images**, **what is
validated on hardware**, and **what remains open**.

## 1. Published in the public APT repository

Repository: `https://corbian.corcor.org/apt/` (suite `trixie`, architecture
`riscv64`, GPG-signed). The public pool contains the current versions below;
superseded pre-release builds have been removed.

| Package | Version | Component | Validation / notes |
| --- | --- | --- | --- |
| `corbian-keyring` | 0.1.1 | `main` | repository signing key |
| `corbian-repo` | 0.1.7 | `main` | repository setup, snapshot pin, `corbian-doctor`, `corbian-boot-config`; board-tested 2026-12-28 (`evidence/2026-12-28-boot-chain/`) |
| `corbian-platform` | 0.1.7 | `main` | network defaults, USB-NCM gadget with fixed MACs, initial SSH login policy, first-boot helpers, approved login MOTD; 0.1.9 depends on `corbian-firmware-fip` (>= 0.1.0) and preserves existing WiFi config on upgrade |
| `corbian-firmware-fip` | 0.1.1 | `main` | validated eMMC FIP + SD hybrid FIP with C906L heartbeat; writes `/boot/fip.bin` per medium and both eMMC boot0 copies on eMMC; eMMC board-verified, SD assumed working (re-validation scheduled) |
| `corbian-hw-detect` | 0.1.0 | `main` | read-only hardware profile detection |
| `corbian-firmware-aic8800` | 0.1.0 | `main` | AIC8800 WLAN/Bluetooth firmware and driver payload |
| `corbian-linux-image-7.3.10-corevo`, `corbian-linux-dtb-7.3.10-corevo` | 1.0.0 | `experimental` (opt-in, Pin-Priority -10) | host-validated and board-validated 2026-12-28 (PASS=38 FAIL=0 SKIP=1) |
| `corbian-linux-image-7.3.10-corevo-xtheadvector-exp`, `corbian-linux-dtb-7.3.10-corevo-xtheadvector-exp` | 1.0.0~exp2 | `experimental` (opt-in, Pin-Priority -10) | board-validated 2026-12-27 and 2026-12-28 (24/24 checks, 32/32 benchmarks) |

Both kernel channels are **opt-in in the `experimental` APT component**. The
stable-channel kernel (`7.3.10-corevo`) is a kernel channel, not an APT
component; it stays in `experimental` until promotion to `main`.

## 2. Final install images (build label `final-20261229b`)

Built from the pinned Debian snapshot with `corbian-platform` 0.1.6 (the later `corbian-platform` 0.1.10 + `corbian-firmware-fip` 0.1.0 fix is delivered via APT and is included in the next image release),
`corbian-repo` 0.1.7, `corbian-firmware-aic8800` 0.1.0 and the XTheadVector
kernel packages `1.0.0~exp2`. Only the `root` login account is present (initial
password `corcor`, expired; forced password change on first login); there is
no `corbian` user. `systemd-timesyncd` is installed and enabled. Test Wi-Fi
credentials and SSH keys are not part of the images.

| Artifact | Size | SHA-256 |
| --- | ---: | --- |
| `CorBian-DuoS-riscv64-sd.img.xz` | 99,691,900 bytes | `48b55efaa69cec30a2f73f5ad3973ccf8559b69f1bce89aa2de4719d18a2b3ec` |
| `CorBian-DuoS-riscv64-emmc-usb.zip` | 133,926,464 bytes | `249b8ea7a8b9bf8cb37ce082febc799c4d2da02877eac68ddc18c8d40cc9181f` |
| `CorBian-DuoS-riscv64-build-manifest.json` | 1,870 bytes | `38251a5b0fef766068f912fb2e562694fffc7ba97284d084d3a54b4c2ddc141d` |

Build details from the manifest:

- SD raw image SHA-256:
  `8d38e78cba88158d5289b5cf8dea41ea26b40af5bdb38add967a2777bc5a8ce5`
  (raw size 1,611,661,312 bytes; root UUID
  `c0b1a001-0000-4000-8000-000000000001`; `/boot` FAT UUID `4342-3031`).
- eMMC raw disk SHA-256:
  `86e4bd77073fb3d4f3ae58266d63cd728f6c3ee1a591ab8134e0757eb456b0c0`
  (raw size 1,611,661,312 bytes; root UUID
  `c0b1a002-0000-4000-8000-000000000002`; `/boot` FAT UUID `4342-3032`);
  CIMG container SHA-256
  `d6fbb1a91a4ca302e2f7fd5d1d428a36401f92755cd910ee53aa21db0f44c533`.
- Rootfs tarball SHA-256:
  `f8040b631702f62da8583442b6c4601d8c40fe11236392d621d34587eee7a6f1`.
- Kernel: `7.3.10-corevo-xtheadvector-exp`, package version `1.0.0~exp2`.
- Source date epoch: `1798374600` (2026-12-27T23:10:00Z).

### Validation on hardware (2026-12-29)

- **SD card (final SD image):** written to a 64 GB microSD card from the
  eMMC-hosted test system for the test only; the 1,537 MiB read-back matched
  the raw SHA-256 from the manifest; the board booted from the SD card
  (`mmcblk0p2` root, `mmcblk0p1` `/boot`); first SSH login with `root` /
  `corcor` forced a new password; only `root` exists as login user (no
  `corbian`, no `corcor`); `systemd-timesyncd` synchronized the clock via NTP;
  `apt-get update`, `apt-get upgrade` and `apt-get dist-upgrade` completed
  with exit code 0; experimental kernel packages stayed unpulled by the
  Pin-Priority -10 pin; `systemctl --failed` reported 0 units; the new login
  MOTD was displayed; the temporary test Wi-Fi configuration was removed and
  the package's clean template restored.
- **eMMC:** the CviBurn USB BootROM flash path was validated on the Milk-V
  Duo S on 2026-12-29 with the `final-20261229` media build (`USB download
  complete`, boot from eMMC, `mmcblk1p2` root). The final `final-20261229b`
  eMMC package is rebuilt from the same media pipeline with the final rootfs
  (same SD-validated rootfs content); it was not separately re-flashed after
  the last rootfs update.
- Evidence: `evidence/2026-12-29-final-images/`.

## 3. Reproducible builds

- Root filesystem builds from the pinned Debian snapshot
  `20261130T210532Z` are reproducible (bit-identical builds verified).
- SD-card and eMMC install images (CorBian boot script, minimal initramfs,
  media-specific FIP, `udev` present) are built by the P1 image pipeline from
  the deterministic rootfs tarball; the build manifest records all artifact
  and raw-image hashes.
- Kernel/DTB package rebuilds from fixed artifacts were verified identical
  for the 2026-12-28 validation build; general package reproducibility across
  all packages is being extended.

## 4. Validation evidence

- Final images and SD-card validation 2026-12-29:
  `evidence/2026-12-29-final-images/`
- Board validation: `evidence/2026-12-27-board-validation/`,
  `evidence/2026-12-28-exp2-board-validation/`,
  `evidence/2026-12-28-stable-board-validation/`
- Dual-core, mailbox, TPU and update/recovery evidence: see `evidence/`.
- Hardware compatibility matrix: `docs/HARDWARE-MATRIX.md`

## 5. Open items

- Boot-level fallback after a failed update/reboot.
- Independent security review of the experimental GhostWrite exemption (see
  `docs/SECURITY.md`).
- Consolidated GPL/FIP source archive (see `docs/GPL-SOURCES.md`).
- Legal review of licenses; Bluetooth is not available in the current
  AIC8800 stack; TPU userspace runtime and LLM kernels are test-board
  components, not packaged in APT; recovery media is planned.
- Final eMMC package is built from the SD-validated rootfs; a separate final
  eMMC re-flash was not repeated after the last rootfs update.


Update 2026-12-29 later: `corbian-firmware-fip` 0.1.1 published with both eMMC and SD hybrid FIP; SD image variant included and assumed working (hardware re-validation later).
