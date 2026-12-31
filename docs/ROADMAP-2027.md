# CorBian Roadmap 2027

Status: working programme, started 2026-12-31 after release 0.3.0 (build
`final-20261231`, commit `01b4405`). This document is a plan, not a promise.
Nothing in this programme changes board firmware, partitions or the boot
chain without an explicit, coordinated maintenance window and a verified
backup. Hardware claims require real Milk-V Duo S evidence, never host or
emulated results.

## Scope and reference platform

CorBian is currently tested and hardware-validated on the **Milk-V Duo S**
(Sophgo SG2000). The Duo S is the reference platform and stands
representatively for the whole **Sophgo RISC-V family** (CV1800B, SG2002,
SG2000, CV181x; e.g. Milk-V Duo 64M, Duo 256M, Duo S and compatible Sophgo
boards).

- **Reference platform, hardware-validated:** Milk-V Duo S (SG2000).
- **Portability targets, not hardware-validated:** other Sophgo RISC-V family
  members (CV1800B, SG2002, CV181x, ...). Work on them stays host-side or
  emulated until real board evidence exists.
- Hardware claims in this roadmap require real Milk-V Duo S evidence, never
  host or emulated results. Support for further Sophgo family members is
  added platform by platform with its own device tree, kernel configuration
  and validation record.

## Priorities and acceptance criteria

### P0-1 - SD/eMMC parity

Workstreams:

1. **SD hybrid FIP re-validation** (`b8f1c1bf...9941`).
   - Acceptance: a freshly written 0.3.0 SD image boots from a cold start on
     the Duo S, reaches Linux, starts the C906L heartbeat, responds to the
     mailbox check, passes `corbian-doctor`, and survives one reboot.
     Evidence is recorded with build label, FIP and image hashes, date and
     observed files. Until then SD remains `pending_hardware_revalidation` in
     `docs/metadata/hardware-status.json`.
2. **Automated hardware tests for SD and eMMC**.
   - Acceptance: a documented, non-interactive test runner (opt-in on the
     board) runs a read-only smoke suite (boot identity, kernel, `dpkg -V`,
     failed units, services, network/USB gadget, C906L mailbox ping, APT
     reachability) and writes a machine-readable JSON report plus short log.
     No destructive or flashing action without explicit flags.
3. **On-board Linux installer `corbian-install-emmc`** (clone running SD
   system to the onboard eMMC, no Windows requirement).
   - Scope: preflight (root, eMMC present, target not mounted as active root,
     model/size/free-space check, explicit confirmation), partition layout
     matching the CorBian image (FAT boot + ext4 root), data copy preserving
     ownership/modes, bootloader/FIP install to eMMC boot areas, unique
     filesystem/partition identifiers, and write-back verification.
   - Acceptance: run from a live SD system against an eMMC of sufficient
     size, ejects/reports cleanly on too-small or unknown devices, verifies
     readback hashes/checksums and `fsck`, leaves SD untouched, and the
     resulting eMMC boots without a PC. Dry-run mode and rollback plan must
     be documented and tested before any board use.
   - Status (2026-12-31): script `board/corbian-install-emmc.sh`, host tests
     `tests/test-install-emmc.sh` (image-file targets) and documentation
     section in [INSTALL-EMMC.md](INSTALL-EMMC.md) exist. No board run yet;
     hardware acceptance remains open.

### P0-2 - TPU userspace as a Debian package

Goal: ship the userspace needed to use `/dev/cvi-tpu0` as a proper package
instead of test-board files.

- Document the current components and licenses (Cvitek-derived runtime,
  `ion_shim.so`, `tile-int8.so`, test kernels) in `docs/TPU-USERS-PACKAGE.md`.
- Acceptance: an installable `.deb` built reproducibly from pinned sources,
  with license/copyright review (GPL/third-party notices kept separate from
  CPUL-1.1), a minimal Python binding and C example, device/health check and
  at least one documented inference example that works on a fresh 0.3.0
  board without manual copying from a home directory.
- Out of scope for the first cut: ONNX/TFLite runtimes (follow-up after the
  core runtime package works).

### P1-1 - AIC8800 Bluetooth and overlay/pinmux CLI

