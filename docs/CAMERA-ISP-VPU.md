# CorBian - Camera / ISP / VPU Inventory and Plan (P1-2)

Status: **historical inventory and plan (2026-12-31)** with an **experimental
RISC-V RAW capture update (2027-01-01)**. The original inventory text below
describes the 0.3.0/0.3.1 state; the experimental patch set and first-frame
evidence are now tracked in the repository (see update below), but they are
**not part of the CorBian 0.3.1 images or APT packages** and are not a
released/supported feature. All facts below are copied from the repository,
the kernel configuration, the patch archive and the external source trees
named inline; no new function or framework is introduced (feature freeze).

## Update 2027-01-01: experimental RISC-V RAW capture path

- Patches: [kernel/patches/camera](../kernel/patches/camera/README.md) -
  `sg2000-raw-7.3.10.patch` (SG2000 CSI-2 + ISP front-end RAW capture support
  based on the upstream series by Shuwei Wu; copyright notices retained, the
  GPL-2.0-only license option is used in this repository) plus `sg2000-raw-7.3.10-c1-fix.patch`. This is not a
  CorBian-original driver and is not CPUL-1.1.
- Board test (RISC-V Milk-V Duo S, kernel `7.3.10-corevo-xtheadvector-exp`,
  explicit experimental overlay boot): first real RAW frame captured from
  OV5647 on J2 through `ov5647 -> sg2000-csi2-0 -> sg2000-isp -> /dev/video0`,
  640x480 `SGBRG12P` (`pGCC`), 460800 bytes, no ERROR flag, no Oops.
- Evidence:
  [evidence/2027-01-01-riscv-camera](../evidence/2027-01-01-riscv-camera/SUMMARY.md)
  (capture log, read-only live state, raw frame and preview, SHA256SUMS).
- Limits: single frame; image quality (dark scene, column-FPN/black-level
  stripes), exposure/white balance and calibration remain open; not yet
  packaged in the released 0.3.1 APT kernel/DTB packages. APT rollout of the
  experimental camera packages is being prepared.

## Starting point (CorBian 0.3.0, kernel 7.3.10-corevo)

Kernel options in [config-7.3.10-corevo](../kernel/config-7.3.10-corevo):

| Option | Value | Line |
|---|---|---|
| `CONFIG_MEDIA_SUPPORT` | `m` | 3699 |
| `CONFIG_MEDIA_CAMERA_SUPPORT` | `y` | 3706 |
| `CONFIG_VIDEO_DEV` | `m` | 3715 |
| `CONFIG_MEDIA_CONTROLLER` | `y` | 3716 |
| `CONFIG_VIDEO_V4L2_I2C` | `y` | 3721 |
| `CONFIG_V4L2_JPEG_HELPER` | `m` | 3726 |
| `CONFIG_V4L2_FWNODE` / `CONFIG_V4L2_ASYNC` / `CONFIG_V4L2_CCI` | `m` | 3729-3731 |
| `CONFIG_VIDEO_CADENCE_CSI2RX` | not set | 3862 |
| `CONFIG_VIDEO_CODA` | `m` | 3868 |
| `CONFIG_VIDEOBUF2_CORE` / `_V4L2` / `_MEMOPS` / `_DMA_CONTIG` / `_VMALLOC` / `_DMA_SG` | `m` | 3945-3950 |
| `CONFIG_VIDEO_OV2640` / `CONFIG_VIDEO_OV5647` | `m` | 4008 / 4017 |
| `CONFIG_CMA` | `y` | 871 |
| `CONFIG_DMA_SHARED_BUFFER` | `y` | 1641 |
| `CONFIG_DMABUF_HEAPS` / `_SYSTEM` / `_CMA` | `y` | 5661-5663 |

Not present: any Sophgo or Cvitek VI, ISP or VPSS driver (kernel tree and
config contain none). V4L2 sensor drivers `ov2640` and `ov5647` are enabled
as modules but have no host-side CSI receiver/ISP to attach to.

CorBian patches: only `0001`-`0004` (RISC-V, see
[../kernel/README.md](../kernel/README.md)) and base
`0064` (TPU,
[0064-drivers-soc-sophgo-add-CV181x-SG200x-TPU-driver.patch](../kernel/patches/base/0064-drivers-soc-sophgo-add-CV181x-SG200x-TPU-driver.patch)).
There is **no** CorBian camera, ISP or VPU patch.

## VPU / JPEG path (smallest path, candidate for part package A)

Source: overlay `sg2000-video-codec.dtso` from the external
`gpl-archive` overlay set `overlay-stable-7.3.10-corevo` (not tracked in this
repository).

- Compatible strings `sophgo,sg2000-vpu` (Chips&Media CODA980 H.264 encoder,
  register windows `0x0b010000` and `0x0b030000`) and `sophgo,sg2000-jpeg`
  (JPU, `0x0b000000`).
