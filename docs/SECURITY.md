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
- Kernel module signature enforcement is currently not enabled; this is
  documented as a limitation.
- Kernel security options use conservative defaults in the stable channel.
- Experimental kernel features are opt-in and documented as experimental, not
  as part of the stable feature set.

## Reporting security issues
Security reports can be sent to `apt@corbian.corcor.org`. Please do not disclose
security issues publicly before coordination.
