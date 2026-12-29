# CorBian - Security and Signatures

## APT repository signing
- Repository metadata is GPG-signed (`InRelease` and `Release.gpg`).
- The public signing key is distributed in `corbian-keyring` at
  `/usr/share/keyrings/corbian-archive-keyring.gpg`.
- Key fingerprint: `5ACB75AB65C257A0CBF7B8716DF9DA8B6C860E7F`
- Validity: until 2031-12-26.
- The private signing key is kept outside the repository and is never shipped
  in packages or images.

## Verification
- APT verifies the repository signature using the installed keyring.
- The repository verification tooling checks HTTPS delivery, signature
  validity, package metadata and pin behavior in an isolated APT environment.

## Package and kernel security
- Kernel and module packages are installed from signed packages with
  root-owned files.
- Kernel module signature enforcement is currently not enabled
  (`CONFIG_MODULE_SIG` is not set); this is documented as a limitation.
- The conservative default channel is implemented fail-closed in
  `corbian-kernel-select`. The stable `7.3.10-corevo` kernel/DTB packages
  are built, host-validated and board-validated (2026-12-28) and published in
  `experimental` as opt-in packages; no promotion to `main` was performed.
- Experimental kernel features are opt-in and documented as experimental, not
  as part of the stable feature set. `XTheadVector` is only enabled with an
  explicit profile selection and opt-in.

## Updates, fallback and recovery limits
- There is no automatic boot fallback and no automatic panic rollback.
- `corbian-update` 0.2.1 (source version; local build, see `docs/RELEASE-MANIFEST.md`) performs a configurable post-upgrade health check
  and automatically restores `/boot`, `/lib/modules` and dpkg status from the
  pre-update backup on failure. This is not a boot-level fallback and cannot
  recover a board that no longer boots.
- Recovery relies on the stock baseline and the `corbian-stock-rollback`
  script, which restores the stock kernel and base DTB.
- Rollback requires SSH/network access or physical access to the device.
- Bootloader/FIP flashing and automatic boot configuration/initramfs
  generation are not managed by CorBian. `corbian-boot-config` in
  `corbian-repo` 0.1.7 provides `/boot` inventory, SHA256 backup/verify and
  guarded restore only (local build, not yet in public APT, which currently
  lists 0.1.2); see `docs/RECOVERY.md` and `docs/ROADMAP.md`.

## GhostWrite exception (XTheadVector, experimental only)

- Kernel patch 0001 ("GhostWrite C906 exemption") is part of the opt-in
  XTheadVector test channel (`7.3.10-corevo-xtheadvector-exp`) only.
- On that channel the kernel reports the `ghostwrite` CPU vulnerability state
  as "Not affected" because the experimental exemption is active. This is not
  an independent security audit, vendor statement or proof of immunity.
- The conservative default channel (`7.3.10-corevo`) does not carry the
  exemption.
- An independent security review of the exemption and its threat model is open
  (tracked in `docs/RELEASE-MANIFEST.md`); use the conservative kernel for
  exposed or production workloads.

## Reporting security issues
Security reports can be sent to `apt@corbian.corcor.org`. Please do not disclose
security issues publicly before coordination.
