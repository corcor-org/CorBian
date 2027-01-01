# CorBian - TPU Userspace Package Inventory and Plan (P0-2)

Status: **plan and inventory only, 2026-12-31**, workstream P0-2 in
[ROADMAP-2027.md](ROADMAP-2027.md). No package exists yet, nothing in this
document is shipped, no board access was performed for it, and no new
function or framework is introduced (feature freeze). All sizes, hashes and
interface details below are inventory facts copied from the existing repo,
patch and evidence; open licences and missing sources are listed explicitly
as blockers.

> Current status note (2027-01-01): the `packaging/corbian-tpu-userspace`
> skeleton exists in the repository (CorBian-original code under CPUL-1.1)
> but is not published in the CorBian APT repository and is not part of the
> v0.3.1 images. The TPU runtime, LLM server, tile kernels and models remain
> test-board components; the v0.3.1 packages provide the kernel driver
> (`cv181x_tpu`) only. See [HARDWARE-MATRIX.md](HARDWARE-MATRIX.md) and
> [RELEASE-MANIFEST.md](RELEASE-MANIFEST.md).

## Kernel side (already in this repository)

| Item | Status |
|---|---|
| Driver patch | [0064-drivers-soc-sophgo-add-CV181x-SG200x-TPU-driver.patch](../kernel/patches/base/0064-drivers-soc-sophgo-add-CV181x-SG200x-TPU-driver.patch) |
| Origin and licence | Inherited mainline port of the Cvitek vendor driver, **GPL-2.0-or-later** (header `GPL-2.0-or-later WITH Linux-syscall-note`); not a CorBian original, not covered by CPUL-1.1 (see [LICENSES.md](LICENSES.md), [GPL-SOURCES.md](GPL-SOURCES.md)) |
| Separate CorBian module | The C906L mailbox `cvitek_rtos_cmdqu` stays separate (`kernel/mailbox/`, GPL-2.0-only); it is not part of this driver |
| Buffers | Android ION is replaced by dma-buf/CMA (no IOMMU on the TPU); buffers come from `/dev/dma_heap/default_cma_region` |
| Ioctls | Includes `CVITPU_GET_DMABUF_PADDR` (`0x0E`) and `CVITPU_RELEASE_DMABUF` (`0x0F`) so the runtime can obtain the physical address of a registered dma-buf |
| Node / Kconfig | `/dev/cvi-tpu0` with `CONFIG_SOPHGO_CV181X_TPU=m` (set in both kernel configs, see [HARDWARE-MATRIX.md](HARDWARE-MATRIX.md)) |

## Current userspace inventory (2026-12-31)

None of these files is tracked in this repository. They exist only in the
private `private-tpu-sdk` tree and on the test board.

| Component | Size / identity | Location | Licence / provenance |
|---|---|---|---|
| `libcvikernel.so` | 303.680 B | private-tpu-sdk (not in repo) | Cvitek-derived; no tracked source or licence text yet |
| `libcviruntime.so` | 592.792 B, RISC-V ELF, Runtime 1.4.0, `NEEDED` `libc`, `libstdc++`, `libm`, `libgcc_s` | private-tpu-sdk (not in repo) | Cvitek-derived; no tracked source or licence text yet |
| Headers (`cviruntime.h`, `cvikernel` headers) | - | private-tpu-sdk (not in repo) | Header copyright/licence not audited |
| `tile-int8.so` | 72.592 B | private-tpu-sdk (not in repo) | Source `tile.c` exists in CorLlama `reference/tools/native-hybrid` but has **no licence header**; rights unclear |
| `tile-attn.so` | 85.128 B | private-tpu-sdk (not in repo) | Source `toam_*.c` exists in CorLlama `reference/tools/native-hybrid` but has **no licence header**; rights unclear |
| `toam-cal.bin` | 237.228 B | private-tpu-sdk (not in repo) | Calibration data; origin/provenance open |
| `toam-native` | binary | private-tpu-sdk (not in repo) | Built from `toam_*.c`; same licence gap as above |
| `bf16/mm768_1280_cv181x_bf16.cvimodel` | test model | not in repo | Origin/licence unclear; not a CorBian asset |
| `ion_shim.so` | SHA-256 `499b5586...` | test board only | Present but **not needed** per the OPT12 note; not a CorBian component |
| `llama-server-hybrid` | binary | test board only | Not in repo, not packaged |
| `tests/model_tpu_bf16.cvimodel` | test model, SHA-256 in evidence | test board only (`/opt/corbian/tests/`) | Present on board, not in repo |

