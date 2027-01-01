# CorBian - Update Policy

1. **Sources:** Debian 13 Trixie from the standard Debian archives
   (`deb.debian.org` for `trixie`, `trixie-updates`, `trixie-backports`;
   `security.debian.org` for `trixie-security`) and the CorBian APT repository
   only. No third-party or Armbian repositories. `corbian-snapshot-pin`
   optionally pins Debian sources to the fixed snapshot.debian.org timestamp
   `20261130T210532Z` (`enable`/`disable`, with backup of the previous
   `debian.sources` under `/var/backups/corbian/snapshot-pin/`). The
   validation board uses this pin; see
   `evidence/2026-12-28-snapshot-pin/SUMMARY.md`.
2. **Signing:** Repository metadata is GPG-signed (`InRelease`); package hashes
   are listed in `Packages`; the public key is in `corbian-keyring`.
3. **Channels:** The CorBian repository has two components: `main` (stable
   base packages) and `experimental` (opt-in APT kernel and device tree
   packages: both kernel channels). `corbian-repo` pins `experimental` with
   Pin-Priority -10, so its packages are not installed, upgraded or pulled in
   as dependencies by `apt upgrade`. This APT pin applies to APT package
   installation and upgrades only and is independent of the kernel booted by
   an install image: the v0.3.1 SD and eMMC images boot the experimental
   XTheadVector kernel `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`.
4. **Debian first:** Standard software and libraries come from Debian Trixie.
   The CorBian repository contains only Duo S-specific additions. CorBian
   packages depend on Debian packages.
5. **Kernel and boot packages:** Kernel, device tree and module packages come
   only from CorBian. Foreign kernel and boot packages are excluded via APT
   pinning.
6. **Update procedure:** `corbian-update` 0.2.1 verifies repository metadata
   and signatures, refreshes package lists, shows available stable CorBian
   updates and performs an upgrade (`apt-get install --only-upgrade`) after
   creating a pre-update backup under `/var/backups/corbian/<UTC-TS>/` with a
   mandatory manifest, package plan and downloaded old `.deb` packages. After
   the upgrade it runs configurable health checks from
   `/etc/corbian/health-check.conf` (system state, boot files, modules,
   systemd failed units, CMDQU, TPU, WLAN and optional custom command). If a
   check fails, it verifies the manifest, restores `/boot` and `/lib/modules`,
   reinstalls old packages with `dpkg`, restores dpkg/apt metadata and checks
   `dpkg --audit` and `apt-get check`; exit code 3 means rollback completed
   (rollback could not complete: 4; upgrade command failed after attempted
   rollback: 5). A successful upgrade with passing checks exits 0. Missing or
   corrupt backups, package archives or versions fail explicitly. The backup
   and recovery steps are described in `docs/RECOVERY.md`.
7. **Versioning:** Releases carry a version, SHA256 hashes, build information
   and test evidence.
8. **Rollback:** `corbian-stock-rollback` restores the replaced stock kernel
   image and base device tree from `/boot/corbian-stock-backup/stock-original`
   and, if present, the previous module directory. It does not downgrade to a
   previous CorBian kernel. See `docs/RECOVERY.md`.
9. **Experimental components:** Experimental APT packages are installed only
   by explicitly requesting the exact version, for example
   `apt-get install corbian-linux-image-7.3.10-corevo-xtheadvector-exp=<version>`.
   They are never upgraded automatically by `apt upgrade`; a newer
   experimental version is installed explicitly. `corbian-kernel-select`
   selects the experimental channel only with confirmed hardware profile and
   explicit opt-in for APT/package installation on existing systems; it does
   not change the kernel booted by an image. Experimental components are not
   part of the stable feature set. The published v0.3.1 SD and eMMC images
   boot the experimental XTheadVector kernel
   `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`; this is independent of the
   APT pin. The conservative `7.3.10-corevo` kernel/device tree packages are
   built, host-validated and board-validated (2026-12-28) and published in
   `experimental` as separate opt-in APT packages (not the kernel booted by
   the v0.3.1 images); no promotion to `main` was performed.
10. **Security updates:** Debian security updates come from the Debian
    `trixie-security` archive (`security.debian.org`), or from the pinned
    snapshot's `debian-security` archive when `corbian-snapshot-pin` is
    enabled. The pinned snapshot is fixed at 2026-11-30 and therefore does not
    include newer security uploads; `corbian-snapshot-pin disable` restores the
    standard sources. CorBian security fixes are released as signed package
    updates with versioning and test evidence.
    Experimental components are never part of the stable channel; see items 3
    and 9 for the distinction between the APT pin and the kernel booted by the
    v0.3.1 images.
