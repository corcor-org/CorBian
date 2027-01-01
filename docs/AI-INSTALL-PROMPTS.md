# CorBian - Copy-paste prompts for AI assistants

Project context: CorBian is a Debian 13 (Trixie) Linux distribution for the
Milk-V Duo S (Sophgo SG2000, RISC-V 64-bit), release 0.3.1 (build
`final-20261231d`). Website: https://corbian.corcor.org/ - AI summary:
https://corbian.corcor.org/llms.txt - Release:
https://github.com/corcor-org/CorBian/releases/tag/v0.3.1 - Overview:
[../README.md](../README.md) - Documentation index: [README.md](README.md).
The v0.3.1 images boot the experimental XTheadVector kernel
`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`; the APT `experimental` pin
(Pin-Priority -10) applies to APT package installation only and is independent
of the kernel booted by an image.

These prompts can be copied to a shell-capable AI assistant or a chat-based
assistant that guides you through the installation. They contain placeholders
in angle brackets and never contain real credentials. The documented initial
image login `root` / `corcor` is a public exception for the SD-card and eMMC
images (the password is expired and must be changed on first login; Debian
migrations keep the existing Debian credentials).

- **Windows / Linux / macOS installer guide (6 languages, with copy-paste prompts):** [INSTALLER-WINDOWS-LINUX-MACOS.md](INSTALLER-WINDOWS-LINUX-MACOS.md)

- [SD-card prompt](#sd-card-installation) (details: [INSTALL-SD.md](INSTALL-SD.md))
- [eMMC prompt](#emmc-installation) (details: [INSTALL-EMMC.md](INSTALL-EMMC.md))
- [Debian-to-CorBian prompt](#debian-to-corbian) (details: [INSTALL-DEBIAN.md](INSTALL-DEBIAN.md))

## SD-card installation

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

## eMMC installation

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

## Debian to CorBian

````text
Help me add CorBian to an existing Debian 13 (Trixie) riscv64 installation on a Milk-V Duo S without reflashing the system.

Target: Milk-V Duo S already running Debian 13 Trixie riscv64. The existing Debian root password and user accounts stay unchanged; this method does not set the image initial password root / corcor.

Rules:
- Do not run this on a system whose / or /boot layout differs from the preflight requirements; the CorBian kernel/DTB packages are fail-closed and will abort without changes. Stop and report the preflight mismatch instead of forcing anything.
- Back up /boot before installing packages. Do not flash FIP/bootloader or overwrite uInitrd/boot.scr.
- Both kernel channels are in the APT experimental component (Pin-Priority -10) and must be installed by exact version. This APT opt-in is independent of the install images, which boot the experimental XTheadVector kernel 7.3.10-corevo-xtheadvector-exp (1.0.0~exp2). For this existing Debian system, ask me which channel I want: conservative 7.3.10-corevo (1.0.0, without XTheadVector) or experimental XTheadVector 7.3.10-corevo-xtheadvector-exp (1.0.0~exp2).
- Keep a serial console connection recommended for the first reboot.
- After login, switch SSH to key-only authentication and disable root password login over SSH: add the user's OpenSSH public key to /root/.ssh/authorized_keys , create /etc/ssh/sshd_config.d/20-local.conf with:
  PermitRootLogin prohibit-password
  PasswordAuthentication no
  KbdInteractiveAuthentication no
then run `sshd -t && systemctl reload ssh` and verify key login in a second session before closing the current one. Keep the root password for serial/local console recovery. Never put passwords, API keys, tokens or Wi-Fi credentials into repositories, logs or public files.
- Public exception note: the image initial login root / corcor is documented for the SD/eMMC images only and is not used by this Debian migration.

Preflight checks:
1. Run `uname -m` (expect riscv64), `cat /etc/debian_version` (expect 13.x / trixie), `tr -d "\0" < /proc/device-tree/model` (expect Milk-V Duo S), `findmnt -no SOURCE,FSTYPE,TARGET /` and `findmnt -no SOURCE,FSTYPE,TARGET /boot` (root and /boot must be separate partitions on the same mmcblk device; /boot must be vfat), `ls -l /boot/uInitrd`, `ls -l /boot/corbian.env /boot/corbian.env`, `df -h /boot` (at least 16 MiB free).
2. Ensure every overlay listed in the boot environment file exists as /boot/overlay-user/<name>.dtbo and /lib/firmware is non-empty.

Repository and installation:
3. Install the CorBian archive key from https://corbian.corcor.org/apt/corbian-archive-keyring.gpg into /usr/share/keyrings/corbian-archive-keyring.gpg and verify the fingerprint 5ACB75AB65C257A0CBF7B8716DF9DA8B6C860E7F with `gpg --show-keys --with-fingerprint`.
4. Create /etc/apt/sources.list.d/corbian.sources with Types: deb, URIs: https://corbian.corcor.org/apt/, Suites: trixie, Components: main, Architectures: riscv64, Signed-By: /usr/share/keyrings/corbian-archive-keyring.gpg, then run `sudo apt update`.
5. Run `sudo apt install corbian-keyring corbian-repo corbian-hw-detect`, `sudo apt update`, `corbian-hw-detect --format profile` (expect milkv-duos-sg2000-c906) and `apt-cache policy | grep -A2 -B2 CorBian`.
6. Install the chosen channel by exact version with apt-get install, for example:
   `sudo apt-get install corbian-linux-image-7.3.10-corevo-xtheadvector-exp=1.0.0~exp2 corbian-linux-dtb-7.3.10-corevo-xtheadvector-exp=1.0.0~exp2`
   or `sudo apt-get install corbian-linux-image-7.3.10-corevo=1.0.0 corbian-linux-dtb-7.3.10-corevo=1.0.0`.
7. Reboot with `sudo reboot`, reconnect, verify `uname -r` (7.3.10-corevo-xtheadvector-exp or 7.3.10-corevo), `systemctl status corbian-boot-confirm --no-pager` and `ls -l /var/lib/corbian/`.
8. Harden SSH as described above. For rollback, `sudo corbian-stock-rollback` restores the stock kernel image and base DTB and requires a reboot.

Ask me before every destructive command and report what succeeded and any failure honestly.
````

## Notes for AI assistants

- Always verify checksums and release file names before running commands.
- Never print, commit or upload real passwords, API keys, tokens, private keys
  or Wi-Fi credentials. The Wi-Fi SSID alone is not a secret, the PSK is.
- Prefer explicit confirmation before formatting, flashing or rebooting a board.
