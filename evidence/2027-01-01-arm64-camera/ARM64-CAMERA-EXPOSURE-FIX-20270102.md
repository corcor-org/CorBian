# ARM64 camera: exposure/gain test had no effect - cause and corrected tool (2027-01-02)

**Status:** analysis and cross-build complete; no COM13/board access by this subagent, no kernel/FIP/system/APT/eMMC changes. Board test by the main agent pending.

## 1. Cause

### 1.1 Confirmed: `ov5647_set_pad_fmt()` resets VBLANK/exposure on every S_FMT
In the ARM64 driver `drivers/media/i2c/ov5647.c` (area `ov5647_set_pad_fmt`, approx. lines 790-835), every `VIDIOC_SUBDEV_S_FMT` with `which=ACTIVE` (also for 640x480, i.e. the default mode) executes:
- `vblank = mode->vts - mode->format.height` (VGA: `0x1f8 - 480 = 24`)
- `__v4l2_ctrl_modify_range(sensor->vblank, ..., vblank)` and **`__v4l2_ctrl_s_ctrl(sensor->vblank, vblank)`**
- `exposure_max = mode->vts - 4` (VGA: **500**) and `__v4l2_ctrl_modify_range(sensor->exposure, minimum, exposure_max, ...)`

The old flow in `run-stripes-test.sh` was:
1. `cam_ctl --vblank 1000 --exposure 1000 --gain 256 ...` (while the sensor is runtime-suspended: `ov5647_s_ctrl()` only caches the values because `pm_runtime_get_if_in_use()==0`; setting VBLANK adjusts the exposure range to max 1476)
2. then `cam_diag`: sensor `G_FMT` + **`VIDIOC_SUBDEV_S_FMT` 640x480**
3. as a result: the VBLANK control is reset to 24; the exposure range is limited to max 500 and the previously set value 1000 is clamped to 500.
4. The `cam_ctl` values for VBLANK/exposure were therefore already ineffective before stream start; only gain=256 remained in the control handler.

### 1.2 Additionally: why the saved frame stayed dark anyway (gain was not visible in the first frame)
- `ov5647_s_ctrl()` writes hardware registers only when the sensor is runtime-active (`pm_runtime_get_if_in_use()!=0`). During the `cam_ctl` run before the stream it was suspended; gain=256 was therefore only stored in the handler.
- At stream start `ov5647_enable_streams()` first calls `ov5647_set_mode()`. Its mode register list ends with `{0x0100, 0x01}` (**stream-on**), and only **after that** comes `__v4l2_ctrl_handler_setup(sd->ctrl_handler)`. The sensor therefore starts sending before the exposure/gain registers are written; the first frames can still run with old/default values.
- The old `cam_diag` saved the **first** DQBUF immediately without warmup/skip (`if (captured == 0) write(...)`), potentially capturing exactly the frame before the controls take effect. This matches the observed values (min 12/max 80/mean 45.2, still 18 ADC steps, practically as before 41.55).
- Additional detail: `__v4l2_ctrl_handler_setup()` iterates the controls in creation order; in the driver `V4L2_CID_EXPOSURE` is created before `V4L2_CID_VBLANK`. With VBLANK>24, exposure is therefore written before VTS is increased. Setting them again **after STREAMON** (sensor then runtime-active) writes VTS first, then exposure, then gain directly into the hardware and bypasses this order.

**Conclusion:** the main fault is in the test tooling/flow (controls set before sensor S_FMT; first frame saved without warmup/skip), not in the OV5647 driver or in the exposure capability of the sensor. The driver remains unchanged.

## 2. Corrected tool & flow

### 2.1 `cam_diag2` (extended `cam_diag` version, static AArch64)
New options:
- `--exposure N`, `--gain N`, `--vblank N`
- `--auto-exposure 0|1` (0=AUTO, 1=MANUAL), `--auto-gain 0|1` (0=manual, 1=AGC)
- `--hflip 0|1`, `--vflip 0|1`
- `--skip-frames N`: discards the first N frames after warmup
- `--warmup-ms N`: wait time after STREAMON before polling

Fixed control flow in `cam_diag2`:
1. Open sensor, `G_FMT`, **`VIDIOC_SUBDEV_S_FMT`** (640x480 or the selected size)
2. **Set controls after S_FMT** (`post-fmt`): VBLANK -> auto flags -> exposure -> gain -> H/V flip -> test pattern
3. Print `SENSOR_STATE post-fmt` with range and current value
4. Set CSI/video format, request/map/QBUF buffers
5. `VIDIOC_STREAMON`
6. **Set controls again** (`post-streamon`, sensor now runtime-active -> direct hardware writes in order VBLANK, auto, exposure, gain, pattern); H/V flip is set only before the stream (Bayer code/link validation)
7. Wait `--warmup-ms`, then discard `--skip-frames` frames; only the next frame is saved/printed statistically.

