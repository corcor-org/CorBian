# CorBian ARM64 full-install pipeline (Milk-V Duo S, 0.3.1-arm64)

Final Run6 state (2027-01-02). The pipeline builds Debian 13 (trixie) arm64
installation media for the Milk-V Duo S (Sophgo SG2000, Cortex-A53) and is
published as GitHub release `v0.3.1-arm64`:
https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64

SD card and eMMC images were written to hardware and board-tested on
2027-01-02 (see `../../docs/ARM64-STATUS-20270102.md`).

## 1. Contents

| Path | Purpose |
|---|---|
| `build-arm64-rootfs.sh` | Builds the arm64 rootfs from a pinned snapshot.debian.org archive (mmdebstrap `--arch=arm64 --mode=unshare`) plus the ARM64 CorBian packages |
| `arm64-customize.sh` | Customize hook: kernel/DTB, camera, mailbox v2 FIP, AIC8800, branding, systemd, SSH, expired root password, fail-closed checks |
| `build-arm64-media.sh` | Builds FAT16 boot + ext4 rootfs: SD `.img`/`.img.xz`, standalone eMMC `.img` and deterministic eMMC USB zip (`fip.bin`, `armbian.emmc` CIMG/ROOTFS, `partition_emmc.xml`, `README.txt`, `SHA256SUMS`); manifest and `SHA256SUMS` |
| `validate-arm64.sh` | Offline host validation: FAT/ext4 content checks, GPG-signed APT check, QEMU smoke boot, eMMC zip/CIMG/MBR/FIP checks |
| `run-rootfs-build.sh` | Convenience wrapper: prepares `TMPDIR` and runs `build-arm64-rootfs.sh` |
| `apt/build-repo.sh` | Signed multi-arch (riscv64 + arm64) CorBian APT repository (production key, gpgv self-check); also usable for ARM64-only staging via `CORBIAN_ARCH` |
| `boot/` | `boot.cmd`, compiled `boot.scr`, `corbian.env.template`, `initramfs-init` |
| `packaging/` | `SOURCE_DATE_EPOCH`, ARM64 image license notes, public keyring copy and fingerprint |
| `assets/` | Build inputs (camera modules/DTB/tools, v2 FIPs, mailbox modules, AIC modules/firmware); not committed, see `assets/README.md` |

Not included in the ARM64 rootfs by design: `corbian-firmware-fip`,
`corbian-hw-detect` (RISC-V-only packages are rejected fail-closed).

## 2. Run6 fixes contained in the rootfs and media

- eMMC hybrid FIP with BLCP_2ND (C906L RTOS) + ca53 handoff patch v2, SHA256
  `ccef9ec90245a8573cdf26350530982b8a42b125d8263e1b064cfc5f75394b79`
  (replaces the non-board-tested `fcf79677...`).
- `/etc/apt/sources.list.d/corbian.sources` uses
  `https://corbian.corcor.org/apt` (public multi-arch APT); the embedded
  offline copy stays at `/usr/share/corbian/apt-repo`.
- `cma_heap` and `system_heap` in `/etc/modules-load.d/corbian.conf`.
- `/etc/ld.so.conf.d/corbian-tpu.conf` points to `/usr/lib/corbian-tpu/lib`.
- `corbian-boot-confirm.service` drop-in `10-wait-ip.conf` waits up to 60 s
  for a global IPv4 address (Wi-Fi DHCP may finish after network-online).
- Media build: `force_zip64=True` for the eMMC CIMG inside the zip (>2 GiB);
  root password/expiry check in ext4 fail-closed (`CORBIAN_ALLOW_LOCKED_ROOT=1`
  is a non-shipping test override only).

## 3. Build (host, no board access)

```sh
# 1) Signed APT repo (production key in the protected key directory)
CORBIAN_REPO_DIR=$PWD/repo bash apt/build-repo.sh
# 2) Rootfs (requires a root password file, mode 600)
TMPDIR=/var/tmp/arm64-build CORBIAN_ROOT_PASSWORD_FILE=/path/root-pw \
  ./run-rootfs-build.sh --out out/rootfs.tar.gz
# 3) Media (SD + eMMC in one run)
TMPDIR=/var/tmp/arm64-build ./build-arm64-media.sh --rootfs out/rootfs.tar.gz --out-dir out
# 4) Host validation
PATH=/usr/sbin:/sbin:$PATH ./validate-arm64.sh
```

