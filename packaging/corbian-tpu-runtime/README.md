<!-- SPDX-License-Identifier: LicenseRef-CPUL-1.1 -->
# corbian-tpu-runtime (ARM64)

Status: **ARM64 packaging sources, board-tested in the private ARM64 lab on
2027-01-02**. Package version `1.4.0~arm64lab1`, architecture `arm64`.
GPL-2.0 per project owner decision of 2027-01-02 (Cvitek/Sophgo TPU sources
and derived runtime libraries); CorBian tool sources retain CPUL-1.1
(`LicenseRef-CPUL-1.1`). See `debian/copyright` and the repository license
files.

## Contents

- `DEBIAN/control`, `debian/control` - Debian package metadata
  (`corbian-tpu-runtime`, Depends: libc6, libstdc++6, libgcc-s1).
- `debian/copyright` - GPL-2.0 and CPUL-1.1 notices.
- `sources/` - CorBian ARM64 tool sources: `corbian-tpu-bench.cpp`,
  `corbian-tpu-infer.cpp`, `corbian-tpu-gemm-example.cpp`,
  `corbian-tpu-runtime-health.c`, `cvk_cmdbuf_hash.cpp` (CPUL-1.1).
- `patches/arm64-tpu-userspace-cvitek.patch` - minimal CorBian ARM64 port
  delta for Cvitek cviruntime (memfd_create glibc guard, dma-buf heap
  fallback, PMU format); applies with `patch -p1` after CRLF normalization.
- `scripts/build-arm64-tpu-userspace.sh` - reproducible cross-build for
  `libcvikernel.so`, generated cvibuilder headers, `libcviruntime.so` and the
  health/GEMM tools. Supply `W`, `LAB`, `CVIRUNTIME_TAR` and the pinned
  cvikernel/cvibuilder source tarballs via environment; no private paths are
  embedded.

## Runtime layout installed by the package

- `/usr/lib/corbian-tpu/lib/{libcviruntime.so,libcvikernel.so}`
- `/usr/lib/corbian-tpu/bin/{corbian-tpu-runtime-health,corbian-tpu-bench,corbian-tpu-infer,corbian-tpu-gemm-example}`
- `/usr/bin/{corbian-tpu-runtime-health,corbian-tpu-bench,corbian-tpu-infer,corbian-tpu-gemm-jit}` (symlinks)

Requires `/dev/cvi-tpu0` and `/dev/dma_heap/default_cma_region` (kernel
7.3.10). Board evidence and hashes are in
`../../evidence/2027-01-02-arm64-tpu/ARM64-TPU-RUNTIME-20270102.md`.

## Provenance and restrictions

- cviruntime: https://github.com/sophgo/cviruntime commit
  `cba032da44b61f2b711bfbd2da5c01f0f134f358`
- cvikernel: https://github.com/sophgo/cvikernel commit
  `d94f5d4f6f57b9d05099c9721845fb147fb8049d` (tar sha256
  `4f18760b5a23e75a73e424d1739744fd2d2cb1f8b13bba2caea4c8a090b76b47`)
- cvibuilder: https://github.com/sophgo/cvibuilder commit
  `4309f2a649fc7cfe7160389d52a81c469dbdd7bc` (tar sha256
  `379689f896cb855d3844c427de8309e20231bc230125d459dce33019f9e343bc`)
- No Cvitek LICENSE file exists in the pinned source trees; the GPL-2.0
  classification is a project owner decision (2027-01-02), documented in
  `debian/copyright` and the TPU evidence file.
- The package does not include SD/eMMC installer media. No private signing
  keys or passphrases are stored here.