### 2.2 Test script `run-stripes-test-v2.sh`
Runs four profiles (each with `--auto-exposure 1 --auto-gain 0`, `--skip-frames 4 --warmup-ms 200`):
1. **VGA 640x480:** `--vblank 1000 --exposure 1000 --gain 256` -> `/tmp/cam_live_vga_vb1000_exp1000_g256.raw`
   - VBLANK 1000 => VTS=1480, exposure max 1476, ~21 fps; OV5647 gain 256 = 16x (16=1x, 32=2x, default 32), i.e. 8x vs. default; together with exposure 1000 (2x default 500) about 16x more signal than the first live frame.
2. **VGA fallback without VBLANK/exposure change:** `--gain 512` -> `/tmp/cam_live_vga_gain512.raw`
   - Exposure stays default 500/VBLANK 24; gain 512 (32x) is ~16x vs. default 32. Good for isolation in case VTS/exposure order still matters.
3. **VGA test pattern:** `--vblank 1000 --exposure 1000 --gain 256 --pattern 1` -> `/tmp/cam_pattern_vga_vb1000_exp1000_g256.raw`
4. **Optional 1296x972 mode:** `--width 1296 --height 972 --exposure 1000 --gain 256` -> `/tmp/cam_live_1296x972_exp1000_g256.raw`
   - Mode VTS `0x59b=1435`, exposure max 1431 without VBLANK increase; pixel rate 87.5 MHz.

## 3. Artifacts & hashes (build server)

Stored under `<workspace>/fix-20270101/`:
- `tools/cam_diag2.c` (28656 B) SHA256 `cb76ef11022dfaf0f7065bce9378611abdc961f0ad3f0c4070c87cb73868ae98`
- `tools/run-stripes-test-v2.sh` (1732 B) SHA256 `bcf7d1fa083577c185c944f2d5386275a18e7425722ed14ae1b065f3b0e149bc`
- `stage/bin/cam_diag2` (static AArch64, stripped, 692872 B) SHA256 `3f27d257d9910cba36ed43f869a5a9999814f00a2288e05005eddd0f4629ac6d`
- `stage/bin/cam_diag2.unstripped` SHA256 `362db0ca6f51241aa8a8d9d4898c8fdc60ff64894dca788c0c0cef7b3d147f86`
- `build/build-cam_diag2.log` SHA256 `fca566168d4b98abb6d4254801170cb31ada04c3b1f9d4d4d5f1f054a9a2dd53`
- **Board package:** `stage/cam-exposure-fix-arm64-20270102.tgz` (298944 B) SHA256 `fd682d1c85b5992284d3f2869bf8bf2024e922988f4b24ba643cc19c06cea857`
  - Contains `cam_diag2`, `run-stripes-test-v2.sh`, `cam-exposure-manifest.sha256`
- Backups of the previous tools under `orig/tools/` (`cam_diag.c`, `cam_ctl.c`, `run-stripes-test.sh`); the old `cam_diag`/`cam_ctl` binaries remain unchanged.
- `fix-20270101/MANIFEST.sha256` is regenerated after completion (see section 5).

Build command (run on the server, RC 0, no warnings):
```sh
INC=<workspace>/sysroot-arm64/usr/aarch64-linux-gnu/include
LIB=<workspace>/sysroot-arm64/usr/aarch64-linux-gnu/lib
aarch64-linux-gnu-gcc -O2 -std=gnu11 -Wall -Wextra -static \
  -isystem "$INC" -B "$LIB" -L "$LIB" \
  -o cam_diag2 cam_diag2.c
aarch64-linux-gnu-strip --strip-debug cam_diag2
```
Note: `cam_diag2` was not executed on ARM64 hardware (no board access), only built statically and checked by source review/`sh -n`.

## 4. Board test instructions for the main agent (COM13, NOT executed by the subagent)

