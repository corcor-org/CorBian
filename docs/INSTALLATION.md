# CorBian - Installation

CorBian is built on Debian 13 (trixie). Installation is performed on a
Milk-V Duo S running Debian Trixie (riscv64).

## Add the CorBian APT repository
1. Install the CorBian archive keyring package (`corbian-keyring`) or place
   the public key at `/usr/share/keyrings/corbian-archive-keyring.gpg`.
2. Install `corbian-repo`, which configures
   `/etc/apt/sources.list.d/corbian.sources` and APT pin preferences.
3. Keep the Debian Trixie source active; CorBian packages depend on Debian
   packages.

Repository URL: `https://corbian.corcor.org/apt/`

## Update
```
apt update
corbian-update check
corbian-update upgrade
```

`corbian-update upgrade` creates a pre-update backup before installing CorBian
package updates. See `docs/UPDATE-POLICY.md` and `docs/RECOVERY.md`.

## Kernel and device tree packages
Only CorBian kernel and device tree packages are used. The packages install
the kernel image and base device tree and keep backups of replaced stock files.
CorBian manages kernel, device tree, boot configuration, initramfs and boot
chain components through versioned packages with backup and recovery.

## Experimental components
Components marked experimental in `docs/HARDWARE-MATRIX.md` are opt-in and not
part of the stable feature set.