Status note (2026-12-31): Bluetooth bring-up verified on the board by manual
run: `aic8800_btlpm` loaded, `rfkill unblock bluetooth`, foreground
`hciattach -s 1500000 /dev/ttyS4 any 1500000 flow nosleep` -> `hci0` UP
RUNNING, controller 0B:3B:22:AC:88:20 (Bluetooth 5.4), BlueZ `scan on`
starts discovery; WLAN/SSH unaffected. Evidence in
`evidence/2026-12-31-bluetooth/`, details and open points in
[AIC8800-BLUETOOTH.md](AIC8800-BLUETOOTH.md). Service integration
(`corbian-btattach.service`, bluez/rfkill in the image package list,
`corbian-bluetooth` meta package) is in the tree and verified on the board
including a reboot (new boot-id, `corbian-btattach` active, hci0 powered,
scan discovers devices); pairing with a remote device and ARM64 Bluetooth are
still open. The earlier
read-only survey (BT firmware present, `aic8800_btlpm` built but not loaded,
ttyS4/hciattach path) is superseded by these results.

1. **AIC8800 Bluetooth**: inspect firmware/driver/service status on the
   current image, add missing firmware/rfkill/service pieces, verify with
   `hciattach`/BlueZ on hardware (powered adapter, scan or beacon check).
   Acceptance: BT controller appears after boot, service starts, scan works,
   packages and firmware notices are documented and reproducible.
2. **Overlay/pinmux CLI**: a small documented CLI (e.g. `corbian-pinmux`) to
   list available overlays and inspect/apply I2C/SPI/PWM/UART/GPIO pin
   mappings safely. Acceptance: dry-run/list/show works without writes,
   apply requires confirmation/reboot, conflicts are reported, reference
   examples for two buses tested on hardware.

### P1-2 - Camera / ISP / VPU port to Linux 7.3

- Inventory the 7.3 kernel state for V4L2/ISP/VPU, missing patches/drivers,
  DMA-BUF and firmware dependencies; document effort, risks and partial
  paths in a design note. Acceptance: reproducible inventory (source/patch
  references), a minimal V4L2 device probe or stream test if hardware allows,
  explicit list of blockers and fallback options. No partial work is claimed
  as working support until probed on the board.

### P1-3 - ARM64 fast-track spike (user update 2026-12-31 15:28 CET)

Status note: see [ARM64-FEASIBILITY.md](ARM64-FEASIBILITY.md) for the
feasibility note, boot-chain findings, plan, risks and exit criteria.

The SG2000 also contains a Cortex-A53 @1 GHz as an alternative main CPU,
selected by the board's ARM/RISC-V slide switch (only one CPU cluster runs at
a time). ARM64 is now a fast-track spike parallel to Bluetooth and P0, not a
long-term-only note. No dilution of the RISC-V default path: ARM64 stays
opt-in in the same signed repository.

Facts (research 2026-12-31, to be confirmed on board):
- Armbian builds both `milkv-duos-arm` and `milkv-duos-riscv` from the
  Sophgo/Armbian patch set; ARM uses a prebuilt `bl31.bin` in the FIP monitor
  slot (no ATF build), FSBL from `sophgo/fsbl`, U-Boot from
  `sophgo/u-boot-2021.10` (ARM64 build). The FIP container format is shared,
  the payload is not; a RISC-V FIP cannot boot the ARM64 mode.
- Mainline Linux has arm64 DTS for SG2000 / Milk-V Duo S; the local CorBian
  kernel tree currently only carries RISC-V patches/config.
- Host tooling exists: `aarch64-linux-gnu-gcc` 14.2, `qemu-system-aarch64`,
  `mmdebstrap`, Debian 13 arm64 snapshot packages.

Workstreams:
1. Feasibility note + boot-switch location/procedure (schematic, silkscreen)
   and boot-chain inventory (ARM64 FIP: Vendor FSBL + BL31 + U-Boot arm64).
   Acceptance: document with sources, no board writes; open questions listed
   (BL31 provenance/license, C906L/RTOS behaviour in ARM mode, TPU runtime
   arm64 availability).
2. Cross-build prototype (`pretest_not_board`): Linux 7.3.10 arm64 + Sophgo
   patches, arm64 DTB, package split (arch-specific vs. all).
3. Host QEMU-arm64 boot smoke of a Debian 13 arm64 rootfs
   (`mmdebstrap --arch=arm64`), labelled `pretest_not_board`.
4. Optional later: opt-in arm64 image / APT channel in the same signed repo,
   with Golden-Image-restorable FIP updates and explicit user approval.

Acceptance: a reproducible build/plan path, honest list of blockers, and no
claim of ARM64 board support before a coordinated hardware test with a
documented restore path (verified golden image backup).

## Sequencing note: ARM64 first, then Bluetooth for both architectures (user, 2026-12-31)

Recorded for later execution (no new work started beyond the existing spike
notes). User guidance: bring ARM64 up on the existing Linux 7.3.10 kernel
stand first, then add Bluetooth for both architectures (riscv64 and arm64)
together, to avoid debugging two unknowns at once.