Board runner and evidence:

- [run-tpu-bench.sh](../board/run-tpu-bench.sh): expects
  `/opt/corbian/tests/model_tpu_bf16.cvimodel` (override `MODEL`), a
  `model_runner` binary (`RUNNER`), optional `ION_SHIM` for `LD_PRELOAD`.
- [evidence/2026-12-28-tpu-measurements/SUMmary.md](../evidence/2026-12-28-tpu-measurements/SUMMARY.md)
  and its `SHA256SUMS`: single-board functional/micro-measurements of the
  bundled BF16 GEMM model, no speedup or model-zoo claim.

## Gaps and blockers

1. **No sources** for `libcvikernel.so` / `libcviruntime.so` in a pinned,
   auditable form (Cvitek SDK archive?), and no licence decision for
   redistribution (GPL compatibility, notice text, header copyright).
2. **No licence header** in `tile.c` / `toam_*.c` (source of `tile-int8.so`,
   `tile-attn.so`, `toam-native`); OPT12 notes list this as open.
3. **Origin unclear** for `toam-cal.bin` and `bf16/mm768_1280_cv181x_bf16.cvimodel`.
4. **No packaging template** yet for a TPU package; the model to copy is
   [packaging/corbian-c906l](../packaging/corbian-c906l/README.md): `debian/build`
   hook with `riscv64-linux-gnu-gcc`, fixed flags, `dpkg-deb --root-owner-group`,
   `SOURCE_DATE_EPOCH` from `packaging/SOURCE_DATE_EPOCH`.
5. **No bindings and no health check**: no C or Python binding, no device/
   service health check in CorBian.
6. **No in-repo host test**: host-side runtime tests exist only as
   `tpu_runtime` host tests in CorLlama (not in this repo).

## Proposed package split (not built yet)

| Package | Content | Licence | Condition |
|---|---|---|---|
| `corbian-tpu-userspace` | CorBian-original parts only: `corbian-tpu-health` CLI, C example, Python module, docs/notices | CPUL-1.1 (`LicenseRef-CPUL-1.1`) | can be written now, but is useless without the runtime package |
| `corbian-tpu-runtime-cvitek` | Third-party binaries and headers (`libcvikernel.so`, `libcviruntime.so`, headers) plus `THIRD_PARTY_NOTICES` | Original Cvitek terms, kept separate from CPUL-1.1 | **do not publish or ship** until source and licence questions 1 and 2 are answered |
| `corbian-tpu-tiles` (optional) | `tile-int8.so`, `tile-attn.so`, `toam-native`, `toam-cal.bin`, sources | Placeholder only | only after licence clarification (question 3) |

Proposed install paths:

- `/usr/lib/corbian/tpu` - libraries (`libcvikernel.so`, `libcviruntime.so`),
  optional tile modules.
- `/usr/include/corbian/tpu` (or `/usr/include` as needed by the runtime) -
  C headers and the C example header.
- `/usr/lib/python3/dist-packages/corbian_tpu` - Python module (thin wrapper,
  no vendored binaries).
- `/usr/bin/corbian-tpu-health` - device/health check (`/dev/cvi-tpu0`,
  dma-heap, runtime version, optional model probe).

## Skeleton implemented (offline, 2026-12-31)

An offline skeleton exists in
[packaging/corbian-tpu-userspace](../packaging/corbian-tpu-userspace/README.md)
(package name `corbian-tpu-userspace`, version 0.1.0, `Architecture: riscv64`,
`Depends: libc6, python3`). It contains only CorBian-original code under
`LicenseRef-CPUL-1.1` and embeds no third-party binaries, models, tile
kernels or calibration data.

- `debian/control`, `debian/changelog`, `debian/copyright` (own parts
  CPUL-1.1, third-party matrix entries marked "pending clarification"),
  `debian/install`, `debian/build` (cross build with
  `riscv64-linux-gnu-gcc`, fixed flags).
- `src/corbian-tpu-health.c` -> `/usr/bin/corbian-tpu-health`: read-only
  check of `/dev/cvi-tpu0`, `/dev/dma_heap/default_cma_region` and
  `/dev/dma_heap`; optional `dlopen` probe of `libcviruntime.so` with the
  message `runtime library not installed (corbian-tpu-runtime-cvitek not
  packaged yet)`; `--help`, `--json`; exit 0 if the device exists, 1
  otherwise, 2 on usage error; env overrides `CORBIAN_TPU_DEV`,
  `CORBIAN_TPU_DMA`, `CORBIAN_TPU_DMA_HEAP`, `CORBIAN_TPU_RUNTIME_LIB`
  are test/fixture only and ignored when running as root (uid 0).
