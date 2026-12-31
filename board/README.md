# CorBian board test tools

SPDX-License-Identifier: LicenseRef-CPUL-1.1

These tools verify the Milk-V Duo S target and produce the evidence stored in
`evidence/2026-12-27-board-validation/`, `evidence/2026-12-28-exp2-board-validation/`
and `evidence/2026-12-28-stable-board-validation/`.

## Tools
- `verify-test-kernel.sh` - full root verification run on the board (boot,
  XTheadVector evidence/correctness/performance, TPU, mailbox, WLAN, boot time).
- `verify-stable-kernel.sh` - read-only board verification for the stable
  `7.3.10-corevo` channel (artifact hashes, XTheadVector disabled, CPU/hwprobe
  and GhostWrite state, modules/vermagic, TPU, C906L mailbox, WLAN, eMMC,
  boot time, kernel selection).
- `corbian-xt-probe.c` / `build-xt-probe.sh` - `riscv_hwprobe` vendor key 11
  (XTheadVector bit 0) probe.
- `corbian-xt-context-test.c` + `corbian-xt-context-vec.c` /
  `build-xt-context-test.sh` - XTheadVector context preservation test:
  thread preemption without syscalls, timer signal round trips, handler that
  clobbers v1..v31. Canary lives in v16..v23.
- `corbian-mailbox-ping.c` / `build-mailbox-ping.sh` - 8-byte CMDQU wire
  round-trip on `/dev/cvi-rtos-cmdqu` (IP_SYSTEM=6, cmd 0x56, block=1,
  1000 ms timeout).
- `corbian-dualcore-bench.c` / `build-dualcore-bench.sh` /
  `run-dualcore-bench.sh` - C906 Linux scalar bench and C906L CMDQU
  round-trip percentiles, including parallel load phases; evidence in
  `evidence/2026-12-28-dualcore-bench/`.
- `run-tpu-bench.sh` - repeated `model_runner` 1-run and 100-run timing for
  the bundled BF16 GEMM cvimodel, optionally with the test-board shim;
  evidence in `evidence/2026-12-28-tpu-measurements/`.
- `run-llm-bench.sh` - fixed-prompt timing for the local OpenAI-compatible
  `llama-server-hybrid` endpoint with sanitized output; evidence in
  `evidence/2026-12-28-tpu-measurements/`.
- `install-test-kernel.sh`, `bootstrap-corbian-apt.sh`, `preflight.sh`,
  `rollback-stock.sh` - guarded installation/recovery helpers.

All C helpers are built statically with the RISC-V cross toolchain; built
binaries are ignored by git (`board/corbian-*`).

## Why xt_regress R05/R07/R09 fail (test artifacts, not kernel bugs)
The regression binary from the earlier XTheadVector test set reports three
failures on Linux/RISC-V that do not indicate broken XTheadVector support:

1. **R05_fork_context and R09_stale_register_fork** expect vector registers
   to survive `fork()`. Linux/RISC-V deliberately calls
   `riscv_v_vstate_discard()` on every syscall entry (`do_trap_ecall_u` in
   `arch/riscv/kernel/traps.c`), filling the vector registers and marking the
   state dirty; vector registers are also caller-saved in the psABI. The
   parent's canary is therefore destroyed by the `fork()` syscall itself on
   every kernel, independent of context-switch quality.
2. **R07_signal_context** checks its canary after `raise(SIGUSR1)` (a
   syscall, same discard behavior) and its loop calls `xt_add_i32()`, which
   writes v1..v3 while the canary is stored in v1..v8. Its `canary_bad`
   counter therefore increments on every loop iteration even without signals.

The actual kernel preservation paths are covered by
`corbian-xt-context-test`: no syscalls between canary set/check, canary in
v16..v23 while arithmetic uses v1..v3, and an asynchronous timer signal whose
handler intentionally clobbers v1..v31. All four checks pass (0 bad canaries
across hundreds of signals and millions of preemption-window checks).

The benchmark copy used for verification additionally fixes two harness bugs
in the earlier `xt_bench` main/probe: the `riscv_hwprobe` syscall was missing
its fifth argument (flags/cpu-set arguments), and the vector probe verified 32
bytes even though `th.vsetvli ..., e8, m1` returns vl=16 for VLEN=128; the
scalar quantize reference now uses round-to-nearest-even to match
`th.vfcvt.x.f.v`. With those harness fixes, `xt_bench_xt` passes 32/32 cases.

## Typical run on the board (as root)
```sh
mkdir -p /opt/corbian/tests
# copy built static binaries, xt_regress/xt_regress_scalar and the cvimodel
CORBIAN_EVIDENCE_DIR=/var/tmp/corbian-verify-final sh verify-test-kernel.sh
```
