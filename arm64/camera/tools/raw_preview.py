#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""RAW12P Bayer frame to clean PNG/JPEG preview.

Implements the V4L2 packed 12P layout (two samples in three bytes):
  p0 = (b0 << 4) | (b2 & 0x0f)
  p1 = (b1 << 4) | (b2 >> 4)
The SG2000 ISP stores 10-bit sensor samples left-justified in 12 bits
(so values are multiples of 4); this tool optionally converts to 10-bit
by dividing by 4 before black-level subtraction.

Processing: unpack -> optional column-FPN correction -> black level ->
gray-world white balance (optionally per Bayer phase) -> bilinear
demosaic -> auto level -> gamma -> PNG/JPEG.
"""
import argparse
import os
import numpy as np
from PIL import Image


def load_raw(path, width, height, stride):
    data = np.fromfile(path, dtype=np.uint8)
    need = stride * height
    if data.size < need:
        raise SystemExit(f"{path}: {data.size} bytes, need {need} ({stride}x{height})")
    if data.size > need:
        print(f"warning: ignoring {data.size - need} trailing bytes in {path}")
    b = data[:need].reshape(height, stride // 3, 3).astype(np.uint16)
    if width % 2 or (width // 2) * 3 > stride:
        raise SystemExit("width must be even and fit into the stride")
    # V4L2_PIX_FMT_S*12P: first two bytes are the 8 high bits of the pair,
    # third byte has low nibble of pixel 0 in bits 3:0 and pixel 1 in bits 7:4.
    p0 = (b[:, :, 0] << 4) | (b[:, :, 2] & 0x0F)
    p1 = (b[:, :, 1] << 4) | (b[:, :, 2] >> 4)
    img = np.empty((height, width), dtype=np.float32)
    img[:, 0::2] = p0[:, : width // 2]
    img[:, 1::2] = p1[:, : width // 2]
    return img


def make_masks(pattern, height, width):
    if len(pattern) != 4 or sorted(pattern) != sorted("RGBG"):
        raise SystemExit(f"invalid Bayer pattern: {pattern}")
    masks = {k: np.zeros((height, width), dtype=bool) for k in ("R", "G1", "G2", "B")}
    gc = 0
    for y, x, ch in ((0, 0, pattern[0]), (0, 1, pattern[1]),
                     (1, 0, pattern[2]), (1, 1, pattern[3])):
        if ch == "G":
            gc += 1
            key = "G1" if gc == 1 else "G2"
        else:
            key = ch
        masks[key][y::2, x::2] = True
    return masks


def smooth1d(v, win):
    if win <= 1:
        return v.copy()
    pad = win // 2
    vp = np.pad(v, (pad, win - 1 - pad), mode="reflect")
    return np.convolve(vp, np.ones(win, dtype=np.float32) / win, mode="valid")


def column_fpn_profile(raw, masks, win):
    """Estimate per-Bayer-phase column offset (high-pass along x)."""
    offsets = {}
    for key, mask in masks.items():
        cols = np.unique(np.nonzero(mask)[1])
        prof = np.empty(cols.size, dtype=np.float32)
        for i, c in enumerate(cols):
            prof[i] = float(raw[:, c][mask[:, c]].mean())
        offsets[key] = (cols, prof - smooth1d(prof, win))
    return offsets


def apply_column_fpn(raw, masks, offsets):
    out = raw.copy()
    for key, (cols, corr) in offsets.items():
        mask = masks[key]
        for c, d in zip(cols, corr):
            out[:, c][mask[:, c]] -= d
    return out


def bilinear_demosaic(raw, masks):
    h, w = raw.shape
    rmask, bmask = masks["R"], masks["B"]
    gmask = masks["G1"] | masks["G2"]
    if not np.all(rmask.astype(np.uint8) + bmask + gmask == 1):
        raise SystemExit("internal Bayer mask error")
    r = np.zeros((h, w), dtype=np.float32)
    g = np.zeros_like(r)
    b = np.zeros_like(r)
    r[rmask] = raw[rmask]
    b[bmask] = raw[bmask]
    g[gmask] = raw[gmask]

    rp = np.pad(raw, 1, mode="reflect")
    up, dn = rp[:-2, 1:-1], rp[2:, 1:-1]
    lf, rt = rp[1:-1, :-2], rp[1:-1, 2:]
    ul, ur = rp[:-2, :-2], rp[:-2, 2:]
    dl, dr = rp[2:, :-2], rp[2:, 2:]

    # Green at red/blue sites: average the four orthogonal neighbours.
    g[rmask | bmask] = ((up + dn + lf + rt) / 4.0)[rmask | bmask]
    # Red/blue at the opposite colour site: average the four diagonal neighbours.
    r[bmask] = ((ul + ur + dl + dr) / 4.0)[bmask]
    b[rmask] = ((ul + ur + dl + dr) / 4.0)[rmask]

    # Missing red/blue at green sites: average available orthogonal neighbours.
    for src_mask, dst in ((rmask, r), (bmask, b)):
        pm = np.pad(src_mask.astype(np.float32), 1, mode="constant")
        um, dm = pm[:-2, 1:-1], pm[2:, 1:-1]
        lm, rm = pm[1:-1, :-2], pm[1:-1, 2:]
        cnt = um + dm + lm + rm
        s = up * um + dn * dm + lf * lm + rt * rm
        dst[gmask] = (s / np.maximum(cnt, 1.0))[gmask]
    return np.stack([r, g, b], axis=-1)


def white_balance(raw, masks, mode):
    means = {k: float(raw[masks[k]].mean()) for k in masks}
    if mode == "off":
        return raw.copy(), means, None
    gmean = (means["G1"] + means["G2"]) / 2.0
    if gmean <= 0:
        return raw.copy(), means, None
    out = raw.copy()
    gains = {}
    if mode == "gray":
        keys = ("R", "B")
        for k in keys:
            if means[k] > 0:
                gains[k] = gmean / means[k]
                out[masks[k]] *= gains[k]
    elif mode == "4phase":
        for k in ("G1", "G2", "R", "B"):
            if means[k] > 0:
                gains[k] = gmean / means[k]
                out[masks[k]] *= gains[k]
    else:
        raise SystemExit(f"unknown white balance mode: {mode}")
    return out, means, gains


def auto_level_gamma(rgb, clip_lo, clip_hi, gamma):
    lum = rgb.mean(axis=2)
    lo = float(np.percentile(lum, clip_lo))
    hi = float(np.percentile(lum, clip_hi))
    if hi <= lo:
        hi = lo + 1.0
    out = np.clip((rgb - lo) / (hi - lo), 0.0, 1.0)
    if gamma > 0:
        out = out ** gamma
    return out, lo, hi


def main():
    ap = argparse.ArgumentParser(description="V4L2 RAW12P Bayer to PNG/JPEG preview")
    ap.add_argument("raw", nargs="+", help="input packed RAW file(s); multiple files are averaged in linear raw10")
    ap.add_argument("--width", type=int, default=640)
    ap.add_argument("--height", type=int, default=480)
    ap.add_argument("--stride", type=int, default=960, help="bytes per line (default 960)")
    ap.add_argument("--pattern", default="GBRG",
                    help="Bayer order of row0/row1: GBRG (SGBRG12P), BGGR, GRBG, RGGB")
    ap.add_argument("--black-level", type=float, default=3.0,
                    help="black level in 10-bit code after >>2 (default 3)")
    ap.add_argument("--wb", choices=("off", "gray", "4phase"), default="4phase",
                    help="white balance mode (default 4phase gray-world)")
    ap.add_argument("--column-fix", type=int, default=31, metavar="WIN",
                    help="column-FPN smoothing window in phase columns; 0 disables (default 31)")
    ap.add_argument("--gamma", type=float, default=0.75,
                    help="gamma after auto level (default 0.75; <=0 disables exponent)")
    ap.add_argument("--clip-lo", type=float, default=0.2, help="lower percentile for auto level")
    ap.add_argument("--clip-hi", type=float, default=99.8, help="upper percentile for auto level")
    ap.add_argument("--out-png", help="output PNG path")
    ap.add_argument("--out-jpg", help="output JPEG path")
    ap.add_argument("--jpg-quality", type=int, default=95)
    ap.add_argument("--quiet", action="store_true")
    args = ap.parse_args()

    frames = [load_raw(f, args.width, args.height, args.stride) for f in args.raw]
    raw12 = frames[0].copy() if len(frames) == 1 else np.mean(frames, axis=0)
    nz = raw12 > 0
    div4 = bool(np.all(np.mod(raw12[nz], 4) == 0)) if np.any(nz) else True
    raw10 = raw12 / 4.0  # SG2000/CSIBDG stores 10-bit sensor data left-justified
    masks = make_masks(args.pattern, args.height, args.width)

    print(f"input: {args.raw} ({args.width}x{args.height}, stride={args.stride}, pattern={args.pattern})")
    if len(frames) > 1:
        print(f"averaged frames: {len(frames)} (linear raw10)")
    print(f"raw12: min={raw12.min():.0f} max={raw12.max():.0f} mean={raw12.mean():.3f} "
          f"distinct={len(np.unique(raw12))} all_div4={div4}")
    print(f"raw10-equivalent: min={raw10.min():.2f} max={raw10.max():.2f} mean={raw10.mean():.3f} "
          f"(distinct={len(np.unique(raw10))})")

    raw = raw10 - args.black_level
    raw = np.maximum(raw, 0.0)
    if args.column_fix > 0:
        before = column_fpn_profile(raw, masks, args.column_fix)
        stats_before = {k: float(v[1].std()) for k, v in before.items()}
        raw = apply_column_fpn(raw, masks, before)
        after = column_fpn_profile(raw, masks, args.column_fix)
        stats_after = {k: float(v[1].std()) for k, v in after.items()}
        print("column-fix: " + ", ".join(
            f"{k}: {stats_before[k]:.3f}->{stats_after[k]:.3f}" for k in ("G1", "G2", "R", "B"))
            + " (raw10 column high-pass std)")
    else:
        print("column-fix: disabled")

    raw, means, gains = white_balance(raw, masks, args.wb)
    print("phase means raw10-black: " + ", ".join(f"{k}={means[k]:.3f}" for k in ("G1", "G2", "R", "B")))
    if gains:
        print("wb gains: " + ", ".join(f"{k}={gains[k]:.3f}" for k in sorted(gains)))
    else:
        print("wb gains: none")

    rgb = bilinear_demosaic(raw, masks)
    out, lo, hi = auto_level_gamma(rgb, args.clip_lo, args.clip_hi, args.gamma)
    print(f"auto-level: lo={lo:.3f} hi={hi:.3f} gamma={args.gamma}")
    out8 = np.clip(out * 255.0 + 0.5, 0, 255).astype(np.uint8)
    im = Image.fromarray(out8)

    if args.out_png:
        os.makedirs(os.path.dirname(os.path.abspath(args.out_png)), exist_ok=True)
        im.save(args.out_png)
        print(f"wrote {args.out_png}")
    if args.out_jpg:
        os.makedirs(os.path.dirname(os.path.abspath(args.out_jpg)), exist_ok=True)
        im.save(args.out_jpg, quality=args.jpg_quality, subsampling=0)
        print(f"wrote {args.out_jpg}")
    if not args.out_png and not args.out_jpg:
        print("no output path given (use --out-png / --out-jpg)")


if __name__ == "__main__":
    main()