mmdebstrap note: with apt 3.0, mmdebstrap Pre-Install-Pkgs hooks run under
`/bin/sh` (dash), which cannot redirect multi-digit file descriptors
(`Bad fd number`). The Run6 build on the build host used a locally patched
copy of mmdebstrap 1.5.7 (MIT) that runs the hook through a bash helper; it
is kept at `tools/mmdebstrap-arm64-aptfix` when present (not committed, it is
a 400 kB third-party script) or passed via `CORBIAN_MMDEBSTRAP_BIN`. If no
patched copy exists, `build-arm64-rootfs.sh` falls back to the system
`mmdebstrap` from `PATH`. An unpatched system mmdebstrap may need that
override to finish the build.

The build fails closed if root login is not provisioned, a required file or
package is missing, RISC-V-only packages would be installed, or pinned
hashes (DTB, FIP, cmdqu module, kernel image) do not match.

## 4. Embedded board-validated components (SHA256)

- C906L CMDQU mailbox v2 SD (ca53 handoff FIP):
  `35c0d9786232bc2f46a83cab5a1b8ae6f02dddfa6821476195276f1d830903b8`
- C906L CMDQU mailbox v2 eMMC (hybrid FIP with BLCP_2ND + ca53 handoff):
  `ccef9ec90245a8573cdf26350530982b8a42b125d8263e1b064cfc5f75394b79`
- `cvitek_rtos_cmdqu.ko` (original, LINUX_CPU=0):
  `03aa2a2a5b1817c8fc11aa972febb5d2fe2862047d846c8c6b69ccebdfb0a624`
- Camera DTB (OV5647 + CSI2 + ISP GIC_SPI 8 + C906L overlay):
  `7843c8ee175dfbbfde6d29bd77166137e50eab0807bac81158ba361861dd7281`
- Camera modules (13, `/lib/modules/7.3.10/extra/camera/`): csi2
  `6a68e0c9dea9df1778b393bfe1a9dcd8f5391d384f5bedea021c0a367fc93138`, isp
  `64df97cc31b2c61bc871905ec92f0c8604878e83d90ecc2c835ab2d545173d2a`,
  plus mc, videodev, v4l2-*, videobuf2-*, ov5647
- Tools: `cam_diag`
  `ea006564b9d450c803529eb9607bbefea7292f0fdc7e730fbf3df83b9eda3b5b`,
  `cam_capture`
  `54ac047bf26e0e894b939afcb98d6b6eae2e8827bd26ada2cb6294cc66b5fefa`,
  `corbian-camera`
  `0e36df33ebe0c0caa8108e1f81880e74c8a7b01331beace208728dd6edee5a2b`
- AIC8800: 14 modules under `/lib/modules/7.3.10/extra/aic8800/` and D800
  firmware under `/lib/firmware/aic8800/` (parallel lab state; see status
  document for validated scope)

## 5. Licensing

- CorBian originals: CPUL-1.1 (`LicenseRef-CPUL-1.1`, source-available).
- Linux kernel 7.3.10, kernel modules (CMDQU/handoff/diag, camera, AIC8800,
  TPU), `cam_diag`/`cam_capture`: GPL-2.0-only.
- AIC8800 firmware: vendor/proprietary firmware terms.
- Boot chain: U-Boot (GPL-2.0+), Sophgo FSBL/FIP (vendor), OpenSBI (BSD),
  possibly Armbian parts (GPL-2.0) - not CPUL.
- Debian packages: their respective DFSG licenses; TPU userspace/Cvitek
  runtime: Cvitek/vendor terms.
- Mixed license documentation is placed in the image under
  `/usr/share/doc/corbian/`. Open legal review points from
  `../../docs/LICENSES.md` (for example GPL compatibility of the mailbox
  module, vendor firmware) remain unresolved.

## 6. Release artifacts (v0.3.1-arm64, Run6)

Published assets on https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64:

