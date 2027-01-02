<!-- SPDX-License-Identifier: LicenseRef-CPUL-1.1 -->
# CorBian ARM64 full-install image - mixed licensing

This image combines components under **different licenses**. The CorBian
Personal Use License 1.1 (CPUL-1.1, source-available, not an OSI open-source
license) applies **only** to CorBian-original works. It is **not** asserted
over Linux, kernel modules, vendor firmware, the boot chain, Debian packages
or other third-party parts whose original licenses remain in force.

## CorBian originals - CPUL-1.1 (`LicenseRef-CPUL-1.1`)
- Build, repository, customize, media and validation scripts of the ARM64
  full-install pipeline (`build-arm64-rootfs.sh`, `arm64-customize.sh`,
  `build-arm64-media.sh`, `validate-arm64.sh`, `apt/build-repo.sh`).
- CorBian packaging (`corbian-platform`, `corbian-repo`, `corbian-doctor`,
  `corbian-update`, `corbian-boot-config`, `corbian-snapshot-pin`,
  `corbian-bluetooth`, `corbian-c906l` userspace, `corbian-camera` userspace,
  `corbian-keyring` packaging), branding and documentation.
- Original FIP patch/loader helper scripts (`apply-fip-handoff-v2.sh`,
  `fip_handoff_patch_v2.py`) as far as they are CorBian-original.
- Full text: `/usr/share/doc/corbian/LICENSES/CPUL-1.1.txt`.

## GPL-2.0 kernel and kernel modules (not CPUL)
- Linux kernel 7.3.10 (`/boot/Image`, `GPL-2.0-only` with Linux syscall note).
- TPU userspace runtime (`/usr/lib/corbian-tpu/`, GPL-2.0 per project owner decision 2027-01-02).
- All kernel modules (`/lib/modules/7.3.10/`): GPL-2.0(-only/or-later) as
  required for kernel compatibility - CMDQU mailbox (`cvitek_rtos_cmdqu`),
  handoff/diag modules, camera drivers (OV5647/CSI2/ISP and V4L2 core
  modules), AIC8800 drivers, TPU driver (`cv181x_tpu`, Cvitek-derived,
  GPL-2.0-or-later), heap modules. They are not CorBian-original works.
- Camera helper tools `cam_diag` and `cam_capture` are marked GPL-2.0-only by
  their authors (deliberately GPL, not CPUL); `corbian-camera` is a CorBian
  original (CPUL-1.1).

## Third-party / vendor components (own terms, not CPUL)
- AIC8800 firmware (`/usr/lib/firmware/aic8800/`): vendor/proprietary
  firmware license.
- Boot chain: U-Boot (GPL-2.0-or-later), Sophgo FSBL/FIP with C906L handoff
  (vendor terms), OpenSBI (BSD-2-Clause), BL31 possibly vendor, Armbian
  portions GPL-2.0 - none of it is CPUL. FIP on the FAT boot partition:
  `fip-arm64-sd-hybrid-handoff-ca53-v2.bin`.
- TPU userspace runtime (`corbian-tpu-runtime`: Cvitek-derived `libcviruntime`/`libcvikernel` with the CorBian mainline dma-buf heap port and CorBian diagnostic tools): **GPL-2.0** (project owner decision 2027-01-02; see `/usr/share/doc/corbian-tpu-runtime/copyright`, sources shipped under `/usr/share/doc/corbian-tpu-runtime/sources/`).
- Debian 13 (trixie) packages (systemd, udev, openssh, bluez, wpa_supplicant,
  rfkill, sudo, coreutils, ...): respective DFSG licenses (GPL/LGPL/MIT/BSD
  etc.).
- CorBian mailbox kernel module legal status: see `docs/LICENSES.md`
  ("Legal status"); GPL compatibility of the mailbox module and vendor
  firmware/driver licenses are **open legal review items, not resolved**.

## Open legal review items (not cleared)
The points listed in `docs/LICENSES.md` and `OPEN-LICENSE-QUESTIONS.md`
(including GPL compatibility of the mailbox kernel module, vendor firmware
terms, GPL corresponding-source fulfillment, CPUL-1.1 terms themselves) are
not legally resolved. This file is not legal advice.
