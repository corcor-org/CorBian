# ARM64 camera: vertical stripes in the first live frame - analysis and clean RAW converter (2027-01-01)

**Status:** intermediate result/complete as far as possible without the board. No COM13/board access, no board scripts started. Analysis purely local on the host workstation (Python 3.9, numpy 2.0.2, Pillow 11.3.0; scipy/matplotlib not available, plots drawn with Pillow) plus the build server via SSH for storage/build.

## 1. Input data

- RAW: `<workstation_tmp>/cam_frame_fix.raw`
  - 460800 B, 640x480, V4L2_PIX_FMT_SGBRG12P (`pGCC`), bpl=960, sizeimage=460800
  - SHA256 `b68c4dbe98b7c4c7dcab672de3175a9a055417d0c55af9ef4807468cd9449aac`
- Board context: G_FMT default `pBCC` 1920x1080; `cam_diag` sets `pGCC` 640x480; dmesg on the first frame `ch0 capture error: status=0x3/0x0` (frame drop/VS flag of the first short frame, no DMA/bridge hang; subsequent frames arrived valid).

## 2. Finding: cause of the vertical stripes

### 2.1 Unpacking, stride and order are correct
- The V4L2-12P standard (doc `pixfmt-srggb12p.rst`) is exactly:
  - `p0 = (b0 << 4) | (b2 & 0x0f)`
  - `p1 = (b1 << 4) | (b2 >> 4)`
  - i.e. two samples in three bytes, b0/b1 = high 8 bits, b2 = two low nibbles in order. The previous unpacker was correct.
- Concrete data check:
  - All 460800 bytes divide evenly into 960-byte rows (320 triples); 960 = 16-byte aligned and exactly 640 * 1.5 B/px. No padding/skew, no remainder bytes.
  - All unpacked RAW12 values are multiples of 4 (`all_div4=True`): 18 discrete steps from 12..80, mean 41.554. This corresponds to 10-bit sensor values stored left-aligned in 12 bits: `raw10 = raw12 >> 2` = 3..20, mean 10.389 (only 18 ADC steps!).
  - Histogram RAW12: 12:2, 16:12, 20:138, 24:5865, 28:9928, 32:22891, 36:30219, 40:79694, 44:92342, 48:43802, 52:20819, 56:992, 60:241, 64:104, 68:76, 72:47, 76:19, 80:9.
- Interpretation variants (all through the same pipeline, each 640x480, GBRG):

| Variant | min..max | Mean | distinct | fixed column std (RAW12) | fixed var frac | Assessment |
|---|---|---|---:|---:|---:|---|
| V4L2 12P correct | 12..80 | 41.55 | 18 | 1.454 | 0.314 | correct, all values >> multiples of 4 |
| 12P nibbles swapped | 4..92 | 41.55 | 21 | 2.883 | 0.194 | wrong layout: strong color/stripe artifacts, higher FPN amplitude |
| MIPI RAW12 layout `(b0<<4)\|(b1>>4)` / `((b1&0xf)<<8)\|b2` | 0..1292 | 349.64 | 72 | 327.4 | 0.991 | invalid: values > 10-bit (1023), dominated by byte-high parts, strong color noise |
| Pixel pairs swapped | 12..80 | 41.55 | 18 | 1.464 | 0.317 | only Bayer phase/color swapped, stripes stay identical |
| Rows reversed | 12..80 | 41.55 | 18 | 1.454 | 0.314 | only vertical flip, stripes stay identical |
| `raw12>>2` (10-bit) | 3..20 | 10.39 | 18 | 0.364 (raw10) | 0.314 | linearly identical image data, only scaling |

  Visual contact sheet: `<preview>/cam_live_fix2_variants.png` (top: V4L2 correct, nibbles swapped, MIPI; bottom: pixel pairs swapped, rows reversed). Only V4L2 correct yields a consistent, neutral image; nibble swap/MIPI produce additional color fringes and are statistically invalid.

