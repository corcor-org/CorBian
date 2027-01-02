<!-- SPDX-License-Identifier: LicenseRef-CPUL-1.1 -->
# PROVENANCE - corbian-8051 Stage 1 (2027-01-02, Round 2, ARM64 + RISC-V)

## Origin

- Task: CorBian project owner, 2027-01-02, based on the clean-room research
  and design notes for the SG2000 MCU51 subsystem.
- Clean-room: specification `docs/8051-SPEC.md` and register map
  `docs/8051-REGISTER-MAP.md` (own paraphrase of field facts from the SG2000
  TRM v1.02, Sophgo `sophgo-doc`, BSD-2-Clause). No copy of `duo-8051`,
  `devmem.c`, `8051_up`, SDK/FSBL/U-Boot code or community loaders.
- Firmware: own assembler/encoder `firmware/assemble_8051.py`; MCS-51
  instruction encoding written from own knowledge; no SDCC. `heartbeat-v2`
  (270 B) extends v1 with a 32-bit sequence counter with carry protection and
  explicit zeroing of SFR `0xfc`/`0xfd` before the first MOVX.
- Kernel driver, DTB-independent: own `platform_device` in `module_init`
  (SRAM window `0x05200000..0x05201fff`), RTC regmap via
  `syscon_regmap_lookup_by_compatible("sophgo,cv1800b-rtc")` (GPL-only
  export); no phandle, no binding to `rtc@5025000`, no foreign resources.

## Tools

- `aarch64-linux-gnu-gcc` 14.2.0 (Debian 14.2.0-19) with a prepared sysroot
  (libc 2.41), `-static`, `-std=c11 -Wall -Wextra -Werror -pedantic`.
- `riscv64-linux-gnu-gcc` (Debian), `-static`, same flags.
- Kernel ARM64: Linux 7.3.10 source tree with a configured kbuild directory
  (`Module.symvers` present), `ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu-`,
  vermagic `7.3.10 SMP preempt mod_unload aarch64`.
- Kernel RISC-V exp: Linux 7.3.10 kernel build directory, vermagic
  `7.3.10-corevo-xtheadvector-exp preempt mod_unload modversions riscv`.
- Kernel RISC-V stable: Linux 7.3.10 kernel build directory, vermagic
  `7.3.10-corevo preempt mod_unload modversions riscv`.
- `python3` for the firmware encoder and tests.

## Artifacts (Round 2, stage/MANIFEST.sha256)

- aarch64/bin/corbian-8051: 755880 B, tool 0.2.1 static aarch64,
  sha256 3eabb94875149cea416c4b286944122fe79367242169ab81a2d03eb05fb94b9f
- riscv64/bin/corbian-8051: 618328 B, tool 0.2.1 static riscv64,
  sha256 b2cc1f5f8bf2251e273c1cc15ca46a3d1eb289140d563ba8f6c042cc266f3324
- aarch64/bin/corbian-8051.ko: 138024 B, aarch64 REL, ABI 2,
  sha256 5782798653613e8fa81dae823960e1480b0c04d8eb6476abc2c1f6309a356abe
- riscv64/bin/corbian-8051.ko: 34320 B, riscv64 REL (exp), ABI 2,
  sha256 819a09f16a2bc3522c69374e405496df49ee2b2568a9a1a038e0763eeb0cd486
- RISC-V stable module (not in stage, host tests only): 34304 B,
  sha256 11546b44e6e0b6edd6967008e8f990562514c7d5a0fa13b529d5925be1d13ec5
- firmware/heartbeat-v2.bin: 270 B,
  sha256 9b60a340f6bae4c97d765dfd6a6e53e8ac5e8573bd63e7c4018a811b29469a83
  (reproduced by `assemble_8051.py --out`, identical hash);
  .hex `949eb35d...`, .a51 `0b536a37...`, .manifest.json `51c3a5c2...`.
- Host tests: `tests/test_tool_host.sh` **100 PASS / 0 FAIL**, log
  `tests/host-test.log`.
- Board evidence 2027-01-02: RISC-V Round 2 PASS and ARM64 PASS; summary in
  `docs/BOARD-TEST-20270102.md`. Raw logs are kept in the project lab
  evidence archive outside the repository.
- Stage tarball r2 `corbian-8051-stage-20270102-r2.tgz`: 706,564 B, sha256
  `d09de7dc3f494a991136b519eb051c404a700bcf4938756278ed4baa1ee950f2`
  (build artifact, not tracked in git).

## Publication / distribution

- Source published on GitHub in `corcor-org/CorBian` under `8051/`
  (2027-01-02). Debian package `corbian-8051` 0.2.1 is live in the signed
  multi-arch APT repository (suite `trixie`, component `main`) for `riscv64`
  (309,296 B, sha256
  `a48ec5d69c5bed7bb54fa679fbb0adaa7d01df540ee92450b90d7099fbb016f9`) and
  `arm64` (317,132 B, sha256
  `acbd6faa5063092809309a074406d34e5582ad55c4b78bcbdd127a5b58509d48`);
  packaging metadata is in `8051/packaging/`. The 8051 component is not part
  of image releases v0.4.0 or v0.3.1-arm64.

## License split

- Tool/firmware/docs/tests: `LicenseRef-CPUL-1.1` (`LICENSES/CPUL-1.1.txt`).
- Kernel module: `GPL-2.0-only` (`LICENSES/GPL-2.0.txt`) because of the
  GPL-only export `syscon_regmap_lookup_by_compatible` (`EXPORT_SYMBOL_GPL`
  in both kernels).
- No third-party binaries, no foreign licenses in own developments.
