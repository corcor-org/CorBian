# CorBian - Installation

CorBian is built on Debian 13 (trixie). Installation is performed on a
Milk-V Duo S (Sophgo SG2000), on RISC-V 64-bit (`riscv64`) or ARM64
(`arm64`).

**Current status (2027-01-02):** current releases are
[`v0.4.0`](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0)
(RISC-V, build `0.4.0-candidate-20270102`, kernel
`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3`) and
[`v0.3.1-arm64`](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64)
(ARM64, build `arm64-full` / Run6, kernel `7.3.10-corevo-arm64` `1.0.1`).
Both were validated on a Milk-V Duo S on 2027-01-02 (SD and eMMC read-back
and boot, forced root password change, `corbian-doctor` 17/17 PASS, C906L,
WLAN/NTP/APT, reboot). The APT repository is multi-arch (`riscv64` + `arm64`).
See [RELEASE-MANIFEST.md](RELEASE-MANIFEST.md),
[ARM64-STATUS-20270102.md](ARM64-STATUS-20270102.md) and the main README.

Historical status (2027-01-01, v0.3.1): release 0.3.1, build `final-20261231d`. The exact v0.3.1
SD and eMMC images were validated on a Milk-V Duo S on 2027-01-01 (boot,
`corbian-doctor` 17/17 PASS, C906L, Bluetooth `hci0`, WLAN/SSH, APT). The
v0.3.0 images are superseded (locked root account; do not use). The v0.3.1
images boot the experimental XTheadVector kernel
`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`; the APT `experimental` pin
(Pin-Priority -10) applies to APT package installation only. Per-release
SHA256 hashes are in the `SHA256SUMS` asset of the exact release tag; see
[RELEASE-MANIFEST.md](RELEASE-MANIFEST.md) for the status matrix.

## Installation paths

- [Install on SD card](INSTALL-SD.md)
- [Install on eMMC (USB BootROM / CviBurn)](INSTALL-EMMC.md)
- [Install on an existing Debian 13 system](INSTALL-DEBIAN.md)
- [Installer guide for Windows, Linux and macOS (6 languages)](INSTALLER-WINDOWS-LINUX-MACOS.md)
- [Copy-paste prompts for AI assistants](AI-INSTALL-PROMPTS.md)

The image guides cover the first login (user `root`, initial password
`corcor`, forced password change), the connection paths and the recommended
SSH hardening (key-only SSH, root password login disabled over SSH). The
shared first-boot and APT details follow below.

## Install images: first boot and connection

CorBian install images are produced for two media:

- **SD card** (`CorBian-DuoS-riscv64-sd.img.xz`): decompress and write the raw
  image to a microSD card (for example with `xz -dc IMAGE | dd of=/dev/sdX
  bs=4M conv=fsync` on Linux or Raspberry Pi Imager / balenaEtcher on
  Windows). The Milk-V Duo S BootROM tries the SD card first; if no SD card
  is inserted or SD initialisation fails, it falls back to eMMC.
- **eMMC** (`CorBian-DuoS-riscv64-emmc-usb.zip`): USB BootROM package for the
  vendor CviBurn/CviUsbDownload tool. Remove the microSD card, hold the
  Duo S recovery button while connecting USB-C to the PC, release it, and
  flash with `usb_dl.exe -s linux -c cv181x -i <rom-dir>` after verifying the
  packaged `SHA256SUMS`. Do not power off or unplug USB during flashing.
  Without a microSD card the board then boots from eMMC. CviBurn and the USB
  driver are vendor tools from Milk-V; CorBian does not redistribute them.
  Official downloads: CviBurn CLI,
  https://github.com/milkv-duo/duo-buildroot-sdk/releases/download/Duo-V1.1.0/CviBurn_v2.0_cli_windows.zip ;
  USB driver,
  https://github.com/milkv-duo/duo-buildroot-sdk/releases/download/Duo-V1.1.0/CviUsbDownloadInstallDriver.zip .

