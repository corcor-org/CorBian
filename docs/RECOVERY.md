# CorBian - Recovery

## Scope
- CorBian packages deliver the kernel image, base device tree, kernel modules and
  tools. Bootloader/FIP flashing and automatic boot configuration/initramfs
  generation are **not** managed by CorBian packages (see `docs/ROADMAP.md`).
  `corbian-boot-config` in `corbian-repo` 0.1.7 provides `/boot` inventory,
  SHA256 backup/verify and safe restore for boot configuration, initramfs,
  kernel/DTB and FIP files (board-tested 2026-12-28,
  `evidence/2026-12-28-boot-chain/`; published in `main` as `corbian-repo` 0.1.7).
- Recovery relies on the stock baseline saved in the boot partition and on the
  installed package tooling. It does not provide a downgrade to a previously
  installed CorBian kernel.
- Kernel/DTB package updates validate the board identity, mounts, block-device
  relation, UUIDs and free space before mutating files, and record an
  `/etc/corbian/install-profile` for later checks. Postinst verifies the full
  boot set and writes `/var/lib/corbian/boot-pending`; after a successful next
  boot the `corbian-boot-confirm` service writes
  `/var/lib/corbian/boot-confirmed` only when the boot ID changed, the target
  kernel and file hashes match, root is writable, systemd is running and a
  non-loopback IPv4 address exists. This confirms a boot set; it is not an
  automatic rollback.

## Stock backup locations
- Stock image and base device tree:
  `/boot/corbian-stock-backup/stock-original/`
- Manifest with SHA256 hashes:
  `/boot/corbian-stock-backup/stock-original/MANIFEST`
- Previous kernel module tree:
  `/var/lib/corbian/modules-prev-<kver>/`

## Rollback to the stock baseline
If a CorBian kernel or device tree update causes a problem and the system is
still reachable:
```
sudo corbian-stock-rollback
sudo reboot
```
`corbian-stock-rollback` restores the stock image and base DTB from
`/boot/corbian-stock-backup/stock-original` as listed in the `MANIFEST` and,
if present, swaps back the previous module directory
(`/var/lib/corbian/modules-prev-<kver>`). It does not install an older CorBian
kernel.

## Pre-update backup
`corbian-update upgrade` 0.2.1 creates a backup before package installation
under `/var/backups/corbian/<UTC-TS>/` containing:
- `manifest.sha256` (mandatory SHA256 manifest of all backup files)
- `boot.tar.gz` (boot partition files)
- `lib-modules.tar.gz` (module tree)
- `dpkg-status`, `dpkg-extended_states`, `apt-extended_states`
- `package-plan.txt` (package name and installed version) and `packages/*.deb`
- `kernel-release.txt`

`corbian-update` 0.2.1 runs the configurable post-upgrade health check
(`/etc/corbian/health-check.conf`). On failure it verifies the manifest,
restores `/boot` and `/lib/modules`, installs the backed-up packages with
`dpkg`, restores dpkg/apt metadata and checks `dpkg --audit` and
`apt-get check`; exit code 3 means rollback completed, 4 means rollback failed
and 5 means the upgrade command failed after an attempted rollback. Missing or
corrupt manifests, missing package archives or version mismatches fail
explicitly. The automatic rollback is a package/file restore, not a boot-level
fallback. See `docs/UPDATE-POLICY.md`, `tests/test-package-rollback.sh` and
the board test evidence in `evidence/2026-12-28-update-health-rollback/`.

## Manual restore by an administrator
The backup is plain tar/dpkg state; restore it manually if needed. The
`dpkg-status` file is a reference copy only and is not fed back into dpkg.
```
sudo tar -xzf /var/backups/corbian/<UTC-TS>/boot.tar.gz -C /boot
sudo tar -xzf /var/backups/corbian/<UTC-TS>/lib-modules.tar.gz -C /lib/modules
```
Review the archive paths before extracting and keep a copy of the current boot
files until the system is verified.

## Recovery when the system is not reachable
- Physical access to the board is required (power cycle, serial console/UART if
  available).
- CorBian recovery media (a dedicated recovery image) is not available yet; it
  is tracked in `docs/ROADMAP.md`.
- If the boot partition can be written from another host or medium, the stock
  backup in `/boot/corbian-stock-backup/stock-original/` can restore the stock
  image and DTB.

## Validation status
- The package upgrade from `1.0.0~exp1` to `1.0.0~exp2` succeeded on the board.
- Stock rollback was validated on hardware on 2026-12-28: `corbian-stock-rollback`
  restored the stock Image/base DTB, the board booted stock kernel
  `7.3.10-edge-sophgo-sg200x-riscv64` (boot_id
  `a6a36bc9-ccf1-4c38-bf8f-bb962fd789df`) with SSH and WLAN available, and was
  then returned to the XTheadVector exp2 channel (boot_id
  `df170fc7-68e3-460b-9b64-0351fab4fb0e`); see
  `evidence/2026-12-28-stock-rollback-hardware/SUMMARY.md`.
  Installation and boot are covered by the board validation run (see
  `evidence/2026-12-27-board-validation/SUMMARY.md`).
- Final XTheadVector test-channel validation 2026-12-28: PASS=24 FAIL=0
  SKIP=0, boot_id `d0abdff6-9937-4ef9-9b81-5f625285294f`; see
  `evidence/2026-12-28-exp2-board-validation/SUMMARY.md`.
- Stable `7.3.10-corevo` 1.0.0 board validation 2026-12-28: cold boot via
  U-Boot and hardware checks passed (PASS=38 FAIL=0 SKIP=1; see
  `evidence/2026-12-28-stable-board-validation/SUMMARY.md`).
- Kexec was tested as a boot/recovery attempt and proved unreliable
  (hang/reset with U-Boot fallback); it is not a supported boot or recovery
  path.

## Locked-root image recovery (v0.3.0 images)

The published v0.3.0 images (build `final-20261231`) were built without the
root password secret and ship a locked root entry (`root:*` in
`/etc/shadow`). The documented initial login (`root` / `corcor`) is rejected
and there is no console login either; the board is not bricked and no data
is lost. Evidence: `evidence/2026-12-31-sd-install/SUMMARY.md`.

1. Board booted from the 0.3.0 SD image: remove the SD card and power-cycle,
   or select eMMC as boot medium. The BootROM boots the eMMC system again
   (golden eMMC/SD images on the build host stay untouched).
2. Set an initial password in the SD rootfs from the booted eMMC system
   (`/dev/mmcblk0p2` is the SD rootfs; the SD data partition
   `/dev/mmcblk0p1` is not touched):
   ```
   mount /dev/mmcblk0p2 /mnt/sdtest
   printf 'root:corcor\n' | chroot /mnt/sdtest /usr/bin/env -i \
     PATH=/usr/sbin:/usr/bin:/sbin:/bin chpasswd
   chroot /mnt/sdtest /usr/bin/env -i PATH=/usr/sbin:/usr/bin:/sbin:/bin \
     chage -d 0 root
   sync; umount /mnt/sdtest
   ```
   A patched test image prepared this way (same procedure, sha256
   `d9c136bf...6367`) exists on the build host; do not treat it as a release
   artifact.
3. After the reboot from SD the first login forces a new password.
4. SD data partition: restore from the golden backup (data tar or raw SD
   image) if the installation test overwrote it.
5. Corrected images: build the rootfs with `CORBIAN_ROOT_PASSWORD_FILE` set
   (the build now fails without it) and rebuild the media with
   `scripts/build-media.sh`; `scripts/rootfs-check-shadow.sh` verifies the
   resulting `etc/shadow` entry.
