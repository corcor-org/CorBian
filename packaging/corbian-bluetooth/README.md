# corbian-bluetooth

<!-- SPDX-License-Identifier: LicenseRef-CPUL-1.1 -->
<!-- Copyright (c) 2026 CorBian Project <apt@corcor.org>. All rights reserved. -->

The Bluetooth userspace meta package for the AIC8800 bring-up. It has
**no payload files** and only declares dependencies:

- `bluez (>= 5.82-1.1)` - provides `hciattach`, `bluetoothctl` and
  `bluetoothd` (Debian trixie snapshot package 5.82-1.1, board-verified).
- `rfkill (>= 2.41.5)` - provides `rfkill` (Debian trixie snapshot
  2.41.5-0+deb13u1, board-verified).

Both packages come from the Debian snapshot used by the image build
(`scripts/corbian-snapshot-pin`).

## Status

- Listed in `packaging/build-packages.sh` `PACKAGES` (after
  `corbian-platform`), so it is built and published into the CorBian APT pool
  with the next package build. Offline it can be built explicitly without
  touching the APT pool:
  `CORBIAN_POOL_DIR=/tmp/pool packaging/build-packages.sh corbian-bluetooth`
  (reproducible `.deb`, checked by `tests/test-bluetooth-packaging.sh`).
- The image build now also installs `bluez` and `rfkill` directly via
  `pkg_list` in `scripts/build-rootfs.sh` (board-verified versions bluez
  5.82-1.1, rfkill 2.41.5-0+deb13u1 from the Debian snapshot), so Bluetooth
  works out of the box without installing this meta package. The
  `corbian-btattach.service` unit is enabled offline by
  `scripts/rootfs-customize.sh` (`required_units`; the unit lives usr-merged
  under `/lib/systemd/system`).
- `apt install corbian-bluetooth` remains an optional convenience on the
  board from the CorBian APT repository (pulls/keeps `bluez` and `rfkill`).
- `bluetooth.service` (bluez package) is enabled and active on the board
  because of the bluez postinst; `rootfs-customize.sh` does not enforce a
  symlink for it.
- Board verification 2026-12-31 (Milk-V Duo S, kernel
  7.3.10-corevo-xtheadvector-exp): `modprobe aic8800_btlpm`,
  `rfkill unblock bluetooth` (needed because the module registers rfkill
  soft-blocked), then `hciattach -s 1500000 /dev/ttyS4 any 1500000 flow
  nosleep` run in the foreground -> "Device setup complete", hci0 appears
  (Controller 0B:3B:22:AC:88:20, Version 0xd, Manufacturer 0x0b3b, Powered
  yes), `btmgmt info` ok, `bluetoothctl --timeout 15 scan on` starts
  discovery (no devices in range), wlan0/SSH unaffected. hci0 disappears as
  soon as the hciattach process exits, hence `corbian-btattach.service` uses
  `Type=simple` with `ExecStartPre=/usr/lib/corbian/btattach` and hciattach
  as `ExecStart`.

## Build and install

```
packaging/build-packages.sh                 # builds corbian-bluetooth with the other packages
apt install corbian-bluetooth              # optional on the board, from the CorBian APT repo
systemctl status corbian-btattach.service  # enabled in the image (multi-user.target)
```

`corbian-btattach.service` runs only when `/usr/bin/hciattach` exists
(`ConditionPathExists`), starts `bluetooth.service` as a weak dependency
(`Wants=`), and restarts `hciattach` on failure with bounded retries
(`Restart=always`, `RestartSec=10`, `StartLimitBurst=5`).

The revised UART launcher is board-validated with `corbian-platform` 0.1.16
(patch commit 9f3555a): targeted AIC8800 rfkill switch only, single-owner
lock, kernel readiness check, PTY wrapper for `btmgmt` 5.82 under systemd,
and no restart on flock contention. BLE20 reconnect validation on Milk-V
Duo S eMMC (2027-01-01): 20/20 automatic reconnects and 336/336 fresh GATT
responses with a 30 s client scan window; with a 15 s scan window only 19/20
reconnected (one scan timeout at 15.056 s). Use a reconnect scan window of
at least 30 s. Pairing, audio, SPP, parallel WLAN/BLE load and foreign
adapters remain unvalidated. The module registers a platform switch named
`bluetooth` under `aic-bt`. Only one such switch with the correct device
parent may be unblocked, using its current numeric index. A generic Bluetooth
unblock may affect other adapters. Existing UART ownership skips startup,
regardless of index. A USB controller at `hci0` alone does not skip startup. The kernel
management check uses `btmgmt` on the matched UART controller before BlueZ
starts. It establishes registration only. Verify BlueZ power, discovery,
pairing and bidirectional transfer separately on a designated test peer.

Checks: `tests/test-bluetooth-packaging.sh` (wiring, control fields, offline
packaging build) and `tests/test-bt-attach.sh` (prepare script with PATH
stubs, unit shape, `systemd-analyze verify`).