On first boot the image creates a unique machine-id, hostname
(`corbian-<id>`), SSH host keys and the first-boot state marker. The system
is reachable after roughly one minute on the first boot.

### Initial login

- **User:** `root`
- **Initial password:** `corcor` (configured at build time from a private
  secret file, never stored in the repository). The rootfs build requires
  `CORBIAN_ROOT_PASSWORD_FILE` and fails otherwise; only an explicit
  `CORBIAN_ALLOW_LOCKED_ROOT=1` build (non-shipping) keeps root locked.
  Note: the published v0.3.0 images were built without that secret and lock
  root login, see `docs/RELEASE-NOTES-0.3.0.md`.
- The initial root password is **expired**. On the first console or SSH login
  the system forces a new password before a shell is started.
- `apt`, `dpkg`, `sudo`, `openssh-server`, `wpa_supplicant` and systemd-networkd
  are preinstalled and enabled. Wired LAN (`eth0`) uses DHCP; Wi-Fi (`wlan0`)
  is enabled once credentials are placed in
  `/etc/wpa_supplicant/wpa_supplicant-wlan0.conf`.
- `systemd-timesyncd` is installed and enabled and synchronizes the clock via
  NTP once the network is up (the board has no battery-backed clock).
- SSH password authentication is enabled **during installation only**
  (`PermitRootLogin yes`, `PasswordAuthentication yes`,
  `KbdInteractiveAuthentication no`). Use the board on a trusted local
  network or the direct USB-C connection until the password is changed.
- After the password change, key-only SSH is recommended (see below). The
  serial console always remains available as recovery access.

### Connection paths

1. **Serial console (UART0, 3.3 V TTL, 115200 8N1):** connect a USB-UART
   adapter to the debug header J3: adapter RX to board pin 8 (UART0_TX),
   adapter TX to board pin 10 (UART0_RX), GND to pin 6. Do not use J4
   (1.8 V). Log in at the `ttyS0` prompt.
2. **USB-C network (CDC-NCM gadget):** connect USB-C data to the host. The
   board runs `corbian-usb-gadget.service` and exposes `usb0` as
   `192.168.42.1/24` with DHCP pool `192.168.42.136`-`139`. The host
   receives an address automatically; on Windows the adapter appears as
   "UsbNcm Host Device". Then run `ssh root@192.168.42.1`. The gadget uses
   fixed locally administered MACs (host `02:c0:42:00:00:01`, device
   `02:c0:42:00:00:02`) so the host network profile and DHCP lease stay
   stable across reboots.
3. **Wired Ethernet:** `eth0` uses DHCP when a cable is connected.
4. **WLAN (AIC8800):** public images ship no Wi-Fi credentials. Configure
   `/etc/wpa_supplicant/wpa_supplicant-wlan0.conf` (SSID/PSK; a 64-hex PSK
   must be unquoted, a passphrase is quoted), then
   `systemctl restart wpa_supplicant@wlan0`. Do not commit credentials or
   test images containing them.

### Switch to SSH key-only after installation

Add your public key to `/root/.ssh/authorized_keys`, then create a local
SSH override that sorts after the CorBian package drop-in:

```
/etc/ssh/sshd_config.d/20-local.conf:
PermitRootLogin prohibit-password
PasswordAuthentication no
```

Reload with `systemctl reload ssh`. Keep the root password for console
recovery.

## Add the CorBian APT repository
1. Install the CorBian archive keyring package (`corbian-keyring`) or place
   the public key at `/usr/share/keyrings/corbian-archive-keyring.gpg`.
2. Install `corbian-repo`, which configures
   `/etc/apt/sources.list.d/corbian.sources` and APT pin preferences.
3. Keep the Debian Trixie source active; CorBian packages depend on Debian
   packages.

Repository URL: `https://corbian.corcor.org/apt/`

