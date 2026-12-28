# CorBian Kernel Sources and Patches (7.3.10-corevo and XTheadVector channel)

## Origin
- Base: Linux 7.3.10 + Sophgo/Armbian patch set + AIC8800 integration
  (incremental builds only, **no clean build**).
- `config-7.3.10-corevo`: stable-channel configuration used
  (`CONFIG_LOCALVERSION="-corevo"`, `CONFIG_RISCV_ISA_XTHEADVECTOR` disabled).
  The kernel contains no XTheadVector support code; there is no experimental
  erratum exemption. `CONFIG_ERRATA_THEAD_GHOSTWRITE` depends on
  `CONFIG_RISCV_ISA_XTHEADVECTOR` and is therefore not selectable. Remaining
  T-Head errata (MAE, CMO, PMU) and all driver options are unchanged compared
  to the experimental configuration.
- `config-7.3.10-corevo-xtheadvector-exp`: experimental test-channel
  configuration used (`CONFIG_RISCV_ISA_XTHEADVECTOR=y`,
  `CONFIG_LOCALVERSION="-corevo-xtheadvector-exp"`). CorBian patches 0001-0003
  are applied in the experimental build tree.

## Patches (`patches/`)
Experimental channel (`0001`-`0003`):
1. `0001-riscv-errata-thead-exempt-c906-from-ghostwrite.patch` - DT-based
   GhostWrite exemption for C906. **Experimental**, no hardware proof; enabled
   in the Duo S test channel so XTheadVector is not disabled by the blanket
   mitigation.
2. `0002-riscv-dts-sophgo-restrict-xtheadvector-to-milkv-duo-s.patch` -
   XTheadVector and `thead,vlenb=<16>` only in `sg2000-milkv-duo-s.dts`, not in
   `cv180x-cpus.dtsi`. VLEN=128 is not independently measured.
3. `0003-riscv-xtheadvector-clear-full-vs-state.patch` - `entry.S` and
   `head.S` clear `SR_VS_THEAD` (bits 23+24) explicitly on traps and boot
   (`SR_ELP` only clears bit 23); `riscv_v_is_on()` checks T-Head VS. Changes
   `arch/riscv/kernel/entry.S`, `arch/riscv/kernel/head.S` and
   `arch/riscv/include/asm/vector.h`.

Stable channel (`0004`):
4. `0004-riscv-dts-sophgo-disable-xtheadvector-in-stable-dtb.patch` -
   removes the `xtheadvector` property from `riscv,isa-extensions` and
   `thead,vlenb` from `cv180x-cpus.dtsi` for the conservative device tree
   (no XTheadVector advertisement). Hardware drivers are unchanged.

## Application and changes
- Patches 0001-0003 are applied in the experimental build tree (2026-12-27).
- The stable build tree (2026-12-28) is the same base without patches
  0001-0003: patches 0001 and 0003 were reversed, the experimental device tree
  change (0002) was removed and stable patch 0004 was applied.
- Changes to GPL files are marked by the patch files and this README
  (2026-12-27/2026-12-28).
- For a release: source tarball with tree/patches/config/build scripts
  (GPL-2.0 obligation; source archive per release).

## Licensing
- The kernel configurations (`config-7.3.10-corevo`,
  `config-7.3.10-corevo-xtheadvector-exp`), the patches in `patches/` and the
  mailbox driver (`kernel/mailbox/`) are Linux kernel derivatives and are
  licensed under **GPL-2.0-only** (`SPDX-License-Identifier: GPL-2.0-only`).
  License texts: `LICENSES/GPL-2.0` and `LICENSES/Linux-syscall-note`.
- Each patch carries `SPDX-License-Identifier: GPL-2.0-only` as a message line
  before the first `diff --git`; all diff hunks are unchanged.
- The kernel configurations deliberately have no in-file SPDX comment: they
  are intentionally byte-identical to the build and package state and must
  not be edited (no clean rebuild; package input).
  - `config-7.3.10-corevo-xtheadvector-exp` SHA256:
    `d0d885a84056dd6cadfd6759fe2ea072ba86447ff092d78659117c1bfcdba25f`.
  - `config-7.3.10-corevo` SHA256:
    `b1085e8cb55844a18ae4458e82c302fd5680fd8a80798e1313be39a6d9aebba8`.

## Mailbox driver (`kernel/mailbox/`)
Original CorBian implementation of the `cvitek_rtos_cmdqu` mailbox driver
(`cvitek_rtos_cmdqu_main.c`, `cvi_spinlock.c/.h`, `rtos_cmdqu.h`,
`Makefile`, `dkms.conf`), licensed under GPL-2.0-only
(`SPDX-License-Identifier: GPL-2.0-only`, `MODULE_LICENSE("GPL")`) for Linux
kernel compatibility. It contains no vendor driver code. GPL-2.0 license
text: `LICENSES/GPL-2.0`.
