# corbian-firmware-fip

<!-- SPDX-License-Identifier: LicenseRef-CPUL-1.1 -->
<!-- Copyright (c) 2026 CorBian Project <apt@corcor.org>. All rights reserved. -->

Ships the validated CorBian FIP images for the Milk-V Duo S:
`fip-duos-emmc.bin` (eMMC) and `fip-duos-sd.bin` (SD) with SHA-256 companions
under `/usr/lib/corbian/firmware/`. The internal helper `fip-install(8)`
installs the medium-specific image to `/boot/fip.bin` and the eMMC boot0
copies; it is called by the package postinst and keeps backups.

Installed files: `/usr/lib/corbian/firmware/fip-duos-{emmc,sd}.bin(.sha256)`,
`/usr/lib/corbian/fip-install`, man page `fip-install(8)`.

Notes: boot-chain changes are only applied by the package scripts; manual
changes must use `corbian-boot-config(8)` backup/verify/restore. Third-party
bootloader components remain under their original licenses (see NOTICE).