The repository has two components: `main` (stable base packages) and
`experimental` (opt-in APT kernel and device tree packages: both kernel
channels). The `corbian-repo` package pins `experimental` with Pin-Priority
-10, so `apt-get upgrade` installs and upgrades stable packages only;
experimental packages are never selected automatically, not even as
dependencies. This APT pin applies to APT package installation and upgrades
only and is independent of the kernel booted by an image: the v0.3.1 SD and
eMMC images boot the experimental XTheadVector kernel
`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`. The conservative
`7.3.10-corevo` `1.0.0` kernel is a separate experimental APT package.

To install an experimental package, select the exact version explicitly:

```
apt-cache madison corbian-linux-image-7.3.10-corevo-xtheadvector-exp
apt-get install corbian-linux-image-7.3.10-corevo-xtheadvector-exp=<version> \
  corbian-linux-dtb-7.3.10-corevo-xtheadvector-exp=<version>
```

Experimental packages are not upgraded by `apt-get upgrade`; a newer version
is installed explicitly in the same way.

## Update
```
apt update
corbian-update check
corbian-update upgrade
```

For read-only system diagnostics use `corbian-doctor` (human output or
`corbian-doctor --json`); it checks boot set, APT/pin/snapshot, CMDQU, TPU,
WLAN, memory/CMA, space and temperature without opening watchdog devices.

`corbian-update upgrade` creates a pre-update backup before installing CorBian
package updates, runs configurable post-upgrade health checks and automatically
restores the backup files if a check fails (exit code 3). See
`docs/UPDATE-POLICY.md`, `docs/RECOVERY.md` and `/etc/corbian/health-check.conf`.

## Kernel and device tree packages
Only CorBian kernel and device tree packages are used. The packages currently
provide the kernel image (with kernel modules, System.map and config) and the
base device tree, and keep backups of replaced stock files. Bootloader/FIP
flashing and automatic boot configuration/initramfs generation are not
managed by CorBian. `corbian-boot-config` in `corbian-repo` (feature since 0.1.7;
published `corbian-repo` 0.1.9 in `main`) provides `/boot`
inventory, SHA256 backup/verify and safe restore for boot configuration,
initramfs, kernel/DTB and FIP files (board-tested 2026-12-28,
`evidence/2026-12-28-boot-chain/`); see `docs/RECOVERY.md` and
`docs/ROADMAP.md`.

The published v0.3.1 SD and eMMC images boot the experimental XTheadVector
kernel `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2` (VLEN 128). The APT
`experimental` pin (Pin-Priority -10) applies to APT package installation
and upgrades only and is independent of the kernel booted by an image.

The conservative kernel/device tree packages
(`corbian-linux-image/dtb-7.3.10-corevo`, version `1.0.0`, without
XTheadVector) are built, host-validated and board-validated (2026-12-28;
`PASS=38 FAIL=0 SKIP=1`, `evidence/2026-12-28-stable-board-validation/`).
They are available as a separate opt-in experimental APT package in the
`experimental` component (no promotion to `main` was performed) and are not
the kernel booted by the v0.3.1 images. The experimental XTheadVector
packages (`corbian-linux-image/dtb-7.3.10-corevo-xtheadvector-exp`, version
`1.0.0~exp2`) are available in `experimental`, are verified on the target
board and are the experimental kernel booted by the v0.3.1 images
(`docs/HARDWARE-MATRIX.md`).

## Hardware detection and kernel channel selection
`corbian-hw-detect` performs read-only hardware profile detection. It inspects
device tree `model`/`compatible`, all CPU nodes (`compatible`,
`riscv,isa-extensions`), `/proc/cpuinfo` and an optional `riscv_hwprobe`
helper. Only a complete match for the Milk-V Duo S (Sophgo SG2000, T-Head C906
on every CPU node) yields the profile `milkv-duos-sg2000-c906`; all other or
incomplete data yields `unsupported` (fail-closed).

