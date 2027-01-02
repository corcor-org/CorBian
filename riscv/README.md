# RISC-V sources (Milk-V Duo S / SG2000)

RISC-V is the original CorBian target and its sources live at the repository
root of `main` (historical layout):

- `apt/`, `packaging/`, `scripts/`, `kernel/`, `boot/`, `docs/`, `tests/`,
  `evidence/`, `media/` (as applicable), `metadata/` and the root-level
  project documentation.
- Public releases: `v0.4.0` (RISC-V, 2027-01-02) and `v0.3.1` (2027-01-01):
  https://github.com/corcor-org/CorBian/releases
- Shared signed multi-arch APT repository (riscv64 + arm64):
  https://corbian.corcor.org/apt/

ARM64-specific sources live in `arm64/` (see [../arm64/README.md](../arm64/README.md)).
See [../docs/REPOSITORY-LAYOUT.md](../docs/REPOSITORY-LAYOUT.md) for the full
repository layout and release/tag naming.
