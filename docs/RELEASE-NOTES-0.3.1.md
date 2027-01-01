# CorBian 0.3.1 - Release Notes (2027-01-01)

Status: published as GitHub release `v0.3.1` (2027-01-01), build
`final-20261231d`. This release replaces the v0.3.0 images, which shipped a
locked root account (see the postmortem below). The APT repository is
deployed to `https://corbian.corcor.org/apt/` since 2027-01-01 (signed
index and packages live, see the APT section below).

> Exact package/image separation and checksums: see
> [RELEASE-MANIFEST.md](RELEASE-MANIFEST.md).

## Highlights

- **Root login fixed and enforced at build time.** The rootfs build requires
  `CORBIAN_ROOT_PASSWORD_FILE` (no silent build without a root password),
  sets the documented initial password `root` / `corcor` with forced change
  on first login (`chage -d 0`), and verifies `etc/shadow` with
  `scripts/rootfs-check-shadow.sh`. Regression test:
  `tests/test-root-password-guard.sh`. Both 0.3.1 images carry
  `root:$y$...` with `lastchg=0` (verified inside both media).
- **Doctor fix: `/boot/corbian.env` instead of the removed
  `armbianEnv.txt`.** Legacy armbian overlay handling was removed from
  `corbian-doctor`, `boot-common.sh`, `boot-config`, preflight and tests
  (`corbian-repo` 0.1.9). Board result: `corbian-doctor` 17/17 PASS.
- **C906L lock path fix (`corbian-c906l` 0.1.3).** `c906l-ctrl` used the
  legacy `/run/thermalclaw/c906l.lock`; the broker prepares
  `/run/corbian-c906l`. `c906l-ctrl` now locks
  `/run/corbian-c906l/c906l.lock` (new pinned ctrl SHA-256
  `49cb41bb...40c3`, broker SHA-256 `9833e9aa...8df7`). Fresh images report
  `status: ok`, `running: 1`.
- **Tool gap closed (`corbian-platform` 0.1.15).** `corbian-mailbox-ping`
  and `corbian-hw-smoke.sh` existed only in `board/` and were never packaged;
  they are now built/installed into `/usr/bin` by the package and shipped in
  the images (`corbian-mailbox-ping` 9128 B, `corbian-hw-smoke.sh` 24351 B).
- **Bluetooth AIC8800 enabled in the images.** Rootfs includes `bluez`
  5.82-1.1, `rfkill` 2.41.5-0+deb13u1 and the `corbian-bluetooth` 0.1.1
  meta package; `aic8800_btlpm` is in `modules-load.d/corbian.conf`;
  `corbian-btattach.service` (Type=simple, `hciattach -n`) and
  `bluetooth.service` are enabled. Board: `hci0` present/powered, `rfkill`
  unblocked, scanning works, state persists across reboot; WLAN/SSH
  unaffected.
- **Build robustness.** `scripts/build-rootfs.sh` runs the mmdebstrap hooks
  with bash (`SHELL=/bin/bash`) so `>&10` redirections work under dash; the
  media build verifies the eMMC CIMG chunks and raw hash inside the ZIP
  (`scripts/build-media.sh`); new post-build gates
  `scripts/verify-image-contents.py` (rootfs) and `scripts/verify-media.py`
  (SD + eMMC media, package-to-media byte checks).

## Packages (versions in `main` unless noted)

| Package | Version |
| --- | --- |
| `corbian-keyring` | 0.1.2 |
| `corbian-repo` | 0.1.9 |
| `corbian-hw-detect` | 0.1.1 |
| `corbian-platform` | 0.1.15 |
| `corbian-bluetooth` | 0.1.1 |
| `corbian-firmware-aic8800` | 0.1.0 |
| `corbian-firmware-fip` | 0.1.2 |
| `corbian-c906l` | 0.1.3 |
| `corbian-linux-image-7.3.10-corevo` / `...-dtb-...` | 1.0.0 (`experimental`) |
| `corbian-linux-image-7.3.10-corevo-xtheadvector-exp` / `...-dtb-...` | 1.0.0~exp2 (`experimental`) |

## Images (build label `final-20261231d`)

Rootfs tarball SHA-256
`a68646f781904d9f1c5209c8f045c2d307b5e3750afed2158a72c05d8e213ef1`
(356,976,640 bytes), kernel `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`,
source date epoch `1798374600`, `cma=192M`.

