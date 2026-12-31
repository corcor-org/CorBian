# CorBian - ARM64 Feasibility Note (SG2000 / Milk-V Duo S)

Status: **feasibility spike, host-side research only** (`pretest_not_board`),
2026-12-31, workstream P1-3 in [ROADMAP-2027.md](ROADMAP-2027.md).
No board writes, no firmware or image changes, no ARM64 support claim. The
RISC-V path stays the CorBian default; ARM64 is a research track in the same
signed repository (opt-in, later, with explicit approval).

## Scope and status

| Item | State 2026-12-31 |
| --- | --- |
| Workstream 1: decision note + boot-chain inventory | this document (draft); no board writes |
| Workstream 2: cross-build prototype (`pretest_not_board`) | not started |
| Workstream 3: QEMU-arm64 rootfs smoke (`pretest_not_board`) | not started |
| Workstream 4: opt-in arm64 image / APT channel | not planned for 0.3.x; requires explicit approval |
| Board boot test in ARM64 mode | not performed; needs a coordinated window and a verified golden-image backup |

## SG2000 main CPU selection (ARM vs RISC-V)

- The Milk-V Duo S (Sophgo SG2000) has a slide switch that selects the main
  CPU: ARM64 (Cortex-A53 @ 1 GHz) or RISC-V (C906 @ 1 GHz). Only one of the two
  runs at a time; the A53 and the C906 are never active simultaneously.
  Sources: https://milkv.io/duo-s and
  https://milkv.io/docs/duo/getting-started/duos (section "RISC-V and ARM
  switching").
- The boot log prefix indicates the selected mode: `C.` for RISC-V, `B.` for
  ARM (documented in the Milk-V Duo S documentation above).
- The board is not bootable in ARM64 mode with the current RISC-V FIP; a mode
  change also requires a matching FIP (see below).

## Boot chain and FIP facts