| File | Size (bytes) | SHA256 |
|---|---:|---|
| `CorBian-DuoS-arm64-sd.img.xz` | 97005748 | `b9be45dffe0353e9cabdb4fda8bb252e14a69147ef8fc17c47026fc77d2f5c1d` |
| `CorBian-DuoS-arm64-emmc-usb.zip` | 143150280 | `c79a16a441c0fd5db78121df50619c421bc6a5ff3259d5d4da35027f283ebe35` |
| `CorBian-DuoS-arm64-build-manifest.json` | 2498 | `5ddfbd352d9b44d865f40c05a28b6df27a6a0d5c03f1af16294e554a4687aec0` |
| `SHA256SUMS` | 736 | `06bcd9935b0686bf748aec533650bf20d9f535bc4ae8c4d25d16db2eb5ea1c4b` |

Derived build outputs (not release assets):

| File | Size (bytes) | SHA256 |
|---|---:|---|
| `CorBian-DuoS-arm64-sd.img` | 2416967680 | `50d54c0ea3ed57bb8d7dc6c0d629bd7c32f4a538028c88c48ebb79eadf9aee5f` |
| `CorBian-DuoS-arm64-emmc.img` | 2685403136 | `9cc439fa7540ec34cdfb3b2bfcbc42a13b3cafb86876278e6212f35fbfa29630` |
| `CorBian-DuoS-arm64-rootfs.tar.gz` | 157505484 | `766c9b779a2b220e559c948fdee2a807aa5739e9dc9661fa183049ab8d66039c` |
| `boot.fat` | 268435456 | `5f3b893901a57a7017d8420bcfb2a30a569e36154725fa11e3b4153574bdc962` |
| `rootfs.ext4` | 2147483648 | `7e4079f186b69d198fdc3cc18a1fa8838f313c7fb54a3dcb6b9fd1c3ad679877` |

Identities: SD root UUID `c0b1a0ab-0000-4000-8000-0000000000aa`, FAT
`4142-3635`, disk ID `0x41523635`, FIP `35c0d978...`; eMMC root UUID
`c0b1a0ab-0000-4000-8000-0000000000ab`, FAT `4142-3636`, disk ID `0x41523636`,
FIP `ccef9ec9...` (hybrid/BLCP_2ND), CIMG `armbian.emmc` SHA256
`d67730db422f17da445bad784de9bbdde232a55a2f5fb9e73a1e2d3c6e11096b`, label
`ROOTFS` (161 chunks). Root password in the image is provisioned (yescrypt,
`lastchg=0`, forced change at first login); no SSH key is preinstalled.

Validation: `validate-arm64.sh` -> 107 PASS / 0 FAIL (2027-01-02, Run6).
Board test 2027-01-02 (SD + eMMC, including reboot): see
`../../docs/ARM64-STATUS-20270102.md`.

## 7. Board installation (operator)

Prerequisites: SD card (>= 4 GB), serial console 115200 8N1, power supply;
keep existing eMMC backups unchanged. Set the boot switch to ARM64.

1. Write the SD image: `xz -dc CorBian-DuoS-arm64-sd.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync`
   (Windows: balenaEtcher/Rufus with the `.img.xz`).
2. Insert the SD card, ARM64 boot switch, cold boot. Expected: Linux 7.3.10
   aarch64, systemd up to the login prompt (`/boot` is the FAT16 partition,
   `/` is ext4).
3. First login `root` with the initial password; a password change is
   forced. SSH host keys are generated on first boot.
4. eMMC installation: unpack `CorBian-DuoS-arm64-emmc-usb.zip` and follow
   `README.txt` in the zip (CviBurn/CviUsbDownload, `partition_emmc.xml`,
   target device SG2000 Boot-ROM VID 3346 PID 1000, no microSD inserted).
5. Keep the v2 handoff FIPs shipped in the images and zip (SD `35c0d978...`,
   eMMC `ccef9ec9...`); never reuse the old v1/broken FIPs.

Notes and honest limits: WLAN is not preconfigured (`wpa_supplicant-wlan0.conf`
must be provided); fake-hwclock starts in the past, so wait for NTP before
`apt-get update`; `corbian-btattach.service` may need one retry on first
boot; the camera overlay is not enabled by default; `corbian-doctor` reports
WARN only for overlays/temperature; camera image quality/calibration,
Bluetooth pairing/audio and full Wi-Fi association matrix remain open; the
OS string still reads 0.3.1 (Debian 13 base).
