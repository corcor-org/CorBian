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
- `corbian-kernel-select` is fail-closed and selects the conservative
  `7.3.10-corevo` channel unless the hardware profile is confirmed and the
  experimental channel is explicitly enabled. The conservative kernel/DTB
  1.0.0 packages are host- and board-validated (2026-12-28) and published in
  APT `experimental` as opt-in packages; no promotion to `main` was performed.
- Experimental features are documented as experimental, not as part of the
  stable feature set. The published v0.3.1 SD and eMMC images boot the
  experimental XTheadVector kernel `7.3.10-corevo-xtheadvector-exp`
  `1.0.0~exp2`; the APT pin (Pin-Priority -10) applies to APT package
  installation only and does not change the kernel booted by an image. No
  security assurance is made for the experimental XTheadVector feature.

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
  `corbian-repo` 0.1.9 (feature since 0.1.7) provides `/boot`
  inventory, SHA256 backup/verify and guarded restore only; see
  `docs/RECOVERY.md` and `docs/ROADMAP.md`.

## GhostWrite exception (XTheadVector, experimental only)

- Kernel patch 0001 ("GhostWrite C906 exemption") is part of the experimental
  XTheadVector kernel (`7.3.10-corevo-xtheadvector-exp`). The published v0.3.1
  SD and eMMC images boot this experimental kernel and therefore run with the
  exemption active.
- On that kernel the CPU vulnerability state is reported as "Not affected"
  because the experimental exemption is active. This is not an independent
  security audit, vendor statement or proof of immunity; no security assurance
  is made for the experimental XTheadVector feature.
- The conservative `7.3.10-corevo` kernel does not carry the exemption and is
  available as a separate experimental APT package (opt-in, Pin-Priority -10);
  it is not the kernel booted by the v0.3.1 images.
- An independent security review of the exemption and its threat model is open
  (tracked in `docs/RELEASE-MANIFEST.md`).

## Initial login policy for install images

- Install images built with a root password secret carry a short, documented
  initial root password (`corcor` for the current release 0.3.1) that is
  **expired immediately** (`chage -d 0 root`); the first console or SSH login
  must change it before a shell is available.
- This initial login (`root` / `corcor`) is a deliberate, documented public
  exception for the installation guides; it is not treated as a leaked secret
  by the server-side GitHub upload guard (the password is expired and must be
  changed on first login).
- SSH password login is enabled only to allow this initial installation
  login (`PermitRootLogin yes`, `PasswordAuthentication yes`,
  `KbdInteractiveAuthentication no`, password method only). Use direct
  USB-C/USB-NCM or a trusted local network for the first boot.
- After the forced password change, key-only SSH is recommended: add a
  public key, then set `PermitRootLogin prohibit-password` and
  `PasswordAuthentication no` in `/etc/ssh/sshd_config.d/20-local.conf`.
- `scripts/build-rootfs.sh` refuses to build an installation image without
  `CORBIAN_ROOT_PASSWORD_FILE` (exit 2) and `scripts/rootfs-customize.sh`
  verifies the resulting `etc/shadow` entry (`scripts/rootfs-check-shadow.sh`:
  real hash, password expired, no empty password field). A locked-root build
  is possible only by setting `CORBIAN_ALLOW_LOCKED_ROOT=1` explicitly for a
  non-shipping image; such an image has no SSH or console login path.
- Known defect: the published v0.3.0 images (build `final-20261231`) were
  built without the secret and therefore ship a locked root entry
  (`root:*`), see `docs/RELEASE-NOTES-0.3.0.md`.

## Reporting security issues
Security reports can be sent to `apt@corcor.org`. Please do not disclose
security issues publicly before coordination.
