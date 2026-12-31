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

### Base reference patch: inherited mainline TPU driver
`patches/base/0064-drivers-soc-sophgo-add-CV181x-SG200x-TPU-driver.patch`
is the inherited Sophgo/Armbian base patch that provides the `cv181x_tpu`
driver. CorBian did not write this port; it only integrates and configures it
for Linux 7.3.10 (`CONFIG_SOPHGO_CV181X_TPU=m`). The patch is **not** a
CorBian patch and is not applied a second time; it is archived here for
provenance. The patched files in the build tree
(`drivers/soc/sophgo/tpu/{cvi_tpu_interface.c,cvi_tpu_interface.h,
cvi_tpu_ioctl.h,tpu_platform.c,tpu_platform.h,tpu_pmu.c,tpu_pmu.h,reg_tdma.h,
reg_tiu.h,Kconfig,Makefile}`) match the patch byte-for-byte.

Origin and license:
- Derived from the Cvitek `duo-buildroot-sdk-v2` vendor driver
  (`osdrv/interdrv/tpu`, author Wellken Chen), Copyright Cvitek Co., Ltd.
- Driver sources are **GPL-2.0-or-later**; `cvi_tpu_ioctl.h` is
  **GPL-2.0-or-later WITH Linux-syscall-note**; the small Kconfig/Makefile
  additions keep their GPL-2.0-only notices from the base patch. Cvitek
  copyright and license notices are retained.
- Ported to mainline Linux 7.3.10 with these changes: Android ION replaced by
  standard dma-buf importing from the CMA dma-buf heap
  (`/dev/dma_heap/default_cma_region`, no IOMMU, physically contiguous
  buffers); cache maintenance through `dma_sync_sgtable_*()` instead of
  vendor-exported arch flush symbols; new
  `CVITPU_GET_DMABUF_PADDR` (0x0E) and `CVITPU_RELEASE_DMABUF` (0x0F) ioctls
  for raw bus addresses; TEE paths dropped; command-buffer/descriptor bounds
  checks and PIO range validation added; completion and profiling-timer
  lifetime hardened.
- Test-board userspace (not in this repository and not packaged in CorBian
  APT): Cvitek-derived runtime 1.4.0 (local build
  `6f8962c3-dirty@20261210`, using `/dev/dma_heap/default_cma_region`,
  `/dev/cvi-tpu0`, `CVITPU_GET_DMABUF_PADDR`); `ion_shim.so` (LD_PRELOAD
  shim mapping `/dev/ion` to `/dev/dma_heap/default_cma_region`);
  `llama-server-hybrid` and `tile-int8.so` (hybrid INT8/attention tiling,
  ECO_ACCEL). These components are outside the GPL kernel source archive and
  remain under their respective terms; provenance/licensing review is open.
- TPU measurement: tiny BF16 GEMM cvimodel
  (`/opt/corbian/tests/model_tpu_bf16.cvimodel`, SHA256
  `701c4a470a4d23d5f10aa6ec7b4829283ee88a9a42a19e6550109cfe7cfa9957`,
  input `<1,24,1,1>` fp32, output `<1,2,1,1>` fp32) in the Cvitek-derived
  runtime reported a single run of 0.482 ms on 2026-12-28 and 1.232 ms on
  2026-12-27; a 100-run control averaged 0.375-0.407 ms and individual values
  ranged down to 0.398 ms and up to 1.266 ms with `ion_shim`. This is a
  functional check only, not a performance or speedup claim; no model zoo.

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
  `config-7.3.10-corevo-xtheadvector-exp`), CorBian patches 0001-0004 in
  `patches/` and the mailbox driver (`kernel/mailbox/`) are Linux kernel
  derivatives licensed under **GPL-2.0-only**
  (`SPDX-License-Identifier: GPL-2.0-only`). License texts:
  `LICENSES/GPL-2.0` and `LICENSES/Linux-syscall-note`.
- CorBian patches 0001-0004 carry `SPDX-License-Identifier: GPL-2.0-only` as a
  message line before the first `diff --git`; all diff hunks are unchanged.
- The inherited TPU base reference patch in `patches/base/` and the TPU driver
  it adds are third-party GPL-2.0-or-later code (Cvitek copyright); they are
  not CorBian originals and are not covered by CPUL-1.1. The reference patch
  keeps its original in-file notices.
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
