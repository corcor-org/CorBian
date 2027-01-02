# corbian-8051 board test results - 2027-01-02

Status: **PASS on RISC-V (Round 2) and PASS on ARM64** (Milk-V Duo S, Sophgo
SG2000). Both tests loaded the same Round-2 stage package, ran the
`heartbeat-v2` firmware with explicit owner approval, observed coherent
heartbeats including low-byte counter carries, froze the counter on stop and
passed 20/20 repeated start/stop rounds with clean unload and clean dmesg.

Raw console logs and the test harness copies remain in the project lab
evidence archive outside the repository. Test harness sources:
`tests/board_round2_20270102.py` (riscv64) and
`tests/board_round2_arm64_20270102.py` (aarch64).

## Verified package (Round 2, stage r2)

- Stage tarball: `corbian-8051-stage-20270102-r2.tgz`, 706,564 B, SHA-256
  `d09de7dc3f494a991136b519eb051c404a700bcf4938756278ed4baa1ee950f2`;
  `stage/MANIFEST.sha256`: 9/9 OK on both boards.
- aarch64 tool `corbian-8051` 0.2.1: 755,880 B, static, SHA-256
  `3eabb94875149cea416c4b286944122fe79367242169ab81a2d03eb05fb94b9f`.
- aarch64 module `corbian-8051.ko` (ABI 2, license GPL, vermagic
  `7.3.10 SMP preempt mod_unload aarch64`): 138,024 B, SHA-256
  `5782798653613e8fa81dae823960e1480b0c04d8eb6476abc2c1f6309a356abe`.
- riscv64 tool `corbian-8051` 0.2.1: 618,328 B, static, SHA-256
  `b2cc1f5f8bf2251e273c1cc15ca46a3d1eb289140d563ba8f6c042cc266f3324`.
- riscv64 exp module `corbian-8051.ko` (ABI 2, license GPL, vermagic
  `7.3.10-corevo-xtheadvector-exp preempt mod_unload modversions riscv`):
  34,320 B, SHA-256
  `819a09f16a2bc3522c69374e405496df49ee2b2568a9a1a038e0763eeb0cd486`.
- riscv64 stable module (not in stage, host tests only): 34,304 B, SHA-256
  `11546b44e6e0b6edd6967008e8f990562514c7d5a0fa13b529d5925be1d13ec5`.
- `firmware/heartbeat-v2.bin`: 270 B, SHA-256
  `9b60a340f6bae4c97d765dfd6a6e53e8ac5e8573bd63e7c4018a811b29469a83`.
- Host tests (`tests/test_tool_host.sh`, recorded in `tests/host-test.log`):
  100 PASS / 0 FAIL.

## RISC-V Round 2 (Milk-V Duo S, CorBian v0.4.0 SD)

- Kernel: `7.3.10-corevo-xtheadvector-exp #2 riscv64`; OS string still reports
  `0.3.1` (known label lag).
- Read-only module (`allow_write=0 owner_confirmed=0`): live registers
  `RST_CTRL=0x001ffffd`, `CLKMUX=0x1000`, `MCU51_CTRL0=0x0520000c` (TRM
  reset default), `MCU51_CTRL1=0x05200000`, `PMU=0x20128c00` (bit 29 reset
  default), `STATUS=0`, `CLK_EN=0xffffffff`, `PWR_REQ=0x000f000f`,
  `ISO_CTRL=0x00030000`, `SRAM_CTRL=0x10024924` (overrides reset default,
  sleep/shutdown 0). Probe flags `0x03cb3ee7`: board/regs/reset_held/clocks/
  power1/power2/sram_avail/pmu/bridge/address/preload/owner_read set;
  `profile` clear (target profile not yet loaded). Read-only SRAM dump
  `result: ok`; negative write gates held (RC 6/5, write-locked).
