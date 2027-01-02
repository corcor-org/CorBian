#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-only
# run-stripes-test-v2.sh - corrected OV5647 exposure/gain test.
#
# cam_diag2 applies controls AFTER the sensor VIDIOC_SUBDEV_S_FMT (which
# resets vblank/exposure in ov5647_set_pad_fmt) and again right after
# STREAMON.  It then skips warm-up frames before saving the frame.
D=$(dirname "$0")
DIAG=${DIAG:-"$D/cam_diag2"}
OUTDIR=${OUTDIR:-/tmp}
if [ ! -x "$DIAG" ]; then
    DIAG=/opt/cam-test/fix/tools-exposure/cam_diag2
fi
[ -x "$DIAG" ] || { echo "cam_diag2 not found (looked next to script and in /opt/cam-test/fix/tools-exposure)" >&2; exit 2; }

COMMON="--no-scan --timeout 15000 --frames 1 --skip-frames 4 --warmup-ms 200 --auto-exposure 1 --auto-gain 0"

echo "=== 1) VGA 640x480: vblank=1000 exposure=1000 gain=256 ==="
"$DIAG" $COMMON --vblank 1000 --exposure 1000 --gain 256 --pattern 0 "$OUTDIR/cam_live_vga_vb1000_exp1000_g256.raw"

echo "=== 2) VGA 640x480: default timing, gain=512 (fallback without VBLANK/exposure change) ==="
"$DIAG" $COMMON --gain 512 --pattern 0 "$OUTDIR/cam_live_vga_gain512.raw"

echo "=== 3) VGA 640x480: test pattern bars, vblank=1000 exposure=1000 gain=256 ==="
"$DIAG" $COMMON --vblank 1000 --exposure 1000 --gain 256 --pattern 1 "$OUTDIR/cam_pattern_vga_vb1000_exp1000_g256.raw"

echo "=== 4) optional 1296x972 mode: vts default 1435 (exposure max 1431), exposure=1000 gain=256 ==="
"$DIAG" $COMMON --width 1296 --height 972 --exposure 1000 --gain 256 --pattern 0 "$OUTDIR/cam_live_1296x972_exp1000_g256.raw"

ls -l "$OUTDIR"/cam_live_vga_vb1000_exp1000_g256.raw \
      "$OUTDIR"/cam_live_vga_gain512.raw \
      "$OUTDIR"/cam_pattern_vga_vb1000_exp1000_g256.raw \
      "$OUTDIR"/cam_live_1296x972_exp1000_g256.raw 2>/dev/null || true
echo "run-stripes-test-v2 done"
exit 0
