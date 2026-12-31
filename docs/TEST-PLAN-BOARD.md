# CorBian board test plan after golden backup (2026-12-31)

Status: ordered work queue, recorded 2026-12-31 20:00 CET. Preconditions:
a golden backup of the board eMMC and SD card is complete and verified
(manifest and SHA256SUMS on the build host, `sha256sum -c` OK: eMMC raw plus
boot0/boot1, SD raw plus qcow2 and data tar, RESTORE.md and restore.sh), and
the user has granted write access to the board for tests, including
OS/kernel/firmware changes (documented and kept in CorBian sources, rollback
via the golden image).

Board baseline before tests: eMMC (`/dev/mmcblk1`) holds the running existing
system (p1 FAT `/boot`, p2 ext4 `/`), SD (`/dev/mmcblk0`, 58 GB, p1 ext4) is
mounted at `/mnt/sd-data` with data; boot_id
`06da7b46-8393-4e44-a517-9456b0305e1f`; the existing board services are
active; `corbian-c906l.socket` is active; `plant_write=BLOCKED`, `executed=0`.

Rules: no real plant or MCP actions; create an evidence directory per test
(`evidence/<date>-<topic>/` with commands, outputs, SHA-256 of artifacts and
boot_id before/after); never overwrite a golden image; restore the board state
from the golden image after destructive installation tests; the SD card with
existing data is only re-flashed after its golden raw image has been verified.

## 1. Bluetooth (AIC8800) - in progress

- Load `aic8800_btlpm`, check `/dev/ttyS4`, install bluez/rfkill, run
  `hciattach`/`btattach`, verify `hci0`, `rfkill list`, `bluetoothctl list`,
  `bluetooth.service`, short scan; WLAN/SSH must stay unaffected.
- Acceptance: hci0 after boot, service active, scan works, evidence recorded,
  packaged in CorBian.

## 2. SD-card installation test (0.3.0 SD image + SD-FIP re-validation)

- Write the 0.3.0 SD image (`CorBian-DuoS-riscv64-sd.img.xz`, SHA-256
  `3280b5f5...abfe`) to the SD card (after confirming the golden SD raw image
  is intact), cold boot from SD.
- Verify: serial console/login, forced first-login password change, NTP,
  machine-id/SSH host keys, `medium=sd` detection, C906L heartbeat FIP
  `b8f1c1bf...9941` (closes the SD-FIP re-validation gap),
  `corbian-mailbox-ping`, `corbian-doctor`, `corbian-hw-smoke`, APT
  update/upgrade, reboot and second boot, WLAN/USB-NCM gadget.
- Acceptance: full SD hardware validation for the exact 0.3.0 image; update
  `docs/metadata/hardware-status.json` and the matrix with the result.

## 3. eMMC installation tests

- **On-board Linux installer (`corbian-install-emmc`)**: from the SD test
  system (booted from SD, not from eMMC), clone/write to eMMC: preflight,
  layout, new UUIDs/fstab, first-boot reset, FIP boot0 sectors 0+2048,
  read-back verification; reboot from eMMC and repeat first-boot and smoke
  checks. This closes the "no Windows required" acceptance.
- **eMMC USB image path**: test `CorBian-DuoS-riscv64-emmc-usb.zip`
  (`final-20261231`) through CviBurn/BootROM where the host USB path is
  available; record result honestly (partial vs validated).
- Acceptance: eMMC 0.3.0 package validated (or documented partial with
  evidence), installer accepted without a PC.

## 4. Golden restore drill

- Restore eMMC from the golden raw image, boot from eMMC, verify the existing
  system state is intact: all services active, data and databases present,
  inference backend healthy, c906l socket active, `plant_write=BLOCKED`,
  `executed=0`.
- Restore the SD raw golden image (or keep the data tar/qcow2 as alternative),
  verify the SD data mount content.
- Acceptance: documented restore procedure proven on hardware; board returns
  to the golden state.

## 5. Additional board and regression tests

- Update/recovery: `corbian-update` pre-update backup plus rollback,
  `corbian-boot-config` backup/verify/restore, `corbian-stock-rollback`,
  boot-pending/boot-confirmed logic across a real reboot.
- Kernel channels: stable `7.3.10-corevo` vs opt-in XTheadVector
  `7.3.10-corevo-xtheadvector-exp` (install, boot, rollback, vector checks).
- Dual-core / accelerators: C906L mailbox round trips, `c906l-ctrl` broker
  socket, TPU BF16 test model, `cma=192M` policy, XTheadVector opt-in.
- Connectivity / peripherals: AIC8800 WLAN and Bluetooth after reboot, USB
  gadget/host, GPIO/I2C/SPI/UART/PWM, thermal/PMIC probes, watchdog reset.
- Host-side gates: `tests/run-all.sh` (all 24 tests), `repo-check`,
  `license-check`, `seo_check.py`, package build/reproducibility checks.
- ARM64 (after the ARM64 build pipeline is ready): arm64 kernel/DTB/FIP plus
  Debian 13 arm64 rootfs, boot in arm64 mode, mailbox, TPU, Bluetooth, APT
  arm64 channel, tools arch detection.
- Release gates before any new release: metadata/version consistency,
  hardware-status honesty, website/llms/APT index update, SHA256SUMS.
