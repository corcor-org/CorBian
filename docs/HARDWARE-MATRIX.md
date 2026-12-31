# CorBian - Hardware Compatibility Matrix

Platform: Milk-V Duo S (Sophgo SG2000, T-Head C906 / C906L, riscv64).

Reference platform note: the Milk-V Duo S is the platform CorBian is currently
tested and validated on. It stands representatively for the Sophgo RISC-V
family (CV1800B, SG2002, SG2000, CV181x; e.g. Milk-V Duo 64M, Duo 256M, Duo S
and compatible Sophgo boards). The other family members are portability
targets and are not hardware-validated yet; every statement in this matrix
applies to the Duo S only.

Status values:
- **Verified**: tested on the target hardware.
- **Supported**: provided by the platform or CorBian and regularly exercised.
- **Experimental**: available for testing only; not part of the stable feature
  set and not advertised as fully supported.
- **Planned**: intended for a future release; not yet validated.

Final validation run: 2026-12-28 on Milk-V Duo S eMMC, kernel
`7.3.10-corevo-xtheadvector-exp #2` (`boot_id d0abdff6-9937-4ef9-9b81-5f625285294f`),
test-channel packages `1.0.0~exp2`, Image SHA256
`4518a6b7b565e38f651304662e24a0a4b1f98a926f7fd7e50491f0cd8a136b1d`, DTB SHA256
`fc6e97b7e482563ed45219a5e9562a1e3a75374a25454dc7480f2e808595e507`.
Verification result: **PASS=24 FAIL=0 SKIP=0**; full evidence in
`evidence/2026-12-28-exp2-board-validation/`.

Earlier validation run: 2026-12-27 on Milk-V Duo S eMMC, kernel
`7.3.10-corevo-xtheadvector-exp #2` (`boot_id d4c24e43-88d4-4383-9c54-652c279ad583`),
same test-channel packages `1.0.0~exp2`, same Image and DTB SHA256.
Verification result: **PASS=24 FAIL=0 SKIP=0**; full evidence in
`evidence/2026-12-27-board-validation/`.

Follow-up runs on 2026-12-28 (watchdog reset observation and dual-core
benchmark): same exp2 kernel/packages, `boot_id c9269f32-0c79-40d5-b67f-eee1ddd279f6`;
evidence in `evidence/2026-12-28-watchdog-rpmsg/` and
`evidence/2026-12-28-dualcore-bench/`.

Stable validation run: 2026-12-28 on Milk-V Duo S eMMC, kernel
`7.3.10-corevo #3` (`boot_id 78ff322e-40be-4cc0-8352-e26d29fe5aa9`), stable
packages `1.0.0`, Image SHA256
`9b461805863759c32af6c67eed1765795a5fa9fc1f5c842dffcd052c195a609b`, DTB SHA256
`17a501de4b49728a2c52cb79818c4601448a533e1764bd051f93cef20bf6aa1d`.
Verification result: **PASS=38 FAIL=0 SKIP=1** (SKIP: `corbian-kernel-select`
not installed; not counted as PASS); full evidence in
`evidence/2026-12-28-stable-board-validation/`. Cold boot via U-Boot; XTheadVector
properties absent, hwprobe vendor key 11 bit 0 = 0, ghostwrite reads "Not
affected"; additional probes found no Bluetooth interface, no separate
rpmsg/remoteproc nodes, only the bundled BF16 TPU cvimodel, and no watchdog
reset test.

Channel state: the stable-channel `corbian-linux-image/dtb-7.3.10-corevo`
packages `1.0.0` are built, host-validated and board-validated (2026-12-28)
and published in the `experimental` component as opt-in packages; no
promotion to `main` was performed. The XTheadVector test packages `1.0.0~exp2`
are board-validated, remain in `experimental` and are the verified opt-in
channel and primary CorBian feature.
CorBian packages carry the kernel image, base DTB, modules and tools only;
bootloader/FIP flashing and automatic boot configuration/initramfs generation
are not managed by CorBian (roadmap). `corbian-boot-config` in `corbian-repo`
0.1.7 provides `/boot` inventory, SHA256 backup/verify and safe restore for
boot configuration, initramfs, kernel/DTB and FIP files (board-tested
2026-12-28, `evidence/2026-12-28-boot-chain/`; published in public APT as
`corbian-repo` 0.1.7). Reproducibility was verified only for two
identical builds of the base packages (keyring, repo, hw-detect), not for
kernel/DTB packages.

