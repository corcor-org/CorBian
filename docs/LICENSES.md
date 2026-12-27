# CorBian - Licensing Overview

CorBian uses a mixed licensing model. The CorBian Personal Use License 1.0 (CPUL-1.0) is a
source-available license, not an Open Source Initiative approved license.

## CorBian original works
CorBian-original scripts, packaging, tools, documentation, configuration and
the original mailbox driver (`cvitek_rtos_cmdqu`) are licensed under the
**CorBian Personal Use License 1.0 (CPUL-1.0)**,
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

## GPL and third-party components
- Linux kernel patches and kernel configuration derived from Linux remain
  **GPL-2.0-only** (with the Linux syscall note where applicable).
- The TPU driver (`cv181x_tpu`) is derived from the Cvitek vendor driver and is
  licensed **GPL-2.0-or-later**.
- U-Boot (GPL-2.0-or-later), OpenSBI (BSD-2-Clause), other vendor components
  and Debian packages retain their original licenses.

The CPUL-1.0 applies only to CorBian-original works and does not restrict
rights granted under GPL or other third-party licenses.

## Notes
- The original mailbox driver is a Linux kernel module distributed as part of
  the original CorBian components; its licensing follows CPUL-1.0.
- Vendor firmware components retain their respective vendor licenses.

See `LICENSE`, `NOTICE` and `LICENSES/`.