### 2.2 Stripes = column fixed-pattern noise (FPN) + extreme underexposure/quantization
- **Column FPN proven:**
  - Column means (RAW12) vary from 25.36 to 50.71 (mean 41.55) across the width; this contains a broad illumination/scene gradient plus a high-frequency column pattern.
  - High-pass column profile (moving-average window 31): `std = 1.454` RAW12 codes (3.5% of the mean), peaks about -4..+5 codes. The fixed column pattern explains **31.4% of the row high-pass variance**.
  - The pattern repeats in all rows: correlation of the column high-pass profile between the top block (rows 0..96) and the rest (96..479) = **0.931**; within the same Bayer column phase, the column residuals correlate between even and odd rows with **0.988..0.991**.
  - In contrast, even and odd columns (different Bayer/readout chains) practically do not correlate (`r ~ -0.02..0.0`). This is the typical signature of independent column readout offsets (FPN), not scene and not demosaic.
  - The column FPN at about +/-4-5 codes is practically as large as the usable scene modulation (value range only 18 steps). After auto-level (12..80 -> 0..255) this becomes the visible strong vertical stripes.
- **Underexposure/quantization amplifies the problem:**
  - The live frame uses only RAW10 codes 3..20 (18 steps out of 1024). This is extremely dark (board: exposure manual default 500 rows, gain default 32 = 2x; AEC/AGC manual per driver default).
  - In addition, 4-Bayer-phase means (RAW12): G1=39.99, B=39.01, R=44.07, G2=43.14; G1/G2 and R/B differences as well as the 2-pixel column alternation amplify color fringes when white balance/phase matching is missing.
- **Cross-check (correction):**
  - Estimate a column high-pass profile per Bayer phase (window 31 phase columns) and subtract it from the respective phase pixels, then 4-phase gray-world white balance: fixed column std RAW12 **1.454 -> 0.170**, variance fraction **0.314 -> 0.0062**.
  - Visually the stripes on the wall almost completely disappear (`cam_live_fix2_preview.png` vs. `cam_live_fix2_nocolfix_preview.png`).
  - Residual in the upper bright band (rows 0..~96): after global column correction a share of about 0.44 RAW12 remains there (vs. 0.11 in the rest); this is either real vertical scene structure (e.g. blinds/light band) or a row-block-dependent residual. Without a second frame/test pattern from the board it cannot be separated conclusively; irrelevant for the main stripes.
- **Not the cause:** unpacker, BPL/stride, pixel-pair order, row order, 10-bit/12-bit scaling or missing media links. The first-frame error `status=0x3` affects only the first short frame (frame drop/VS), not the stripes in the saved frame.

## 3. Clean RAW->preview converter

### 3.1 Tools on the server
Storage: `<workspace>/fix-20270101/tools/`
- `raw_preview.py` - converter (SHA256 `01d341e25431fee48942f3790fae5e0c3f8d274858e21d31d717c01c2df97e28`)
  - correct V4L2-12P unpacking; `raw12/4` -> 10-bit; black-level subtraction (default 3 RAW10 codes, `--black-level`); optional column FPN correction (default window 31 phase columns, `--column-fix 0` disables); white balance `off|gray|4phase` (default 4phase gray-world incl. G1/G2 matching); bilinear demosaicing for `GBRG` (default/SGBRG12P), `BGGR`, `GRBG`, `RGGB`; auto-level by percentile (default 0.2/99.8) and gamma (default 0.75); PNG/JPEG output; **multi-frame**: several RAW files as arguments are averaged linearly in RAW10.
  - Defaults match the frame (640x480, stride 960, GBRG). For 1920x1080 `pBCC`: `--width 1920 --height 1080 --stride 2880 --pattern BGGR`.
- `raw_stripe_doctor.py` - reproduces statistics, variant contact sheet and column profile plot (SHA256 `a7beefa86d28a6f78c61740cd1ccda452f3e34d142611013bc2ef4421ebe52da`).
- `cam_ctl.c` + static AArch64 binary `cam_ctl` (SHA256 `43bbe9d37345d61d3b86c0fb8b325ac1b9c7bd97b6a92c4eac840660dd771aae`, 691856 B) - list/set sensor controls (`--list`, `--vblank`, `--exposure`, `--gain`, `--auto-exposure`, `--auto-gain`, `--test-pattern`, `--hflip`, `--vflip`). Values are applied by the OV5647 driver at the next STREAMON; `--vblank` is set before `--exposure` so the driver adjusts the exposure range.
- `run-stripes-test.sh` - board test script (sets VBLANK 1000, exposure 1000, gain 256, test pattern 0; capture; test pattern 1; back to 0).