## Summary
| Component | Status | Notes |
|---|---|---|
| Platform / SoC | Verified | Milk-V Duo S, Sophgo SG2000, riscv64 |
| Base distribution | Verified | Debian 13 Trixie userland |
| Main CPU (C906 Linux) | Supported | Linux kernel; experimental XTheadVector channel verified separately below |
| Second core (C906L RTOS) | Verified | Platform RTOS firmware responding over CMDQU (1000/1000 round trips; 5000/5000 while the C906 Linux core was loaded, 2026-12-28 dual-core bench) |
| Mailbox to C906L (CMDQU) | Verified | `cvitek_rtos_cmdqu` loaded, `/dev/cvi-rtos-cmdqu`; 1000/1000 `SYS_CMD_INFO_RTOS` round trips, 0 errors, avg 51.5 us, min 33.0 us, max 125.3 us (final 2026-12-28 run; earlier 2026-12-27 run: avg 106 us). Dual-core bench 2026-12-28 (`evidence/2026-12-28-dualcore-bench/`): two runs, idle 5000/5000, p50 65.6-67.7 us, p95 71.6-74.0 us, p99 115.1-701.7 us; under CPU load 5000/5000, p50 80.2-81.4 us, p95 511.9-534.2 us, p99 577.1-831.5 us, 0 errors; one CMDQU IRQ per call (delta 261000 per run); no separate rpmsg/remoteproc nodes |
| TPU (`cv181x_tpu`, `/dev/cvi-tpu0`) | Verified | Inherited mainline port of the Cvitek vendor driver (author Wellken Chen, GPL-2.0-or-later), base patch 0064 in the Sophgo/Armbian patch set; integrated/configured by CorBian for Linux 7.3.10 with dma-buf/CMA instead of ION, `dma_sync_sgtable_*()` cache sync and `CVITPU_GET_DMABUF_PADDR`/`CVITPU_RELEASE_DMABUF` ioctls. Driver loaded, `/dev/cvi-tpu0` present; Cvitek-derived runtime 1.4.0 (local build `6f8962c3-dirty@20261210`, not CorBian-packaged) uses `/dev/dma_heap/default_cma_region`; `ion_shim.so`, `llama-server-hybrid` and `tile-int8.so` are test-board components (not in repo/packages). Functional BF16 GEMM check and 2026-12-28 measurement suite (`evidence/2026-12-28-tpu-measurements/`): single runs 0.759-1.521 ms without shim, 100-run averages 0.382-0.631 ms median 0.384 ms without shim and 0.388-0.405 ms with shim; earlier single runs 0.482 ms (2026-12-28) and 1.232 ms (2026-12-27). Only one CorBian test cvimodel is present (no model zoo); deployed test-board `llama-server-hybrid` endpoint measured 10.12-10.59 generated tokens/s (fixed prompt, 16 tokens, 5 runs). Micro-measurements with high variance, no performance/speedup claim; C906 Linux and C906L RTOS run simultaneously |
| WLAN / Bluetooth (AIC8800) | Verified (WLAN and Bluetooth) | `aic8800_bsp`/`aic8800_fdrv` loaded, `wlan0` active, SSH over WLAN. Bluetooth verified on 2026-12-31: manual bring-up (`aic8800_btlpm`, `rfkill unblock bluetooth`, `hciattach -n -s 1500000 /dev/ttyS4 any 1500000 flow nosleep`), then packaged path `corbian-btattach.service` (Type=simple, prepare script + foreground hciattach) with `corbian-platform` 0.1.13: `hci0` UP RUNNING, controller `0B:3B:22:AC:88:20` (Bluetooth 5.4), `bluetoothctl scan on` discovers devices, survives a reboot (new boot-id, service active, hci0 powered). bluez 5.82-1.1 and rfkill 2.41.5 in the image package list plus `corbian-bluetooth` meta package; see `evidence/2026-12-31-bluetooth/` and [AIC8800-BLUETOOTH.md](AIC8800-BLUETOOTH.md). Pairing/transfer with a remote device not tested; ARM64 Bluetooth still open |
| Storage (eMMC) | Verified | CorBian eMMC USB flash path validated with the official Milk-V CviBurn workflow (`USB download complete`, boot from eMMC) on 2026-12-29; `corbian-stock-rollback` validated on hardware 2026-12-28 (stock boot followed by return to exp2); package upgrade `1.0.0~exp1` to `1.0.0~exp2` validated |
| SD card | Release candidate | SD end-to-end validation 2026-12-29 applies to rc1 image `final-20261229b` (FIP `6b8c9a36...`); rc2 SD image `final-20261229c` ships SD hybrid FIP `b8f1c1bf...` (assumed working, hardware re-validation pending); 0.3.0 images (`final-20261231`) pending hardware validation; see `evidence/2026-12-29-final-images/` |
| USB host/device | Planned / partially supported | USB device overlay in stock images |
| zram / swap | Supported | Debian standard |
| Watchdog | Verified (reset observed) | Synopsys DesignWare Watchdog (`dw_wdt`), `/dev/watchdog0` major 248, timeout 42 s, `MAGICCLOSE` off, `KEEPALIVEPING` on; opening legacy `/dev/watchdog` without feeding led to board reset/reboot (boot_id changed, SSH/WLAN/CMDQU/TPU/LLM returned); bootloader reset-cause readback unavailable; not integrated into automatic recovery; see `evidence/2026-12-28-watchdog-rpmsg/` |
| Thermal / PMIC / GPIO / I2C / SPI / UART | Partially supported | Kernel and device tree basis |
| Audio / Ethernet | Planned | Availability depends on board variant |
| Boot chain / recovery | Partially supported | Platform boot chain (BootROM, FIP, boot script, initramfs) is not replaced or flashed by CorBian. `corbian-boot-config` in `corbian-repo` 0.1.7 (published in `main`; board-tested 2026-12-28) provides read-only `/boot` inventory, SHA256 backup/verify and safe restore for boot configuration, initramfs, kernel/DTB and FIP files; no FIP flashing and no automatic boot configuration/initramfs generation. Full bootloader/FIP packaging is on the roadmap. `corbian-stock-rollback` restores the stock image and base DTB only. Kernel/DTB updates check board/mount/UUID/space before mutation, verify the full boot set on postinst and confirm via `corbian-boot-confirm` only after a new boot ID, target kernel, matching hashes, writable root, systemd and IPv4; host fixture and board install/reboot confirmation pass 2026-12-28 (`evidence/2026-12-28-p0-validation/`) |
| XTheadVector kernel support | Verified (experimental channel) | Opt-in test-channel packages `1.0.0~exp2`; see details below; not part of the stable default. Stable `7.3.10-corevo` 1.0.0 packages are host- and board-validated in `experimental` (opt-in) |
| Hardware profile detection | Supported | Read-only, strict whitelist (`milkv-duos-sg2000-c906`); all other/incomplete data is `unsupported` (fail-closed) |

