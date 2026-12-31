# corbian-repo

<!-- SPDX-License-Identifier: LicenseRef-CPUL-1.1 -->
<!-- Copyright (c) 2026 CorBian Project <apt@corcor.org>. All rights reserved. -->

Package `corbian-repo` (version 0.1.7) configures the CorBian APT repository on
the board (Milk-V Duo S, riscv64):

- `/etc/apt/sources.list.d/corbian.sources` - deb822 source
  `https://corbian.corcor.org/apt/` (suite `trixie`, components `main` and
  `experimental`, `Signed-By: /usr/share/keyrings/corbian-archive-keyring.gpg`).
- `/etc/apt/preferences.d/corbian` - APT pins:
  - `release o=CorBian` -> priority 900 (CorBian preferred),
  - `release o=CorBian,a=trixie,c=experimental` -> priority -10 (experimental
    component is opt-in only: never installed or upgraded automatically and
    not pulled in as a dependency; explicit opt-in requires the exact
    version, e.g. `apt-get install <package>=<version>` as listed by
    `apt-cache madison <package>`; note `-t experimental` and
    `<package>/experimental` do not work because `experimental` is a
    component, not a release/suite),
  - `linux-image-*`, `linux-headers-*`, `linux-dtb-*`, `linux-modules-*`,
    `armbian-*` from `o=Debian` and `o=Armbian` -> priority -1 (blocked).
    Note: `release o!=CorBian` is silently ignored by APT and therefore not
    used (pin behaviour tested in `apt/verify-repo.sh`).
- `/usr/bin/corbian-update` - update helper 0.2.1 (`check`, `update`,
  `upgrade`, `health`, `version`); locale-independent (`LC_ALL=C`), `upgrade`
  creates a pre-update backup under `/var/backups/corbian/<UTC timestamp>/`
  with manifest, package plan and downloaded old .debs, runs configurable
  post-upgrade health checks and restores boot/modules, dpkg/apt metadata and
  packages via dpkg on failure; checks `dpkg --audit` and `apt-get check`
  (exit codes 0/3/4/5; `/etc/corbian/health-check.conf`). Tests:
  `tests/test-corbian-update.sh`, `tests/test-package-rollback.sh`.

- `/usr/sbin/corbian-snapshot-pin` - pin Debian sources to fixed snapshot
  `20261130T210532Z` (`enable`/`disable`/`status`/`check`/`render`); `enable`
  backs up the previous `/etc/apt/sources.list.d/debian.sources` under
  `/var/backups/corbian/snapshot-pin/`, verifies all required Release files
  on snapshot.debian.org and sets `Check-Valid-Until: no` for expired
  snapshot metadata. Tests: `tests/test-snapshot-pin.sh`.

- `/etc/corbian/health-check.conf` - default post-upgrade health check
  configuration (system state, boot files, modules, systemd, CMDQU, TPU,
  WLAN, optional custom command); 1 enables, 0 disables each check.

- `/usr/sbin/corbian-boot-config` - boot-chain inventory, backup, verification
  and safe restore helper (`status`, `backup DEST`, `verify BACKUP`,
  `restore BACKUP`; `--root DIR` for fixture roots, `--apply` required for a
  restore into `/`, `--force`, `--dry-run`). It manages boot configuration,
  initramfs, kernel/DTB and FIP files present in `/boot` with SHA256
  manifests, and never writes raw block devices or flashes bootloader
  partitions. Tests: `tests/test-boot-config.sh` (fake root).

- `/usr/bin/corbian-doctor` - read-only OS diagnostics (`--json`, `--root
  DIR`; boot/kernel/module/DTB/overlay/firmware/uInitrd, APT/pin/source,
  CMDQU/TPU/WLAN, memory/CMA/space/temperature, boot confirmation state,
  versions); never opens watchdog devices. Tests:
  `tests/test-corbian-doctor.sh`.

Build: `packaging/build-packages.sh` (output in `apt/pool/main/c/corbian-repo/`).
