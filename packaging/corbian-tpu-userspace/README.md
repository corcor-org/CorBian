# corbian-tpu-userspace

<!-- SPDX-License-Identifier: LicenseRef-CPUL-1.1 -->
<!-- Copyright (c) 2026 CorBian Project <apt@corcor.org>. All rights reserved. -->

Status: **skeleton, offline only (0.1.0, 2026-12-31)**. This package contains
only CorBian-original code under CPUL-1.1 (`LicenseRef-CPUL-1.1`). It is the
foundation for roadmap workstream P0-2 (TPU user-space as a Debian package)
and is not yet usable for inference without the separate third-party runtime
package, which is pending licence clarification.

## Contents

- `/usr/bin/corbian-tpu-health` - read-only health check. Looks at
  `/dev/cvi-tpu0`, `/dev/dma_heap/default_cma_region` and `/dev/dma_heap`,
  optionally probes `libcviruntime.so` via `dlopen` and reports
  `runtime library not installed (corbian-tpu-runtime-cvitek not packaged yet)`
  when absent. Exit 0 if the TPU device node exists, 1 otherwise, 2 on usage
  error. Options: `--help`, `--json`. Env overrides
  `CORBIAN_TPU_DEV`, `CORBIAN_TPU_DMA`, `CORBIAN_TPU_DMA_HEAP`,
  `CORBIAN_TPU_RUNTIME_LIB` are test/fixture only and are ignored when
  running as root (uid 0). No writes, no memory mapping, no runtime calls.
- `/usr/bin/corbian-tpu-gemm-example` - host-compilable C example stub. It
  probes the runtime library via `dlopen` and checks for the
  `CVI_NN_GetModelVersion` symbol only (presence, not called). It documents
  the missing kernel-loading steps and does not invent API names.
- `/usr/lib/python3/dist-packages/corbian_tpu/__init__.py` - pure stdlib
  Python module (`__version__ = "0.1.0"`) with `device_status()`,
  `runtime_available()`, `runtime_library()` and `model_version()` (returns
  `None` without loading the library until the runtime prototype is
  audited). `CORBIAN_TPU_*` env overrides are test/fixture only and are
  ignored when running as root (uid 0).
- `/usr/share/doc/corbian-tpu-userspace/README.md` - this file.

## License matrix

| Part | Included here? | Licence |
|---|---|---|
| `corbian-tpu-health.c`, `corbian-tpu-gemm-example.c`, Python module, docs | yes | CPUL-1.1 (`LicenseRef-CPUL-1.1`) |
| Cvitek-derived `libcvikernel.so`, `libcviruntime.so`, headers | no | pending clarification; planned package `corbian-tpu-runtime-cvitek` |
| `tile-int8.so`, `tile-attn.so`, `toam-native` (`tile.c`, `toam_*.c`) | no | pending clarification; optional `corbian-tpu-tiles` placeholder |
| `toam-cal.bin` calibration data | no | pending clarification |
| `bf16/mm768_1280_cv181x_bf16.cvimodel`, `tests/model_tpu_bf16.cvimodel` | no | pending clarification |

No third-party binary, model, calibration file or Cvitek-derived file is
embedded or copied by this package. The full list of open questions is in
`docs/TPU-USERS-PACKAGE.md` (six open questions).

## What is still missing

1. Cvitek runtime binaries and headers with confirmed source, version and
   redistribution terms (`corbian-tpu-runtime-cvitek`, not built or shipped
   before clarification).
2. Audited runtime API prototypes (`CVI_NN_GetModelVersion` and the model/
   kernel loading calls) and a `THIRD_PARTY_NOTICES` file for that package.
3. Licence clarification for the tile kernels and `toam-cal.bin`.
4. Board acceptance on a fresh 0.3.0 image (device check, one documented
   inference example, benchmark evidence) with explicit approval.

## Build and install (riscv64 host or cross build)

```sh
# build all CorBian packages including this one (needs riscv64-linux-gnu-gcc)
packaging/build-packages.sh
# output: apt/pool/main/c/corbian-tpu-userspace/corbian-tpu-userspace_0.1.0_riscv64.deb
# if the cross compiler is missing, build-packages.sh skips this package with
# a SKIP note; set STRICT=1 to fail the build instead
```

On a riscv64 board with the CorBian repository configured:

```sh
apt install corbian-tpu-userspace
corbian-tpu-health --json
python3 -c 'import corbian_tpu; print(corbian_tpu.device_status())'
```

## Tests (host only, no board)

```sh
bash tests/test-tpu-userspace.sh
```

The test compiles the C sources with the host compiler, exercises the
fixture env overrides, imports the Python module and builds the `.deb` via
`packaging/build-packages.sh` into a temporary pool.
