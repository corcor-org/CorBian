# CorBian - Hardware Compatibility Matrix

Platform: Milk-V Duo S (Sophgo SG2000, T-Head C906 / C906L, riscv64).

Status values:
- **Verified**: tested on the target hardware.
- **Supported**: provided by the platform or CorBian and regularly exercised.
- **Experimental**: available for testing only; not part of the stable feature
  set and not advertised as fully supported.
- **Planned**: intended for a future release; not yet validated.

Validation run: 2026-12-27 on Milk-V Duo S eMMC, kernel
`7.3.10-corevo-xtheadvector-exp #2` (`boot_id d4c24e43-88d4-4383-9c54-652c279ad583`),
test-channel packages `1.0.0~exp2`, Image SHA256
`4518a6b7b565e38f651304662e24a0a4b1f98a926f7fd7e50491f0cd8a136b1d`, DTB SHA256
`fc6e97b7e482563ed45219a5e9562a1e3a75374a25454dc7480f2e808595e507`.
Verification result: **PASS=24 FAIL=0 SKIP=0**; full evidence in
`evidence/2026-12-27-board-validation/`.

Channel state: the stable-channel `corbian-linux-image/dtb-7.3.10-corevo`
packages `1.0.0` are built, host-validated and published in the
`experimental` component; promotion to `main` is pending board validation.
The XTheadVector test packages `1.0.0~exp2` are board-validated and remain
in `experimental`.
CorBian packages carry the kernel image, base DTB, modules and tools only;
bootloader/FIP, boot configuration and initramfs are not managed by CorBian
(roadmap). Reproducibility was verified only for two identical builds of the
base packages (keyring, repo, hw-detect), not for kernel/DTB packages.

## Summary
| Component | Status | Notes |
|---|---|---|
| Platform / SoC | Verified | Milk-V Duo S, Sophgo SG2000, riscv64 |
| Base distribution | Verified | Debian 13 Trixie userland |
| Main CPU (C906 Linux) | Supported | Linux kernel; experimental XTheadVector channel verified separately below |
| Second core (C906L RTOS) | Verified | Platform RTOS firmware responding over CMDQU (1000/1000 round trips) |
| Mailbox to C906L (CMDQU) | Verified | `cvitek_rtos_cmdqu` loaded, `/dev/cvi-rtos-cmdqu`; 1000/1000 `SYS_CMD_INFO_RTOS` round trips, 0 errors, avg 106 us, min 34.8 us, max 1207.5 us; no separate rpmsg/remoteproc nodes |
| TPU (`cv181x_tpu`, `/dev/cvi-tpu0`) | Verified | Driver loaded and registers `/dev/cvi-tpu0`; `model_runner` executed a BF16 GEMM cvimodel (1.232 ms inclusive runtime overhead); full model zoo not tested |
| WLAN / Bluetooth (AIC8800) | Verified (WLAN) | `aic8800_bsp`/`aic8800_fdrv` loaded, `wlan0` active, SSH over WLAN; Bluetooth not separately tested |
| Storage (eMMC) | Supported | Boot from eMMC works; installation, boot and package upgrade `1.0.0~exp1` to `1.0.0~exp2` of the experimental packages validated; rollback validated only in an isolated fake root, not on the board |
| SD card | Supported | Standard Debian/Milk-V handling |
| USB host/device | Planned / partially supported | USB device overlay in stock images |
| zram / swap | Supported | Debian standard |
| Watchdog | Experimental / to be evaluated | Behavior must be documented before use for recovery |
| Thermal / PMIC / GPIO / I2C / SPI / UART | Partially supported | Kernel and device tree basis |
| Audio / Ethernet | Planned | Availability depends on board variant |
| Boot chain / recovery | Planned / Supported | Platform boot chain (BootROM, FIP, boot script, initramfs) is not managed by CorBian; CorBian bootloader/FIP, boot configuration and initramfs packages are on the roadmap. `corbian-stock-rollback` restores the stock image and base DTB only |
| XTheadVector kernel support | Verified (experimental channel) | Opt-in test-channel packages `1.0.0~exp2`; see details below; not part of the stable default. Stable `7.3.10-corevo` 1.0.0 packages are host-validated and in `experimental` (board validation pending) |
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
  both 16/16 PASS): speedups include FP32 vector multiply 2.1x, FMA 2.6x,
  dot FP32 2.6x, dot INT8 5.5x, SGEMM 4.7x, GEMV 1.2x, quantize i8 3.9x,
  dequantize i8 6.0x, ReLU 2.2x, SiLU 1.5x, attention head 1.3x, softmax 1.2x,
  RMSNorm 1.5x; 1 MiB memcpy is about 0.91x (vector path not faster here).
  Timings vary with board load; relative ratios are from the same run.

## Boot time
With two unrelated board services (each taking about 6.5 minutes and not part
of CorBian) disabled on the test board, boot time dropped from 9 min 21 s to
**1 min 52 s** total: 11.9 s kernel + 1 min 40 s userspace.

## Hardware support notes
### Working features
- Debian Trixie userland, standard Debian packages and boot from eMMC.
- Signed APT repository (`main` and `experimental` components), package
  build, `corbian-update` signature check and pre-update backup, and the
  `corbian-stock-rollback` stock baseline restore. Automatic health check and
  rollback after upgrade are not implemented yet; package upgrade `1.0.0~exp1`
  to `1.0.0~exp2` succeeded on the board, rollback was validated only in an
  isolated fake root.
- Hardware profile detection (`corbian-hw-detect`, strict whitelist
  `milkv-duos-sg2000-c906`) and fail-closed kernel channel selection.
- Experimental CorBian kernel/DTB package installation and reboot; the
  stock rollback baseline exists but package rollback is not board-validated;
  XTheadVector arithmetic (8/8 `xt_regress` cases), context preservation (4/4)
  and benchmark (32/32) results.
- Stable `7.3.10-corevo` 1.0.0 packages: host-validated build, package,
  APT-channel and dual-channel tests; board validation pending.
- C906L CMDQU mailbox round trips; TPU runtime model execution; AIC8800 WLAN.

### Experimental or unvalidated features
Experimental and planned components are not advertised as fully supported:
- XTheadVector remains an opt-in experimental test channel (not the stable
  default), although its current package is hardware-verified on this board.
  The stable kernel/DTB packages (`7.3.10-corevo` 1.0.0) are built and
  host-validated in the `experimental` component; they are not yet
  board-validated and not yet promoted to `main`.
- Rollback has no board evidence (tested only in an isolated fake root); the
  package upgrade from `1.0.0~exp1` to `1.0.0~exp2` succeeded on the board.
- TPU validation covers driver registration and a small BF16 GEMM model via
  the vendor runtime; broad model-zoo and accuracy validation are not claimed.
- Bluetooth on AIC8800, separate rpmsg/remoteproc interfaces, watchdog-based
  recovery and vendor bootloader/FIP integration remain unvalidated.

Status changes must be backed by test evidence before a feature is moved to
"Verified" or "Supported".
