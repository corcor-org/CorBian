# CorBian - Update Policy

1. **Sources:** Debian 13 Trixie (pinned to a Debian snapshot) and the CorBian
   APT repository only. No third-party or Armbian repositories.
2. **Signing:** Repository metadata is GPG-signed (`InRelease`); package hashes
   are listed in `Packages`; the public key is in `corbian-keyring`.
3. **Channels:** `stable` (default, conservative) and `experimental` (opt-in
   test channel, clearly marked).
4. **Debian first:** Standard software and libraries come from Debian Trixie.
   The CorBian repository contains only Duo S-specific additions. CorBian
   packages depend on Debian packages.
5. **Kernel and boot packages:** Kernel, device tree and module packages come
   only from CorBian. Foreign kernel and boot packages are excluded via APT
   pinning.
6. **Update procedure:** `corbian-update` verifies repository metadata, creates
   a pre-update backup, installs updates and supports rollback on failure.
   Health checks are part of the controlled update flow.
7. **Versioning:** Releases carry a version, SHA256 hashes, build information
   and test evidence.
8. **Rollback:** The previous boot and kernel state remains recoverable through
   the CorBian stock backup and rollback tooling (`docs/RECOVERY.md`).
9. **Experimental features:** Experimental components are opt-in and not part
   of the stable feature set.
10. **Security updates:** Debian security updates are incorporated by refreshing
    the pinned Debian Trixie snapshot in reviewed steps; CorBian security fixes
    are released as signed package updates with versioning and test evidence.
    Experimental components remain opt-in and are never part of the stable
    channel.
