# CorBian - Install on eMMC (USB BootROM / CviBurn)

This guide installs CorBian on the Milk-V Duo S eMMC using the USB BootROM
package. The eMMC is written through the vendor USB download tool; no
microSD card is used during flashing.

**Current status (2027-01-02):** the current RISC-V eMMC package is
`CorBian-DuoS-riscv64-emmc-usb.zip` from
[`v0.4.0`](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0)
(151,601,765 B, SHA-256
`cd9243c0700313306261cefb97f907777e9d35137c3b1042a76d51f49a4640f2`, kernel
`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3`); the current ARM64 eMMC package
is `CorBian-DuoS-arm64-emmc-usb.zip` from
[`v0.3.1-arm64`](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64)
(143,150,280 B, SHA-256
`c79a16a441c0fd5db78121df50619c421bc6a5ff3259d5d4da35027f283ebe35`, kernel
`7.3.10-corevo-arm64` `1.0.1`). Both eMMC images were written, read back
(SHA-256 match) and booted on a Milk-V Duo S on 2027-01-02; see
[ARM64-STATUS-20270102.md](ARM64-STATUS-20270102.md) and the main README.
The status block below describes the historical v0.3.1 RISC-V package.

Historical status (2027-01-01, v0.3.1): release 0.3.1, build `final-20261231d`. The exact v0.3.1
eMMC raw image (`armbian.emmc` from `CorBian-DuoS-riscv64-emmc-usb.zip`) was
validated on a Milk-V Duo S on 2027-01-01 by writing it from the SD system to
the on-board eMMC with full read-back SHA-256 verification and booting from
eMMC (SD removed); `corbian-doctor` passed 17/17, C906L and Bluetooth `hci0`
were active. The vendor CviBurn USB BootROM flash path itself was not
exercised for 0.3.1; it was validated on 2026-12-29 with media build
`final-20261229`. Download `CorBian-DuoS-riscv64-emmc-usb.zip` and
`SHA256SUMS` from the [GitHub release](https://github.com/corcor-org/CorBian/releases);
per-release SHA256 hashes are listed in the `SHA256SUMS` asset of the exact
release tag; the status matrix is tracked in
[RELEASE-MANIFEST.md](RELEASE-MANIFEST.md).

The package `CorBian-DuoS-riscv64-emmc-usb.zip` contains:

- `fip.bin` - eMMC bootloader FIP including the C906L heartbeat RTOS
- `armbian.emmc` - CIMG container with the complete CorBian disk image
  (MBR, FAT16 `/boot`, ext4 root); the payload name and `ROOTFS` label are
  kept because the vendor loader expects them, the contents are CorBian
- `partition_emmc.xml` - partition description for CviBurn/CviUsbDownload
- `README.txt`, `SHA256SUMS`

Flashing overwrites the complete eMMC, including its bootloader area. Back up
any important data on the eMMC before you start.

## Requirements

- Milk-V Duo S with eMMC
- Windows PC (CviUsbDownload/CviBurn are Windows tools)
- official Milk-V CviBurn/CviUsbDownload command line tool
  (`CviBurn_v2.0_cli_windows`, `usb_dl.exe` and `cv_dl_magic.bin`; not
  bundled with CorBian) and the official Milk-V USB driver
  (`CviUsbDownloadInstallDriver`, install with administrator rights if not
  already installed)
- USB-C data cable connected directly to the PC (avoid USB hubs)
- release files: `CorBian-DuoS-riscv64-emmc-usb.zip` and `SHA256SUMS`

Official Milk-V downloads (not bundled with CorBian; the vendor archive includes
no license file, so link to Milk-V instead of redistributing it):

- CviBurn command line tool (`CviBurn_v2.0_cli_windows.zip`):
  https://github.com/milkv-duo/duo-buildroot-sdk/releases/download/Duo-V1.1.0/CviBurn_v2.0_cli_windows.zip
- USB download driver (`CviUsbDownloadInstallDriver.zip`):
  https://github.com/milkv-duo/duo-buildroot-sdk/releases/download/Duo-V1.1.0/CviUsbDownloadInstallDriver.zip
- Vendor Duo S documentation:
  https://milkv.io/docs/duo/getting-started/duos

## 1. Verify the package

Linux / macOS:

```
sha256sum -c SHA256SUMS --ignore-missing
```

Windows:

```
certutil -hashfile CorBian-DuoS-riscv64-emmc-usb.zip SHA256
```

Compare the result with the matching line in `SHA256SUMS` before flashing.

## 2. Prepare the CviBurn directory

1. Install the Milk-V USB download driver if it is not installed yet.
2. Extract the official CviBurn tool to a working directory, for example
   `C:\tools\CviBurn_v2.0_cli_windows`. The directory must contain
   `usb_dl.exe` and `cv_dl_magic.bin`.
3. Create a `rom` subdirectory inside that directory.
4. Extract the CorBian package `CorBian-DuoS-riscv64-emmc-usb.zip` into
   `rom\` so that `fip.bin`, `armbian.emmc` and `partition_emmc.xml` are
   directly inside `rom\` (not in a nested extra folder).

Example layout:

```
C:\tools\CviBurn_v2.0_cli_windows\
  cv_dl_magic.bin
  usb_dl.exe
  rom\
    armbian.emmc
    fip.bin
    partition_emmc.xml
```

## 3. Flash the eMMC

1. Open a PowerShell or cmd window in the CviBurn directory and start the
   tool:

   ```
   .\usb_dl.exe -s linux -c cv181x -i .\rom
   ```

   The tool waits for the device.

2. **Remove the microSD card from the Duo S.**
3. Hold the recovery button on the Duo S, connect the USB-C data cable to the
   PC, keep the button pressed for about 1-2 seconds, then release it. The
   board powers up in USB BootROM download mode; the tool reports the device
   (`vid=0x3346 pid=0x1000`) and starts writing.
4. Wait until the tool reports `USB download complete` and exits with code 0.
   The full raw image is about 1.6 GB; flashing can take several minutes.
   **Do not unplug USB-C or remove power while flashing is in progress.**
5. If the tool reports USB errors, timeouts or no device, do not assume the
   flash succeeded: stop, unplug and reconnect USB-C, and retry from the
   device detection step. The same tool with the same package can reflash the
   eMMC at any time.

When flashing completes, the board restarts automatically. Unplug the USB-C
cable if needed, keep the microSD card removed, and power the board on. The
BootROM tries SD first, so with no microSD card it boots from eMMC.

## 4. First login

- **User:** `root`
- **Initial password:** `corcor`
- The initial root password is **expired**. On the first console or SSH login
  the system forces a new password before starting a shell
  (`chage -d 0 root`; `passwd` prompts for the current and new password).
- `apt`, `dpkg`, `sudo`, `openssh-server`, `wpa_supplicant` and systemd-networkd
  are preinstalled and enabled. Wired LAN uses DHCP; Wi-Fi needs credentials
  in `/etc/wpa_supplicant/wpa_supplicant-wlan0.conf`.
- `systemd-timesyncd` is installed and enabled for NTP clock sync once the
  network is up.
- SSH password authentication is enabled for the installation phase:
  `PermitRootLogin yes`, `PasswordAuthentication yes`,
  `KbdInteractiveAuthentication no` (password method only). Use the direct
  USB-C connection or a trusted local network until you have changed the
  password.

### Connection paths

1. **USB-C network (CDC-NCM gadget):** connect USB-C data to the host. The
   board exposes `usb0` as `192.168.42.1/24` with DHCP pool
   `192.168.42.136`-`139` (fixed MACs: host `02:c0:42:00:00:01`, device
   `02:c0:42:00:00:02`). On Windows the adapter appears as
   "UsbNcm Host Device". Then run:

   ```
   ssh root@192.168.42.1
   ```

2. **Serial console (recommended during bring-up):** 3.3 V USB-UART adapter
   on debug header J3: adapter RX to board pin 8 (UART0_TX), adapter TX to
   board pin 10 (UART0_RX), GND to pin 6. Parameters: 115200 8N1. Do not use
   J4 (1.8 V). Login on `ttyS0`.
3. **Wired Ethernet:** `eth0` uses DHCP when a cable is connected.
4. **WLAN (AIC8800):** public images ship no Wi-Fi credentials. Configure
   `/etc/wpa_supplicant/wpa_supplicant-wlan0.conf` (a 64-hex PSK must be
   unquoted; a passphrase is quoted), then
   `systemctl restart wpa_supplicant@wlan0`. Do not publish credentials or
   images containing them.

The first boot creates a unique machine-id, hostname (`corbian-<id>`), SSH
host keys and the first-boot marker; it takes roughly one minute.

## 5. Security hardening after installation (recommended)

The initial SSH password login exists only so that the first installation
login works. After changing the root password, switch SSH to key-only
authentication and disable root password access over SSH:

1. Add your public key for root:

   ```
   mkdir -p /root/.ssh && chmod 700 /root/.ssh
   echo 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAA... user@example' >> /root/.ssh/authorized_keys
   chmod 600 /root/.ssh/authorized_keys
   ```

2. Create a local SSH drop-in that overrides the package drop-in
   `/etc/ssh/sshd_config.d/10-corbian.conf`:

   ```
   /etc/ssh/sshd_config.d/20-local.conf:

   PermitRootLogin prohibit-password
   PasswordAuthentication no
   KbdInteractiveAuthentication no
   ```

3. Test and reload:

   ```
   sshd -t && systemctl reload ssh
   ```

4. Verify key-based login in a second session before closing the current
   one. Keep the root password for the serial/local console as recovery
   access; root password login over SSH is now disabled.

## 6. Verify the eMMC installation

```
uname -r
findmnt -no SOURCE,FSTYPE,UUID / /boot
systemctl --failed
```

Expected for the current images (see the `SHA256SUMS` asset of the exact
release tag and [RELEASE-MANIFEST.md](RELEASE-MANIFEST.md)):

- kernel `7.3.10-corevo-xtheadvector-exp` (`1.0.0~exp2`), the experimental
  XTheadVector kernel booted by the v0.3.1 install images (the APT
  `experimental` pin applies to APT packages only; the conservative
  `7.3.10-corevo` kernel is a separate experimental APT package),
- root filesystem on eMMC with UUID
  `c0b1a002-0000-4000-8000-000000000002` (ext4),
- `/boot` on the FAT partition with UUID `4342-3032` (label `CORBIANBOOT`),
- no failed systemd units.

The eMMC and SD images use different filesystem UUIDs (SD root
`c0b1a001-0000-4000-8000-000000000001`, SD `/boot` `4342-3031`), so the UUIDs
prove which medium booted, independent of kernel device names such as
`mmcblk0` or `mmcblk1`.

## 7. Recovery and notes

- Reflash the eMMC with the same CviBurn package at any time; the USB BootROM
  path works even if the eMMC bootloader or filesystem is damaged.
- The SD-card image is independent of the eMMC image. Because the BootROM
  tries SD first, insert a bootable microSD card to boot the SD image and
  remove it to boot the eMMC image.
- No manual raw writes to eMMC `boot0`/`boot1` are required; the BootROM and
  CviBurn handle the hardware boot area.
- For updates see [UPDATE-POLICY.md](UPDATE-POLICY.md), for recovery
  [RECOVERY.md](RECOVERY.md), and for shared connection details
  [INSTALLATION.md](INSTALLATION.md).

## 8. On-board installation from SD to eMMC (`corbian-install-emmc`)

The repository ships `board/corbian-install-emmc.sh` (referred to here as
`corbian-install-emmc`). It clones the running CorBian system on the microSD
card directly onto the on-board eMMC with Linux tools only, so no Windows PC
and no CviBurn are required. Status: implemented and host-tested with image
files (`tests/test-install-emmc.sh`); not yet run on hardware (tracked in
[ROADMAP-2027.md](ROADMAP-2027.md), P0-1).

### Requirements

- Boot from the microSD card with the CorBian system to copy (source `/` is
  ext4, source `/boot` is vfat).
- Target eMMC `/dev/mmcblk1` must not be mounted or active; partitions, swap,
  boot devices and mounts of the target device family are rejected. The
  installer must be run from the SD card and as root (uid 0).
- Mandatory tools: `mkfs.vfat`, `fsck.vfat` (dosfstools); `mke2fs`, `e2fsck`,
  `debugfs` (e2fsprogs); `sfdisk`, `findmnt`, `blkid` (util-linux); `dd`,
  `sha256sum`, `df` (coreutils); `tar`. Optional: `rsync` (otherwise a `tar`
  pipeline), `mcopy`/`mdir` (mtools; otherwise a temporary vfat mount, block
  device target or `CORBIAN_EMMC_ALLOW_MOUNT=1`), `uuidgen`.
- FIP source with matching SHA256 file: default packaged
  `fip-duos-emmc.bin` (or `/boot/fip.bin` fallback), overridable with
  `--fip-source FILE` and `--fip-sha256 FILE`. The FIP must be 512-byte
  aligned, at most 1 MiB and match its expected SHA256.

### Modes and options

```
corbian-install-emmc --target /dev/mmcblk1            # dry-run (default)
corbian-install-emmc --target /dev/mmcblk1 --yes      # write eMMC
corbian-install-emmc --target /dev/mmcblk1 --verify-only
```

- Default without `--yes` (or with `--dry-run`) is a preflight only: no
  writes, prints source/target, layout, fresh UUIDs and FIP details, then
  `DRY-RUN: ... no writes performed`.
- `--yes` performs the write and is mutually exclusive with `--dry-run` and
  `--verify-only`.
- `--verify-only` checks an existing target without writing: layout, fsck,
  UUIDs, `image-medium`, `fstab`, reset state, boot files, FIP copies and a
  sample of file hashes.
- `--target PATH` is required (`/dev/mmcblk1` on the board, or an image file
  in host tests). Further options: `--source DIR`, `--source-boot DIR`,
  `--fip-source FILE`, `--fip-sha256 FILE`, `--boot-fip FILE`.
- Exit codes: `0` success, `2` preflight/config error, `3` write error,
  `4` verification error.

### Backup before writing

On a block device target the installer first saves the old boot areas and
partition table under `/var/backups/corbian/install-emmc/<UTC>/`
(`<UTC>` = `YYYYMMDDTHHMMSSZ`): `boot0.bin`, `boot1.bin` (8192 sectors each
when present) and `sfdisk.txt`. The path is logged. No backup is written for
image-file test targets.

### Layout and boot files

- MBR/dos disk id `0x43423032`.
- Partition 1: start sector 2048, 524288 sectors (256 MiB), type `c` (W95
  FAT, LBA), bootable, FAT16 label `CORBIANBOOT`.
- Partition 2: start sector 526336, type `83` (Linux), remaining size aligned
  to 2048 sectors, ext4; minimum 2621440 sectors plus source used space and a
  64 MiB reserve.
- Fresh filesystem identifiers (new ext4 root UUID and new FAT volume id) are
  generated and never reuse the fixed SD/eMMC image UUIDs or the source
  `image-medium` values. The installer writes `/etc/corbian/image-medium`
  with four lines (`medium=emmc`, `root_uuid=...`, `boot_fat_uuid=...`,
  `fip_medium=emmc`), matching `/etc/fstab` entries for `/` (ext4) and
  `/boot` (vfat, no `nofail`), and updates `corbian.env` on the boot FAT with
  `rootdev=UUID=<new root UUID>`.
- The boot FAT receives `boot.cmd`, `boot.scr`, `Image`, `uInitrd`, DTB and
  overlays, `fip.bin`, `corbian.env` and `sophgo-storage.txt` containing
  `emmc`.
- The eMMC FIP is written only to eMMC `boot0` at sectors 0 and 2048 (same
  offsets as the FIP install tooling and `corbian-firmware-fip`). `boot0`
  size is checked (8192 sectors), read-only protection is cleared and
  restored, and both copies are read back and SHA256-checked. `boot1` is only
  backed up, never written.

### First-boot reset

The clone clears `/etc/machine-id`, removes `/etc/ssh/ssh_host_*` host keys,
sets hostname `corbian-duos` (and `127.0.1.1 corbian-duos` in `/etc/hosts`),
removes the first-boot markers under `/var/lib/corbian/`, and clears
`/var/log`, `/tmp` (mode 1777) and the ext4 `/boot`. The first boot on eMMC
therefore generates new machine-id, host keys and hostname.

### Resources and verification space

Writing stages the root tree and filesystem images in a temporary directory
under `TMPDIR` (or `/tmp`). `--verify-only` and the final verification copy
the FAT and ext4 partitions into `CORBIAN_EMMC_TMPDIR`, falling back to
`TMPDIR`, then `/tmp`; free space is checked with `df` before copying (about
the root partition size plus staging overhead) and the run exits with code 4
if space is insufficient. On the board, point `CORBIAN_EMMC_TMPDIR` to a
directory on the SD card with enough free space; using `/tmp` logs a warning
because it may be a small tmpfs.

### Rollback and recovery

The SD system and its boot files are not modified. If anything fails, the
backup under `/var/backups/corbian/install-emmc/<UTC>/` keeps the previous
eMMC boot areas and partition table; the eMMC can also be reflashed with the
CviBurn USB BootROM package or restored from a golden image as described in
[RECOVERY.md](RECOVERY.md). The BootROM tries the SD card first, so a bootable
SD card remains the recovery path.

Warning: never run the installer from an eMMC boot against the same eMMC
(booted from eMMC, `/` and `/boot` are on `/dev/mmcblk1p*`). The preflight
rejects mounted or active targets with exit code 2; do not bypass it.

## Copy-paste prompt for an AI assistant

Copy this block to a shell-capable AI assistant or a chat assistant
guiding you through this installation (also collected in
[AI-INSTALL-PROMPTS.md](AI-INSTALL-PROMPTS.md)):

````text
Help me install CorBian on the eMMC of a Milk-V Duo S using the USB BootROM / CviBurn package.

Target: Milk-V Duo S with eMMC, Windows PC, official Milk-V CviBurn/CviUsbDownload CLI tool (usb_dl.exe, cv_dl_magic.bin) and the CviUsbDownloadInstallDriver driver installed (not bundled with CorBian).
Release files: CorBian-DuoS-riscv64-emmc-usb.zip and SHA256SUMS from the same CorBian release.
Warning: flashing overwrites the complete eMMC including its bootloader. Ask me to back up important eMMC data first.

Rules:
- Verify the SHA256 of CorBian-DuoS-riscv64-emmc-usb.zip against SHA256SUMS first. Stop on mismatch.
- Never guess or write raw boot0/boot1 devices; only use the official CviBurn USB BootROM procedure below.
- Do not unplug USB-C or remove power while flashing.
- First login on the image is root with initial password corcor. It is expired and forces a new password on the first console or SSH login. Tell me to change it immediately. Do not write passwords or Wi-Fi credentials into repositories, logs or public files.
- After login, switch SSH to key-only authentication and disable root password login over SSH: add the user's OpenSSH public key to /root/.ssh/authorized_keys , create /etc/ssh/sshd_config.d/20-local.conf with:
  PermitRootLogin prohibit-password
  PasswordAuthentication no
  KbdInteractiveAuthentication no
then run `sshd -t && systemctl reload ssh` and verify key login in a second session before closing the current one. Keep the root password for serial/local console recovery. Never put passwords, API keys, tokens or Wi-Fi credentials into repositories, logs or public files.

Steps:
1. Verify checksum with `certutil -hashfile CorBian-DuoS-riscv64-emmc-usb.zip SHA256` and compare with SHA256SUMS.
2. Extract the official CviBurn tool to a folder (for example C:/tools/CviBurn_v2.0_cli_windows) containing usb_dl.exe and cv_dl_magic.bin; create a `rom` subfolder.
3. Extract fip.bin, armbian.emmc and partition_emmc.xml from CorBian-DuoS-riscv64-emmc-usb.zip directly into `rom` (not into a nested folder).
4. Open PowerShell/cmd in the CviBurn folder and start `.\usb_dl.exe -s linux -c cv181x -i .\rom`; wait until it waits for the USB device.
5. Physical steps (guide me step by step): remove the microSD card from the board; hold the recovery button; connect USB-C data directly to the PC; keep the button pressed for about 1-2 seconds; release it. The tool should detect VID 0x3346 PID 0x1000 and show flashing progress.
6. Wait until the tool prints `USB download complete` and exits with code 0. The image is about 1.6 GB and flashing can take several minutes. On errors or timeouts, tell me to stop, reconnect USB-C and retry instead of assuming success.
7. After completion the board restarts. Keep the microSD card removed; power the board on; it boots from eMMC because the BootROM tries SD first.
8. Connect via USB-C NCM gadget `ssh root@192.168.42.1` (DHCP pool 192.168.42.136-139; fixed USB MACs) or serial console ttyS0 115200 8N1 (J3 pin 6 GND, pin 8 UART0_TX, pin 10 UART0_RX, 3.3 V TTL; never J4). Log in as root / corcor and set a new root password when prompted. Apply the SSH hardening above.
9. Verify `uname -r` (expect 7.3.10-corevo-xtheadvector-exp), `findmnt -no SOURCE,FSTYPE,UUID / /boot` (root UUID c0b1a002-0000-4000-8000-000000000002, /boot UUID 4342-3032) and `systemctl --failed`.

Ask me before every destructive command and guide me through the physical steps. Report what succeeded and any failure honestly.
````

## C906L RTOS heartbeat fix (APT update)

If the C906L mailbox returns EIO or the CMDQU IRQ stays at 0 on an eMMC
installation, update the bootloader package with `sudo apt update && sudo
apt upgrade && sudo reboot`. `corbian-platform` 0.1.10 depends on
`corbian-firmware-fip` 0.1.0, which installs the working FIP into
`/boot/fip.bin` and both eMMC boot0 copies. See
[C906L RTOS heartbeat fix](INSTALLATION.md#c906l-rtos-heartbeat-fix-via-apt-2026-12-29-issue-1).
