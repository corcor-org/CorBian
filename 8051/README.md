# corbian-8051 (Stage 1, 2027-01-02)

Source tree for the SG2000 MCU51 (8051, RTC subsystem) on CorBian **ARM64 and
RISC-V**: read-only diagnostic tool, optional kernel module (Stage 1,
**DTB-independent**) and minimal test firmware. Clean-room implementation, no
code from third-party implementations.

## Status (2027-01-02)

- Source published in the CorBian repository under `8051/`.
- **RISC-V Round 2 board test PASS** (Milk-V Duo S, CorBian v0.4.0 SD,
  kernel `7.3.10-corevo-xtheadvector-exp`): host tests 100 PASS / 0 FAIL;
  read-only probe, guarded LOAD/START/STOP, heartbeat-v2 observation and
  20/20 repeated start/stop rounds PASS, clean `rmmod`.
- **ARM64 board test PASS** (Milk-V Duo S, CorBian v0.3.1-arm64 SD,
  kernel `7.3.10 #2 aarch64`): read-only flags `0x03cb3ee7`, LOAD OK
  (`CTRL0=0x05200084`, SRAM readback), START running, 229 coherent samples
  over 2.5 s, Counter 6->320, Seq 12->640, low-byte carries 254->256 and
  510->512, STOP frozen at 325/650, 20/20 repeated rounds PASS, clean
  `rmmod`, dmesg and health OK.
- `corbian-8051` 0.2.1 is installable from the signed multi-arch CorBian APT
  repository (https://corbian.corcor.org/apt/, suite `trixie`, component
  `main`, `riscv64` and `arm64`; `Depends: kmod`; pool
  `pool/main/c/corbian-8051/`): `riscv64` 309,296 B SHA-256
  `a48ec5d69c5bed7bb54fa679fbb0adaa7d01df540ee92450b90d7099fbb016f9`,
  `arm64` 317,132 B SHA-256
  `acbd6faa5063092809309a074406d34e5582ad55c4b78bcbdd127a5b58509d48`.
  No autoload; default read-only (`allow_write=0`, `owner_confirmed=0`);
  write path explicit opt-in. The OS image releases v0.4.0 and v0.3.1-arm64
  do not include 8051.
- The 8051 driver remains a separate Stage 1 development component, not a
  supported feature and **not part of the image releases** v0.4.0 or
  v0.3.1-arm64. Default is read-only (`allow_write=0`, `owner_confirmed=0`);
  the write path is explicit opt-in (`allow_write=1`/`owner_confirmed=1` plus
  `--allow-write`); there is no auto-load.
- Remaining limits: full 32-bit counter wrap is simulator-only (low-byte
  carry crossings were observed on hardware); RTC/alarm, SDIO and
  C906L-mailbox regression tests are open. Only the heartbeat test firmware
  exists.

## Contents

- `userspace/corbian-8051/` - tool `corbian-8051` 0.2.1 (static for
  **aarch64 and riscv64**), ABI 2. Subcommands: `probe` (read-only via driver
  IOCTLs, never opens `/dev/mem`), `info`, `plan`, `inspect`; `load`, `start`,
  `stop` only with `--allow-write` (development feature, requires a loaded
  module with `allow_write=1 owner_confirmed=1`).
- `kernel/` - platform driver `corbian-8051.c` (GPL-2.0-only, ABI 2) and
  module build files. **DTB-independent:** own `platform_device`
  ("corbian-8051", SRAM window `0x05200000..0x05201fff`); RTC regmap via
  `syscon_regmap_lookup_by_compatible("sophgo,cv1800b-rtc")`. Gates: read-only
  default (`allow_write=0`, `owner_confirmed=0`, load-time only, sysfs 0400),
  `/dev/corbian-8051` 0600, firmware hash whitelist, range limits; no accesses
  to `0x03000248`, RTC_CORE/RTC_INFO, CMDQU, DDR, or clock/power fields
  outside the documented masks; no autoload; safe unload.
- `shared/c8051_logic.h` - shared pure-logic header used by the tool, module
  and host tests.