## XTheadVector test-channel details
- DT: `riscv,isa-extensions` contains `xtheadvector`, `thead,vlenb = <16>`
  (16 bytes, big-endian) -> **VLEN 128**; `riscv_hwprobe` vendor key 11 bit 0
  reports XTheadVector; `ghostwrite` reads "Not affected" with the experimental
  C906 DT exception.
- Kernel patches: 0001 GhostWrite C906 exemption, 0002 DT scope limited to
  `sg2000-milkv-duo-s`, 0003 clears T-Head VS state (bits 24:23) on trap entry
  and boot, and fixes `riscv_v_is_on()`.
- Correctness: `xt_regress` passes 8/8 applicable cases (probe, integer
  vector ops, FP32 vector ops, load/store v0..v31, 2-thread context, vxrm/vxsat,
  100x fork/exec, 1000-iteration long loop); scalar regression binary passes.
- Context preservation (CorBian `corbian-xt-context-test`): 4/4 PASS -
  involuntary preemption between two threads with no syscalls in the loop,
  and asynchronous timer-signal round trips both with and without a handler
  that clobbers v1..v31 (741 and 697 signals, 0 bad canary checks).
- Known `xt_regress` artifacts (not kernel failures): `R05_fork_context`,
  `R07_signal_context`, `R09_stale_register_fork`. Linux/RISC-V intentionally
  discards user vector registers on every syscall entry
  (`riscv_v_vstate_discard()` in `do_trap_ecall_u`), and vector registers are
  caller-saved in the psABI; R07 also places its canary in v1..v3 which its
  arithmetic helper overwrites. See `board/README.md`.
