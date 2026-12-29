# Final install images - validation 2026-12-29

Build label: `final-20261229b`
Kernel: `7.3.10-corevo-xtheadvector-exp`, package version `1.0.0~exp2`
Rootfs tarball SHA-256: `f8040b631702f62da8583442b6c4601d8c40fe11236392d621d34587eee7a6f1`
Source date epoch: `1798374600`

## Artifacts

| Artifact | Size (bytes) | SHA-256 |
| --- | ---: | --- |
| `CorBian-DuoS-riscv64-sd.img.xz` | 99691900 | `48b55efaa69cec30a2f73f5ad3973ccf8559b69f1bce89aa2de4719d18a2b3ec` |
| `CorBian-DuoS-riscv64-emmc-usb.zip` | 133926464 | `249b8ea7a8b9bf8cb37ce082febc799c4d2da02877eac68ddc18c8d40cc9181f` |
| `CorBian-DuoS-riscv64-build-manifest.json` | 1870 | `38251a5b0fef766068f912fb2e562694fffc7ba97284d084d3a54b4c2ddc141d` |

Raw images (from the build manifest):

- SD raw image SHA-256:
  `8d38e78cba88158d5289b5cf8dea41ea26b40af5bdb38add967a2777bc5a8ce5`
  (size 1611661312 bytes, root UUID
  `c0b1a001-0000-4000-8000-000000000001`, `/boot` FAT UUID `4342-3031`).
- eMMC raw disk SHA-256:
  `86e4bd77073fb3d4f3ae58266d63cd728f6c3ee1a591ab8134e0757eb456b0c0`
  (size 1611661312 bytes, root UUID
  `c0b1a002-0000-4000-8000-000000000002`, `/boot` FAT UUID `4342-3032`);
  CIMG container SHA-256
  `d6fbb1a91a4ca302e2f7fd5d1d428a36401f92755cd910ee53aa21db0f44c533`.

## SD-card validation (final image, 2026-12-29)

The compressed SD image was copied to the test board, verified by SHA-256, and
written with `dd of=/dev/mmcblk0` (`DD_RC=0`) from the eMMC-hosted test system
(the SD path itself does not require this; it is only how the test board was
used). Write completed at 13:48:02 CET; a 1537 MiB read-back with `iflag=direct`
at 13:51:21 CET matched the raw SHA-256 exactly (`READBACK_MATCH=yes`).

The board was rebooted; the BootROM booted the SD card:

- Boot ID `edf07c23-37d3-4af1-8f34-4bc02239a1e1`; hostname `corbian-461401`.
- Root `/dev/mmcblk0p2` (ext4), `/boot` `/dev/mmcblk0p1` (vfat,
  `CORBIANBOOT`); eMMC `mmcblk1` untouched.
- Kernel `7.3.10-corevo-xtheadvector-exp #2`, Debian 13.8,
  `CorBian 0.2.0-rc (Debian 13 trixie)`.
- First SSH login with `root` / `corcor` forced a password change
  (`New password:` / `Retype new password:`); `passwd: password updated
  successfully`; subsequent login with the new password succeeded.
  `passwd -S root` -> `P`; only `root` exists as a login user; `corbian` and
  `corcor` are absent; `/etc/sudoers.d` contains only the distribution
  `README`.
- Effective sshd configuration: `permitrootlogin yes`,
  `passwordauthentication yes`, `kbdinteractiveauthentication no`,
  `pubkeyauthentication yes`.
- Packages installed: `corbian-platform 0.1.6`, `corbian-repo 0.1.7`,
  `corbian-firmware-aic8800 0.1.0`, `corbian-keyring 0.1.1`,
  `corbian-linux-image-7.3.10-corevo-xtheadvector-exp 1.0.0~exp2`,
  `corbian-linux-dtb-7.3.10-corevo-xtheadvector-exp 1.0.0~exp2`, `sudo`,
  `openssh-server`, `systemd-timesyncd`. `figlet` is absent.
