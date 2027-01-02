# RISC-V camera exposure/gain tool (port of cam_diag2) - 2027-01-02

Purpose: same fix as ARM64 for manual OV5647 controls on RISC-V (ov5647_set_pad_fmt resets VBlank/Exposure on S_FMT; set controls after the sensor S_FMT and post-STREAMON plus warmup/skip frames).

- Source: fix-20270101/tools/cam_diag2.c + run-stripes-test-v2.sh (identical to the ARM64 fix).
- Built: riscv64-linux-gnu-gcc -O2 -Wall -Wextra -static -s; ELF64 RISC-V, static, stripped.
- Package: fix-20270101/stage/riscv64/cam-exposure-fix-riscv64-20270102.tgz (269724 B, sha256 a9a47012b286f8013675b93048dc6da34b48d8d0ff3add68a902bbff5c18e659)
- Binaries: cam_diag2 sha256 2c3ef28763acc47240a6ad3be23c072d1eeeeb11d19bddfd4715774d094e3411; run-stripes-test-v2.sh sha256 bcf7d1fa083577c185c944f2d5386275a18e7425722ed14ae1b065f3b0e149bc.
- Host test: qemu-riscv64 cam_diag2 --help OK.
- Board test on RISC-V still pending (the board currently runs ARM64; RISC-V eMMC boot needed; test instructions as on ARM64: unpack the package, sh run-stripes-test-v2.sh; expect SENSOR_STATE vblank=1000/exposure=1000/gain=256 and clearly more than 18 RAW steps).
- Note: cam_capture for RISC-V (default controls, no manual setting) was not affected by the pre-S_FMT reset; cam_diag2 is the manual variant with the corrected order.
