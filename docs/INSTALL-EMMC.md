# CorBian - Install on eMMC (USB BootROM / CviBurn)

This guide installs CorBian on the Milk-V Duo S eMMC using the USB BootROM
package. The eMMC is written through the vendor USB download tool; no
microSD card is used during flashing. Release and validation status:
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

1. Add your public key, for example for root:

   ```
   mkdir -p /root/.ssh && chmod 700 /root/.ssh
   echo 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAA... user@example' >> /root/.ssh/authorized_keys
   chmod 600 /root/.ssh/authorized_keys
   ```

   For the `corbian` user you can put the key line(s) into
   `/boot/corbian-authorized_keys` on the FAT boot partition before first
   boot, or edit `/home/corbian/.ssh/authorized_keys` as root.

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

Expected for the current images (see [RELEASE-MANIFEST.md](RELEASE-MANIFEST.md)):

- kernel `7.3.10-corevo-xtheadvector-exp` (`1.0.0~exp2`, opt-in XTheadVector
  test channel shipped by the install images),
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
