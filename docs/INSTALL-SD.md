# CorBian - Install on SD card

This guide installs CorBian on a Milk-V Duo S from the SD-card image. The
image is a complete Debian 13 (Trixie) riscv64 system with the CorBian kernel
and device tree, minimal initramfs, boot script and the FIP with the C906L
RTOS heartbeat.

**Current status (2027-01-02):** the current RISC-V release is
[`v0.4.0`](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0) (build
`0.4.0-candidate-20270102`): `CorBian-DuoS-riscv64-sd.img.xz` (113,041,328 B,
SHA-256
`2ee8655ffb693a1c8c6d280a3c9582a954f9710661f24ad9290bcce919ec7d6d`, kernel
`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3`), validated on a Milk-V Duo S
on 2027-01-02. The current ARM64 SD image is `CorBian-DuoS-arm64-sd.img.xz`
from [`v0.3.1-arm64`](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64)
(97,005,748 B, SHA-256
`b9be45dffe0353e9cabdb4fda8bb252e14a69147ef8fc17c47026fc77d2f5c1d`, kernel
`7.3.10-corevo-arm64` `1.0.1`), also validated on 2027-01-02; see
[ARM64-STATUS-20270102.md](ARM64-STATUS-20270102.md). The steps below apply
to both images; the status block and checksum table further down describe the
historical v0.3.1 RISC-V images.

Historical status (2027-01-01, v0.3.1): release 0.3.1, build `final-20261231d`. The SD-card
image was validated on a Milk-V Duo S on 2027-01-01: the written image was
verified by read-back, the board cold-booted from the SD card,
`corbian-doctor` passed 17/17 checks, `c906l-ctrl status` reported ok/running=1,
`corbian-mailbox-ping` reported 1000/1000 replies, the Bluetooth controller
`hci0` was active and there were 0 failed systemd units. Download the image
and `SHA256SUMS` from the [GitHub release](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1);
per-release SHA256 hashes are listed in the `SHA256SUMS` asset of the exact
release tag; the status matrix is tracked in
[RELEASE-MANIFEST.md](RELEASE-MANIFEST.md).

Host summaries and copy-paste AI prompts for Windows, Linux and macOS in six languages:
[INSTALLER-WINDOWS-LINUX-MACOS.md](INSTALLER-WINDOWS-LINUX-MACOS.md).

## Requirements

- Milk-V Duo S (Sophgo SG2000, 512 MB RAM)
- microSD card (at least 2 GB; 8 GB or larger recommended) and card reader
- Windows, Linux or macOS host
- 5 V USB-C power supply or USB-C cable to the host
- optional: 3.3 V USB-UART adapter for the serial console
- release files: `CorBian-DuoS-riscv64-sd.img.xz` and `SHA256SUMS`

## 1. Download and verify

Download the SD image and the release `SHA256SUMS` from the same release.

Linux / macOS:

```
sha256sum -c SHA256SUMS --ignore-missing
```

Windows (PowerShell or cmd):

```
certutil -hashfile CorBian-DuoS-riscv64-sd.img.xz SHA256
```

Compare the output with the matching line in `SHA256SUMS`. Do not write an
image whose checksum does not match.

## 2. Write the image to the microSD card

The image is a raw complete-disk image (MBR partition table, FAT16 boot
partition labeled `CORBIANBOOT`, ext4 root partition) and is written to the
whole card device, not to a partition and not by copying the file onto a
formatted card. Writing erases all data on the card.

Linux:

```
lsblk
xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress
sync
```

Replace `/dev/sdX` with the whole-card device (for example `/dev/sdb`, never
`/dev/sdb1`). Check `lsblk` before running the command.

Windows:

- Write `CorBian-DuoS-riscv64-sd.img.xz` with balenaEtcher or Raspberry Pi
  Imager ("Use custom image"). If the tool does not accept `.xz`, extract the
  image first (for example with 7-Zip) and write the resulting `.img` file
  with balenaEtcher or Win32DiskImager.

macOS:

```
xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=/dev/rdiskN bs=4m
```

## 3. No preinstalled extra users or keys

The images ship only the `root` account. There is no preinstalled non-root user and
no authorized_keys file; add your own SSH public key after the first login (see
section 5).

## 4. Boot

1. Insert the microSD card into the Milk-V Duo S.
2. Connect power (USB-C) or the USB-C data cable to the host.
3. The BootROM tries the SD card first. Keep the card inserted while running
   from SD.

Optional serial console: connect a 3.3 V USB-UART adapter to the debug header
J3: adapter RX to board pin 8 (UART0_TX), adapter TX to board pin 10
(UART0_RX), GND to pin 6. Parameters: 115200 8N1. Do not use header J4
(1.8 V). The systemd getty is available on `ttyS0` (`console=ttyS0,115200`).

The first boot creates a unique machine-id, hostname (`corbian-<id>`), SSH
host keys and the first-boot marker. It takes roughly one minute.

## 5. First login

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
   `192.168.42.136`-`139` (host MAC `02:c0:42:00:00:01`, device MAC
   `02:c0:42:00:00:02`, fixed across reboots). On Windows the adapter appears
   as "UsbNcm Host Device". Then run:

   ```
   ssh root@192.168.42.1
   ```

2. **Serial console:** log in at the `ttyS0` prompt (see section 4).
3. **Wired Ethernet:** `eth0` uses DHCP when a cable is connected.
4. **WLAN (AIC8800):** public images ship no Wi-Fi credentials. Configure
   `/etc/wpa_supplicant/wpa_supplicant-wlan0.conf` (a 64-hex PSK must be
   unquoted; a passphrase is quoted), then
   `systemctl restart wpa_supplicant@wlan0`. Do not publish credentials or
   images containing them.

