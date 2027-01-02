# CorBian - Licensing Overview

CorBian uses a mixed licensing model. The CorBian Personal Use License 1.1
(CPUL-1.1) is a source-available license, not an Open Source Initiative
approved license.

## CorBian original works
CorBian-original scripts, packaging, tools, documentation and configuration
are licensed under the **CorBian Personal Use License 1.1 (CPUL-1.1)**,
`SPDX-License-Identifier: LicenseRef-CPUL-1.1`.

- **Personal Edition (free):** individual natural persons for private and
  non-commercial purposes, including private hobby projects and private
  modifications of the source code.
- **Research and Prototype Use (free, granted automatically without prior
  approval or written agreement):** natural persons and organizations
  (including universities, research institutions, schools, associations and
  companies) for non-commercial research work, academic research and teaching,
  student work and theses, evaluation, testing, benchmarking and feasibility
  studies, and the development, modification and testing of prototypes,
  proof-of-concepts and experimental builds (including internal prototyping
  in companies), including publication of research results and sharing with
  project collaborators within the same organization or a research
  cooperation. Not included: production use, selling/renting/delivering
  devices, images or products with CorBian components to third parties,
  productive business operation (e.g. as server, gateway or customer service),
  and commercial redistribution, resale or re-publication.
- **Professional Edition (paid, separate written license):** becomes due when
  a device, image or product with CorBian components is sold, rented or
  otherwise delivered to third parties, the Software or a prototype is
  operated productively, or any other Commercial Use or organizational use
  beyond Research and Prototype Use applies (including companies, associations
  /Vereine including non-profit, foundations, schools, universities, public
  authorities, municipalities).
- **Publishing forks and test builds:** non-commercial forks, patches,
  modified versions and experimental or test builds (including reproducible
  test images) created under Personal Use or Research and Prototype Use may be
  published - for example in a public repository or for a thesis - provided
  that CorBian and the CorBian Project are clearly credited, this license is
  included, modified files remain under CPUL-1.1 and the publication stays
  within Personal Use or Research and Prototype Use.
- Commercial resale, redistribution, or re-publication outside Personal or
  Research and Prototype Use without prior written permission is prohibited.

Full text: `LICENSES/CPUL-1.1.txt`.

### Why source-available?
CPUL-1.1 keeps CorBian open for private individuals, research work and
prototype development to use, study and modify, while production and
commercial use, resale and commercial redistribution remain protected. This safeguards
the value of the self-developed technology behind CorBian - an operating
system that, together with other programs, turns low-budget hardware into an
AI-optimized platform that can continue to evolve locally on its own. GPL and
third-party components remain under their original open-source licenses.

## GPL and kernel-related components
- Linux kernel patches and kernel configuration derived from Linux remain
  **GPL-2.0-only** (with the Linux syscall note where applicable).
- The original CorBian mailbox kernel module (`kernel/mailbox/`,
  `cvitek_rtos_cmdqu`) contains no vendor driver code and is licensed
  **GPL-2.0-only** for Linux kernel compatibility
  (`SPDX-License-Identifier: GPL-2.0-only`, `MODULE_LICENSE("GPL")`).
- The 8051 MCU51 platform driver in `8051/kernel/corbian-8051.c` is
  **GPL-2.0-only** because it uses the GPL-only kernel export
  `syscon_regmap_lookup_by_compatible()`; the 8051 firmware, userspace tool,
  docs, tests and packaging are CPUL-1.1 (`8051/NOTICE`,
  `8051/PROVENANCE.md`, `8051/LICENSES/`). The `corbian-8051` 0.2.1 Debian
  package (riscv64/arm64, signed APT `main`) ships tool, firmware and docs
  under CPUL-1.1 and the kernel module under GPL-2.0-only.
- The TPU driver (`cv181x_tpu`, `drivers/soc/sophgo/tpu/`) is an inherited
  mainline port of the Cvitek vendor driver (`duo-buildroot-sdk-v2`, author
  Wellken Chen, Copyright Cvitek Co., Ltd.) and is licensed
  **GPL-2.0-or-later** (`cvi_tpu_ioctl.h`: GPL-2.0-or-later WITH
  Linux-syscall-note). It is supplied as base patch 0064 in the
  Sophgo/Armbian patch set and archived as
  `kernel/patches/base/0064-drivers-soc-sophgo-add-CV181x-SG200x-TPU-driver.patch`
  with original notices retained. CorBian only integrates and configures it
  for Linux 7.3.10 (dma-buf/CMA, `dma_sync_sgtable_*()`,
  `CVITPU_GET_DMABUF_PADDR`/`CVITPU_RELEASE_DMABUF` ioctls) and did not write
  the driver port; it is not a CorBian original and is not covered by
  CPUL-1.1.
- Userspace on the test board is the Cvitek-derived runtime 1.4.0 (local build
  `6f8962c3-dirty@20261210`, not packaged in CorBian APT), plus test-board
  components `ion_shim.so`, `llama-server-hybrid` and `tile-int8.so` that are
  not in this repository or CorBian packages; their licensing/provenance is
  tracked separately and they remain under their respective terms.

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
- CPUL-1.1 is a source-available license, not an OSI-approved open-source
  license.
- The following points are **not yet finally reviewed** and are tracked as open
  legal review items: the CPUL-1.1 terms themselves, GPL compatibility of the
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

The CPUL-1.1 applies only to original CorBian works not otherwise licensed and
does not restrict rights granted under GPL or other third-party licenses.

See `LICENSE`, `NOTICE` and `LICENSES/`.
