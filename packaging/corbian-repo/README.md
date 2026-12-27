# corbian-repo

Package `corbian-repo` (version 0.1.1) configures the CorBian APT repository on
the board (Milk-V Duo S, riscv64):

- `/etc/apt/sources.list.d/corbian.sources` - deb822 source
  `https://corbian.corcor.org/apt/` (suite `trixie`, component `main`,
  `Signed-By: /usr/share/keyrings/corbian-archive-keyring.gpg`).
- `/etc/apt/preferences.d/corbian` - APT pins:
  - `release o=CorBian` -> priority 900 (CorBian preferred),
  - `linux-image-*`, `linux-headers-*`, `linux-dtb-*`, `linux-modules-*`,
    `armbian-*` from `o=Debian` and `o=Armbian` -> priority -1 (blocked).
    Note: `release o!=CorBian` is silently ignored by APT and therefore not
    used (pin behaviour tested in `apt/verify-repo.sh`).
- `/usr/bin/corbian-update` - update helper (`check`, `update`, `upgrade`,
  `version`); locale-independent (`LC_ALL=C`), `upgrade` creates a pre-update
  backup under `/var/backups/corbian/<UTC timestamp>/` before updating CorBian
  packages. Health check/rollback follow in Phase 3.
  Tests: `tests/test-corbian-update.sh` (mocked apt).

Build: `packaging/build-packages.sh` (output in `apt/pool/main/c/corbian-repo/`).