- Armbian build supports both targets, `milkv-duos-arm` and
  `milkv-duos-riscv` (Armbian build PR #10326, `github.com/armbian/build`),
  sharing `sophgo-sg200x_common.inc`; kernel edge 7.x.
- The ARM build does not build TF-A from source: `ATFSOURCE="none"` and a
  prebuilt `bl31.bin` is placed in the FIP monitor slot. FSBL comes from
  `github.com/sophgo/fsbl` (branch `sg200x-dev`); U-Boot from
  `github.com/sophgo/u-boot-2021.10` (ARM64 build, defconfigs
  `sg2000_milkv_duos_glibc_arm64*`).
- FIP container format is identical on both sides (CVBL01/CVLD02 headers,
  image CRC, 512-byte alignment; see [../assets/fip/README.md](../assets/fip/README.md)),
  but the payload is architecture-specific: OpenSBI for RISC-V, BL31 for ARM64.
  A FIP must not be mixed between ARM and RISC-V; a RISC-V FIP cannot boot the
  ARM64 mode.
- Current board FIP (from backups of the golden image): `boot0` (4 MiB) holds
  two copies of FSBL+FIP starting at `0x0` and `0x100000`, RISC-V (`cvitek_riscv`,
  OpenSBI, `riscv,clint0`); `boot1` is entirely zero; the templates in
  `assets/fip/` and the packaged `fip-duos-emmc.bin` are RISC-V. No ARM64 FIP
  exists locally.

## Linux kernel, device tree and patch set

- Linux mainline already has arm64 DTS files:
  `arch/arm64/boot/dts/sophgo/sg2000-milkv-duo-s.dts`, `sg2000.dtsi`
  (cortex-a53, PSCI), `sg2000-milkv-duo-module-01.dts` and
  `sg2000-milkv-duo-module-01-evb.dts`.
- The Armbian patch folder `sophgo-sg200x-7.3` also carries arm64 DTS patches
  (among others Duo-S peripherals, C906L overlay, USB gadget, SD mux, eMMC
  HS200, CMA).
- The CorBian kernel base 7.3.10 plus the Sophgo/Armbian patch set is
  arm64-capable; the local `kernel/` tree contains only RISC-V patches and
  configs (`kernel/config-7.3.10-corevo`, `kernel/config-7.3.10-corevo-xtheadvector-exp`,
  `kernel/patches/0001..0004-riscv-*`; see [../kernel/README.md](../kernel/README.md)).

## Packaging and repository state

| Item | Current state (2026-12-31) |
| --- | --- |
| `corbian-c906l`, `corbian-linux-image`, `corbian-linux-dtb` | `Architecture: riscv64` |
| `corbian-firmware-aic8800`, `corbian-firmware-fip`, `corbian-hw-detect`, `corbian-keyring`, `corbian-platform`, `corbian-repo` | `Architecture: all` (`corbian-firmware-fip` ships a RISC-V FIP) |
| `packaging/corbian-repo/files/corbian.sources` | `Architectures: riscv64` |
| apt repo build/verify (`apt/build-repo.sh`, `apt/verify-repo.sh`) | pinned to riscv64 |
| `scripts/build-initramfs.sh` | `mkimage -A riscv` |
| `scripts/rootfs-customize.sh` | boot script uses `mkimage -A arm -T script` (U-Boot script type, not an ARM64 main-CPU artefact) |

Host tooling present on the build host (2026-12-31, helper/pretest only):
`aarch64-linux-gnu-gcc` 14.2.0, `qemu-system-aarch64`, `qemu-aarch64-static`,
`mmdebstrap`; the Debian 13 arm64 snapshot pin provides `binary-arm64`.
Not present: `debootstrap`, `podman`, `docker`.

## Plan (ROADMAP P1-3 workstreams)

1. **Decision note and boot-chain inventory** (this document): sources, boot
   chain inventory (vendor FSBL + prebuilt BL31 + U-Boot arm64), slide-switch
   location and procedure (schematic, silkscreen). No board writes.
2. **Cross-build prototype** (`pretest_not_board`): Linux 7.3.10 arm64 +
   Sophgo patches, arm64 DTB, package split (arch-specific vs. `all`). Needs a
   local arm64 patch/config set under `kernel/` and a review of the
   `Architecture:` / `Architectures:` fields.
3. **Host QEMU-arm64 boot smoke** of a Debian 13 arm64 rootfs
   (`mmdebstrap --arch=arm64`), labelled `pretest_not_board`.
4. **Optional later, explicit approval required**: opt-in arm64 image / APT
   channel in the same signed repository, with Golden-Image-restorable FIP
   updates and a documented restore path.

## Risks

- A board switched to ARM64 does not boot a RISC-V FIP (and vice versa). A wrong
  FIP leaves the board unbootable until the correct one is restored; recovery
  options are the SD FIP (`assets/fip/`, `corbian-firmware-fip`), the vendor
  recovery workflow and the BootROM path documented in [RECOVERY.md](RECOVERY.md).
  Rescue via SD FIP/recovery/Maskrom is the assumed fallback, not yet tested.
- No ARM64 FIP exists locally. An ARM64 FIP would be a new binary input with its
  own provenance/licence review (prebuilt BL31, FSBL, U-Boot arm64); FIP
  flashing and bootloader updates are not part of CorBian
  ([HARDWARE-MATRIX.md](HARDWARE-MATRIX.md), "Boot chain / recovery").
- Packaging and APT metadata are riscv64-pinned; an arm64 channel touches
  repository metadata, signed `Release` files and package splits.
- The local kernel tree and the build/package hooks are riscv64-only; the host
  (4 cores, 7.6 GB RAM) allows one heavy build at a time.
- Unverified in ARM64 mode: C906L/RTOS mailbox, TPU userspace (Cvitek runtime,
  `ion_shim`, `tile-int8`), USB gadget/SD/eMMC behaviour.

## Open questions

- Position and labelling of the ARM/RISC-V slide switch on the Duo S
  (schematic, silkscreen) and the exact switching procedure.
- Provenance and licence of the prebuilt `bl31.bin` used by the ARM build;
  whether a from-source TF-A build is feasible.
- C906L/RTOS mailbox in ARM64 mode: the Armbian patch set carries a C906L
  overlay patch (untested on the board); no CorBian test exists.
- TPU userspace on arm64: Cvitek runtime, `ion_shim`, `tile-int8` are not
  checked for arm64 (packaging is tracked under ROADMAP P0-2).
- Local kernel tree: arm64 config and patches/dts are missing.
- Board boot test in ARM64 mode: not performed; needs a coordinated window with
  a verified golden-image backup and a documented restore path.
- Whether the C906L heartbeat payload (`assets/fip/cvirtos-heartbeat.bin`) can
  be shared between a RISC-V and an ARM64 FIP or must be built separately.

## Exit criteria

- Decision note documented with sources, boot-chain inventory and a clear
  blocker list.
- Reproducible cross-build prototype (`pretest_not_board`) with arm64 DTB and
  package split.
- Host QEMU-arm64 rootfs smoke (`pretest_not_board`).
- Either an explicit stop decision or an approved, documented plan for an
  opt-in arm64 image/APT channel with a Golden-Image-restorable restore path.
- No ARM64 board support claim before a coordinated hardware test with verified
  golden-image backup.

## References

- https://milkv.io/duo-s
- https://milkv.io/docs/duo/getting-started/duos (RISC-V and ARM switching)
- Armbian build PR #10326 (`github.com/armbian/build`, target `milkv-duos-arm` / `milkv-duos-riscv`)
- https://github.com/sophgo/fsbl (branch `sg200x-dev`)
- https://github.com/sophgo/u-boot-2021.10
- Linux mainline: `arch/arm64/boot/dts/sophgo/sg2000-milkv-duo-s.dts`, `sg2000.dtsi`
- Local: [ROADMAP-2027.md](ROADMAP-2027.md), [HARDWARE-MATRIX.md](HARDWARE-MATRIX.md),
  [RECOVERY.md](RECOVERY.md), [../assets/fip/README.md](../assets/fip/README.md)

## Update 2026-12-31 (read-only source inventory, no build, no board)

### Local kernel sources (for a host cross-build plan)
The kernel base tarball (`linux-7.3.10`) and both overlays used by the 0.3.0
build already contain the arm64 Duo S device trees and an arm64 defconfig:
- `arch/arm64/boot/dts/sophgo/{Makefile, sg2000-milkv-duo-s.dts, sg2000.dtsi,
  sg2000-milkv-duo-module-01.dtsi, sg2000-milkv-duo-module-01-evb.dts}`
- `arch/arm64/configs/{defconfig, hardening.config, virt.config}`
- Overlays (stable and exp) add 14 arm64 entries: the Duo S DTS/DTSI plus
  overlays `sg2000-{c906l,i2c1,i2c4,pwm0,pwm1,spi3,spi3-spidev,uart1,uart2,
  usb-device,video-codec}.dtso`.
- No arm64-specific patches exist in the archive patch directory (only the
  four riscv patches and the base TPU driver patch).
- arm64 defconfig already sets: `ARCH_SOPHGO`, `PINCTRL_SOPHGO_SG2000`,
  `SERIAL_8250_DW`, `I2C_DESIGNWARE_CORE`, `SPI_DESIGNWARE`, `MMC_SDHCI_PLTFM`,
  `MMC_SDHCI_OF_DWCMSHC`, `MMC_DW`, `USB_DWC2`, `USB_GADGET`, `STMMAC_ETH`,
  `REMOTEPROC`, `RPMSG_VIRTIO`, `ARM_PSCI_CPUIDLE`, `SOPHGO_CV1800B_ADC`.
  Not set there: `SOPHGO_CV181X_TPU` (Kconfig depends on `ARCH_SOPHGO`),
  AIC8800 options, the C906L remoteproc overlay driver, and any mailbox symbol
  found so far - those must be checked in a Duo S arm64 config fragment.
- `sg2000.dtsi` has `cpu@0 arm,cortex-a53`, `arm,psci-0.2`, GIC v2 and
  `sophgo,cv1800b-c906l` reserved memory; `sg2000-milkv-duo-s.dts` references
  emmc/sdhci0/sdhci1/usb/gmac0/remoteproc/uart0-4/i2c1-4/spi0-3/pwm0-3/etc.
  No TPU node is present in the arm64 files read so far.
- Host cross-build plan (not executed):
  `make -C linux-7.3.10 ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- O=<out> defconfig`
  then `... dtbs Image` with `-j2`. Toolchain: aarch64-linux-gnu-gcc 14.2.0
  and binutils 2.44 are installed.

### Vendor boot chain (web-verified references)
- FSBL: `sophgo/fsbl`, branch `sg200x-dev`; TOC header `0xC906B001` for
  RISC-V, `0xAA640001` for ARM64 (selected by `BOOT_CPU`).
- Prebuilt BL31 is shipped in that FSBL tree at
  `plat/cv181x/prebuilt/bl31.bin` (24,592 bytes) and `bl32.bin` (20,592
  bytes); Armbian sets `ATFSOURCE="none"` and uses these binaries for ARM.
  The source/licence of the prebuilt BL31 remains an open item.
- U-Boot: `sophgo/u-boot-2021.10`, branch `sg200x-dev`. The board defconfigs
  and arm64 Duo S DTS files live in Armbian's u-boot patch tree
  (`cvitek_sg2000_milkv_duos_glibc_arm64_{sd,emmc}_defconfig`), not in the
  vendor repository.
- FIP: Armbian's `uboot_custom_postprocess()` builds `fip.bin` from FSBL +
  U-Boot with the monitor slot (OpenSBI on RISC-V, prebuilt BL31 on ARM64)
  for four storage/architecture variants.
- Debian 13 arm64: `deb.debian.org` trixie has arm64; snapshot pin
  `20261130T210532Z` also serves `main/binary-arm64/Packages.xz`.
- Host tools: mmdebstrap 1.5.7, qemu-aarch64 10.0.13, qemu-aarch64-static,
  aarch64-linux-gnu-gcc 14.2.0 present; debootstrap is not installed.

### Open items
- Confirm the C906L mailbox/remoteproc binding and any TPU node under ARM64.
- Verify the BL31 provenance/licence and whether an arm64 FIP can be built
  from documented sources.
- Run the host arm64 kernel cross-build and an arm64 rootfs/QEMU smoke as
  `pretest_not_board` only.
