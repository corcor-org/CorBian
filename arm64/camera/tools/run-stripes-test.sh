#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-only
# Higher-signal capture profile for OV5647 on Milk-V Duo S ARM64.
# Run on the board after the camera modules are loaded.
# Usage: sh run-stripes-test.sh [out.raw]
D=$(dirname "$0")
CAM=${CAM:-/opt/cam-test/fix/cam}
DIAG=${DIAG:-"$CAM/bin/cam_diag"}
OUT=${1:-/tmp/cam_live_gain256.raw}
ctl() {
    if [ -x "$D/cam_ctl" ]; then "$D/cam_ctl" "$@";
    elif [ -x "$CAM/bin/cam_ctl" ]; then "$CAM/bin/cam_ctl" "$@";
    else echo "cam_ctl not found next to script or in $CAM/bin" >&2; exit 2; fi
}
[ -x "$DIAG" ] || { echo "cam_diag not found at $DIAG" >&2; exit 2; }
ctl --list
# VBLANK 1000 -> VTS=1480 (about 21 fps), exposure max 1476; gain 256 = 8x of default 32.
# Combined with exposure 1000 (2x default 500) this is ~16x more signal than the first
# live frame.  If still dark, try --gain 512; if too bright, --gain 128 or exposure 700.
ctl --vblank 1000 --exposure 1000 --gain 256 --test-pattern 0
"$DIAG" --timeout 15000 --frames 4 "$OUT"
echo "--- test pattern ---"
ctl --test-pattern 1
"$DIAG" --timeout 15000 --frames 2 /tmp/cam_pattern_gain256.raw
ctl --test-pattern 0
ls -l "$OUT" /tmp/cam_pattern_gain256.raw 2>/dev/null