1. Analysis and hardware check (no file changes yet):
   - AIC8800 wiring on the Duo S: check the CorBian device trees and the
     vendor `duo-buildroot-sdk-v2` (`linux_5.10/drivers/net/wireless/aic8800`
     and its board DTS): is Bluetooth a sub-function on the same SDIO bus
     (aic_load_fw / aic8800_fdrv / aic8800_btlpm) or a separate UART with its
     own GPIOs (BT_RST, BT_WAKE)? List the exact modules, firmware files
     (fw_patch_table, fw_adid, ...) and compare them with the current
     `corbian-firmware-aic8800` inventory and the 2026-12-31 survey in
     AIC8800-BLUETOOTH.md.
   - ARM64 readiness: scan own drivers (cvitek_rtos_cmdqu, cv181x_tpu,
     AIC8800) and build scripts for hard RISC-V dependencies (CONFIG_RISCV,
     riscv64 paths, XThead calls); list what builds as-is and what needs
     changes.
2. ARM64 kernel, device tree and FIP pipeline:
   - arm64 defconfig derived from the conservative riscv64 config with
     cv181x_tpu (DMA-BUF/CMA), cvitek_rtos_cmdqu and AIC8800 enabled and
     RISC-V/XThead options excluded.
   - arm64 Milk-V Duo S device tree with the same hardware nodes (mailbox,
     TPU, AIC8800, eMMC/SD).
   - package kernel and corbian-firmware-fip for arm64 (ARM Trusted Firmware
     bl31.bin instead of OpenSBI) and integrate into the existing Deb822 APT
     repository (suite trixie, arch arm64 alongside riscv64).
   - architecture-independent tools (corbian-hw-detect, corbian-kernel-select,
     corbian-update, corbian-stock-rollback) detect riscv64 vs arm64 via
     uname -m and hide the XTheadVector channel on arm64.
   - test build with ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- and fix
     warnings/errors.
3. AIC8800 Bluetooth on Linux 7.3.10 for both architectures:
   - integrate the Bluetooth driver path decided in step 1 (SDIO-BT or
     UART-HCI) from the 5.10 SDK / Armbian patches; port old kernel APIs
     (timers, hci_dev, skb handling, wake_lock/PM) to 7.3.10 without build
     errors or MODPOST warnings.
   - add Bluetooth nodes and GPIO pins (BT_RST, BT_WAKE) to the riscv64 and
     arm64 device trees; add missing BT firmware under
     /lib/firmware/aic8800/ in corbian-firmware-aic8800.
   - load modules in the right order at boot and make hci0 visible to BlueZ
     (bluetoothctl list / hciconfig -a); test-compile the modules for both
     riscv64 and arm64.
4. Shared validation and release preparation:
   - extend the board validation suite (24 checks today): architecture
     detection (riscv64 vs arm64), C906L mailbox round trips in arm64 mode,
     AIC8800 Bluetooth (hci0 present, firmware loaded, bluetooth.service
     active, scan test), SD hybrid FIP (issue #2) and eMMC boot integrity.
   - verify the APT repository is signed for both architectures without
     version conflicts between image build and repository.
   - update hardware matrix, README and website texts with the real test
     status for RISC-V (C906), ARM64 (Cortex-A53) and Bluetooth.

See [TEST-PLAN-BOARD.md](TEST-PLAN-BOARD.md) for the ordered board test queue after the verified golden backup (Bluetooth, SD/eMMC installation tests, golden restore drill, update/recovery and regression tests).

## Working rules

- Release 0.3.0 is frozen; no new release, tag or push without approval.
- Board tests only in a coordinated window, with backup and evidence; never
  change partition tables or flash bootloaders without explicit approval.
- Host-only/QEMU evidence is labelled `pretest_not_board` and never counts
  as hardware validation.
- Use CPUL-1.1 headers for own code; document third-party licenses.
- Every change gets tests, a short doc update and metadata consistency.
- Helper tasks on another machine are marked as helper/pretest work and must
  not touch the live board or website.

## First task queue

1. Publish this roadmap and the issue list in the project guide/TODO.
2. Inventory SD-FIP re-validation evidence and define the exact board test
   checklist (no board run yet).
3. Draft `corbian-install-emmc` design and dry-run preflight scaffold with
   unit tests on fixtures.
4. Draft the read-only hardware smoke test runner spec and sample report.
5. Inventory TPU userspace files/dependencies and licensing blockers.
6. Prepare helper tasks for QEMU-riscv64 / docs / script tests
   (`pretest_not_board`).