Key hashes:
- `raw_preview.py` `01d341e25431fee48942f3790fae5e0c3f8d274858e21d31d717c01c2df97e28`
- `raw_stripe_doctor.py` `a7beefa86d28a6f78c61740cd1ccda452f3e34d142611013bc2ef4421ebe52da`
- `cam_ctl.c` `60f99e24caa906346d4a78804882d621464ed6b8fe4f6464da2734a0bd40aa94`
- `run-stripes-test.sh` `64f7ca07c94abe8fc5e449de912d01c19bb7ccc5f7c7d43e6c440ec0c6b62306`
- `cam_ctl` `43bbe9d37345d61d3b86c0fb8b325ac1b9c7bd97b6a92c4eac840660dd771aae`
- Board package `stage/cam-ctl-arm64-20270101.tgz` (291916 B) `9b073494ba8b0e3d8d29381c77c2a9a6bde2f4fca2dd1acd391a4df2819e1a21`
- `fix-20270101/MANIFEST.sha256` regenerated (93 entries, incl. new tools/binaries).

### 3.2 Generated preview images (host workstation)
Storage: `<preview>/`
- `cam_live_fix2_preview.png` (593234 B) SHA256 `80605f4b3656dbece70f5ed8cbbb6a756af19076742e6f3c6f0fc72a24e39459`
- `cam_live_fix2_preview.jpg` (318513 B) SHA256 `d39842db6b17d6bfd8ad2e6b3dad2f9ff7b453db9a4531ac1602a5652b840edb`
  - default pipeline incl. column FPN correction, black=3, 4-phase WB, bilinear, auto-level, gamma 0.75. Stripes on the wall removed; top band still shows residual structure.
- `cam_live_fix2_nocolfix_preview.png` (492780 B) SHA256 `af1846bc91c7aea5f6ec2bd694ee862cf2d2701ad45c88baf137720d92db0e4f`
- `cam_live_fix2_nocolfix_preview.jpg` (328429 B) SHA256 `ed5600e5315e8ccd5e294e1675b56d423a1acff1b988aedd1e084cc21905722b`
  - same pipeline with `--column-fix 0`: shows the raw column FPN stripes for comparison.
- `cam_live_fix2_variants.png` (850993 B) SHA256 `ec93d92c2146343d1deba28b0963c15ebaa126f90e78987fa0eb68b2e50c7ad1`
  - contact sheet of the layout variants.
- `cam_live_fix2_column_profile.png` (23282 B) SHA256 `d543f9f967a7d077976aeb7fe56762d8bb6fc10c00c6da5f56853c280ab1eb15`
  - column mean + high-pass before/after correction.

Reproduction (host workstation):
```sh
python <tools>/raw_preview.py \
  <workstation_tmp>/cam_frame_fix.raw \
  --width 640 --height 480 --stride 960 --pattern GBRG \
  --black-level 3 --wb 4phase --column-fix 31 --gamma 0.75 \
  --out-png <preview>/cam_live_fix2_preview.png \
  --out-jpg <preview>/cam_live_fix2_preview.jpg
```
(The server copy is under `fix-20270101/tools/raw_preview.py`, identical hash.)

## 4. Recommendation for a better live capture on the board

### 4.1 Exposure/gain instead of only auto-level
The first live frame had only 18 ADC steps (RAW10 3..20). The OV5647 driver starts with manual exposure 500 rows (already at the default maximum with default Vblank 24) and gain 32 (2x). Better capture before the stream with `cam_ctl`:
- **Primary profile (about 16x more signal):**
  `cam_ctl --vblank 1000 --exposure 1000 --gain 256 --test-pattern 0`
  - VBLANK 1000 -> VTS = 480+1000 = 1480 rows (~21 fps at 640x480), exposure maximum is extended in the driver to 1476; exposure 1000 = 2x default, gain 256 = 8x default (vs. 32), together about 16x. Expected RAW10 range about 50..320, mean about 165 -> clearly less quantization/FPN dominance.
