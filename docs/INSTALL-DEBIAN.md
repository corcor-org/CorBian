# CorBian - Install on an existing Debian 13 system

This guide adds CorBian to a Milk-V Duo S that already runs Debian 13
(Trixie) riscv64. It installs the signed CorBian APT repository tooling and
optionally the CorBian kernel/device-tree packages; no disk image is written
and the existing Debian userland is kept.

Published, locally built and validated package versions are listed in
[RELEASE-MANIFEST.md](RELEASE-MANIFEST.md). The signed repository provides
`corbian-keyring`, `corbian-repo` and `corbian-hw-detect` in `main`; both
kernel channels are opt-in in `experimental` (Pin-Priority -10). Additional
packages such as `corbian-platform` and `corbian-firmware-aic8800` are local
builds until they appear in the public APT index; check
[RELEASE-MANIFEST.md](RELEASE-MANIFEST.md).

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
ls -l /boot/armbianEnv.txt /boot/corbian.env 2>/dev/null
df -h /boot
```

Requirements:

- Milk-V Duo S (`Milk-V Duo S` in `/proc/device-tree/model`), riscv64,
  Debian 13 Trixie
- `/` on an ext4 mmcblk partition and `/boot` on a separate vfat partition of
  the same mmcblk device (eMMC or SD)
- `/boot/uInitrd` present, non-empty `/lib/firmware`
- stock boot environment file `/boot/armbianEnv.txt` or `/boot/corbian.env`;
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
by exact version. Check available versions first:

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

Conservative stable-channel kernel (without XTheadVector, board-validated):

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
  helpers) and `corbian-firmware-aic8800` are local builds at the time of
  writing; see [RELEASE-MANIFEST.md](RELEASE-MANIFEST.md) for their status.
- For an installation from scratch including the tested boot chain, use the
  [SD-card](INSTALL-SD.md) or [eMMC](INSTALL-EMMC.md) image instead.
