# ARM64 camera build (Milk-V Duo S / SG2000, kernel 7.3.10 AArch64) - 2027-01-01

## Goal
OV5647 + SG2000 CSI2 + SG2000 ISP on ARM64 (kernel 7.3.10, Cortex-A53/NEON, no RISC-V/XTheadVector), analogous to RISC-V camera P1.

## Kernel sources / build
- Source: <workspace>/tmp/arm64-kbuild/src/linux-7.3.10 (ARCH=arm64, CROSS_COMPILE=aarch64-linux-gnu-)
- O-dir: <workspace>/kbuild
- Camera drivers copied from RISC-V camera-p1-20270101/kernel-exp (incl. C1 fix) to drivers/media/platform/sophgo; Kconfig/Makefile integrated.
- Config: CONFIG_VIDEO_SG2000_CSI2=m, CONFIG_VIDEO_SG2000_ISP=m, CONFIG_VIDEO_OV5647=m; other V4L2 helpers built as modules.
- Build order with KBUILD_EXTRA_SYMBOLS: mc -> v4l2-core (without mem2mem/h264/vp9/jpeg/isp) -> videobuf2 -> i2c/ov5647 -> sophgo.
- Vermagic of all modules: `7.3.10 SMP preempt mod_unload aarch64` (checked with readelf .modinfo).

## Modules (AArch64, stripped with aarch64-linux-gnu-strip --strip-debug, in stage/mods)
| Module | Size | depends |
|---|---:|---|
| mc.ko | 75072 | - |
| videodev.ko | 388680 | mc |
| v4l2-dv-timings.ko | 40616 | - |
| v4l2-async.ko | 22456 | videodev,mc |
| v4l2-cci.ko | 8032 | - |
| v4l2-fwnode.ko | 23232 | v4l2-async,videodev |
| videobuf2-common.ko | 79880 | mc |
| videobuf2-memops.ko | 6472 | videobuf2-common |
| videobuf2-dma-contig.ko | 19264 | videobuf2-memops,videobuf2-common |
| videobuf2-v4l2.ko | 39664 | videobuf2-common,videodev,mc |
| ov5647.ko | 25984 | v4l2-cci,v4l2-async,videodev,v4l2-fwnode,mc |
| sophgo-sg2000-csi2.ko | 24088 | videodev,v4l2-async,mc,v4l2-fwnode |
| sophgo-sg2000-isp.ko | 33016 | videobuf2-v4l2,videodev,mc,v4l2-async,videobuf2-dma-contig,videobuf2-common |

## DTB
- Patched: arch/arm64/boot/dts/sophgo/sg2000.dtsi (isp@a000000, csi@a0c2000, vip_sys system-controller@a0c8000)
- Patched: arch/arm64/boot/dts/sophgo/sg2000-milkv-duo-s.dts (csi2/pinctrl i2c2_cfg/ov5647_cfg, i2c2 camera@36, isp okay)
- Build: `make -C $SRC O=$CAM/kbuild ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- dtbs`
- Base DTB: sg2000-milkv-duo-s.dtb (25426 B, sha256 22ed8e6c688bb83e8f0ed9fd702b66a1f86d2e83e602d52153069a039f11183f)
- C906L overlay corbian-c906l-arm64.dtso recompiled (dtc -@ -I dts -O dtb) and applied via fdtoverlay onto the camera DTB:
  stage/sg2000-milkv-duo-s-arm64-cam-c906l.dtb (sha256 4eb70009f439cc4334409ea02c2053f2814d5ee39de802c52113449d5ee8e11d)
  -> contains both the camera nodes (ov5647@36, csi@a0c2000, isp@a000000) and cvitek,rtos_cmdqu + region@9fe00000 + remoteproc disabled.

## Userspace AArch64 (static, sysroot-arm64 libc 2.41)
- cam_capture (from cam-capture/capture.c, source identical to userspace/capture.c), static aarch64, stripped 598008 B
- corbian-camera (project <workspace>/corbian-camera, AArch64 build), static aarch64, stripped 663544 B
- Note: lab/cam-capture/cam_capture is a RISC-V prebuilt (13664 B); for ARM64 the same capture.c was rebuilt (unstripped 709984 B in stage/bin-unstripped).

