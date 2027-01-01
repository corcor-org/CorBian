# CorBian - AIC8800 Bluetooth Status and Plan (P1-1)

Status: read-only board probe + plan, 2026-12-31, workstream P1-1 in
[ROADMAP-2027.md](ROADMAP-2027.md). No service, package, image or boot file was
changed; no board writes. Findings from the board are read-only observations;
anything host-side or untested is labelled `pretest_not_board`.

> Current status note (2027-01-01): this page records the 2026-12-31 read-only
> probe and plan. In the published v0.3.1 images (build `final-20261231d`),
> AIC8800 Bluetooth is enabled: `bluez`, `aic8800_btlpm` and
> `corbian-btattach.service` are included, `hci0` is active, and BLE-GATT
> data was verified 32/32 on 0.3.1. Pairing, audio and SPP are not validated
> or claimed. Current status: [HARDWARE-MATRIX.md](HARDWARE-MATRIX.md) and
> [../README.md](../README.md).

## Verified on board (2026-12-31, manual bring-up)

Board evidence: `evidence/2026-12-31-bluetooth/` (logs + `SHA256SUMS`). Board
running the 0.3.0-rc eMMC system, kernel `7.3.10-corevo-xtheadvector-exp`,
boot-id `06da7b46-8393-4e44-a517-9456b0305e1f`; WLAN/SSH stayed up throughout.

- `modprobe aic8800_btlpm` loads the module (`aic8800_bsp` via softdep); dmesg
  shows `aic_bluetooth_mod_init`, `-->rfkill_bluetooth_init` and
  `bluetooth_set_power: start_block=1` - the module registers a bluetooth
  rfkill switch that starts soft-blocked.
- `apt-get install -y --no-install-recommends bluez rfkill` from the pinned
  Debian snapshot installs bluez 5.82-1.1 and rfkill 2.41.5-0+deb13u1 (the
  same versions the image package list now uses); bluez enables
  `bluetooth.service`.
- `rfkill unblock bluetooth` switches the BT power on
  (`aicbsp_set_subsys, subsys: AIC_BLUETOOTH, state to: 1`).
- `/usr/bin/hciattach -s 1500000 /dev/ttyS4 any 1500000 flow nosleep` prints
  `Device setup complete` and STAYS IN THE FOREGROUND. It is a long-running
  process: killing it removes `hci0` immediately. The service therefore runs
  hciattach as a foreground `Type=simple` process, not as a bounded one-shot.
- Result: `/sys/class/bluetooth/hci0`, `bluetoothctl list` ->
  `Controller 0B:3B:22:AC:88:20` (Bluetooth 5.4, manufacturer 0x0b3b),
  `bluetoothctl show`: Powered yes, `hciconfig -a`: UP RUNNING,
  `btmgmt info`: primary controller with powered ssp/br-edr/le/secure-conn,
  `bluetoothctl --timeout 15 scan on` starts discovery (no remote device was
  in range during the test).
- Do not block the bluetooth rfkill while hciattach runs: the block
  experiment produced `Bluetooth: hci0: Opcode 0x0c03 failed: -110`; after
  unblock and a fresh hciattach the controller came back cleanly.
- Packaged service path verified 2026-12-31: `corbian-platform` 0.1.13 +
  `corbian-bluetooth` 0.1.0 installed on the board, `corbian-btattach.service`
  enabled, reboot test passed (boot-id `bce00aa5-05fc-4f36-ae4d-2ea3eefc91ae`:
  service active, hci0 powered, scan found 3 devices, wlan0/SSH up). The unit
  needs `hciattach -n` so the process stays in the foreground.
- Still open: pairing and data transfer with a real remote device, ARM64
  (follows the ARM64 kernel bring-up).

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

## Implementation (2026-12-31, revised after board verification)

