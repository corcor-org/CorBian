# ARM64 camera board test SUCCESS (Milk-V Duo S, 2027-01-01)

## Result
OV5647 + SG2000 CSI2/ISP on ARM64 (Cortex-A53, kernel 7.3.10) delivers RAW
frames via /dev/video0 for the first time.
- Test pattern (V4L2_CID_TEST_PATTERN=1): 2 frames, 460800 B each, 640x480,
  V4L2_PIX_FMT_SGBRG12P (`pGCC`), bpl=960, sizeimage=460800.
  - Frame 0: min=0 max=255 mean=119.084 nonzero=270328 zero=190472 ff=153758 distinct=20
  - Frame 1: min=0 max=255 mean=119.278 nonzero=270000 zero=190800 ff=154080 distinct=5
  - RAW: /tmp/cam_pattern.raw sha256 673ee51303a9657d41bf32f722d5ccfa99a387b03c899b6900581317a2373246 (on the board; not stored on the server)
- Live (testpattern=0): 2 frames, 460800 B each.
  - Frame 0: min=0 max=204 mean=41.645 nonzero=447347 zero=13453 ff=0 distinct=20
  - Frame 1: min=0 max=255 mean=42.802 nonzero=448738 zero=12062 ff=4927 distinct=256
  - RAW: /tmp/cam_frame_fix.raw sha256 b68c4dbe98b7c4c7dcab672de3175a9a055417d0c55af9ef4807468cd9449aac (on the board)
- dmesg during capture: `sg2000-isp a000000.isp: ch0 capture error: status=0x3/0x0` on the first frame (documented; frames after it are valid, no DMA/bridge hang).

## Artifacts used
- DTB: sg2000-milkv-duo-s-arm64-cam-c906l.dtb sha256 7843c8ee175dfbbfde6d29bd77166137e50eab0807bac81158ba361861dd7281 (in /boot; backup of the old DTB 97f4410b... as .pre-fix-20270101).
- Modules: sophgo-sg2000-csi2.ko 6a68e0c9dea9df1778b393bfe1a9dcd8f5391d384f5bedea021c0a367fc93138,
  sophgo-sg2000-isp.ko 64df97cc31b2c61bc871905ec92f0c8604878e83d90ecc2c835ab2d545173d2a,
  unchanged modules from /opt/cam-test/cam/mods (mc, videodev, v4l2-*, videobuf2-*, ov5647).
- Tool: cam_diag ea006564b9d450c803529eb9607bbefea7292f0fdc7e730fbf3df83b9eda3b5b (static AArch64).
- Kernel DT: isp@a000000 interrupts = <0 8 4> (GIC_SPI 8) verified on the running board.

## Cause of the previous timeout
Wrong ISP IRQ in the ARM64 DTS (GIC_SPI 24 = RISC-V PLIC number instead of GIC_SPI 8); in addition CSI2/ISP hardware bring-up gaps (pad bias, MAC clock, PHY resets, VIP_SYS init, CSIBDG, FE registers/order, skip_frames). Details: evidence/ARM64-CAMERA-DEBUG-20270101.md.