## Test package
- stage/upload/cam-arm64-20270101.tgz (811744 B, sha256 e83951355081f270786f7a48c4032a885bec17b6e0ab8c8e6577a69d332d079e)
- Contains cam/mods/ (13 modules), cam/bin/ (cam_capture, corbian-camera), cam/sg2000-milkv-duo-s-arm64-cam-c906l.dtb, cam/corbian-c906l-arm64.dtbo, cam/run-camera-test.sh
- Manifest separate: stage/upload/cam-manifest.sha256 (18 entries, paths relative to cam/; not included in the tar; check in the unpacked directory: `cd cam && sha256sum -c ../cam-manifest.sha256`) - verified 2027-01-01.
- Lean package (without DTB/corbian-camera, only cam_capture + modules + script): stage/upload-lean/cam-lean.tgz (508338 B).

## Board test (pending)
- Upload via UART COM13 (arm64_uart_upload_file.py) to /tmp/cam-arm64-20270101.tgz; unpack to /tmp/cam-test.
- Load modules via /usr/bin/modload in dependency order, check dmesg + /dev/video*, run cam_capture /tmp/cam_frame.raw.
- DTB switch: mount /boot (/dev/mmcblk0p1), back up the old DTB, copy the new DTB to /boot/dtb/sophgo/sg2000-milkv-duo-s.dtb, reboot; then load the camera modules.
- Board state at the time: no /dev/video*, no camera modules under /lib/modules/7.3.10 (only cmdqu, tpu, heaps).

## Addendum 21:45 (DTB fix + reboot test)
- i2c2_cfg power-source corrected from 1800 to 3300 (VDDIO_RTC 3.3 V on Duo S, uart4-cfg uses 3300). Deliberate deviation from the RISC-V overlay (there i2c2-pins and ov5647-pins = 1800); ov5647_cfg stays 1800. Otherwise a pinctrl map error would occur.
- Rebuilt base DTB: sg2000-milkv-duo-s.dtb sha256 fd7a36f23e2451449162ada0e79f656935f25fdb1937a6163dba047aa73180a7
- Newly merged camera+C906L DTB: sg2000-milkv-duo-s-arm64-cam-c906l.dtb sha256 97f4410b7675dbcd8e43b1f6767c28cd5e0dbb329812d277607c604d01c6a793 (25634 B)
- Replaced board /boot/dtb/sophgo/sg2000-milkv-duo-s.dtb; backup: /boot/dtb/sophgo/sg2000-milkv-duo-s.dtb.pre-camera-20270101 (sha256 85c470574471d44636a339e3c5551bd1817d0e77be5b07d1484f6198e876b43e).
- Reboot with the new DTB succeeded (shell prompt present). /proc/device-tree shows csi@a0c2000, isp@a000000, i2c@4020000/camera@36; C906L/mailbox region still present.
- Modules could all be loaded on the board before the reboot (modload rc=0), incl. mc, videodev, v4l2-*, videobuf2-*, ov5647, sophgo-sg2000-csi2, sophgo-sg2000-isp.
- /tmp is tmpfs -> the upload package must be transferred again after reboot; /tmp/cam-test was emptied after reboot. Persistent storage on ext4 (/opt/cam-test) is planned.
- Package tar rebuilt after the DTB fix: 811744 B, sha256 e83951355081f270786f7a48c4032a885bec17b6e0ab8c8e6577a69d332d079e (cam-manifest.sha256 18/18 OK).
- Reproducibility checked 2027-01-01: dtbo from lab/corbian-c906l-arm64.dtso = 9dabefa9... (identical to stage/corbian-c906l-arm64.dtbo); fdtoverlay(base DTB fd7a36f2..., dtbo) = 97f4410b... (identical to the stage DTB).