- `src/corbian-tpu-gemm-example.c` -> `/usr/bin/corbian-tpu-gemm-example`:
  host-compilable `dlopen` stub that checks the presence of
  `CVI_NN_GetModelVersion` only (not called, prototype not audited) and
  documents the missing kernel-loading steps without inventing API names.
- `src/python/corbian_tpu/__init__.py` ->
  `/usr/lib/python3/dist-packages/corbian_tpu/`: pure stdlib module (0.1.0)
  with `device_status()`, `runtime_available()`, `runtime_library()` and
  `model_version()` (does not load the library and returns `None` until the
  runtime prototype is audited). `CORBIAN_TPU_*` env overrides are
  test/fixture only and ignored when running as root (uid 0).
- `tests/test-tpu-userspace.sh` (in `tests/run-all.sh`): host compile with
  `cc`, fixture env overrides, Python import test and a full
  `packaging/build-packages.sh` build checked with `dpkg-deb --info` and
  `--contents`; wired into `packaging/build-packages.sh`.
- [README.md](../packaging/corbian-tpu-userspace/README.md) in the package
  directory: status, license matrix, build/install on riscv64, missing
  pieces.

Still missing (all blocked on the six open questions above or on a
separate board window): `corbian-tpu-runtime-cvitek` with the Cvitek
binaries/headers and licence terms, audited runtime API prototypes, tile
kernels (`tile-int8.so`, `tile-attn.so`) and `toam-cal.bin`, a cleared test
model, and any board acceptance result (no board access was performed for
this skeleton).

## Build and test plan

Host side (no board needed, reproducible):

1. Pin every imported third-party file by SHA-256 in the package sources,
   record origin and licence in `debian/copyright` and `THIRD_PARTY_NOTICES`.
2. Build CorBian-original parts in `debian/build` with
   `riscv64-linux-gnu-gcc` and fixed flags, like `corbian-c906l`.
3. Assemble with `dpkg-deb --root-owner-group` and `SOURCE_DATE_EPOCH` from
   `packaging/SOURCE_DATE_EPOCH`, then compare the SHA-256 across two builds.
4. Run `make`-free host checks only: lint/syntax of scripts, Python import
   test of `corbian_tpu` without a device, and the CorLlama `tpu_runtime`
   host tests as an external check (not in this repo).
5. Add a repo test that pins hashes and verifies the notices split
   (CPUL-1.1 for CorBian files, third-party notices unchanged).

Board acceptance (later, separate window and explicit approval):

1. Install both packages on a fresh 0.3.0 SD/eMMC board, without copying
   files from a home directory.
2. `corbian-tpu-health` reports `/dev/cvi-tpu0`, `/dev/dma_heap/default_cma_region`
   and the runtime version.
3. One documented inference example with the packaged test model, no
   `ion_shim.so` preload.
4. Repeat one `run-tpu-bench.sh` run and record evidence with hashes.

Out of scope for the first cut: ONNX and TFLite runtimes, model zoo, any
new runtime code, any change to the kernel driver.

## Open questions for the maintainer

1. What are the exact source, version and licence terms of the Cvitek
   binaries (`libcvikernel.so`, `libcviruntime.so`) and headers, and is
   redistribution in a CorBian package (with `THIRD_PARTY_NOTICES`) allowed?
2. Is there a citable Cvitek SDK source archive for the pinned runtime build
   `6f8962c3-dirty@20261210`, and can it be referenced or bundled?
3. Who owns `tile.c` / `toam_*.c` (OPT12 work) and under which licence may
   `tile-int8.so`, `tile-attn.so`, `toam-native` be shipped?
4. Where does `toam-cal.bin` come from and may it be redistributed?
5. What is the origin/licence of `bf16/mm768_1280_cv181x_bf16.cvimodel` and
   `tests/model_tpu_bf16.cvimodel`; may either be shipped as a test model?
6. Should the CorBian Python module and CLI be part of the first package, or
   only after the third-party runtime package is legally cleared?

## References

- [ROADMAP-2027.md](ROADMAP-2027.md) - workstream P0-2 (acceptance criteria).
- [HARDWARE-MATRIX.md](HARDWARE-MATRIX.md) - TPU driver and board status.
- [LICENSES.md](LICENSES.md), [GPL-SOURCES.md](GPL-SOURCES.md) - licence split.
- [C906L-PACKAGE.md](C906L-PACKAGE.md) - package style reference.
