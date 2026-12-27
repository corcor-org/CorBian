# corbian-keyring

Contains the public GPG key of the CorBian APT repository at
`/usr/share/keyrings/corbian-archive-keyring.gpg` along with
`corbian-archive-keyring.asc` and `fingerprint.txt`.

The private key is kept exclusively in a protected local configuration
directory (0700) with a separate passphrase (0600) and backup artifacts; it is
never stored in the repository.
