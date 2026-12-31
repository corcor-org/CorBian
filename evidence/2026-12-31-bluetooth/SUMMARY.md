# AIC8800 Bluetooth bring-up on Milk-V Duo S - 2026-12-31 (board verified)

Environment: Milk-V Duo S (Sophgo SG2000), CorBian 0.3.0-rc (kernel
7.3.10-corevo-xtheadvector-exp), booted from eMMC, boot-id
06da7b46-8393-4e44-a517-9456b0305e1f, WLAN/SSH on wlan0 untouched.
Golden backup of eMMC + SD was verified before this session
(golden-images/20261231-<evdata>/RESTORE.md).

## What was done (manual bring-up, as root; every step checked WLAN/SSH)

1. `/usr/sbin/modprobe aic8800_btlpm` (module already shipped by the kernel
   package; `aic8800_bsp` loaded via softdep). dmesg:
   `aic_bluetooth_mod_init`, `-->rfkill_bluetooth_init`,
   `bluetooth_set_power: start_block=1` (module registers rfkill blocked).
2. `apt-get install -y --no-install-recommends bluez rfkill` from the pinned
   Debian snapshot (bluez 5.82-1.1, rfkill 2.41.5-0+deb13u1; see
   `apt-install-bluez-rfkill.log`). bluez enables `bluetooth.service`.
3. `/usr/sbin/rfkill unblock bluetooth` -> `bluetooth_set_power: start_block=0`,
   `aicbsp_set_subsys, subsys: AIC_BLUETOOTH, state to: 1`.
4. `/usr/bin/hciattach -s 1500000 /dev/ttyS4 any 1500000 flow nosleep`:
   prints `Device setup complete` and STAYS IN THE FOREGROUND - it is a
   long-running process; killing it removes `hci0` immediately.
5. Result: `/sys/class/bluetooth/hci0`, `bluetoothctl list` shows
   `Controller <ipv6-redacted> corbian-1836cb`, `bluetoothctl show`:
   Powered yes, Manufacturer 0x0b3b, Version 0xd (Bluetooth 5.4),
   `hciconfig -a`: UP RUNNING, `btmgmt info`: primary controller with
   powered ssp br/edr le secure-conn; `bluetoothctl --timeout 15 scan on`
   starts discovery (no devices in range during the test).

## Notes / limits

- `hci0` exists only while the hciattach process runs -> the systemd unit
  must run hciattach as a foreground service (Type=simple), not as a
  one-shot with a timeout.
- rfkill for bluetooth starts soft-blocked after loading aic8800_btlpm;
  the service prepare step must run `rfkill unblock bluetooth`.
- In the kill/block experiment the controller logged
  `Bluetooth: hci0: Opcode 0x0c03 failed: -110` (HCI reset while the
  rfkill block was active); after unblock + re-attach the controller came
  back cleanly. Do not block rfkill while hciattach runs.
- Not yet verified: boot persistence through the packaged service
  (corbian-btattach.service) and a reboot; pairing/transfer with a real
  remote device; AIC8800 Bluetooth on ARM64 (planned together with the
  ARM64 bring-up).
- The SD card (<evdata> data) was not touched.

## Files

- `session-01-bringup.log` - first bring-up transcript (module, rfkill,
  hciattach, bluetoothctl, hciconfig, btmgmt, 15 s scan, dmesg).
- `apt-install-bluez-rfkill.log` - apt transcript.
- `final-state.log` - final state after kill/block/re-attach experiment.
- `SHA256SUMS` - hashes of the logs.

## Packaged service path + reboot test (2026-12-31 ~19:00-19:04 UTC)

- Installed on the board: `corbian-platform_0.1.13_all.deb` (contains
  `/usr/lib/corbian/btattach` prepare script, `corbian-btattach.service`,
  modules-load and modprobe.d entries) and `corbian-bluetooth_0.1.0_all.deb`
  (meta package with bluez/rfkill dependencies), built offline and
  reproducible from the repo.
- First service start failed: the unit was `Type=simple` but hciattach
  detached by default, the main process exited 0 and systemd killed the
  remaining cgroup processes -> `hci0` gone. Fix: `hciattach -n` (do not
  detach from the controlling terminal) in the unit; after that
  `corbian-btattach.service` stays `active (running)` with the hciattach
  process as main PID and `hci0` persists.
- Reboot test: `systemctl reboot` (coordinated, no mailbox locks held), new
  boot-id `bce00aa5-05fc-4f36-ae4d-2ea3eefc91ae` (old:
  `06da7b46-8393-4e44-a517-9456b0305e1f`), SSH back after ~45 s.
- After reboot (`post-reboot.log`): `corbian-btattach` active+enabled
  (ExecStartPre ok, main PID `hciattach -n ...`), `bluetooth` active+enabled,
  `hci0` present, controller `0B:3B:22:AC:88:20` Powered yes, `hciconfig`
  UP RUNNING, rfkill bluetooth unblocked, `bluetoothctl scan on` discovered
  3 nearby devices, `wlan0` up and SSH working. All services (thermalclaw,
  picoclaw, ssh, networkd) came up normally.
- Still open: pairing/transfer with a remote device; ARM64.
