# corbian-bluetooth

<!-- SPDX-License-Identifier: LicenseRef-CPUL-1.0 -->
<!-- Copyright (c) 2026 CorBian Project <apt@corcor.org>. All rights reserved. -->

Offline draft (ROADMAP-2027 P1-1) for an optional Bluetooth userspace meta
package. It has **no payload files** and only declares dependencies:

- `bluez (>= 5.82-1.1)` - provides `hciattach`, `bluetoothctl` and
  `bluetoothd` (Debian trixie snapshot package 5.82-1.1).
- `rfkill (>= 2.41.5)` - provides `rfkill` (Debian trixie snapshot 2.41.5).

Both packages currently exist only in the Debian snapshot used by the image
build (`scripts/corbian-snapshot-pin`), not in the CorBian APT repository.

## Status

- Not yet part of `packaging/build-packages.sh` `PACKAGES`; the package
  appears in the CorBian APT pool only with the next build that adds it.
  Offline it can already be built explicitly without touching the APT pool:
  `CORBIAN_POOL_DIR=/tmp/pool packaging/build-packages.sh corbian-bluetooth`
  (reproducible `.deb`, checked by `tests/test-bluetooth-packaging.sh`).
- Not installed by the image build (`scripts/build-rootfs.sh`,
  `scripts/rootfs-customize.sh` unchanged). The image stays without BlueZ.
- Alternative for the next image build: add `bluez` and `rfkill` to the
  rootfs package list instead of (or in addition to) this meta package.

## Build and install (once enabled)

```
packaging/build-packages.sh                 # after adding corbian-bluetooth to PACKAGES
apt install corbian-bluetooth              # on the board, from the CorBian APT repo
systemctl enable --now corbian-btattach.service
```

Checks: `tests/test-bluetooth-packaging.sh` (structure/control fields) and
`tests/test-bt-attach.sh` (attach logic with PATH stubs).