- Performance (`xt_bench_xt --quick --repeat=3`, scalar vs XTheadVector,
  both 16/16 PASS): results are strongly load-dependent and each ratio is
  from the same run; they do not support a general performance claim.
  2026-12-27 run: dot INT8 5.5x, SGEMM 4.7x, dequantize i8 6.0x,
  int8_vector_add 30.07x, 1 MiB memcpy 0.91x (vector path not faster).
  2026-12-28 re-run: dot INT8 5.37x, SGEMM 4.51x, dequantize i8 5.14x,
  int8_vector_add 14.18x, 1 MiB memcpy 0.94x. The 2026-12-27 run also
  measured FP32 vector multiply 2.1x, FMA 2.6x, dot FP32 2.6x, GEMV 1.2x,
  quantize i8 3.9x, ReLU 2.2x, SiLU 1.5x, attention head 1.3x, softmax 1.2x,
  RMSNorm 1.5x. `xt_bench` passes 32/32 cases in both runs.

## Dual-core measurements (2026-12-28)
Evidence: `evidence/2026-12-28-dualcore-bench/` (two consecutive runs,
`run2/` for the second; board `7.3.10-corevo-xtheadvector-exp`, boot_id
`c9269f32-0c79-40d5-b67f-eee1ddd279f6`, `nproc=1`).
- C906 Linux scalar bench (`board/corbian-dualcore-bench --cpu-bench`, a
  dependent 64-bit multiply/xorshift chain; iterations/s, not GOPS): alone
  66.8-67.2 million iterations/s; during a 100000-call C906L mailbox flood
  23.8-23.9 million iterations/s (about 35.5% of baseline). The Linux-visible
  core is shared by the bench process, the mailbox caller and CMDQU IRQs.
- `xt_bench_scalar --quick --impl=scalar` passed 16/16 alone and 16/16
  during the 150000-call flood in both runs; per-case medians are
  load-dependent.
- C906L mailbox: all calls succeeded in idle, flood and CPU-load phases
  (5000/5000 under a 6 s CPU load, zero errors); loaded p50 80.2-81.4 us
  vs idle 65.6-67.7 us, tail latency is variable (see matrix row).
  `/proc/interrupts` CMDQU delta was 261000 per run, equal to total calls.
- Whole-run `/proc/stat` CPU busy was 82.07% and 86.40% (all phases combined).
- Limits: no CPU-frequency sysfs/cpuinfo value is exposed, so no Hz/cycle
  claim; C906L internal load/frequency and RTOS scheduling latency are not
  observable; the round-trip includes Linux driver, IRQ and scheduling time;
  only command 0x56 was exercised, and system services add run-to-run tail
  noise. No performance speedup claim is derived.

## Boot time
With unrelated board services disabled on the test board, boot time was
reduced by **80 %** (raw `systemd-analyze` evidence is in
`evidence/2026-12-27-board-validation/boot-time.txt`).