Note: the first draft used a `Type=oneshot` unit that ran hciattach with a
20 s timeout. The board run showed that hciattach stays in the foreground and
keeps `hci0` alive only while it runs, so the implementation was revised:
`/usr/lib/corbian/btattach` is now a one-shot prepare script (module load,
`rfkill unblock bluetooth`, tty wait) used as `ExecStartPre`, and the unit is
`Type=simple` with `ExecStart=/usr/bin/hciattach -n -s 1500000 /dev/ttyS4 any
1500000 flow nosleep` (`Restart=on-failure`, `RestartSec=10`,
`StartLimitBurst=5`). The `-n` option (do not detach from the controlling
terminal) is required under systemd: without it hciattach daemonizes, the
unit main process exits with status 0 and systemd kills the remaining
cgroup processes, which removes hci0 again. `corbian-bluetooth` is now in
`packaging/build-packages.sh` `PACKAGES`, `bluez` and `rfkill` are in the
image package list (`scripts/build-rootfs.sh`), and
`corbian-btattach.service` is enabled offline by
`scripts/rootfs-customize.sh`. Boot-persistence after a reboot is still to be
tested on the board.

### First draft (superseded, kept for history)

Files added/changed in the repository:

- `packaging/corbian-platform/files/etc/modules-load.d/corbian.conf`: adds
  `aic8800_btlpm` after `aic8800_bsp`/`aic8800_fdrv` (plus a comment that
  `modules-load.d(5)` processes the list top to bottom and modprobe resolves
  `softdep aic8800_btlpm pre: aic8800_bsp` from
  `/etc/modprobe.d/corbian-aic8800.conf`). Installed as a dpkg conffile, so an
  upgrade of `corbian-platform` replaces the file if it was not edited locally.
- `packaging/corbian-platform/files/usr/lib/corbian/btattach`: POSIX sh,
  SPDX `LicenseRef-CPUL-1.1`; optional `modprobe aic8800_btlpm` (softdep loads
  `aic8800_bsp` first, a modprobe failure is only a note), waits up to 5 s for
  `/dev/ttyS4`, runs
  `hciattach -s 1500000 /dev/ttyS4 any 1500000 flow nosleep` (20 s timeout per
  attempt) and polls `/sys/class/bluetooth/hci0` for 2 s; up to 5 attempts with
  3 s delay. Exit codes: 0 = `hci0` present or `hciattach` missing (nothing to
  do), 1 = all attempts failed, 2 = invalid numeric override, 3 = serial device
  node absent. Never removes/resets the UART, never touches WLAN.
- `packaging/corbian-platform/files/usr/lib/systemd/system/corbian-btattach.service`:
  `Type=oneshot`, `After=`/`Wants=systemd-modules-load.service`,
  `ConditionPathExists=/usr/bin/hciattach`, `ExecStart=/usr/lib/corbian/btattach`,
  `TimeoutStartSec=90`, `Restart=on-failure`, `RestartSec=15`,
  `StartLimitBurst=3`/`StartLimitIntervalSec=300` (bounded restarts, no busy
  loop), `WantedBy=multi-user.target`. No `BindsTo`/`Requires` on the tty and
  no `/dev/ttyS4` condition (the script waits for the node itself). The unit is
  shipped but **not enabled** by the image build (`scripts/rootfs-customize.sh`
  is unchanged). The unit does not start `bluetooth.service`: BlueZ comes from
  the `bluez` package and must be enabled separately after installation with
  `systemctl enable --now bluetooth` (or by later image activation).
- `packaging/corbian-bluetooth/`: optional meta package skeleton
  (`Architecture: all`, `Depends: bluez (>= 5.82-1.1), rfkill (>= 2.41.5)`,
  no payload files, README, changelog, copyright). Not yet in
  `packaging/build-packages.sh` `PACKAGES` and not installed by
  `scripts/build-rootfs.sh`; the package appears in the CorBian APT pool only
  with the next build that enables it. Alternative for that build: add `bluez`
  and `rfkill` to the rootfs package list instead of the meta package.
- `packaging/corbian-platform/debian/changelog`: version 0.1.13 entry;
  `docs/RELEASE-MANIFEST.md` and the version metadata still name 0.1.12 and
  are updated with the next package build.
- Tests: `tests/test-bt-attach.sh` (PATH stubs for `modprobe`/`hciattach`,
  fixture sysfs, exit codes 0/1/2/3, retry count, exact hciattach arguments),
  `tests/test-bluetooth-packaging.sh` (meta package structure/control fields,
  platform install list, no release wiring), both registered in
  `tests/run-all.sh`.

Optional udev rule (documented, not shipped): a rule on the serial device such
as `SUBSYSTEM=="tty", KERNEL=="ttyS4", TAG+="systemd", ENV{SYSTEMD_WANTS}+="corbian-btattach.service"`
would start the attach when the node appears; it is unnecessary while the
node exists from boot and adds a retrigger risk, so the oneshot unit at boot is
used instead.

