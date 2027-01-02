# CorBian - GPL and Third-Party Corresponding Sources

CorBian combines CorBian-original components (CPUL-1.1) with GPL-2.0-only
kernel-related components and other third-party components that retain their
own licenses (see `docs/LICENSES.md` and `NOTICE`). This page lists where the
corresponding sources for distributed binaries can be obtained.

## Kernel and kernel modules

| Component | License | Source location |
| --- | --- | --- |
| CorBian kernel patches and kernel configuration (`7.3.10-corevo`, `7.3.10-corevo-xtheadvector-exp`) | GPL-2.0-only | this repository: `kernel/` (patches, config); base Linux 7.3.10 plus the Sophgo/Armbian patch set listed in `docs/HARDWARE-MATRIX.md` and `docs/RELEASE-NOTES-0.2.0.md` |
| CorBian mailbox kernel module (`cvitek_rtos_cmdqu`) | GPL-2.0-only | this repository: `kernel/mailbox/` |
| CorBian 8051 MCU51 platform driver (`corbian-8051.c`, Stage 1) | GPL-2.0-only | this repository: `8051/kernel/` (userspace tool, firmware and docs under `8051/` are CPUL-1.1) |
| TPU driver (`cv181x_tpu`, inherited mainline port of the Cvitek vendor driver, base patch 0064) | GPL-2.0-or-later | this repository: patch 0064 of the Sophgo/Armbian patch set and CorBian integration patches in `kernel/` |
| AIC8800 WLAN driver and firmware components | vendor/license terms in package copyright | `packaging/corbian-firmware-aic8800/`, provenance documented in `docs/LICENSES.md` |

## Boot chain (FIP)

The FIP template binaries under `assets/fip/` are pinned build inputs from
Armbian 26.11.3 (SD and eMMC variants) built from Sophgo's U-Boot 2021.10 fork
(GPL-2.0-or-later), Sophgo FSBL and OpenSBI (BSD-2-Clause); see
`assets/fip/README.md`. Corresponding sources are available from the upstream
repositories:

- Armbian build framework: https://github.com/armbian/build
- Sophgo U-Boot: https://github.com/sophgo/u-boot-2021.10
- Sophgo FSBL: https://github.com/sophgo/fsbl
- Sophgo OpenSBI: https://github.com/sophgo/opensbi

A from-source FIP build inside the CorBian repository is on the roadmap.
The packaged eMMC FIP in `corbian-firmware-fip`
(`packaging/corbian-firmware-fip/files/fip-duos-emmc.bin`) combines the
vendor Sophgo FSBL with Armbian U-Boot/OpenSBI and the CorBian heartbeat
payload; the same upstream source locations apply. The
C906L RTOS heartbeat payload (`assets/fip/cvirtos-heartbeat.bin`) is built from
the CorBian FreeRTOS task source (`hb_task.c`, CPUL-1.1) together with vendor
headers; the consolidated source archive for it is in preparation.

## Debian packages

CorBian images use Debian 13 (Trixie) packages built from the official Debian
snapshot `20261130T210532Z` (https://snapshot.debian.org/archive/debian/20261130T210532Z/).
Corresponding Debian sources are available from that snapshot and from
`deb.debian.org`.

## Written offer and requests

CorBian provides corresponding sources through this public repository and, on
request, to any recipient of a distributed binary. Requests can be sent to
`apt@corcor.org` (please include the package name and version).

**Status (2027-01-02):** CorBian kernel patches, the mailbox module, TPU
integration sources and the 8051 MCU51 driver, firmware, tool, docs and
packaging (`8051/`) are public in this repository. The Debian package
`corbian-8051` 0.2.1 (riscv64/arm64) distributed in APT `main` corresponds to
the sources in `8051/` (kernel module sources under `8051/kernel/`,
GPL-2.0-only); packaging metadata is in `8051/packaging/corbian-8051/`. A
consolidated source archive
covering the FIP build inputs, C906L payload sources and packaged firmware is
in preparation; open source-provisioning items are tracked in
`docs/RELEASE-MANIFEST.md`.