The published images boot this experimental XTheadVector kernel
(`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`). The APT `experimental` pin
(Pin-Priority -10) applies to APT package installation and upgrades only and
is independent of the kernel booted by an image; the conservative
`7.3.10-corevo` `1.0.0` kernel is a separate experimental APT package.

| Artifact | Size | SHA-256 |
| --- | --- | --- |
| `CorBian-DuoS-riscv64-sd.img.xz` | 112,835,720 B | `33fee672d468e7a1c16f9300ffb412dfc1e53a400ab4e0b4c6bcee094af1625f` |
| `CorBian-DuoS-riscv64-emmc-usb.zip` | 151,221,906 B | `81ffb6923e4d8514eb591dc29065057eb9f97e9d5849352d1ecd2839e15b2e8a` |
| `CorBian-DuoS-riscv64-build-manifest.json` | 1,871 B | `a78b24de332e290d319205dcf627a8fa13e4f3cb746ec386e057f0fdc3024a1c` |
| `SHA256SUMS` | 304 B | `1a9b90321465c3725684a211195d7c660b536ffebbe29a0160d6e17aff4fd820` |

- SD raw image: 1,611,661,312 B, SHA-256
  `4f6c10ea7a07003668d18dac9fe33d33f25cec01827e5c8a1e15078c7251c994`,
  root UUID `c0b1a001-0000-4000-8000-000000000001`, boot FAT `4342-3031`,
  SD hybrid FIP `b8f1c1bfe479b3d88b625d73b37dd361fcd58b892df404b348f5052854e09941`.
- eMMC USB package: `armbian.emmc` CIMG (`ROOTFS`, 97 chunks) SHA-256
  `3de471cff7486b6d70f9f259ee14ab5418aa350022b5fd4ab5a1617234e72e71`,
  raw image SHA-256
  `0397729c420c0eb06ec49dd158fef7f9cc6df65cc6f2bf17c8606a8deb608628`
  (1,611,661,312 B), root UUID `c0b1a002-0000-4000-8000-000000000002`,
  boot FAT `4342-3032`, eMMC FIP
  `740ee66ce188cd6ba9bb10e9d3633f9e4fdad067aa8d94dfd5ed279de92e8a78`.
- Initial access: only `root` (initial password `corcor`, expired, forced
  change on first login); no Wi-Fi credentials or SSH keys in the images.
- Build incident (transparent note): the build host shows sporadic single-bit
  flips (bit `0x10`) when handling large files (page cache/RAM). One such
  flip hit chunk 74 of the eMMC CIMG during the first `final-20261231d` media
  build (all-zero chunk got one `0x10` byte) and one hit the kernel Image in
  an earlier rootfs build. Both were caught by the post-build gates, repaired
  from verified content and re-verified (chunk CRCs, raw and file SHA-256
  match the build manifest; repeated hash passes). An intermediate eMMC ZIP
  (`c9916e4e...`, 151,221,811 B) was never published; use only the hashes
  above.

## Validation status on hardware (honest)

- **SD image `final-20261231d` - validated on a Milk-V Duo S.**
  Written to the SD card from the board eMMC system, booted cold from SD:
  forced first-login password change works (`root` / `corcor`),
  `medium=sd`, root UUID `c0b1a001...`, SD FIP `b8f1c1bf...` in `/boot/fip.bin`,
  `corbian-doctor` 17/17 PASS (including boot_env/overlays), `c906l-ctrl
  status` -> `ok`, `running: 1` (c906l 0.1.3), `corbian-mailbox-ping` 1000/1000,
  `corbian-hw-smoke.sh` present, `bluetooth.service` + `corbian-btattach.service`
  active, `hci0` powered, `rfkill` unblocked, `bluetoothctl show` shows the
  controller (`Discovery started` on scan; no remote pairing/device test),
  WLAN and SSH work, `apt update` + `apt upgrade` succeed, reboot and second
  boot verified (Bluetooth and network return), 0 failed units.
  Evidence: `evidence/2027-01-01-v0.3.1-board/SUMMARY.md`.
