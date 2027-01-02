# ARM64 TPU Userspace Runtime Evidence (Milk-V Duo S / SG2000, 2027-01-02)

Status: **host build, QEMU smoke and real board tests PASS** for the ARM64
TPU userspace runtime (Cvitek cviruntime/cvikernel, CorBian dma-buf heap port).
No RISC-V or main-branch changes are part of this work; this evidence belongs
to the `arm64` branch. Board access was via the board serial console; no
secrets are recorded here.

## Sources and provenance

- cviruntime: https://github.com/sophgo/cviruntime commit
  `cba032da44b61f2b711bfbd2da5c01f0f134f358` (local pinned source tar,
  CRLF-normalized before applying the CorBian patch).
- cvikernel: https://github.com/sophgo/cvikernel commit
  `d94f5d4f6f57b9d05099c9721845fb147fb8049d`, tar sha256
  `4f18760b5a23e75a73e424d1739744fd2d2cb1f8b13bba2caea4c8a090b76b47`.
- cvibuilder: https://github.com/sophgo/cvibuilder commit
  `4309f2a649fc7cfe7160389d52a81c469dbdd7bc`, tar sha256
  `379689f896cb855d3844c427de8309e20231bc230125d459dce33019f9e343bc`.
- Toolchain: host x86_64 with Debian aarch64 cross gcc/g++ 14.2, flatbuffers
  23.5.26 (`flatc`/headers), ARM64 lab sysroot (glibc 2.41) and the board
  rootfs `libstdc++.so.6.0.33` as link target.
- License: the pinned Sophgo/Cvitek repositories contain no LICENSE file.
  Per project owner decision (2027-01-02) the Sophgo/Cvitek TPU sources and
  derived runtime libraries are classified **GPL-2.0**; CorBian tool sources
  remain **CPUL-1.1** (`LicenseRef-CPUL-1.1`).

## Patch and build

CorBian patch: `arm64-tpu-userspace-cvitek.patch` (7 files, 302 lines),
covering:

1. `src/common/section.cpp`: use memfd_create fallback only for glibc < 2.27
   (glibc 2.41 declares memfd_create; avoids -Werror redeclaration).
2. `src/soc/181x/tpu_pmu.cpp`: enable the PMU log format for aarch64 as well
   as riscv (`#if defined(__riscv) || defined(__aarch64__)`).
3. ARM64 mainline dma-buf heap port (mainline kernel has no `/dev/ion`; the
   kernel offers `CVITPU_GET_DMABUF_PADDR`/`CVITPU_RELEASE_DMABUF` and
   `/dev/dma_heap/default_cma_region`):
   - `bm_types.h`: add `bm_device.use_dma_heap`.
   - `bm_npu_ioctl.h`: add `cvi_dmabuf_paddr_arg` and ioctls
     `CVITPU_SUBMIT_PIO`/`WAIT_PIO`/`GET_USAGE`/`GET_DMABUF_PADDR`/
     `RELEASE_DMABUF` (0x0B..0x0F, matching `cvi_tpu_ioctl.h`).
   - `cvi_device_mem.h/.cpp`: `dma_heap_open` (tries
     `/dev/dma_heap/default_cma_region`, then `/dev/dma_heap/reserved`),
     `dma_heap_alloc` (`DMA_HEAP_IOCTL_ALLOC` + `CVITPU_GET_DMABUF_PADDR`),
     `release_dmabuf`, alloc/mmap/invalidate and reopen/release paths; the
     ION path remains available for vendor kernels.
   - `181x/cvi181x_device_mem.cpp`: fall back to dma_heap when `/dev/ion` is
     missing or `ion_query_heap` fails; `mem_free_raw` releases the dma-buf.

Build outputs (all aarch64 ELF):

- `libcviruntime.so`: SONAME `libcviruntime.so`, NEEDED libcvikernel,
  libstdc++, libm, libgcc_s, libc, RUNPATH `${ORIGIN}/../lib:${ORIGIN}/`;
  max symbol versions GLIBC_2.38 / GLIBCXX_3.4.32 (board has glibc 2.41 and
  libstdc++.so.6.0.33); 892 exported symbols with `CVI_NN_*`/`CVI_RT_*` API.
- `libcvikernel.so`: 313 defined dynamic symbols, identical list to the
  RISC-V reference (313/313).
- Final artifact hashes:
  - `libcviruntime.so`:
    `3bbc4c1cff3a792dfe298676e3099c6f6c0e6151234144880fd4a0880e9902fe`
  - `libcvikernel.so`:
    `d1a4c06953e4665841f0d21c2162c870bacf7a248bc3898204967b417ecb6c8a`
  - `corbian-tpu-gemm-example`:
    `31b2f1a3d0fe442371d3eff588a7a774af5e6f3d17ef571f12c1e1b6fc22ddd0`
  - `corbian-tpu-runtime-health`:
    `208d9d4ba3e2410abc61e37c4b84c27014f8ab36c49500f70a97689fa633f16d`
  - `corbian-tpu-bench` (p50 fix):
    `cda96d6db1271ec907f543c57ac33eb26fd4417e3bc42d2645393f9d94f9629c`
  - `corbian-tpu-infer`:
    `65ede5f7bb24a0f8ae45286565c01bde6af1a4b6ab32b2719c241117f22f4569`
  - `corbian-tpu-runtime_1.4.0~arm64lab1_arm64.deb`:
    `f2253082ac59778d7a5eee3f6385bde0b04810ed7ff21e2b055a7a0e6928796f`
    (297444 B).