- Write-enabled (`allow_write=1 owner_confirmed=1`): LOAD `heartbeat-v2` OK;
  `CTRL0` masked to `0x05200084` with readback, `CTRL1=0x05200000`,
  `RST_CTRL` held at `0x001ffffd`, other registers unchanged; SRAM first 64
  bytes match the firmware image.
- START `--allow-write --bootkey 0xC0B18051`: RUNNING, Magic `CB51`,
  Version 2, Hostkey=Echo=`0xC0B18051`, State 1; 122 coherent samples over
  2.5 s, Counter 9->324, Seq 18->648 (Seq=2*Counter, always even); low-byte
  carry crossings observed at Seq 254->258 and 508->514.
- STOP: reset held, Counter/Seq frozen at 338/676, State stopped(0).
- 20 repeated start/stop rounds: **20/20 PASS** (ephemeral bootkeys
  `0xC0B10001..0xC0B10014`, ~124-141 ms/round).
- Clean `rmmod`, no Call Trace/WARNING/BUG/Oops/panic; RTC readable, systemd
  failed=0; `tainted=4096` (pre-existing out-of-tree bit 12).

## ARM64 (Milk-V Duo S, CorBian v0.3.1-arm64 SD)

- Kernel: `Linux 7.3.10 #2 SMP PREEMPT aarch64`; OS string reports
  `CorBian 0.3.1` (known label lag).
- Read-only module: insmod OK; parameters N/N; `/dev/corbian-8051` mode 0600.
  Probe flags `0x03cb3ee7` with the same flag set as RISC-V; same live
  register snapshot as RISC-V Round 2 (including `MCU51_CTRL0=0x0520000c`,
  `PMU=0x20128c00`, `SRAM_CTRL=0x10024924`). Read-only SRAM dump `result: ok`;
  negative write gates held (RC 6/5).
- Write-enabled: LOAD `heartbeat-v2 --allow-write` OK; state loaded(2),
  image_size=270; `MCU51_CTRL0=0x05200084` with readback, `CTRL1=0x05200000`,
  `RST_CTRL=0x001ffffd` held, other registers unchanged; SRAM first 64 bytes
  match the firmware start.
- START `--allow-write --bootkey 0xC0B18051`: RUNNING, Magic `CB51`,
  Version 2, Hostkey=Echo=`0xC0B18051`, State 1; **229 coherent samples over
  2.5 s**, Counter 6->320, Seq 12->640 (Seq=2*Counter, always even);
  low-byte carry crossings observed at Seq 254->256 and 510->512.
- STOP: reset held, Counter/Seq frozen at 325/650, state stopped(0).
- 20 repeated start/stop rounds: **20/20 PASS** (keys
  `0xC0B10001..0xC0B10014`, ~100 ms/round).
- Clean `rmmod`, dmesg clean, kernel/RTC/systemd health OK, `tainted=4096`
  (pre-existing out-of-tree bit 12); board left with core held in reset and
  module unloaded.

## Remaining limits

- Full 32-bit counter wrap is covered by the host firmware simulator only;
  hardware tests observed low-byte carry crossings (RISC-V 254->258 and
  508->514; ARM64 254->256 and 510->512).
- Regression tests for RTC/alarm, SDIO and the C906L mailbox after 8051 use
  remain open (no destructive RTC alarm/SDIO/mailbox operations were
  performed in this stage).
- Only the `heartbeat-v2` test firmware exists; no further 8051 application
  firmware.
- The 8051 component is not part of the image releases v0.4.0 or
  v0.3.1-arm64; source is published on GitHub under `8051/`, packaging is in
  `8051/packaging/`, and `corbian-8051` 0.2.1 is installable from the signed
  multi-arch APT repository (suite `trixie`, component `main`, `riscv64` and
  `arm64`). It remains a Stage 1 development component, not a supported
  feature, with default read-only module parameters (`allow_write=0`,
  `owner_confirmed=0`), no
  auto-load and an explicit opt-in write path.