1. Fetch `cam-exposure-fix-arm64-20270102.tgz` from the server to the host workstation and upload it via the COM13 upload helper to `/tmp/cam-exposure-fix-arm64-20270102.tgz`; verify SHA256 `fd682d1c85b5992284d3f2869bf8bf2024e922988f4b24ba643cc19c06cea857`.
2. On the board (camera modules loaded, `cam_diag` infrastructure present):
```sh
mkdir -p /opt/cam-test/fix/tools-exposure
tar -xzf /tmp/cam-exposure-fix-arm64-20270102.tgz -C /opt/cam-test/fix/tools-exposure
chmod +x /opt/cam-test/fix/tools-exposure/cam_diag2 /opt/cam-test/fix/tools-exposure/run-stripes-test-v2.sh
ls -l /opt/cam-test/fix/tools-exposure
sh /opt/cam-test/fix/tools-exposure/run-stripes-test-v2.sh
```
3. Expected output (checkpoints):
   - `SENSOR_STATE post-fmt`: `vblank=1000`, `exposure=1000` (range max 1476), `gain=256`, `auto_exposure=1`, `auto_gain=0`.
   - `SENSOR_CTRL_SET ...` for each control set without error; after STREAMON `SENSOR_STATE post-streamon` with the same values.
   - `STREAMON ok ... skip=4 warmup=200 ms`, then `SKIP_FRAME[0..3]`, then `DQBUF[4/5] ...` for the saved frame, `FRAME_WRITTEN ... 460800 bytes` (or a larger file for 1296x972) and `STATS`.
   - `cam_diag2` `STATS` are **packed raw bytes** (not unpacked pixels); for evaluation fetch the RAW to the host workstation and check it with `raw_preview.py`:
     ```sh
     python raw_preview.py cam_live_vga_vb1000_exp1000_g256.raw --out-png <preview>/cam_live_vga_vb1000_exp1000_g256_preview.png --out-jpg <preview>/cam_live_vga_vb1000_exp1000_g256_preview.jpg
     ```
     Expectation from `raw_preview.py`: RAW12 value range clearly higher than 12..80 (at about 16x signal: RAW10 mean ~100-250, RAW12 mean ~400-1000; peaks can saturate), **clearly more than 18 discrete steps**; `cam_live_vga_gain512.raw` should also be clearly brighter independent of the VBLANK/exposure path.
   - The test-pattern run should yield `distinct`/values in the expected range; `--pattern 1` may appear in BGGR order (preview possibly with `--pattern BGGR`).
4. If `SENSOR_CTRL_SET exposure=1000` fails after S_FMT or reports out-of-range: save the `SENSOR_STATE post-fmt` output (then the VGA mode would not be as expected or VBLANK was not applied); fallback profile 2 (`--gain 512` without VBLANK/exposure) provides the gain isolation.
5. If profiles 1/2 stay dark: save the complete `cam_diag2` output + `dmesg | tail -80` (in particular `SENSOR_CTRL_SET`, `SENSOR_STATE`, `DQBUF` sequence, `FRAME_WRITTEN`); then the cause lies deeper (e.g. sensor registers `0x350a/0x350b`/CCI or the exposure/lens situation).

## 5. Open points
- No board test by the subagent; in particular the actual effect of gain=256/512 and the post-STREAMON hardware writes must first be verified on the board.
- `cam_diag2` was only statically linked/compiled and checked with `sh -n`; no execution on AArch64 hardware.
- The 1296x972 mode is optional and not verified on the board (the driver supports the mode; the sensor/CSI/ISP pipeline should work analogously).
- No changes to kernel/FIP/system/website/APT/eMMC, no pushes, no secrets in artifacts/logs.

## Board test 2027-01-02 (main agent, ARM64)
- Package cam-exposure-fix-arm64-20270102.tgz uploaded via COM13 (SHA fd682d1c...cea857), manifest OK.
- run-stripes-test-v2.sh executed; cam_diag2 sets controls after sensor S_FMT + post-streamon:
  Profile 1 (VGA 640x480, vblank=1000, exposure=1000, gain=256, skip 4, warmup 200ms):
  SENSOR_STATE post-streamon: vblank=1000, exposure=1000, gain=256, auto_exposure=1, auto_gain=0;
  DQBUF[4/5] bytesused=460800 sequence=5 flags=0x2001, STATS bytes=460800 min=0 max=255 mean=60.553 nonzero=460587 zero=213 ff=18399 distinct=256.
  RAW: /tmp/cam_live_vga_vb1000_exp1000_g256.raw sha256 c2f67fba540c2a20f15b726c3029f7b105e5ab286b5c2891f2f6e6b8579c9714.
  raw_preview: raw12 min=0 max=4092 mean=596.702 distinct=1024; raw10-equiv mean=149.176 distinct=1024 (previously 18 steps/mean 41.5) -> exposure/gain now take effect.
  Preview: <preview>/cam_live_vga_vb1000_exp1000_g256_preview.{png,jpg}
- Further profiles produced: cam_live_vga_gain512.raw (467fb800...), cam_pattern_vga_vb1000_exp1000_g256.raw (526700cd...), cam_live_1296x972_exp1000_g256.raw (71c31ca2...); not evaluated individually yet.
- Result: exposure/gain test successful, image clearly brighter; image quality/calibration (WB, FPN) still open.
