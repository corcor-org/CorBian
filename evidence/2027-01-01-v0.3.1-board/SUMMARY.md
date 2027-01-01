# CorBian 0.3.1 board validation (2027-01-01, build `final-20261231d`)

<!-- SPDX-License-Identifier: LicenseRef-CPUL-1.1 -->
<!-- Copyright (c) 2026 CorBian Project <apt@corcor.org>. All rights reserved. -->

Read-only summary of the board runs for the published 0.3.1 artifacts
(`CorBian-DuoS-riscv64-sd.img.xz` and `CorBian-DuoS-riscv64-emmc-usb.zip`,
build `final-20261231d`). Board LAN addresses and the board Wi-Fi
configuration are omitted (the Wi-Fi config is a documented test-harness
step, not part of the images).

## Artifacts under test

| Artifact | Size | SHA-256 |
| --- | ---: | --- |
| `CorBian-DuoS-riscv64-sd.img.xz` | 112,835,720 B | `33fee672d468e7a1c16f9300ffb412dfc1e53a400ab4e0b4c6bcee094af1625f` |
| `CorBian-DuoS-riscv64-emmc-usb.zip` | 151,221,906 B | `81ffb6923e4d8514eb591dc29065057eb9f97e9d5849352d1ecd2839e15b2e8a` |
| `CorBian-DuoS-riscv64-build-manifest.json` | 1,871 B | `a78b24de332e290d319205dcf627a8fa13e4f3cb746ec386e057f0fdc3024a1c` |
| `SHA256SUMS` | 304 B | `1a9b90321465c3725684a211195d7c660b536ffebbe29a0160d6e17aff4fd820` |

- SD raw image SHA-256 `4f6c10ea7a07003668d18dac9fe33d33f25cec01827e5c8a1e15078c7251c994`.
- eMMC `armbian.emmc` CIMG SHA-256
  `3de471cff7486b6d70f9f259ee14ab5418aa350022b5fd4ab5a1617234e72e71`,
  raw image SHA-256
  `0397729c420c0eb06ec49dd158fef7f9cc6df65cc6f2bf17c8606a8deb608628`.

Host-side pre-flash gates (both media): archive integrity (xz/zip), raw
image SHA-256 against the manifest, e2fsck clean, dpkg md5sums of the
extracted rootfs (9897 entries, only the expected 5 differences: branded
`/usr/lib/os-release` and 4 kernel files moved to the `/boot` FAT), root
`etc/shadow` entry `root:$y$...` with `lastchg=0` (expired initial password,
forced change), `medium` marker, c906l-ctrl `49cb41bb...`, doctor without
legacy `armbianEnv.txt`, `/boot/fip.bin` SHA-256, kernel `Image` md5,
`corbian-mailbox-ping` and `corbian-hw-smoke.sh` present.

## SD image (written to the SD card from the board eMMC system)

- Write path: `xz -dc ...sd.img.xz | dd of=/dev/mmcblk0 bs=4M conv=fsync`,
  then the documented harness step (copy board Wi-Fi config into the SD
  rootfs) before first boot. The raw image read-back matched the manifest
  before the harness step.
- Boot: cold boot from SD. Forced first-login password change (`root` /
  initial password, expired) succeeded and the new password was installed;
  key-based SSH works afterwards.
- System checks:
  - `medium=sd`, root UUID `c0b1a001-0000-4000-8000-000000000001`,
    boot FAT `4342-3031`, kernel `7.3.10-corevo-xtheadvector-exp`.
  - `/boot/fip.bin` SHA-256
    `b8f1c1bfe479b3d88b625d73b37dd361fcd58b892df404b348f5052854e09941`
    (SD hybrid FIP validated on hardware).
  - `corbian-doctor`: 17/17 PASS (boot_env/overlays check on
    `/boot/corbian.env`).
  - `corbian-c906l.socket` active; `c906l-ctrl status` ->
    `status: ok`, `running: 1` (c906l 0.1.3); C906L heartbeat ticks advance.
  - `corbian-mailbox-ping`: 1000/1000 round trips OK.
  - `corbian-hw-smoke.sh` present and runnable.
  - `bluetooth.service` and `corbian-btattach.service` active, `hci0`
    present/powered, `rfkill` unblocked, `bluetoothctl show` reports the
    controller; `scan on` starts discovery (no remote pairing test).
  - WLAN and SSH work; USB gadget network interface up; `apt update` and
    `apt upgrade` succeed; 0 failed systemd units.
- Reboot: second boot verified (new boot id, Bluetooth `hci0` active again,
  network/SSH back).

## eMMC image (written from the running SD system)

- Write path: the exact `armbian.emmc` CIMG from the USB package was decoded
  on the board with CRC checks for all 97 chunks and written to
  `/dev/mmcblk1`; `blockdev --rereadpt`; full eMMC read-back SHA-256
  `0397729c420c0eb06ec49dd158fef7f9cc6df65cc6f2bf17c8606a8deb608628` matches
  the manifest. boot0 FIP sectors 0 and 2048 carry
  `740ee66ce188cd6ba9bb10e9d3633f9e4fdad067aa8d94dfd5ed279de92e8a78`.
  Harness step: board Wi-Fi config copied into the eMMC rootfs before boot.
  The vendor USB BootROM / CviBurn tool path was not exercised (raw write of
  the exact image; CviBurn path validated earlier for `final-20261229`).
- Boot: SD card removed, boot from eMMC via U-Boot `mmc 0`. Forced
  first-login password change succeeded.
- System checks:
  - `medium=emmc`, root UUID `c0b1a002-0000-4000-8000-000000000002`,
    boot FAT `4342-3032`.
  - `corbian-doctor`: 17/17 PASS.
  - `c906l-ctrl status` -> `ok`, `running: 1`.
  - `corbian-mailbox-ping`: 1000/1000 round trips OK (avg 51.8 us).
  - `bluetooth.service` + `corbian-btattach.service` active, `hci0` active,
    0 failed units.

## Not validated

- Bluetooth pairing/audio with a remote device.
- USB-NCM gadget data transfer.
- ARM64 bring-up (separate work, not part of 0.3.1).

## Build incident note

During the first media build the host produced sporadic single-bit flips
(bit `0x10`) in large files (page cache/RAM). One flip hit chunk 74 of the
eMMC CIMG (an all-zero chunk got one `0x10` byte); it was caught by the
post-build gate, repaired from the verified raw image, and the repaired
package re-verified (all 97 chunk CRCs, member SHA-256, raw SHA-256 match the
build manifest). The intermediate zip (`c9916e4e...`, 151,221,811 B) was
never published.