- **eMMC image `final-20261231d` - validated on a Milk-V Duo S.**
  The exact `armbian.emmc` raw image (CIMG decoded with chunk CRC checks,
  raw SHA-256 `0397729c...`) was written from the running SD system to
  `/dev/mmcblk1`; the full eMMC readback SHA-256 matches the build manifest
  (`0397729c420c0eb06ec49dd158fef7f9cc6df65cc6f2bf17c8606a8deb608628`),
  e2fsck/mount checks pass, and boot0 FIP sectors 0 and 2048 carry the eMMC
  FIP `740ee66c...`. With the SD card removed the board boots from eMMC via
  U-Boot `mmc 0`: forced first-login password change works, `medium=emmc`,
  root UUID `c0b1a002...`, boot FAT `4342-3032`, `corbian-doctor` 17/17 PASS,
  `c906l-ctrl status` -> `ok`, `running: 1`, `corbian-mailbox-ping`
  1000/1000 (avg 51.8 us), `bluetooth.service` + `corbian-btattach.service`
  active, `hci0` active, 0 failed units.
  The vendor USB BootROM / CviBurn tool path was not exercised in this test
  (raw write of the exact image; the earlier CviBurn path validation stays
  documented for `final-20261229`). Evidence:
  `evidence/2027-01-01-v0.3.1-board/SUMMARY.md`.
- **Bluetooth:** BLE-GATT data path verified 32/32 on the v0.3.1 images;
  Bluetooth audio, pairing and SPP are not validated.
- **Not validated:** Bluetooth pairing/audio/SPP with a remote device (the board
  advertises and scans, pairing was only attempted against a Windows host with
  no pairing prompt); USB-NCM gadget data transfer; ARM64 platform (separate
  bring-up, not started).

## Open postmortem: v0.3.0 images shipped a locked root account

- **What happened:** The images published as v0.3.0 on 2026-12-31 (build
  `final-20261231`, `CorBian-DuoS-riscv64-sd.img.xz` and
  `CorBian-DuoS-riscv64-emmc-usb.zip`) contained `root:*:...` in
  `etc/shadow`. Root was locked with no initial password, and no other
  login-capable account existed.
- **Cause:** `scripts/build-rootfs.sh` only set a root password when
  `CORBIAN_ROOT_PASSWORD_FILE` was provided, and did not abort when it was
  missing. The 0.3.0 rootfs was built and published without that file.
  `scripts/rootfs-customize.sh` therefore never ran `chpasswd`/`chage`, and
  nothing verified `etc/shadow` before publishing.
- **Symptoms:** the SD image booted (boot, kernel, network, Bluetooth came
  up) but SSH and the ttyS0 console rejected every login (`Permission
  denied`); only locked accounts (`root`, `nobody`) existed.
- **Impact:** both 0.3.0 images were unusable for login (SD and eMMC). They
  were never hardware-validated.
- **Fix (0.3.1):** `build-rootfs.sh` fails with exit 2 unless
  `CORBIAN_ROOT_PASSWORD_FILE` is set (explicit non-shipping opt-out only via
  `CORBIAN_ALLOW_LOCKED_ROOT=1`); `rootfs-check-shadow.sh` verifies the root
  entry (real `$y$`/`$6$`/`$5$` hash, `lastchg=0`, no empty password) during
  the build; `tests/test-root-password-guard.sh` covers the regression; both
  0.3.1 media are checked again on the host (`root:$y$...`, `lastchg=0`).
- **Recommendation:** do not use the v0.3.0 images; use v0.3.1. The v0.3.0
  GitHub release stays for history and carries a warning pointing to v0.3.1.
- **Recovery:** the locked-root SD/eMMC images can be replaced by writing the
  v0.3.1 media; see `docs/RECOVERY.md`.

## APT repository

The signed APT repository was redeployed on 2027-01-01 to
`https://corbian.corcor.org/apt/` (suite `trixie`, `riscv64`). The live signed `InRelease` matches the local repository, and the public
`Packages` index lists `corbian-bluetooth` 0.1.1, `corbian-c906l` 0.1.2 and
0.1.3, `corbian-platform` 0.1.12, 0.1.14 and 0.1.15, `corbian-repo` 0.1.8
and 0.1.9, `corbian-firmware-fip` 0.1.2 and the existing
keyring/hw-detect/firmware packages. `apt/verify-repo.sh` passes against
the local repository; the previous public snapshot is preserved on the host
as a timestamped `apt.prev.*` backup.