- Firmware requirement: `/lib/firmware/v4l-coda980-sg2000.bin` for the
  encoder; the JPU path works without firmware according to the source
  patch.
- H.265 (WAVE420L) is **not** in this overlay.
- Enable via `overlays=video-codec`.
- Driver in the patched 7.3.10 tree:
  `drivers/media/platform/chips-media/coda/coda-common.c` carries
  `of_device_id` entries for `sophgo,sg2000-vpu` and `sophgo,sg2000-jpeg`
  (around lines 3230/3231, `devdata` 3200/3214); `Kconfig` has
  `VIDEO_CODA` depending on `ARCH_MXC || ARCH_SOPHGO` and selecting
  `V4L2_JPEG_HELPER` / `VIDEOBUF2_DMA_CONTIG`. Pristine 7.3.10 contains only
  `fsl,imx*-vpu`.
- Origin of the driver changes: Armbian patch series
  `sophgo-sg200x-7.3` (`0920 media-coda-add-CODA980-H.264-encoder`,
  `0921`/`0922 dts-sophgo-SG2000-H.264-encoder-overlay` for riscv/arm64,
  `0923`/`0924 SG2000-JPEG-unit`), upstream source
  `https://github.com/armbian/build/tree/main/patch/kernel/archive/sophgo-sg200x-7.3`.
- Firmware BLOB `v4l-coda980-sg2000.bin` was **not found locally**: not in
  this repository, not in `packaging/`, not in the host `/lib/firmware`.
  Whether the board carries it is **unknown** until checked during a
  coordinated board window.

## Camera / CSI / VI / ISP / VPSS path (large, high risk; part package B)

- No mainline driver is evidenced: `VIDEO_CADENCE_CSI2RX` is not set and no
  Sophgo/Cvitek VI/ISP/VPSS binding exists in the patched tree.
- Vendor source: `milkv-duo/duo-buildroot-sdk-v2`, `osdrv/interdrv` contains
  `vi`, `vpss`, `vcodec`, `cif`, `jpeg`, `snsr_i2c`, `tpu`, `rtos_cmdqu`
  (no separate `isp` or `venc` directory); `vi` and `vpss` exist per chip
  under `chip/{cv180x,cv181x}`.
- The vendor pipeline appears to use RPC to the C906L side over CMDQU plus
  firmware (inferred from the directory layout, not verified on the board).
  The kernel API jump is 5.10 to 7.x; the vendor driver predates the
  V4L2/MEDIA_CONTROLLER subdev architecture and has no fwnode or async
  binding.
- `evidence/` contains no camera, MIPI or CSI hints. Sensor presence on the
  Duo S CSI header is **not confirmed**.
- Mainline / linux-media state was **not checked**.
- Fallback for camera use cases: USB-UVC device (USB host path already
  partially supported per [HARDWARE-MATRIX.md](HARDWARE-MATRIX.md)), no
  kernel port required.

## Part packages and recommendation

**A - VPU/JPEG first (low effort, deliverable).**

1. Confirm overlay availability (`overlays=video-codec`) and list devices
   with `v4l2-ctl --list-devices` on the board.
2. Run a JPEG encode test on the JPU path (no firmware needed, per patch
   description).
3. Only then evaluate the H.264 encoder after the firmware BLOB licence and
   source are clarified and the BLOB is placed at
   `/lib/firmware/v4l-coda980-sg2000.bin`.
4. All steps board-side only in a coordinated maintenance window with
   backup; nothing is claimed before the probe.

**B - Camera/ISP: inventory only, no kernel port.**
Keep the vendor tree inventory as reference, confirm sensor presence on the
CSI header if a window allows, and recommend USB-UVC as the supported camera
route.

Risks:

- CODA980 firmware BLOB has no tracked source or licence text; it must not be
  redistributed or packaged until cleared (see [LICENSES.md](LICENSES.md) and
  [GPL-SOURCES.md](GPL-SOURCES.md)).
- Vendor VI/VPSS relies on a closed C906L firmware and vendor RTOS; porting to
  the mainline V4L2 media architecture is a large, unproven effort.
- Any change to the device tree overlay or firmware affects the boot chain;
  no change without an explicit window and verified backup.

Exit criteria:

- Part A: reproducible `v4l2-ctl --list-devices` output recorded as evidence,
  one successful JPEG encode on the Duo S, firmware licence question
  answered (either cleared or documented as blocker).
- Part B: written conclusion that either a supported mainline or vendor path
  exists with a concrete plan, or that only USB-UVC is recommended.

## Open questions

1. Licence, provenance and redistribution status of
   `v4l-coda980-sg2000.bin`.
2. Whether the BLOB is already present at `/lib/firmware` on the board.
3. Whether the `video-codec` overlay is shipped and activatable in the
   CorBian 0.3.0 boot files.
4. Mainline / linux-media state for SG2000 VI, ISP and VPSS (not checked).
5. Which CSI sensor, if any, is fitted on the Duo S test unit.
