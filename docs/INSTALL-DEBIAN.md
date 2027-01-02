# CorBian - Install on an existing Debian 13 system

This guide adds CorBian to a Milk-V Duo S that already runs Debian 13
(Trixie) `riscv64` or `arm64`. It installs the signed CorBian APT repository
tooling and optionally the CorBian kernel/device-tree packages; no disk image
is written and the existing Debian userland is kept.

**Current APT state (2027-01-02):** the public signed repository is
multi-arch (`riscv64` + `arm64`), suite `trixie`, components `main` and
`experimental` (Pin-Priority -10 applies to APT installs only); use the
architecture of your system (`riscv64` or `arm64`). `main` currently provides
`corbian-keyring` 0.1.2, `corbian-repo` 0.1.10, `corbian-platform` 0.1.16
(`riscv64`/`all`) / 0.1.17 (`arm64`), `corbian-hw-detect` 0.1.1,
`corbian-c906l` 0.1.3 (`riscv64`), `corbian-bluetooth` 0.1.2,
`corbian-firmware-fip` 0.1.2, `corbian-firmware-aic8800` 0.1.0,
`corbian-tpu-runtime` 1.4.0 and `corbian-tpu-userspace` 0.1.1 (`arm64`).
`experimental` provides `corbian-camera` 0.1.0, `corbian-camera-diag` 0.1.0,
the RISC-V kernel packages (`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2` +
`1.0.0~exp3`, `7.3.10-corevo` `1.0.0` + `1.0.1`), `corbian-c906l` 0.1.4
(`arm64`) and `7.3.10-corevo-arm64` `1.0.1` (`arm64`). Exact versions are
listed in [RELEASE-MANIFEST.md](RELEASE-MANIFEST.md).

Historical status (v0.3.1 snapshot): the public repository (`main`) provided
`corbian-keyring` 0.1.2, `corbian-repo` 0.1.9, `corbian-platform` 0.1.15,
`corbian-hw-detect` 0.1.1, `corbian-c906l` 0.1.3, `corbian-bluetooth` 0.1.1,
`corbian-firmware-fip` 0.1.2 and `corbian-firmware-aic8800` 0.1.0; both
RISC-V kernel channels are in the `experimental` APT component
(Pin-Priority -10). This APT opt-in applies to APT package installation and
upgrades only and is independent of the install images; the v0.3.1 images
booted the experimental XTheadVector kernel `7.3.10-corevo-xtheadvector-exp`
`1.0.0~exp2`, the current v0.4.0 images boot `1.0.0~exp3`.

## 1. Requirements and preflight checks

The CorBian kernel/DTB packages modify `/boot` and are fail-closed. Check
before installing:

```
uname -m
cat /etc/debian_version
tr -d '\0' < /proc/device-tree/model
findmnt -no SOURCE,FSTYPE,TARGET /
findmnt -no SOURCE,FSTYPE,TARGET /boot
ls -l /boot/uInitrd
ls -l /boot/corbian.env 2>/dev/null
df -h /boot
```

Requirements:

- Milk-V Duo S (`Milk-V Duo S` in `/proc/device-tree/model`), riscv64,
  Debian 13 Trixie
- `/` on an ext4 mmcblk partition and `/boot` on a separate vfat partition of
  the same mmcblk device (eMMC or SD)
- `/boot/uInitrd` present, non-empty `/lib/firmware`
- stock boot environment file `/boot/corbian.env`;
  every listed overlay must exist as `/boot/overlay-user/<name>.dtbo`
- at least 16 MiB free space on `/boot`
- root/sudo access; serial console access is recommended for the first reboot
- network access and `ca-certificates` for HTTPS APT

The package `preinst` verifies these conditions (including the root UUID in
`/proc/cmdline` and the `/boot` free space) and aborts without changes if they
do not match. Back up `/boot` and any important data before starting.

## 2. Add the CorBian archive key

```
curl -fsSL https://corbian.corcor.org/apt/corbian-archive-keyring.gpg \
  -o /tmp/corbian-archive-keyring.gpg
sudo install -d -m 0755 /usr/share/keyrings
sudo install -m 0644 /tmp/corbian-archive-keyring.gpg \
  /usr/share/keyrings/corbian-archive-keyring.gpg
rm -f /tmp/corbian-archive-keyring.gpg
gpg --show-keys --with-fingerprint \
  /usr/share/keyrings/corbian-archive-keyring.gpg
```

Expected fingerprint:
`5ACB75AB65C257A0CBF7B8716DF9DA8B6C860E7F` (valid until 2031-12-26).
The ASCII key `https://corbian.corcor.org/apt/corbian-archive-keyring.asc`
can be used with `gpg --dearmor` instead.

## 3. Add the repository (main first)

Create `/etc/apt/sources.list.d/corbian.sources`:

```
Types: deb
URIs: https://corbian.corcor.org/apt/
Suites: trixie
Components: main
Architectures: riscv64
Signed-By: /usr/share/keyrings/corbian-archive-keyring.gpg
```

Then:

```
sudo apt update
sudo apt install corbian-keyring corbian-repo corbian-hw-detect
sudo apt update
```

`corbian-repo` installs the repository configuration with both components
(`main experimental`), the pin preferences
`/etc/apt/preferences.d/corbian` (`experimental` Pin-Priority -10, CorBian
priority 900, conflicting kernel packages from Debian/Armbian origins
blocked), and helper tools. Verify the pin and hardware profile:

```
apt-cache policy | grep -A2 -B2 CorBian
corbian-hw-detect --format profile
corbian-hw-detect --json
```

