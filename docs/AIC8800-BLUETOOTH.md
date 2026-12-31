# CorBian - AIC8800 Bluetooth Status and Plan (P1-1)

Status: read-only board probe + plan, 2026-12-31, workstream P1-1 in
[ROADMAP-2027.md](ROADMAP-2027.md). No service, package, image or boot file was
changed; no board writes. Findings from the board are read-only observations;
anything host-side or untested is labelled `pretest_not_board`.

## Current state (board read-only, 2026-12-31)

- Chip: AIC8800D80 (SDIO). Kernel `dmesg`: `vid 0xC8A1 did 0x0082` -> `0x0182`.
- Firmware present: `/lib/firmware/aic8800/SDIO/aic8800D80/` contains
  `fmacfwbt_8800d80_u02.bin` and `fmacfwbt_8800d80_h_u02.bin` (plus the WLAN
  blobs); see `packaging/corbian-firmware-aic8800/files/`.
- `dmesg` Bluetooth lines: `aicbt_patch_table_load btmode[3]:5`, `uart_baud
  1500000`, `uart_flowctrl 1`, `lpm_enable 0`, `tx_pwr 28463`; the loaded patch
  is dated Aug 01 2025, git `a26f071`.
- WLAN works: `aic8800_bsp`, `aic8800_fdrv`, `cfg80211`, `wlan0` active.
- Module `aic8800_btlpm.ko.zst` is built (`CONFIG_AIC8800_BTLPM_SUPPORT=m` in
  `kernel/config-7.3.10-corevo`) and
  `packaging/corbian-platform/files/etc/modprobe.d/corbian-aic8800.conf`
  contains `softdep aic8800_btlpm pre: aic8800_bsp`, but the module is not
  loaded: `packaging/corbian-platform/files/etc/modules-load.d/corbian.conf`
  lists only `aic8800_bsp` and `aic8800_fdrv`.
- Kernel config (`kernel/config-7.3.10-corevo`): `CONFIG_BT=m`,
  `CONFIG_BT_HCIUART=m` with `H4=y`, `CONFIG_BT_HCIRSI=m`, `CONFIG_RFKILL=y`;
  `CONFIG_BT_HCIBTSDIO` and `CONFIG_SERIAL_DEV_BUS` are not set.
- Device tree: `serial@41c0000` = `/dev/ttyS4`, `status = okay`,
  `uart-has-rtscts`, no getty on that port.
- At runtime `/sys/class/bluetooth` is missing; `rfkill0` is `phy0` (WLAN) only.
- Userspace: `bluez` 5.82-1.1 and `rfkill` 2.41.5 exist only in the Debian
  snapshot, not in the CorBian APT repository; `scripts/rootfs-customize.sh`
  does not install them; the board has no `bluetoothctl`, `hciconfig`,
  `hciattach` or `btmgmt`.

## Correction: earlier documentation is outdated

- `docs/HARDWARE-MATRIX.md` line 69 (row "WLAN / Bluetooth (AIC8800)") and line
  185 state that no AIC8800 `*bt*` firmware and no Bluetooth messages are
  present. `evidence/2026-12-28-bluetooth/SUMMARY.md` and the Bluetooth note in
  `docs/RELEASE-NOTES-0.2.0.md` repeat that 2026-12-28 probe result.
- That firmware finding is superseded: BT firmware (`fmacfwbt_*`) is present and
  `dmesg` shows BT patch/bmode lines. Still true: no hci device, no Bluetooth
  service/tools, no BT rfkill device.
- These files were NOT edited here. Follow-up doc fixes are listed below.

## Known working approach (community evidence, not CorBian-validated)

- Community report: `hciattach -s 1500000 /dev/ttyS4 any 1500000 flow nosleep`
  creates `hci0` (reported as AIC8820); scan works and `bluetoothd` is active.
  Source: https://community.milkv.io/t/milk-v-duo-s-basic-bluetooth-issue/2658
- Vendor readme (LYU4662): load `aic8800_btlpm`, then run `hciattach`.
- Upstream has no merged serdev `btaic` driver; an RFC exists on LWN (article
  1095538) and is unmerged.
- These are third-party reports only, not a CorBian hardware validation.

## Plan (ROADMAP P1-1)

1. Load `aic8800_btlpm` at boot (extend `modules-load.d/corbian.conf` and/or a
   small systemd unit) alongside `aic8800_bsp`/`aic8800_fdrv`.
2. Bring `bluez` and `rfkill` into the image (Debian packages), or design a
   `corbian-bluetooth` package; enable `bluetooth.service`.
3. Add an `hciattach` service and/or udev rule with retry after firmware load,
   using the documented parameters (1500000 baud, flow control, `nosleep`).
4. Hardware test in a coordinated window with a verified golden-image backup.
   Acceptance per roadmap: the BT controller appears after boot, the service
   starts, scan works, packages and firmware notices are documented and
   reproducible.

## Test criteria

- `hci0` appears after boot (and after the `hciattach` unit ran).
- A Bluetooth rfkill device appears next to `phy0` (WLAN).
- `bluetoothctl show` reports a powered adapter.
- `bluetoothctl scan on` sees at least one device or beacon response.
- `wlan0` and SSH over WLAN are unaffected; no WLAN regression.
- `dmesg` and `corbian-doctor` show no new errors; on failure, the previous
  state is recorded.

## Risks

- SDIO-F1 firmware load: whether `aic8800_bsp` already owns/loads the BT
  firmware and whether `aic8800_btlpm` needs a specific load order; to verify on
  the board.
- Power/reset GPIO of the BT part and the `ttyS4` pinmux (RTS/CTS) are not
  verified for this use in the device tree.
- BlueZ behaviour on an `hciattach`-created HCI device (power on, rfkill,
  auto-enable, `bluetoothd` start order).
- Userspace attach to the UART while a future kernel HCI driver could bind
  (`CONFIG_SERIAL_DEV_BUS` is currently not set).
- Adding Debian packages `bluez`/`rfkill` grows the image and adds a new Debian
  snapshot dependency that must be pinned and documented.
- A getty or console on `ttyS4` would conflict (currently none).

## Follow-up documentation fixes (not done in this change)

- `docs/HARDWARE-MATRIX.md` lines 69 and 185: replace the "no BT firmware / no
  BT messages" wording with the current firmware/dmesg state and link this
  note; only move Bluetooth out of "blocked" after a hardware test.
- `packaging/corbian-firmware-aic8800/README.md`: state explicitly that the
  package ships BT firmware (`fmacfwbt_*`) and that `aic8800_btlpm` is built but
  not loaded by default.
- `evidence/2026-12-28-bluetooth/SUMMARY.md` and the Bluetooth note in
  `docs/RELEASE-NOTES-0.2.0.md`: mark as the historical 2026-12-28 probe and
  link this note; do not rewrite evidence.
- `docs/metadata/hardware-status.json` component `bluetooth`: keep the current
  status until a board test, then update only with evidence.

## References

- https://community.milkv.io/t/milk-v-duo-s-basic-bluetooth-issue/2658
- LWN article 1095538 (`lwn.net`; btaic serdev RFC, unmerged)
- Local: [ROADMAP-2027.md](ROADMAP-2027.md), [HARDWARE-MATRIX.md](HARDWARE-MATRIX.md),
  [../evidence/2026-12-28-bluetooth/SUMMARY.md](../evidence/2026-12-28-bluetooth/SUMMARY.md),
  [../packaging/corbian-firmware-aic8800/README.md](../packaging/corbian-firmware-aic8800/README.md)