Board test commands (after a package upgrade that ships this draft, and only
in a coordinated window with a verified boot backup):

```
systemctl status corbian-btattach.service --no-pager
journalctl -u corbian-btattach.service -b --no-pager
ls -l /sys/class/bluetooth/            # expect hci0
rfkill list                            # expect a bluetooth entry next to phy0
hciconfig -a                           # or: bluetoothctl list
systemctl start bluetooth.service      # bluez only; not enabled by this draft
bluetoothctl show
bluetoothctl scan on                   # short scan, then: scan off
dmesg | tail -n 40
ip link show wlan0                     # WLAN/SSH must stay unaffected
```

If the unit is not enabled, run it once manually (`systemctl start
corbian-btattach.service`) and, for boot persistence, `systemctl enable
corbian-btattach.service`.

Rollback (fail-safe, no image flash needed):

1. Remove the `aic8800_btlpm` line from `/etc/modules-load.d/corbian.conf`
   (or restore the packaged 0.1.12 file) and optionally
   `modprobe -r aic8800_btlpm`.
2. `systemctl disable --now corbian-btattach.service`; the unit does not own
   the tty and does not delete `hci0` or the UART device.
3. If BlueZ was installed: `systemctl disable --now bluetooth.service` and
   `apt remove bluez rfkill` (or `apt remove corbian-bluetooth` first when the
   meta package was used); `apt remove` does not touch `wlan0`.

## Validation 2027-01-01 (BLE20)

Board: Milk-V Duo S, eMMC image `final-20261231d`, boot ID
`7eecb659-01bf-448a-bb80-74928c022aca`. Patch: private branch commit
`9f3555a` (`btattach` SHA-256 `27150d49...a2339`, unit SHA-256
`5c13af33...4a0d92`), packaged as `corbian-platform` 0.1.16 and
`corbian-bluetooth` 0.1.2.

Two real reconnect series were run on the board through the Windows BLE
harness with a temporary BlueZ GATT service, no refresh/re-advertising and
no pairing:

- 15 s scan window: 1 initial connection + 19/20 reconnects; cycle 14 ended
  in a scan timeout at 15.056 s with 0 connections and 1 advertisement;
  the next 6 cycles passed without intervention; 320/320 fresh GATT
  responses; clean end state.
- 30 s scan window (control run): 1 initial connection + 20/20 reconnects;
  336/336 fresh GATT responses; 4 reconnect scans took longer than 15 s
  (cycles 4, 11, 14, 19), slowest 26.917 s; clean end state.

Recommendation: use a client reconnect scan window of at least 30 s.
Pairing, audio, SPP, parallel WLAN/BLE load, foreign adapters and long-term
reboot series remain untested. Internal report: `BLE20-Report.md`
(not published).

Historical open list (2026-12-31; see Validation 2027-01-01 above for the
current state):

- `aic8800_btlpm` loads on boot together with `aic8800_bsp`/`aic8800_fdrv`
  and does not disturb WLAN (`wlan0`, SSH).
- `hciattach` creates `hci0` with the documented parameters; record the
  actual exit code and the firmware version line in `dmesg`.
- Power/reset GPIO and pinmux ownership of the BT part on `ttyS4` (RTS/CTS)
  are still unverified.
- BlueZ `bluetoothd` behaviour on the `hciattach` device (power on, rfkill
  state, `bluetoothctl scan on` result) and no `bluetoothd` conflict with
  `corbian-btattach.service` on a later boot (hci0 already present -> exit 0).
- No getty/console conflict on `ttyS4`; `hciattach` timeout path (20 s) on a
  non-responding controller.
- Open point: does `hciattach` daemonize after a successful attach (standard
  behaviour) or stay in the foreground? If it stays in the foreground, the
  `Type=oneshot` unit and its `TimeoutStartSec=90`/`ATTACH_TIMEOUT=20` logic
  must be verified on the board and adjusted if needed.
- BlueZ `bluetooth.service` (from the `bluez` package) is not started by this
  unit: after installing bluez, `systemctl enable --now bluetooth` (or later
  image activation) is required; verify `bluetoothd` start order and
  behaviour with the `hciattach`-created `hci0` device.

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
