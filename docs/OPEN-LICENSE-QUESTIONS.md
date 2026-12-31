# Open licence questions for the maintainer (2026-12-31)

Status: decision sheet, offline. No third-party binary is packaged or
redistributed until the relevant question is answered. Own code is released
under CPUL-1.1 (`LICENSES/CPUL-1.1.txt`); third-party parts keep their own
licences and are only shipped with a notice if redistribution is allowed.
See `TPU-USERS-PACKAGE.md` (P0-2) and `ARM64-FEASIBILITY.md` (P1-3).

## TPU userspace package (`corbian-tpu-userspace`)

1. **Cvitek runtime libraries** `libcvikernel.so`, `libcviruntime.so` and
   the Cvitek headers: source, version, licence, and is redistribution in a
   CorBian package (with `THIRD_PARTY_NOTICES`) allowed?
   - Option A (default): separate package `corbian-tpu-runtime-cvitek` with
     notices, only after a written licence confirmation.
   - Option B: do not ship; document manual installation from the board image.
2. **Citable Cvitek SDK source archive** for the pinned runtime build
   `6f8962c3-dirty@20261210`: available for reproducible builds?
   - Default: pin by SHA-256 of the binaries and record origin; no sources.
3. **Tile kernels** (`tile.c` / `toam_*.c`): ownership and licence for
   shipping `tile-int8.so`, `tile-attn.so`, `toam-native`.
   - Default: treat as private OPT12 work, CPUL-1.1, only after confirmation.
4. **Calibration data** `toam-cal.bin`: origin and redistribution right?
   - Default: keep out of the package until confirmed.
5. **Test model** `bf16/mm768_1280_cv181x_bf16.cvimodel` and
   `tests/model_tpu_bf16.cvimodel`: origin, licence, may one be shipped as
   test model? Default: keep out; use a clearly synthetic tiny model later.
6. **Python module and CLI in the first package** or only after the runtime
   package is cleared? Default: own-only parts (`corbian-tpu-health`,
   Python module, example stub) are already packageable; no runtime blobs.

## ARM64 fast-track (P1-3)

7. **BL31** (`sophgo/fsbl` branch `sg200x-dev`,
   `plat/cv181x/prebuilt/bl31.bin`, 24,592 bytes): provenance and licence
   (prebuilt binary without source in the FSBL repository). Required in the
   ARM64 FIP monitor slot to boot the Cortex-A53.
   - Options: confirm redistribution terms; or obtain ATF sources and build
     BL31 ourselves before publishing any ARM64 FIP/package.
   - Default: use only for local, non-published board experiments after
     review; no ARM64 release artifact until answered.

## Consequences

- Without answers: TPU package stays CPUL-only (no runtime, tiles, cal or
  models); ARM64 work stays at kernel/rootfs/QEMU pretest level
  (`pretest_not_board`), no ARM64 FIP, image or APT channel is published.
- Answers only change these documents and packaging; release 0.3.0 is frozen.
