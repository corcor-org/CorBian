# CorBian - Licensing Overview

CorBian uses a mixed licensing model. The CorBian Personal Use License 1.0
(CPUL-1.0) is a source-available license, not an Open Source Initiative
approved license.

## CorBian original works
CorBian-original scripts, packaging, tools, documentation and configuration
are licensed under the **CorBian Personal Use License 1.0 (CPUL-1.0)**,
`SPDX-License-Identifier: LicenseRef-CPUL-1.0`.

- **Personal Edition (free):** individual natural persons only, for private and
  non-commercial purposes, including private hobby projects and private
  modifications of the source code.
- **Professional Edition (paid, separate written license):** required for any
  use by or on behalf of organizations (companies, associations/Vereine
  including non-profit, foundations, schools, universities, public authorities,
  municipalities) and for any commercial use or commercial service.
- Resale, re-publication and redistribution without prior written permission
  are prohibited.

Full text: `LICENSES/CPUL-1.0.txt`.

### Why source-available?
CPUL-1.0 keeps CorBian open for private individuals to use, study and modify,
while organizational and commercial use, resale and redistribution remain
protected. This safeguards the value of the self-developed technology behind
CorBian - an operating system that, together with other programs, turns
low-budget hardware into an AI-optimized platform that can continue to evolve
locally on its own. GPL and third-party components remain under their original
open-source licenses.

## GPL and kernel-related components
- Linux kernel patches and kernel configuration derived from Linux remain
  **GPL-2.0-only** (with the Linux syscall note where applicable).
- The original CorBian mailbox kernel module (`kernel/mailbox/`,
  `cvitek_rtos_cmdqu`) contains no vendor driver code and is licensed
  **GPL-2.0-only** for Linux kernel compatibility
  (`SPDX-License-Identifier: GPL-2.0-only`, `MODULE_LICENSE("GPL")`).
- The TPU driver (`cv181x_tpu`, `drivers/soc/sophgo/tpu/`) is derived from the
  Cvitek vendor driver (`duo-buildroot-sdk-v2`, author Wellken Chen,
  Copyright Cvitek Co., Ltd.) and is licensed **GPL-2.0-or-later**
  (`cvi_tpu_ioctl.h`: GPL-2.0-or-later WITH Linux-syscall-note). The
  custom-adapted mainline port (dma-buf/CMA instead of ION,
  `dma_sync_sgtable_*()` cache sync, `CVITPU_GET_DMABUF_PADDR`/
  `CVITPU_RELEASE_DMABUF` ioctls) is archived as inherited base patch
  `kernel/patches/base/0064-drivers-soc-sophgo-add-CV181x-SG200x-TPU-driver.patch`
  with original notices retained; it is not a CorBian original and is not
  covered by CPUL-1.0. Userspace companions (`ion_shim.so`,
  `llama-server-hybrid`, `tile-int8.so`) are not part of the kernel packages
  and remain under their respective upstream licenses.

### Corresponding sources (GPL-2.0 components)
The corresponding source for the GPL-covered CorBian components is available
as follows:

- Repository tree and the `v0.2.0` release tag (once tagged): Linux kernel
  patches, kernel configuration and the mailbox module sources
  (`kernel/mailbox/`).
- The Linux 7.3.10 base plus the applied patches and configuration are provided
  on request or through the repository; no separate prebuilt source tarball is
  claimed to exist yet.

## Legal status
- CPUL-1.0 is a source-available license, not an OSI-approved open-source
  license.
- The following points are **not yet finally reviewed** and are tracked as open
  legal review items: the CPUL-1.0 terms themselves, GPL compatibility of the
  mailbox kernel module, vendor firmware and driver licenses, and the GPL
  obligations (corresponding-source fulfillment).
- This documentation is **not legal advice** and does not assert legal
  certainty.
- No release, distribution or transfer of CorBian artifacts to third parties
  is made until the open review items are clarified.

## Third-party components
- U-Boot (GPL-2.0-or-later), OpenSBI (BSD-2-Clause), other vendor components
  and Debian packages retain their original licenses.
- Vendor firmware components retain their respective vendor licenses.

The CPUL-1.0 applies only to original CorBian works not otherwise licensed and
does not restrict rights granted under GPL or other third-party licenses.

See `LICENSE`, `NOTICE` and `LICENSES/`.