`corbian-hw-detect` must report `milkv-duos-sg2000-c906` (exit code 0);
anything else is `unsupported` (fail-closed).

## 4. Install a CorBian kernel channel

Both kernel channels are in the `experimental` component with Pin-Priority
-10: they are never installed or upgraded automatically and must be selected
by exact version. This APT opt-in is independent of the install images: the
current RISC-V v0.4.0 images boot `7.3.10-corevo-xtheadvector-exp`
`1.0.0~exp3` (the historical v0.3.1 images booted `1.0.0~exp2`), and the
current ARM64 v0.3.1-arm64 images boot `7.3.10-corevo-arm64` `1.0.1`
(`arm64`). Check available versions first:

```
apt-cache madison corbian-linux-image-7.3.10-corevo-xtheadvector-exp
apt-cache madison corbian-linux-image-7.3.10-corevo
```

XTheadVector test channel (current primary test channel, board-validated):

```
sudo apt-get install \
  corbian-linux-image-7.3.10-corevo-xtheadvector-exp=1.0.0~exp2 \
  corbian-linux-dtb-7.3.10-corevo-xtheadvector-exp=1.0.0~exp2
```

Conservative kernel `7.3.10-corevo` (without XTheadVector; separate experimental APT package, board-validated):

```
sudo apt-get install \
  corbian-linux-image-7.3.10-corevo=1.0.0 \
  corbian-linux-dtb-7.3.10-corevo=1.0.0
```

The packages install the kernel and base DTB into
`/boot/corbian/<kver>/...` and activate `/boot/Image` and
`/boot/dtb/sophgo/sg2000-milkv-duo-s.dtb`; the previous files are backed up
under `/boot/corbian-stock-backup/stock-original/`. They do not flash
FIP/bootloader and do not replace `/boot/uInitrd` or the boot script.
`corbian-boot-confirm` records the new boot state only after the next boot
(new boot ID, target kernel, matching hashes, writable root, systemd, IPv4);
see [ARCHITECTURE.md](ARCHITECTURE.md) and [UPDATE-POLICY.md](UPDATE-POLICY.md).

## 5. Reboot and verify

```
sudo reboot
```

After reconnecting:

```
uname -r
systemctl status corbian-boot-confirm --no-pager
ls -l /var/lib/corbian/
```

- XTheadVector channel: `uname -r` prints `7.3.10-corevo-xtheadvector-exp`
- stable channel: `uname -r` prints `7.3.10-corevo`

If the board does not come back, connect the serial console (115200 8N1 on
`ttyS0`) and follow [RECOVERY.md](RECOVERY.md). `sudo corbian-stock-rollback`
restores the backed-up stock kernel image and base DTB and requires a reboot.

## 6. First login and security hardening

This method does **not** change your Debian root password or create a new
account: log in with your existing Debian credentials (root or a sudo user).
The CorBian SD/eMMC install images use the initial login `root` / `corcor`
with forced password change; that rule belongs to the image build and is not
applied to an existing Debian installation.

For security, switch SSH to key-only authentication and disable root password
access over SSH on the resulting system:

1. Add your public key, for example for root:

   ```
   mkdir -p /root/.ssh && chmod 700 /root/.ssh
   echo 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAA... user@example' >> /root/.ssh/authorized_keys
   chmod 600 /root/.ssh/authorized_keys
   ```

2. Create `/etc/ssh/sshd_config.d/20-local.conf`:

   ```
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
   access.

## 7. Updates and rollback

- Stable repository tooling updates can be installed with `apt update`,
  `apt upgrade`, or with `corbian-update check` / `corbian-update upgrade`
  where that helper is provided by the installed `corbian-repo` version.
- `corbian-update` creates a pre-update backup and runs post-upgrade health
  checks with automatic file/package rollback on failure; this is not a
  boot-level fallback. See [UPDATE-POLICY.md](UPDATE-POLICY.md).
- `experimental` kernel packages are never selected automatically; install a
  newer version explicitly by exact version.
- Rollback to the stock kernel and base DTB:
  `sudo corbian-stock-rollback`, then reboot. See [RECOVERY.md](RECOVERY.md).

## 8. Notes and limitations

- No FIP/bootloader flashing and no automatic boot configuration or initramfs
  generation are performed by CorBian packages.
- `corbian-platform` (USB-NCM gadget service, network defaults, first-boot
  helpers, login MOTD) and `corbian-firmware-aic8800` are published in `main`
  with the 2026-12-29 repository update; see
  [RELEASE-MANIFEST.md](RELEASE-MANIFEST.md) for versions and status.
- For an installation from scratch including the tested boot chain, use the
  [SD-card](INSTALL-SD.md) or [eMMC](INSTALL-EMMC.md) image instead.

## Copy-paste prompt for an AI assistant

Copy this block to a shell-capable AI assistant or a chat assistant
guiding you through this installation (also collected in
[AI-INSTALL-PROMPTS.md](AI-INSTALL-PROMPTS.md)):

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
1. Run `uname -m` (expect riscv64), `cat /etc/debian_version` (expect 13.x / trixie), `tr -d "\0" < /proc/device-tree/model` (expect Milk-V Duo S), `findmnt -no SOURCE,FSTYPE,TARGET /` and `findmnt -no SOURCE,FSTYPE,TARGET /boot` (root and /boot must be separate partitions on the same mmcblk device; /boot must be vfat), `ls -l /boot/uInitrd`, `ls -l /boot/corbian.env`, `df -h /boot` (at least 16 MiB free).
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