- `firmware/` - `heartbeat-v2` (270 bytes): source listing `.a51`, encoder
  `assemble_8051.py` (deterministic from `.a51`), `.bin`, `.hex`, manifest,
  `SHA256SUMS`; status block `0x1600..0x163f` (24 used bytes), 32-bit counter
  and 32-bit seqlock with carry protection, SFR `0xfc`/`0xfd` set to 0 before
  the first MOVX. Historical `heartbeat-v1` (153 bytes) remains for reference
  only and is not accepted or pinned.
- `docs/` - specification, register map, test plan COM13 (Round 2), historical
  code review and board test summary (`docs/BOARD-TEST-20270102.md`).
- `tests/` - host tests `test_tool_host.sh` (**100 PASS / 0 FAIL**, recorded
  in `tests/host-test.log`), firmware simulator `fw_sim.py`, logic and CLI
  mock tests, and board harnesses `board_round2_20270102.py` (riscv64) and
  `board_round2_arm64_20270102.py` (aarch64).
- `stage/MANIFEST.sha256` - manifest of the verified Round-2 board test
  package. Prebuilt tool/module binaries, firmware copies and the staging
  tarball are build artifacts and not tracked in git; see `stage/README.md`.
- `packaging/corbian-8051/` - reproducible Debian packaging for
  `corbian-8051` 0.2.1 (build script, control files, maintainer scripts,
  `SOURCE_DATE_EPOCH`, packaging notes); live in APT `main` for riscv64 and
  arm64.
- `LICENSES/CPUL-1.1.txt`, `LICENSES/GPL-2.0.txt`, `NOTICE`, `PROVENANCE.md`.

## Build

```sh
make -C userspace/corbian-8051 host arm64 riscv64
```

The aarch64 target uses `ARM64_CC` (default `aarch64-linux-gnu-gcc`, override
for a custom toolchain/sysroot), the riscv64 target uses `RISCV_CC` (default
`riscv64-linux-gnu-gcc`); both link statically. Kernel module build (example
for ARM64; use `ARCH=riscv` and `CROSS_COMPILE=riscv64-linux-gnu-` for
RISC-V), with a configured Linux 7.3.10 kernel build tree:

```sh
KDIR=/path/to/kernel/build
mkdir -p build/mod-arm64
cp kernel/corbian-8051.c kernel/pinned_fw.h shared/c8051_logic.h \
   kernel/Makefile build/mod-arm64/
make -C "$KDIR" ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- \
   M="$PWD/build/mod-arm64" -j2 modules
python3 firmware/assemble_8051.py --out build/fwout  # reproduces heartbeat-v2
sh tests/test_tool_host.sh
# Debian packages (after building tools/modules above; pinned SHA-256):
bash packaging/corbian-8051/build-deb.sh
```

The host test script also inspects built tool binaries
(`userspace/corbian-8051/build/corbian-8051`,
`userspace/corbian-8051/build/riscv64/corbian-8051`) and built module
artifacts (`build/mod-arm64/corbian-8051.ko`,
`build/mod-riscv64/corbian-8051.ko`,
`build/mod-riscv64-stable/corbian-8051.ko`); build them with the kernel trees
matching the target vermagic. Firmware regeneration changes the pinned hash;
rebuild tool and module afterwards. The board harnesses expect the extracted
stage package layout (`aarch64/bin`, `riscv64/bin`, `firmware`) and can be
pointed at another location with `STAGE` and `STAGE_TARBALL`.

## Module metadata (vermagic) / artifacts (Round 2)

- aarch64: `7.3.10 SMP preempt mod_unload aarch64`
  - Tool 755880 B sha256 `3eabb94875149cea416c4b286944122fe79367242169ab81a2d03eb05fb94b9f`
  - Module 138024 B sha256 `5782798653613e8fa81dae823960e1480b0c04d8eb6476abc2c1f6309a356abe`
- riscv64 exp: `7.3.10-corevo-xtheadvector-exp preempt mod_unload modversions riscv`
  - Tool 618328 B sha256 `b2cc1f5f8bf2251e273c1cc15ca46a3d1eb289140d563ba8f6c042cc266f3324`
  - Module 34320 B sha256 `819a09f16a2bc3522c69374e405496df49ee2b2568a9a1a038e0763eeb0cd486`
- riscv64 stable: `7.3.10-corevo preempt mod_unload modversions riscv`
  - Module 34304 B sha256 `11546b44e6e0b6edd6967008e8f990562514c7d5a0fa13b529d5925be1d13ec5`
