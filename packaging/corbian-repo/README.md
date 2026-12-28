# corbian-repo

Package `corbian-repo` (version 0.1.3) configures the CorBian APT repository on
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
- `/usr/bin/corbian-update` - update helper (`check`, `update`, `upgrade`,
  `version`); locale-independent (`LC_ALL=C`), `upgrade` creates a pre-update
  backup under `/var/backups/corbian/<UTC timestamp>/` before updating CorBian
  packages. Health check/rollback follow in Phase 3.
  Tests: `tests/test-corbian-update.sh` (mocked apt).

- `/usr/sbin/corbian-snapshot-pin` - pin Debian sources to fixed snapshot
  `20261130T210532Z` (`enable`/`disable`/`status`/`check`/`render`); `enable`
  backs up the previous `/etc/apt/sources.list.d/debian.sources` under
  `/var/backups/corbian/snapshot-pin/`, verifies all required Release files
  on snapshot.debian.org and sets `Check-Valid-Until: no` for expired
  snapshot metadata. Tests: `tests/test-snapshot-pin.sh`.

- `/usr/sbin/corbian-snapshot-pin` - pin Debian sources to fixed snapshot
  `20261130T210532Z` (`enable`/`disable`/`status`/`check`/`render`); `enable`
  backs up the previous `/etc/apt/sources.list.d/debian.sources` under
  `/var/backups/corbian/snapshot-pin/`, verifies all required Release files
  on snapshot.debian.org and sets `Check-Valid-Until: no` for expired
  snapshot metadata. Tests: `tests/test-snapshot-pin.sh`.

Build: `packaging/build-packages.sh` (output in `apt/pool/main/c/corbian-repo/`).
