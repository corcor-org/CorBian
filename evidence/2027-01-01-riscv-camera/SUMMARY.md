# RISC-V camera bring-up: first RAW frame (Milk-V Duo S, 2027-01-01)

Status: **experimental lab result - not part of CorBian 0.3.1 images/APT**.

## Result
- First real V4L2 RAW frame captured on the RISC-V Milk-V Duo S (OV5647 on J2):
  OV5647 -> sg2000-csi2-0 -> sg2000-isp -> /dev/video0.
- Format: `pGCC` (V4L2_PIX_FMT_SGBRG12P), 640x480, stride 960, sizeimage 460800.
- Capture: `index=0`, `bytesused=460800`, `sequence=0`, flags `0x2001`
  (MAPPED | TIMESTAMP_MONOTONIC), no ERROR flag, no kernel Oops.
- Raw frame: `camera-first-frame.raw` (460800 B),
  sha256 `6a55e4e3139b5c9dc259618f5521636e7991c32f3fb7655fb1a513e4ef23ec75`.
- Preview: `camera-first-frame.png` (grayscale visualization, 1%-99.9% stretch).
- Board: kernel `7.3.10-corevo-xtheadvector-exp`, boot ID
  `628ae75a-e620-4abb-9871-99ab5d12ab5d` (no reboot during the test), USB-NCM.

## Configuration used (explicit experimental overlay boot)
- Base DTB `/boot/dtb/sophgo/sg2000-milkv-duo-s.dtb`:
  `bd216234d4be76493178bd0a3e5a725d0ee0637e2dfb3cb69b4ce08cf32505da`.
- Active overlay `/boot/overlay-user/ov5647-j2.dtbo`:
  `ae05bc2bad9c9100b8f9a0a2141ea15b61bf12afb19ee16d6b7ec353b2b241e3`
  (`i2c2-cfg` power-source corrected to 3300 for Duo S VDDIO_RTC).
- `/boot/corbian.env`: `overlays=corbian-c906l usb-device ov5647-j2`.
- Modules: `sophgo_sg2000_isp`, `sophgo_sg2000_csi2`, `ov5647` plus the
  standard V4L2/videobuf2/mc stack, all matching vermagic
  `7.3.10-corevo-xtheadvector-exp preempt mod_unload modversions riscv`.

## Evidence files
- `CAMERA-FIRST-FRAME.md` - capture log and result details.
- `CAMERA-LIVE.md` - read-only live state before capture (topology, probe,
  runtime PM, module list).
- `camera-first-frame.raw` - raw 12-bit packed Bayer frame.
- `camera-first-frame.png` - preview of that frame.
- `SHA256SUMS` - checksums of the files in this directory.

## Patches and licensing
- Kernel patches:
  `kernel/patches/camera/sg2000-raw-7.3.10.patch` and
  `kernel/patches/camera/sg2000-raw-7.3.10-c1-fix.patch`.
- Origin: upstream series by Shuwei Wu, kept under original SPDX/copyright
  tags (GPL-2.0-only / BSD-2-Clause); not CorBian-original, not CPUL-1.1.
- Evidence documents and summary are CorBian documentation; see repository
  LICENSE/NOTICE/LICENSES.

## Limits
- One frame at 640x480; no multi-resolution/stream stress, no timeout-recovery,
  no C906L/TPU concurrency test, no thermal run.
- Image quality not assessed: dark scene, vertical column-FPN/black-level
  stripes visible; exposure/white-balance/calibration remain open.
- The feature is **not yet in the released 0.3.1 kernel/DTB APT packages**;
  APT packaging is being prepared separately.