## Hardware support notes
### Working features
- Debian Trixie userland, standard Debian packages and boot from eMMC.
- Signed APT repository (`main` and `experimental` components), package
  build, `corbian-update` 0.2.0 signature check, pre-update backup,
  configurable post-upgrade health check and automatic rollback of
  `/boot`, `/lib/modules` and dpkg status on failure (board health check
  9/9 checks passed; rollback path validated on board 2026-12-28 with a
  mocked upgrade and unchanged boot files/boot_id; stock baseline restore via
  `corbian-stock-rollback`). Package upgrade `1.0.0~exp1` to `1.0.0~exp2`
  succeeded on the board.
- Hardware profile detection (`corbian-hw-detect`, strict whitelist
  `milkv-duos-sg2000-c906`) and fail-closed kernel channel selection.
- Experimental CorBian kernel/DTB package installation and reboot; the
  stock rollback baseline was board-validated 2026-12-28 (stock boot and
  restore to exp2); package downgrade is not board-validated;
  XTheadVector arithmetic (8/8 `xt_regress` cases), context preservation (4/4)
  and benchmark (32/32) results.
- Stable `7.3.10-corevo` 1.0.0 packages: host-validated build, package,
  APT-channel and dual-channel tests; board-validated 2026-12-28
  (PASS=38 FAIL=0 SKIP=1, cold boot, hardware checks).
- C906L CMDQU mailbox round trips and dual-core measurements (C906 Linux
  scalar bench alone and under mailbox flood; C906L replies while the Linux
  core is loaded; 2026-12-28, `evidence/2026-12-28-dualcore-bench/`); TPU
  runtime model execution (inherited mainline TPU port, base patch 0064);
  AIC8800 WLAN.

### Experimental or unvalidated features
Experimental and planned components are not advertised as fully supported:
- XTheadVector remains an opt-in experimental test channel (not the stable
  default), although its current package is hardware-verified on this board.
  The stable kernel/DTB packages (`7.3.10-corevo` 1.0.0) are built,
  host-validated and board-validated in the `experimental` component as
  opt-in packages; no promotion to `main` was performed.
- Stock rollback has board evidence (2026-12-28, stock boot and restore to
  exp2); the package upgrade from `1.0.0~exp1` to `1.0.0~exp2` succeeded on
  the board. Package downgrade and automatic boot fallback remain unvalidated.
- TPU validation covers driver registration and a single small BF16 GEMM
  cvimodel via the Cvitek-derived runtime 1.4.0 (local build
  `6f8962c3-dirty@20261210`, not CorBian-packaged), plus timing of the
  deployed test-board `llama-server-hybrid` endpoint (10.12-10.59 generated
  tokens/s, fixed prompt, 16 tokens, 5 runs; `evidence/2026-12-28-tpu-measurements/`);
  broad model-zoo, accuracy, performance and speedup claims are not
  supported, and no other CorBian test cvimodel was found.
- Bluetooth on AIC8800 is not enabled in the current stack (2026-12-28
  probe: no hci device, service/tools; NOT_TESTED; see
  `evidence/2026-12-28-bluetooth/`; updated read-only inventory and plan:
  [AIC8800-BLUETOOTH.md](AIC8800-BLUETOOTH.md)), separate rpmsg/remoteproc interfaces
  (absent; the DT node `c906l-rproc` is `status = disabled`; the C906L path
  uses the CMDQU mailbox instead), additional TPU models (only the bundled
  BF16 GEMM cvimodel is present), watchdog-based automatic recovery (watchdog
  reset behavior is documented 2026-12-28; no automatic recovery integration
  yet), vendor bootloader/FIP integration and automatic boot configuration/
  initramfs generation remain unvalidated; only `/boot` inventory, backup,
  verify and safe restore are validated via `corbian-boot-config` 0.1.7
  (`evidence/2026-12-28-boot-chain/`).

Status changes must be backed by test evidence before a feature is moved to
"Verified" or "Supported".
