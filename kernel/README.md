# CorBian Kernel Sources and Patches (test channel 7.3.10-corevo-xtheadvector-exp)

## Origin
- Base: Linux 7.3.10 + Sophgo/Armbian patch set + AIC8800 integration
  (incremental build only, **no clean build**).
- `config-7.3.10-corevo-xtheadvector-exp`: configuration used
  (`CONFIG_RISCV_ISA_XTHEADVECTOR=y`, `LOCALVERSION=-corevo-xtheadvector-exp`).

## Patches (`patches/`)
1. `0001-riscv-errata-thead-exempt-c906-from-ghostwrite.patch` - DT-based
   GhostWrite exemption for C906. **Experimental**, no hardware proof; enabled
   in the Duo S test channel so XTheadVector is not disabled by the blanket
   mitigation. The upstream mitigation remains the stable-channel default.
2. `0002-riscv-dts-sophgo-restrict-xtheadvector-to-milkv-duo-s.patch` -
   XTheadVector and `thead,vlenb=<16>` only in `sg2000-milkv-duo-s.dts`, not in
   `cv180x-cpus.dtsi`. VLEN=128 is not independently measured.
3. `0003-riscv-xtheadvector-clear-full-vs-state.patch` - `entry.S` and
   `head.S` clear `SR_VS_THEAD` (bits 23+24) explicitly on traps and boot
   (`SR_ELP` only clears bit 23); `riscv_v_is_on()` checks T-Head VS. Changes
   `arch/riscv/kernel/entry.S`, `arch/riscv/kernel/head.S` and
   `arch/riscv/include/asm/vector.h`.

## Application and changes
- Patches 0001-0003 are applied in the build tree (2026-12-27).
- Changes to GPL files are marked by the patch files and this README with date
  2026-12-27.
- For a release: source tarball with tree/patches/config/build scripts
  (GPL-2.0 obligation; source archive per release).

## Licensing
- The kernel configuration (`config-7.3.10-corevo-xtheadvector-exp`), the
  patches in `patches/` and the mailbox driver (`kernel/mailbox/`) are Linux
  kernel derivatives and are licensed under **GPL-2.0-only**
  (`SPDX-License-Identifier: GPL-2.0-only`). License texts:
  `LICENSES/GPL-2.0` and `LICENSES/Linux-syscall-note`.
- Each patch carries `SPDX-License-Identifier: GPL-2.0-only` as a message line
  before the first `diff --git`; all diff hunks are unchanged.
- `config-7.3.10-corevo-xtheadvector-exp` deliberately has no in-file SPDX
  comment: the file is intentionally byte-identical to the build and package
  state and must not be edited (no clean rebuild; package input). SHA256:
  `d0d885a84056dd6cadfd6759fe2ea072ba86447ff092d78659117c1bfcdba25f`.

## Mailbox driver (`kernel/mailbox/`)
Original CorBian implementation of the `cvitek_rtos_cmdqu` mailbox driver
(`cvitek_rtos_cmdqu_main.c`, `cvi_spinlock.c/.h`, `rtos_cmdqu.h`,
`Makefile`, `dkms.conf`), licensed under GPL-2.0-only
(`SPDX-License-Identifier: GPL-2.0-only`, `MODULE_LICENSE("GPL")`) for Linux
kernel compatibility. It contains no vendor driver code. GPL-2.0 license
text: `LICENSES/GPL-2.0`.