```
corbian-hw-detect              # human-readable output
corbian-hw-detect --json       # machine-readable output
corbian-hw-detect --format profile
```

Exit codes: `0` supported profile, `1` unsupported or incomplete data, `2`
usage error. `--root PATH` (or `CORBIAN_DETECT_ROOT`) reads data below an
alternate root for inspection or testing.

`corbian-kernel-select` chooses the kernel channel and packages:

```
corbian-kernel-select
corbian-kernel-select --json
```

- **Conservative channel (`7.3.10-corevo`):** kernel with matching device
  tree, without the experimental XTheadVector/erratum exemption. The packages
  are built, host-validated and board-validated and remain opt-in experimental
  APT packages in `experimental`. They are not the kernel booted by the
  v0.3.1 images.
- **Experimental channel (`7.3.10-corevo-xtheadvector-exp`):**
  `corbian-linux-image-7.3.10-corevo-xtheadvector-exp` and
  `corbian-linux-dtb-7.3.10-corevo-xtheadvector-exp` are selected by
  `corbian-kernel-select` only if the profile `milkv-duos-sg2000-c906` is
  confirmed **and** the experimental channel is explicitly enabled via
  `CORBIAN_EXPERIMENTAL_KERNEL=1` or `experimental_kernel=1` in
  `/etc/corbian/kernel-select.conf`.
- The published v0.3.1 SD and eMMC images already boot this experimental
  XTheadVector kernel (`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`).
  `corbian-kernel-select` and the APT pin are APT/package-selection tools for
  existing Debian systems and do not change the kernel booted by an image.
- Unknown, missing or unsupported hardware data always selects the
  conservative channel in `corbian-kernel-select`; the experimental device
  tree is never selected otherwise.
- Note: while the conservative `7.3.10-corevo` packages are in the
  `experimental` component (opt-in, Pin-Priority -10), install them by
  explicit version. The experimental XTheadVector packages are available and
  hardware-verified on the Milk-V Duo S.

## Experimental components
Components marked experimental in `docs/HARDWARE-MATRIX.md` (such as the
XTheadVector kernel channel) are documented as experimental and are not part
of the stable feature set. The APT repository keeps experimental packages in
a pinned component (Pin-Priority -10) that is installed or upgraded only by
explicit exact-version selection; this APT pin applies to APT package
installation only. Independently of APT, the published v0.3.1 SD and eMMC
images boot the experimental XTheadVector kernel
`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`. XTheadVector is
hardware-verified on the Milk-V Duo S as an experimental feature; no general
performance or security assurance is made.

## C906L RTOS heartbeat fix via APT (2026-12-29, issue #1)

The 2026-12-29 eMMC FIP generated from the Armbian FSBL template does not start
the C906L heartbeat BLCP_2ND: `/dev/cvi-rtos-cmdqu` exists, but the mailbox
returns EIO (`ok=0`) and the CMDQU IRQ counter stays at 0. The fixed eMMC FIP
is published in the `main` APT component as `corbian-firmware-fip` (current
version 0.1.2; fix introduced in 0.1.1), and `corbian-platform` 0.1.10
depends on it. Existing eMMC installations receive the fix automatically:

```
sudo apt update
sudo apt upgrade
sudo reboot
```

The package verifies its payload and writes the medium-specific FIP to
`/boot/fip.bin` and, on eMMC installations, to both eMMC boot0 copies
(sectors 0 and 2048). SD installations receive the SD hybrid FIP in
`/boot/fip.bin`; non-matching installations are skipped. eMMC is
board-validated; the SD hybrid FIP was validated with the v0.3.1 SD image
on 2027-01-01. Fresh images built from the next
CorBian release include the package and the fixed FIP automatically. After the
reboot, `/proc/interrupts` shows increasing `cvi-rtos-cmdqu` counts when the
mailbox is used, and the C906L heartbeat at `0x9FEF0000` reports magic
`0x54434C48`. Details and status: GitHub issue #1 in corcor-org/CorBian.