After the first login, change the root password when prompted. The serial
console and the USB-NCM connection remain available as recovery paths.

## 6. Security hardening after installation (recommended)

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
   `/etc/ssh/sshd_config.d/10-corbian.conf` (local drop-ins are loaded after
   it and survive package updates):

   ```
   /etc/ssh/sshd_config.d/20-local.conf:

   PermitRootLogin prohibit-password
   PasswordAuthentication no
   KbdInteractiveAuthentication no
   ```

3. Test the configuration and reload the SSH daemon:

   ```
   sshd -t && systemctl reload ssh
   ```

4. Verify key-based login in a second session before closing your current
   session. Keep the root password for the serial/local console as recovery
   access; root password login over SSH is now disabled.

## 7. Verify the installation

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
- root filesystem on the SD card with UUID
  `c0b1a001-0000-4000-8000-000000000001` (ext4),
- `/boot` on the FAT partition with UUID `4342-3031` (label `CORBIANBOOT`),
- no failed systemd units.

Device names can differ depending on whether an eMMC is also present; the
filesystem UUIDs identify the SD installation unambiguously.

## 8. Notes and recovery

- The microSD card must stay inserted while running from SD. The BootROM
  tries SD first and falls back to eMMC only if SD initialisation fails.
  Keep the SD UUIDs above in mind if the board unexpectedly boots an older
  eMMC installation.
- Rewriting the card with the same image reproduces a clean installation.
- For updates see [UPDATE-POLICY.md](UPDATE-POLICY.md), for recovery
  [RECOVERY.md](RECOVERY.md), and for shared connection details
  [INSTALLATION.md](INSTALLATION.md).

## Copy-paste prompt for an AI assistant

Copy this block to a shell-capable AI assistant or a chat assistant
guiding you through this installation (also collected in
[AI-INSTALL-PROMPTS.md](AI-INSTALL-PROMPTS.md)):

````text
Install CorBian on a Milk-V Duo S from the official SD-card image.

Target: Milk-V Duo S (Sophgo SG2000, 512 MB). Host for writing the card: <Windows|Linux|macOS>.
Release files: CorBian-DuoS-riscv64-sd.img.xz and SHA256SUMS from the same CorBian release.

Rules:
- Never guess a block device. Ask me to confirm the whole microSD card device (for example /dev/sdX or diskN) before writing; writing erases the card.
- Verify the SHA256 of the .xz against SHA256SUMS before writing and stop on a mismatch.
- Write the raw decompressed image to the whole card (not to a partition and not by copying the file onto a formatted card).
- Do not flash or modify the eMMC, boot0/boot1 or the board bootloader.
- First login on the image is root with initial password corcor. It is expired and forces a new password on the first console or SSH login. Tell me to change it immediately. Do not write passwords or Wi-Fi credentials into repositories, logs or public files.
- After login, switch SSH to key-only authentication and disable root password login over SSH: add the user's OpenSSH public key to /root/.ssh/authorized_keys , create /etc/ssh/sshd_config.d/20-local.conf with:
  PermitRootLogin prohibit-password
  PasswordAuthentication no
  KbdInteractiveAuthentication no
then run `sshd -t && systemctl reload ssh` and verify key login in a second session before closing the current one. Keep the root password for serial/local console recovery. Never put passwords, API keys, tokens or Wi-Fi credentials into repositories, logs or public files.

Steps:
1. Verify checksum: Linux/macOS `sha256sum -c SHA256SUMS --ignore-missing`; Windows `certutil -hashfile CorBian-DuoS-riscv64-sd.img.xz SHA256`.
2. Write the image: Linux `xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=<WHOLE_CARD_DEVICE> bs=4M conv=fsync status=progress && sync`; Windows use balenaEtcher or Raspberry Pi Imager custom image (extract the .img first if the tool does not accept .xz).
4. Insert the microSD card, connect power via USB-C. The BootROM tries SD first; keep the card inserted. First boot takes about one minute.
5. Connect via USB-C NCM gadget `ssh root@192.168.42.1` (DHCP pool 192.168.42.136-139; fixed USB MACs), or serial console ttyS0 115200 8N1 (J3 pin 6 GND, pin 8 UART0_TX, pin 10 UART0_RX, 3.3 V TTL; never use J4), or wired eth0 DHCP.
6. Log in as root / corcor and set a new root password when prompted. Apply the SSH hardening above. Verify with `uname -r` (expect 7.3.10-corevo-xtheadvector-exp), `findmnt -no SOURCE,FSTYPE,UUID / /boot` (root UUID c0b1a001-0000-4000-8000-000000000001, /boot UUID 4342-3031) and `systemctl --failed`.

Ask me before every destructive command and guide me through the physical steps. Report what succeeded and any failure honestly.
````

## C906L RTOS heartbeat

The 0.3.1 images (build `final-20261231d`) ship the validated C906L heartbeat
FIP (`740ee66c...8a78` on eMMC; the SD hybrid FIP `b8f1c1bf...9941` was
validated with the 0.3.1 SD image). On the validated SD and eMMC systems
`corbian-mailbox-ping` reports 1000/1000 replies with 0 errors. For
background see
[C906L RTOS heartbeat fix](INSTALLATION.md#c906l-rtos-heartbeat-fix-via-apt-2026-12-29-issue-1).
