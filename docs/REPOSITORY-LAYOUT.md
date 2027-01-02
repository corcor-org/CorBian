# Repository layout (main, ARM64 + RISC-V unified)

Status: 2027-01-02. `main` is the single branch of the repository and carries
both architectures. The former `arm64` branch was merged into `main` and
removed on 2027-01-02. Releases and tags stay architecture-specific; shared
multi-arch releases are possible in the future.

## Top-level

| Path | Content |
|---|---|
| `arm64/` | ARM64-specific sources: `arm64/install/` (full-install pipeline, multi-arch APT repo script, boot, packaging, license notes) and `arm64/camera/` (ARM64 camera tools) |
| `riscv/` | Entry point for RISC-V-specific sources; these live historically at the repository root (see `riscv/README.md`) |
| `apt/`, `packaging/`, `scripts/`, `kernel/`, `boot/` | Shared build, packaging, kernel, boot and APT repository tooling (RISC-V origin, multi-arch where applicable) |
| `8051/` | Stage 1 8051 (SG2000 MCU51) driver, firmware, userspace tool, tests, docs, packaging (`8051/packaging/corbian-8051/`) and license texts; source published 2027-01-02, RISC-V and ARM64 board tests PASS, installable as `corbian-8051` 0.2.1 from signed APT `main` (riscv64 + arm64), not part of image releases |
| `docs/` | Shared documentation; see `docs/README.md` for the index |
| `tests/`, `evidence/`, `assets/`, `LICENSES/` | Tests, sanitized evidence, brand assets, license texts |

## Architecture-specific roots

- RISC-V: root-level directories and files (`apt/`, `packaging/`, `scripts/`,
  `kernel/`, `boot/`, `board/`, `docs/`, `tests/`, `evidence/`), see `riscv/README.md`.
- ARM64: `arm64/install/`, `arm64/camera/`, plus shared locations that carry
  ARM64 parts (`kernel/patches/camera/arm64/`,
  `packaging/corbian-tpu-runtime/`, `docs/ARM64-STATUS-20270102.md`,
  `evidence/2027-01-01-arm64-camera/`, `evidence/2027-01-02-arm64-tpu/`).
- Shared Stage 1 component: `8051/` (8051 MCU51 driver, firmware, userspace
  tool, tests, docs and Debian packaging; RISC-V and ARM64 board tests PASS
  on 2027-01-02; source published; `corbian-8051` 0.2.1 live in signed APT
  `main` for riscv64 + arm64; not part of the image releases or tags).

## Releases and tags

- `v0.4.0` - RISC-V 0.4.0 (SD + eMMC images, experimental camera opt-in),
  published 2027-01-02.
- `v0.3.1-arm64` - ARM64 0.3.1 (SD + eMMC images), published 2027-01-02.
- `v0.3.1`, `v0.3.0`, `v0.2.0-rc2`, `v0.2.0-rc1` - earlier RISC-V releases.
- Tags are never moved or rewritten. The former `arm64` branch was merged
  into `main` (commit b30563e) and removed on 2027-01-02; `main` is the only
  branch (local and on `origin`).

## APT

The public APT repository https://corbian.corcor.org/apt/ is multi-arch
(riscv64 + arm64), suite `trixie`, components `main` and `experimental`.

`main` includes `corbian-8051` 0.2.1 for `riscv64` and `arm64` (separate
Stage 1 Debian package, not part of the image releases). Packaging metadata
and rebuild notes: `8051/packaging/corbian-8051/`.
