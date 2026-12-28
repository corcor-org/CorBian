# Boot-chain inventory, backup and safe restore - 2026-12-28

## Scope and implementation

- `corbian-repo` 0.1.5 adds `/usr/sbin/corbian-boot-config` (SPDX
  `LicenseRef-CPUL-1.0`). It provides:
  - `status`: read-only SHA256 inventory of managed files in `/boot`
    (`armbianEnv.txt`, `boot.cmd`, `boot.scr`, `uInitrd`, `initrd.img-*`,
    `fip*.bin`, `Image`, base DTB, `sophgo-storage.txt`, `config-*`).
  - `backup DEST`: copies the managed files and writes `manifest.sha256` and
    `meta.txt`.
  - `verify BACKUP`: validates backup file hashes and compares the selected
    root against the manifest.
  - `restore BACKUP`: validates the backup, supports `--dry-run`, and requires
    `--apply` when the target root is `/`; `--root DIR` supports fixture/temp
    roots.
- The helper rejects manifest paths outside `boot/` and path traversal. It
  never writes raw block devices, bootloader partitions or FIP storage.
- Fake-root tests: `tests/test-boot-config.sh` (inventory, backup, refuse
  overwrite without `--force`, mismatch detection, restore, idempotent
  restore, invalid-manifest rejection, live-root guard).
- Package build: `packaging/build-packages.sh` produced local
  `corbian-repo_0.1.5_all.deb` SHA256
  `04658a0ddc29e4c16ca51e78b6e7c94d35bae92b0b1c8c9410ce1a8851428e12`;
  `scripts/check-reproducible.sh` confirmed two identical builds.
- Publication status: local build and test-board installation only. The
  public APT repository index (`main`) still lists `corbian-repo` 0.1.2;
  `corbian-repo` 0.1.5 is not published to public APT yet.

## Board test (safe operations only)

Board: Milk-V Duo S, kernel `7.3.10-corevo-xtheadvector-exp #2`, packages
`1.0.0~exp2`, boot_id `c9269f32-0c79-40d5-b67f-eee1ddd279f6`. The local
`corbian-repo_0.1.5_all.deb` was installed on the test board over 0.1.4.

Read-only inventory (`status.txt`): 12 managed files in `/boot`; `/boot` is
on `mmcblk1p1` (vfat), root on `mmcblk1p2` (ext4), `mmcblk1boot0` and
`mmcblk1boot1` (4 MiB each) are visible as read-only inventory entries and
were not written or read for flashing.

Key recorded hashes:
- `boot/armbianEnv.txt`: `34500e0a5c26cdfc2f29bae8d276ba5d845e8bbcdeb24012490819748900b452`
- `boot/boot.cmd`: `7045e0e3937ca2c138e89f3eea7f675e006413ebfa294578cb058e462c5d19f8`
- `boot/boot.scr`: `423ee341e721cf25d39b2b7f75d67657a2af3ae6b60cacc89dddff4485ee6c70`
- `boot/uInitrd`: `3aa81f9783e67b156d1094010bbfde977d2607b951e69c341163349fa498fd5d`
- `boot/Image`: `4518a6b7b565e38f651304662e24a0a4b1f98a926f7fd7e50491f0cd8a136b1d`
- `boot/dtb/sophgo/sg2000-milkv-duo-s.dtb`: `fc6e97b7e482563ed45219a5e9562a1e3a75374a25454dc7480f2e808595e507`
- `boot/fip.bin` and `boot/fip-emmc.bin`:
  `7f8d0b7a98b4a7b76c65adaf26cf6686069030fc03521d15c7c94b76cfed67e2`
- `boot/fip-hybrid-heartbeat.bin`:
  `740ee66ce188cd6ba9bb10e9d3633f9e4fdad067aa8d94dfd5ed279de92e8a78`

Backup: `/var/backups/corbian/boot-config-20261228` created on the board
(12 files, 65 MiB, `meta.txt` `created_utc=2026-12-28T06:41:44Z`); not
committed to the repository. `verify-live.txt`: 12/12 `OK`.

Restore verification: restored the backup into an empty temporary root
(`<test-root>`, logs sanitized); `verify-tmp.txt`: 12/12 `OK`; a second
restore and verify were idempotent (`IDEMPOTENT_OK`). The live `/boot` was
not modified, no block device was written, and no board reboot was needed.
Board state after the test remained `7.3.10-corevo-xtheadvector-exp`,
boot_id `c9269f32-0c79-40d5-b67f-eee1ddd279f6`, with SSH and WLAN active.

## Limits and remaining open points

- No FIP flashing, no raw block-device writes and no bootloader replacement
  were performed; bootloader/FIP updates remain roadmap work.
- No automatic boot-config generation, initramfs regeneration or update hook
  is implemented; the tool is inventory/backup/verify/restore only.
- Live `/` restore was not executed; it requires `--apply` and should only be
  done with console/SSH recovery access and a current backup.
- `mmcblk1boot0`/`mmcblk1boot1` contents were not read or hashed; only their
  presence was recorded.
- Public APT publication of `corbian-repo` 0.1.5 remains pending (public
  index currently 0.1.2).