- Board upload archives:
  `tpu-runtime-board-arm64-20270102.tgz` 379685 B sha256
  `3e4243e129a11b62ba9c37a931f6a5f5d5ea6f1d4757f75defa1098437cf1309`;
  `tpu-tools2-board-arm64-20270102.tgz` 18178 B sha256
  `7f247f82dcbc05ddb33968c26c2bbd0ed2f99719931557d126e3673bc3fba02c`.
- Reproducibility: rebuild script completed from a fresh OUT directory
  (`REPRO_OK`); both libraries and test binaries matched the delivered
  artifacts.

## Host/QEMU checks (not hardware)

- `cvk_cmdbuf_hash` (cvikernel JIT 16x16x16 INT8 MatMul, same source):
  x86_64 build vs AArch64 build under qemu-aarch64 produced an 816-byte
  command buffer, FNV1a64 `c0fc3c0e26f93de1`, sha256 of both files
  `39b6f79ed5b9e73c7a05718e0b8b5356f18111e06d95474ce2288af26e633dfa`,
  byte-identical (`CMD_BUF_IDENTICAL`). See `cmdbuf-parity.sha256`.
- QEMU against the board rootfs without `/dev/cvi-tpu0`:
  `corbian-tpu-runtime-health` and `corbian-tpu-gemm-example` `--help` RC=0;
  without device/heap precheck they exit SKIP RC=2 (no crash).
- Existing skeleton tools with the new library path under QEMU:
  `corbian-tpu-health --json` reports `runtime_available=true`,
  `runtime_symbol_present=true`, status `device-missing` (RC=1);
  `corbian-tpu-gemm-example` loads libcviruntime.so, finds
  `CVI_NN_GetModelVersion`, RC=0.

## Real board tests (Milk-V Duo S, SG2000, Cortex-A53, Linux 7.3.10)

Board prerequisites verified: `/dev/cvi-tpu0` (root, 509,0) and
`/dev/dma_heap/default_cma_region` present.

- Skeleton health (`LD_LIBRARY_PATH=/opt/corbian-tpu/lib corbian-tpu-health --json`):
  `device_present=true`, `dma_region_present=true`, `runtime_available=true`,
  `runtime_symbol_present=true`, status `ok`, RC=0.
- Runtime health (`corbian-tpu-runtime-health`): `CVI_RT_Init` OK;
  `CVI_RT_MemAlloc` OK paddr `0x9bc26000`, vaddr `0xffff99a74000`, 4096 B;
  S2D+D2S copy PASS; result PASS; RC=0.
- INT8 GEMM 16x16x16 (1 iteration): runtime init OK; mem L/R/Y paddr
  `0x9bc26000`/`0x9bc27000`/`0x9bc28000`; kernel prepare/run OK;
  verify PASS (0/256 mismatches, max_abs_diff=0), Y[0]=47, RC=0.
- INT8 GEMM 32x32x32 (5 iterations): mem 1024/1024/4096 B; prepare/run OK;
  verify PASS (0/1024 mismatches, max_abs_diff=0), Y[0]=60, RC=0.
- INT8 GEMM 64x64x64 (100 iterations): verify PASS (0/4096 mismatches,
  max_abs_diff=0), Y[0]=45; bash real 0m0.028s (whole process incl. init,
  prepare, 100 runs; not an isolated per-run latency).
- CMA (`/proc/meminfo`): CmaTotal 65536 kB; CmaFree 65368 kB before ->
  65356 kB after (no significant leak; 12 kB delta).
- `corbian-tpu-bench` (CLOCK_MONOTONIC per `CVI_NN_RunKernelFunc` call after
  10 warmup runs, 200 samples):
  - 64x64x64: min 82.52 us, p50 86.36 us, p95 110.80 us, p99 133.48 us,
    max 182.84 us, mean 89.69 us, loop_avg 89.91 us; verify PASS (0/4096).
  - 16x16x16: min 68.00 us, p50 72.28 us, p95 93.24 us, p99 127.16 us,
    max 138.36 us, mean 74.90 us, loop_avg 75.11 us; verify PASS (0/256).
  - Wall-clock per call incl. runtime/driver overhead; no PMU/hardware
    cycle counters claimed.
- `corbian-tpu-infer` with `mm768_1280_cv181x_bf16.cvimodel` (8248 B,
  sha256 `e025cf288c9bc888651fe8936a72c68bfba36cc6bd65a488eedb178ef5620fc3`,
  model version 1.4): inputs x [1,768] bf16, W [768,1280] bf16; output
  y_MatMul_f32 [1,1280] fp32. Forward 5 iterations (1 warmup): total 4.335 ms,
  avg 0.867 ms/run, first 0.859 ms, RC=0. Output fnv1a64
  `0x08817ed1b24082b8`; first values 0.25781 0.25586 -0.05078 0.02502
  -0.20586, matching the CPU deterministic reference within BF16 tolerance
  (functional proof only, not an accuracy or model-zoo benchmark).

## Packaging

- Package `corbian-tpu-runtime` `1.4.0~arm64lab1` (`arm64`), GPL-2.0:
  `/usr/lib/corbian-tpu/{lib,bin}`, `/usr/bin` symlinks for runtime-health,
  bench, infer and gemm-jit, plus docs and source references.
- Packaging sources on the `arm64` branch:
  `packaging/corbian-tpu-runtime/` (control, copyright, README, sources,
  patch, build script).
- Used in the private ARM64 repository (package list main 7 / experimental 3).

## Limits and open items

- Cvitek source trees have no LICENSE file; GPL-2.0 status rests on the
  project owner decision (2027-01-02), not on an automated audit.
- `model_runner` was not built (cnpy/zlib headers absent in the sysroot);
  `cvimodel_tool` fails with old argparse.hpp on GCC 14 (not part of the
  runtime libraries).
- No PMU hardware-cycle numbers; latency is wall-clock.
- Long-run stability, init/persistence integration and broader model tests
  remain open.