- Units: `systemd-timesyncd`, `systemd-networkd`, `systemd-resolved`,
  `wpa_supplicant@wlan0`, `corbian-usb-gadget`, `corbian-first-boot` active;
  `systemctl --failed` -> 0 loaded units.
- Login MOTD: ANSI colour codes present, 0 separator lines; large two-colour
  ASCII wordmark, `apt@corcor.org`, GitHub link, SYSTEM / HARDWARE /
  PERFORMANCE / COMMANDS sections, per-CPU percentage, `XTheadVec active
  (VLEN 128)`, no `Failed`/`Network` rows, no footer separator.
- Network test (temporary test credentials, removed afterwards):
  USB-NCM `usb0 192.168.42.1/24`; `wlan0 198.51.100.182/24` via DHCP.
  Clean WPA template restored (SHA-256
  `7c4dda28d624bd4a2ba674833fb4e1766ce35b89f93d8e2ad89754f07ce8909f`).
- `systemd-timesyncd`: `NTPSynchronized=yes`, `System clock synchronized: yes`,
  `NTP service: active`, UTC time `2026-12-29 12:54:45 UTC`.
- `apt-get update` RC 0 (17.4 MB fetched from Debian snapshot and CorBian
  APT); `apt-get -y upgrade` RC 0 (8 Debian security/snapshot packages
  upgraded: `libgssapi-krb5-2`, `libk5crypto3`, `libkrb5-3`,
  `libkrb5support0`, `libzstd1`, `login.defs`, `passwd`, `zstd`);
  `apt-get -y dist-upgrade` RC 0 (0 packages).
- Kernel pin: `corbian-linux-image-7.3.10-corevo-xtheadvector-exp 1.0.0~exp2`
  has candidate 1.0.0~exp2 in `experimental` with Pin-Priority -10; stable
  `7.3.10-corevo 1.0.0` has candidate `(none)` in `experimental`; not
  automatically installed.
- `apt-get check` RC 0; `dpkg --audit` clean.

After the public APT repository was refreshed on 2026-12-29, the board was
tested again against the live repository: `apt-get update` fetched the new
`main` Packages (2017 bytes) and `experimental` Packages (1527 bytes),
`apt-get -y upgrade` and `apt-get -y dist-upgrade` returned RC 0 with 0
packages to change, `corbian-platform 0.1.6` and `corbian-repo 0.1.7` are at
priority 900 from the live CorBian repository, `corbian-hw-detect 0.1.0` is
available as candidate, and the clean WPA template was restored again.

## eMMC validation (2026-12-29, media build `final-20261229`)

The CviBurn USB BootROM path was validated separately on the same board with
the `final-20261229` media build: `usb_dl.exe -s linux -c cv181x -i .\rom`
reported `USB download complete`; the board booted from eMMC
(`/dev/mmcblk1p2`, `/boot` `mmcblk1p1`, boot ID
`f30581dd-f3fb-43d2-a18b-c8b96c81a191`), `root`/`corcor` first login forced a
password change, and services were active. The final `final-20261229b` eMMC
package is rebuilt from the same media pipeline with the SD-validated rootfs;
it was not separately re-flashed after the last rootfs update.

## Files in this evidence directory

- `SUMMARY.md` - this summary
- `sd-final-validation.log` - full SD test transcript (sanitized: test LAN IP
  replaced with documentation range, non-ASCII symbols transliterated)
- `sd-apt-retest-after-publish.log` - transcript of the post-publish APT
  re-test on the SD card (sanitized)
- `build-manifest.json`, `SHA256SUMS` - final artifact manifest and checksums
- `media-build.log`, `rootfs-build.log`, `flash-chain.log` - build and SD
  write/read-back logs
- `cvi-burn-flash-out-20261229.log` - CviBurn output from the eMMC flash
  validation run