- If still too dark: `cam_ctl --gain 512` (32x) and capture again. If overexposed: `--gain 128` or `--exposure 700`.
- **Test pattern for control:** `cam_ctl --test-pattern 1`, capture, then `cam_ctl --test-pattern 0`. Note: OV5647 color bars come in BGGR order per the reference driver, live image in GBRG; for test-pattern preview use `raw_preview.py --pattern BGGR`.
- **Auto modes optional** (not deterministic): `cam_ctl --auto-exposure 0 --auto-gain 1` enables hardware AEC/AGC (note the driver menu semantics: exposure auto 0=AUTO, 1=MANUAL; auto gain 1=AGC on, 0=off). Prefer the manual profile for reproducible tests.
- **Average multiple frames:** several RAW files passed to `raw_preview.py frame1.raw frame2.raw ... --out-png ...` are averaged linearly in RAW10 (FPN stays at fixed column positions, noise decreases). `cam_diag --frames 4` delivers 4 frames in the same stream (currently saves only the first); for averaging either run `cam_diag` several times or extend multi-save later. A second frame with the same scene would also clarify the hypothesis "top band = scene vs. residual FPN".

### 4.2 Board test sequence for the main agent (COM13, NOT executed by the subagent)
1. Fetch `stage/cam-ctl-arm64-20270101.tgz` from the server to the host workstation and upload it via the COM13 helper to `/tmp/cam-ctl-arm64-20270101.tgz`; verify SHA256 `9b073494ba8b0e3d8d29381c77c2a9a6bde2f4fca2dd1acd391a4df2819e1a21`.
2. On the board (after the mailbox test, camera modules loaded, `cam_diag` at `/opt/cam-test/fix/cam/bin/cam_diag`):
```sh
mkdir -p /opt/cam-test/fix/tools
tar -xzf /tmp/cam-ctl-arm64-20270101.tgz -C /opt/cam-test/fix/tools
chmod +x /opt/cam-test/fix/tools/cam_ctl /opt/cam-test/fix/tools/run-stripes-test.sh
/opt/cam-test/fix/tools/cam_ctl --list
sh /opt/cam-test/fix/tools/run-stripes-test.sh /tmp/cam_live_gain256.raw
```
Expectation:
- `cam_ctl --list` shows VBLANK/exposure/gain/test pattern; after setting `vblank=1000`, `exposure=1000` (max 1476), `gain=256`, `test_pattern=0`.
- `cam_diag` yields 4x DQBUF, `FRAME_WRITTEN /tmp/cam_live_gain256.raw 460800 bytes`; statistics `mean` clearly higher (~150-200 raw10-equiv or RAW12 ~600-800), `distinct` > 50 instead of 18.
- Test-pattern run yields 2 frames; afterwards test pattern is 0 again.
3. Fetch RAW to the host workstation and convert:
```sh
python raw_preview.py cam_live_gain256.raw --black-level 3 --out-png <preview>/cam_live_gain256_preview.png --out-jpg <preview>/cam_live_gain256_preview.jpg
```
If the black level is higher at increased gain, adjust `--black-level` based on the histogram (e.g. 0..16).
4. If modulation is still weak: `cam_ctl --gain 512` and capture again; if overexposed `--gain 128`/`--exposure 700`.
5. For the top band residual: capture a second live frame with the identical scene and average both with `raw_preview.py` or compare the column profile.

## 5. Limits / open points
- No board/COM13 access; no verification of the new gain/vblank profile on hardware (derived only from driver/control logic; `cam_ctl` compiles cleanly, statically linked, not executed on AArch64 hardware).
- Only one live frame available; no temporal FPN/noise averaging, no test-pattern RAW to compare the column FPN amplitude at full scale.
- The upper bright band (rows 0..~96) still shows residual structure after global column correction; without a second frame/test pattern it cannot be safely classified as scene vs. row-local FPN. The main stripes on the wall are removed.
- No changes to board, DTB, modules, website, APT, eMMC, C906L/mailbox; no pushes, no secrets in artifacts/logs.
