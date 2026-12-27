# CorBian - Recovery

## Principles
- CorBian installs boot, kernel and device tree components through versioned
  packages and keeps backups of replaced files.
- CorBian manages the boot chain (FIP/bootloader, boot configuration, kernel,
  device tree, initramfs) as part of its system packages.
- Recovery is possible locally from the CorBian baseline if the system is
  still reachable.

## Stock backup locations
- Backups of replaced stock boot files:
  `/boot/corbian-stock-backup/stock-original/`
- Manifest with SHA256 hashes:
  `/boot/corbian-stock-backup/stock-original/MANIFEST`
- Previous module directories are kept next to the active module directory
  with a versioned suffix.

## Rollback
If a CorBian kernel or device tree update causes a problem and the system is
reachable:
```
sudo corbian-stock-rollback
sudo reboot
```

`corbian-stock-rollback` restores the stock kernel image and base device tree
from the CorBian stock backup according to the manifest and restores the
previous module directory.

## Recovery when the system is not reachable
- If the network is unavailable, physical access to the board is required
  (power cycle, console/UART if available).
- CorBian recovery media, the serial console (if available) or the CorBian
  stock backup can be used to restore boot files if the boot partition is
  accessible.

## Pre-update backup
`corbian-update upgrade` creates a backup before package installation. See
`docs/UPDATE-POLICY.md`.
