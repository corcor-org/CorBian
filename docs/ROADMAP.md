# CorBian - Roadmap

## Foundation
- Debian 13 Trixie userland tailored to the Milk-V Duo S.
- Signed APT repository with keyring and repository configuration packages.
- CorBian-owned kernel, device tree, module and firmware packaging.

## Kernel and hardware enablement
- Device tree and kernel fixes for the Milk-V Duo S.
- Main CPU (C906) Linux support.
- Second core (C906L) bring-up and RTOS firmware integration.
- Inter-core mailbox communication.
- TPU integration (`cv181x_tpu`, `/dev/cvi-tpu0`).
- WLAN and Bluetooth support (AIC8800).
- Experimental XTheadVector kernel channel (opt-in, clearly marked).

## Installation and updates
- Reproducible package builds and release artifacts.
- Controlled update flow with pre-update backup, health checks and rollback.
- CorBian environment images for installation and recovery.

## Operations
- CI checks for licensing, language and packaging.
- Release evidence and source archives for GPL-covered components.

Roadmap items are plans, not commitments; current validated, experimental and
planned status is listed in `docs/HARDWARE-MATRIX.md`.