- Module license: `GPL-2.0-only` (SPDX; `license=GPL` in the module, required
  by the GPL-only export `syscon_regmap_lookup_by_compatible`).
- Firmware `heartbeat-v2.bin`: 270 B sha256
  `9b60a340f6bae4c97d765dfd6a6e53e8ac5e8573bd63e7c4018a811b29469a83`.
- Stage tarball r2 `corbian-8051-stage-20270102-r2.tgz`: 706,564 B sha256
  `d09de7dc3f494a991136b519eb051c404a700bcf4938756278ed4baa1ee950f2`
  (not tracked in git).

## Board test results (2027-01-02, Milk-V Duo S)

Details and full hashes: `docs/BOARD-TEST-20270102.md`. Raw logs remain in the
project lab evidence archive outside the repository.

- **RISC-V Round 2 PASS** (CorBian v0.4.0 SD): read-only registers
  `RST_CTRL=0x001ffffd`, `CLKMUX=0x1000`, `CTRL0=0x0520000c` (TRM reset
  default), `CTRL1=0x05200000`, `PMU=0x20128c00` (bit 29 reset default),
  `STATUS=0`, `CLK_EN=0xffffffff`, `PWR_REQ=0x000f000f`,
  `ISO_CTRL=0x00030000`, `SRAM_CTRL=0x10024924`; probe flags `0x03cb3ee7`;
  read-only SRAM dump `result: ok`; negative write gates held (RC 6/5).
  With `allow_write=1 owner_confirmed=1`: LOAD `heartbeat-v2` OK (CTRL0
  masked to `0x05200084` with readback, SRAM first 64 bytes match firmware),
  START `--bootkey 0xC0B18051` running (122 coherent samples over 2.5 s:
  Magic `CB51`, Version 2, Hostkey=Echo=`0xC0B18051`, State 1, Counter
  9->324, Seq 18->648; low-byte carries 254->258 and 508->514), STOP frozen
  at Counter 338/Seq 676; 20/20 repeated start/stop rounds PASS; clean
  `rmmod`, no Call Trace/WARNING/BUG/Oops/panic.
- **ARM64 PASS** (CorBian v0.3.1-arm64 SD): read-only flags `0x03cb3ee7`,
  same live register snapshot; LOAD OK (`CTRL0=0x05200084`, SRAM readback),
  START running (229 coherent samples over 2.5 s: Counter 6->320, Seq
  12->640; low-byte carries 254->256 and 510->512), STOP frozen at
  Counter 325/Seq 650; 20/20 repeated start/stop rounds PASS; clean `rmmod`,
  dmesg clean, health OK.

## Round-2 fixes (root causes)

1. `CTRL0=0x0520000c` is the TRM reset value (n=12, `rom_def=0` Mercury,
   `EA_n=0`), not a fault state. Preflight requires bases `0x05200000`,
   reserved bits `[10:8]=0` and mode `0x0c` or `0x84` (`preload`), while
   `profile_ok` still requires exactly `0x05200084`; LOAD sets this masked
   under held reset and verifies it by readback.
2. `PMU[29]=1` is reset default (MCU idle clock gate; firmware does not use
   IDL); accepted and never written. Only `PMU[21]` (AHB-SRAM autosleep)
   blocks.
3. `SRAM_CTRL` override bits `[2,5,8,11]=1` are reset defaults (register
   control); only sleep/shutdown `[0,1,6,7]` block. Live `[0,1,6,7]=0` ->
   SRAM available.
4. `owner_read=no` was a state-logic bug: a fresh read-only module stayed
   UNKNOWN and never reached STOPPED. Now every non-foreign core with held
   reset is safely readable; a released reset without ownership remains
   foreign and blocks. New flag `PROFILE_PRELOAD_OK` (bit 25).
5. Docs/tests corrected to v2/270 bytes/ABI 2/100 host tests.

## Licenses

- Tool, firmware, docs, tests: `LicenseRef-CPUL-1.1`
  (`LICENSES/CPUL-1.1.txt`).
- Kernel module: `GPL-2.0-only` (`LICENSES/GPL-2.0.txt`, required by the
  GPL-only symbol).
- Details: `NOTICE`, `PROVENANCE.md`.
