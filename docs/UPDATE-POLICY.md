# CorBian - Update Policy

1. **Sources:** Debian 13 Trixie (pinned to a Debian snapshot) and the CorBian
   APT repository only. No third-party or Armbian repositories.
2. **Signing:** Repository metadata is GPG-signed (`InRelease`); package hashes
   are listed in `Packages`; the public key is in `corbian-keyring`.
3. **Channels:** The CorBian repository has two components: `main` (stable
   base packages) and `experimental` (opt-in kernel and device tree packages:
   both kernel channels until the stable kernel is promoted to `main` after
   board validation). `corbian-repo` pins `experimental` with
   Pin-Priority -10, so its packages are not installed, upgraded or pulled in
   as dependencies by `apt upgrade`.
4. **Debian first:** Standard software and libraries come from Debian Trixie.
   The CorBian repository contains only Duo S-specific additions. CorBian
   packages depend on Debian packages.
5. **Kernel and boot packages:** Kernel, device tree and module packages come
   only from CorBian. Foreign kernel and boot packages are excluded via APT
   pinning.
6. **Update procedure:** `corbian-update` verifies repository metadata and
   signatures, refreshes package lists, shows available stable CorBian updates
   and performs an upgrade (`apt-get install --only-upgrade`) after creating a
   pre-update backup under `/var/backups/corbian/<UTC-TS>/`. There is no
   automatic health check or automatic rollback in the current version; both
   are planned. The backup and recovery steps are described in
   `docs/RECOVERY.md`.
7. **Versioning:** Releases carry a version, SHA256 hashes, build information
   and test evidence.
8. **Rollback:** `corbian-stock-rollback` restores the replaced stock kernel
   image and base device tree from `/boot/corbian-stock-backup/stock-original`
   and, if present, the previous module directory. It does not downgrade to a
   previous CorBian kernel. See `docs/RECOVERY.md`.
9. **Experimental components:** Experimental packages are installed only by
   explicitly requesting the exact version, for example
   `apt-get install corbian-linux-image-7.3.10-corevo-xtheadvector-exp=<version>`.
   They are never upgraded automatically by `apt upgrade`; a newer
   experimental version is installed explicitly. `corbian-kernel-select`
   selects the experimental channel only with confirmed hardware profile and
   explicit opt-in. Experimental components are not part of the stable feature
   set. Stable `7.3.10-corevo` kernel/device tree packages are built,
   host-validated and published in `experimental` pending board validation;
   they are promoted to `main` afterwards.
10. **Security updates:** Debian security updates are incorporated by refreshing
    the pinned Debian Trixie snapshot in reviewed steps; CorBian security fixes
    are released as signed package updates with versioning and test evidence.
    Experimental components remain opt-in and are never part of the stable
    channel.
