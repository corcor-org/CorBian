# SD-card installation test of the 0.3.0 SD image - 2026-12-31 (blocked at login)

Goal: write `CorBian-DuoS-riscv64-sd.img.xz` (SHA-256
`3280b5f5c5f172531ba1fc696928b7471b5b4886b206fa1eddbd4c2eeb4babfe`,
109,624,908 B) to `/dev/mmcblk0`, cold boot from SD and re-validate the
0.3.0 SD image and the SD heartbeat FIP.

## Steps done

1. Golden integrity check before any write: `sha256sum -c SHA256SUMS` in the
   golden image directory -> all 17 entries OK, EXIT=0 (`golden-verify.log`).
2. Pre-state on the board (boot-id `bce00aa5-05fc-4f36-ae4d-2ea3eefc91ae`,
   running from eMMC): stopped the data services/timers that use the SD card
   and the SD automount, SD card unmounted (`pre-state.log`).
3. Image transferred to the board (`/var/tmp`, SHA-256 matched on the board)
   and written with `xz -dc | dd of=/dev/mmcblk0 bs=4M conv=fsync`:
   1,611,661,312 bytes in 183 s (8.8 MB/s), DD_RC=0; MBR label-id 0x43423031,
   p1 524288 sectors vfat, p2 2621440 sectors ext4 (`write.log`).
4. Read-back of 1537 MiB with `iflag=direct` matched the uncompressed image
   SHA-256 `368fecdb4a5db0bcaa422d7f61f5b5d725ae60f79466907fed9f61d39f922a74`
   (`readback.log`).
5. The shipped SD image has an empty WiFi template. As test harness step the
   board's current `wpa_supplicant-wlan0.conf` was copied into the SD rootfs
   before booting (same credentials as the running system; not logged).
6. Reboot: BootROM booted the SD card automatically (no switch). The board
   appeared on the LAN with a new DHCP lease via the same wlan MAC; SSH
   port 22 open.

## BLOCKER: released image has no initial root password

- SSH login as `root` with the documented initial password `corcor` is
  rejected (`Permission denied (publickey,password)`).
- Inspection of the image rootfs (`/etc/shadow`) shows `root:*:...` (locked;
  no password hash) and no other login-capable account. `usr/lib/corbian/first-boot`
  only creates machine-id/hostname/SSH host keys and does not set a password.
  The same is true for `ROOTFS.tar` of the release build.
- The docs (README, docs/INSTALLATION.md, docs/SECURITY.md) promise the
  initial login `root` / `corcor` (expired, forced change). The released
  0.3.0 SD image (and the 0.3.0 rootfs used for the eMMC path) were built
  without the private root password input (`CORBIAN_ROOT_PASSWORD_FILE`), so
  root password login is locked and there is no login path over SSH.
- Consequence: the board is now booted from the SD test image and has no
  login access (no serial console link to this host). A physical action is
  needed: remove the SD card and power-cycle (boots eMMC again), or use a
  serial console to set a password.
- Follow-up: rebuild the images with the root password secret (or document
  the locked-root behavior and provide a documented first-boot/console
  provisioning path); then continue this test with an expired password set
  in the image. The eMMC golden backup is intact and untouched.

## Same defect in the v0.3.0 eMMC package

- `CorBian-DuoS-riscv64-emmc-usb.zip` contains `armbian.emmc` as CIMG
  (label `ROOTFS`, 97 chunks; payload 1,611,661,312 B = 1 MiB + 256 MiB FAT
  + 1280 MiB ext4). Rebuilding the first 24 chunks into a sparse image and
  extracting the second partition with `7z` shows the same locked entry
  `root:*:20814:0:99999:7:::` in `etc/shadow`.
- Root cause in the repo: `scripts/build-rootfs.sh` and
  `scripts/rootfs-customize.sh` only set the root password when
  `CORBIAN_ROOT_PASSWORD_FILE` is provided; the `final-20261231` rootfs build
  (`ROOTFS.tar`, sha256 `966590a0...f5ba6`) ran without the secret. The last
  working build with the secret was `final-20261229b`
  (`root:$y$j9T$...`); `final-20261229c` already had `root:*`.
- Fix: `scripts/build-rootfs.sh` fails (exit 2) without the secret
  (`CORBIAN_ALLOW_LOCKED_ROOT=1` is the explicit opt-out for non-shipping
  builds); `scripts/rootfs-check-shadow.sh` verifies the shadow entry and is
  called from `scripts/rootfs-customize.sh`; regression test
  `tests/test-root-password-guard.sh`.
