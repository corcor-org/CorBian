#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Diagnostics for SG2000/OV5647 RAW12P stripes.

Checks packing interpretations, scene variants and column fixed-pattern
noise. Writes a 2x2 variant contact sheet and a column-profile plot.
"""
import argparse
import os
import sys
import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from raw_preview import (load_raw, make_masks, smooth1d, column_fpn_profile,
                         apply_column_fpn, bilinear_demosaic, white_balance,
                         auto_level_gamma)


def unpack_variant(b, kind):
    h = b.shape[0]
    if kind == "v4l2":
        p0 = (b[:, :, 0].astype(np.uint16) << 4) | (b[:, :, 2] & 0x0F)
        p1 = (b[:, :, 1].astype(np.uint16) << 4) | (b[:, :, 2] >> 4)
    elif kind == "swapnib":
        p0 = (b[:, :, 0].astype(np.uint16) << 4) | (b[:, :, 2] >> 4)
        p1 = (b[:, :, 1].astype(np.uint16) << 4) | (b[:, :, 2] & 0x0F)
    elif kind == "mipi":
        p0 = (b[:, :, 0].astype(np.uint16) << 4) | (b[:, :, 1] >> 4)
        p1 = ((b[:, :, 1].astype(np.uint16) & 0x0F) << 8) | b[:, :, 2]
    else:
        raise ValueError(kind)
    img = np.empty((h, b.shape[1] * 2), dtype=np.float32)
    img[:, 0::2] = p0
    img[:, 1::2] = p1
    return img


def highpass_row(v, win=31):
    return v - np.convolve(np.pad(v, (win // 2, win // 2), mode="edge"),
                           np.ones(win, dtype=np.float32) / win, mode="valid")


def column_metrics(raw12):
    raw = raw12 / 4.0
    rh = np.vstack([highpass_row(raw[y]) for y in range(raw.shape[0])])
    fixed = rh.mean(axis=0)
    top = rh[:96].mean(axis=0)
    mid = rh[96:].mean(axis=0)
    return {
        "highpass_total_std_raw12": float(rh.std() * 4.0),
        "fixed_column_std_raw12": float(fixed.std() * 4.0),
        "fixed_variance_fraction": float(fixed.var() / rh.var()),
        "top_mid_column_corr": float(np.corrcoef(top, mid)[0, 1]),
    }


def make_preview(raw12, pattern, black, column_fix, gamma, clip_lo, clip_hi):
    h, w = raw12.shape
    raw = np.maximum(raw12 / 4.0 - black, 0.0)
    masks = make_masks(pattern, h, w)
    if column_fix > 0:
        prof = column_fpn_profile(raw, masks, column_fix)
        raw = apply_column_fpn(raw, masks, prof)
    raw, _, _ = white_balance(raw, masks, "4phase")
    rgb = bilinear_demosaic(raw, masks)
    out, _, _ = auto_level_gamma(rgb, clip_lo, clip_hi, gamma)
    return Image.fromarray(np.clip(out * 255.0 + 0.5, 0, 255).astype(np.uint8))


def line_plot(draw, vals, box, ymin, ymax, color, width=2):
    x0, y0, x1, y1 = box
    pts = []
    n = len(vals)
    for i, v in enumerate(vals):
        px = x0 + (x1 - x0) * i / max(n - 1, 1)
        py = y1 - (float(v) - ymin) / (ymax - ymin) * (y1 - y0)
        py = max(y0, min(y1, py))
        pts.append((px, py))
    draw.line(pts, fill=color, width=width)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("raw")
    ap.add_argument("--width", type=int, default=640)
    ap.add_argument("--height", type=int, default=480)
    ap.add_argument("--stride", type=int, default=960)
    ap.add_argument("--pattern", default="GBRG")
    ap.add_argument("--black-level", type=float, default=3.0)
    ap.add_argument("--column-fix", type=int, default=31)
    ap.add_argument("--gamma", type=float, default=0.75)
    ap.add_argument("--out-dir", default=".")
    ap.add_argument("--out-variants", default="cam_live_fix2_variants.png")
    ap.add_argument("--out-profile", default="cam_live_fix2_column_profile.png")
    args = ap.parse_args()

    os.makedirs(args.out_dir, exist_ok=True)
    raw12 = load_raw(args.raw, args.width, args.height, args.stride)
    h, w = raw12.shape
    masks = make_masks(args.pattern, h, w)

    vals, counts = np.unique(raw12, return_counts=True)
    print(f"raw12: min={raw12.min():.0f} max={raw12.max():.0f} mean={raw12.mean():.3f} "
          f"distinct={len(vals)} all_div4={bool(np.all(vals % 4 == 0))}")
    print(f"raw10 (>>2): min={raw12.min()/4:.0f} max={raw12.max()/4:.0f} mean={raw12.mean()/4:.3f}")
    print("value histogram raw12: " + ", ".join(f"{int(v)}:{int(c)}" for v, c in zip(vals, counts)))

    m0 = column_metrics(raw12)
    raw = np.maximum(raw12 / 4.0 - args.black_level, 0.0)
    prof = column_fpn_profile(raw, masks, args.column_fix)
    raw_fixed = apply_column_fpn(raw, masks, prof)
    # Compare after column fix and 4-phase white balance (phase offsets removed).
    raw_fixed_wb, _, _ = white_balance(raw_fixed, masks, "4phase")
    rh_after = np.vstack([highpass_row(raw_fixed_wb[y]) for y in range(h)])
    fixed_after = rh_after.mean(axis=0)
    print("column FPN before: " + ", ".join(f"{k}={v:.4f}" for k, v in m0.items()))
    print(f"column FPN after fix (win={args.column_fix}): "
          f"fixed_column_std_raw12={fixed_after.std()*4:.4f} "
          f"fixed_variance_fraction={fixed_after.var()/rh_after.var():.4f}")
    # 4-phase means
    means = {k: float(raw[masks[k]].mean()) for k in ("G1", "G2", "R", "B")}
    print("phase means raw10-black: " + ", ".join(f"{k}={v:.3f}" for k, v in means.items()))

    # variant metrics + contact sheet (all processed as GBRG with same pipeline)
    variants = {
        "v4l2": ("V4L2 12P correct", unpack_variant(np.fromfile(args.raw, np.uint8)[:args.stride * h].reshape(h, args.stride // 3, 3), "v4l2")),
        "swapnib": ("12P nibbles swapped", unpack_variant(np.fromfile(args.raw, np.uint8)[:args.stride * h].reshape(h, args.stride // 3, 3), "swapnib")),
        "mipi": ("MIPI RAW12 layout", unpack_variant(np.fromfile(args.raw, np.uint8)[:args.stride * h].reshape(h, args.stride // 3, 3), "mipi")),
    }
    v = variants["v4l2"][1].copy()
    vs = v.copy()
    vs[:, 0::2], vs[:, 1::2] = v[:, 1::2], v[:, 0::2]
    variants["pairswap"] = ("pixel pairs swapped", vs)
    variants["flipv"] = ("rows reversed", v[::-1, :])
    sheet = Image.new("RGB", (320 * 3, 260 * 2), "white")
    draw = ImageDraw.Draw(sheet)
    for i, (key, (label, img12)) in enumerate(variants.items()):
        mm = column_metrics(img12)
        print(f"variant {key:8s} min={img12.min():.0f} max={img12.max():.0f} "
              f"mean={img12.mean():.2f} distinct={len(np.unique(img12))} "
              f"fixed_col_std_raw12={mm['fixed_column_std_raw12']:.3f} "
              f"fixed_frac={mm['fixed_variance_fraction']:.3f} "
              f"top_mid_corr={mm['top_mid_column_corr']:.3f}")
        im = make_preview(img12, args.pattern, args.black_level, args.column_fix,
                          args.gamma, 0.2, 99.8).resize((320, 240))
        x = (i % 3) * 320
        y = (i // 3) * 260
        sheet.paste(im, (x, y))
        draw.text((x + 4, y + 242), label, fill="black")
    sheet.save(os.path.join(args.out_dir, args.out_variants))
    print("wrote", os.path.join(args.out_dir, args.out_variants))

    # profile plot
    cm_before = (raw12 / 4.0).mean(axis=0)
    k = np.ones(31) / 31
    base = np.convolve(np.pad(cm_before, (15, 15), mode="edge"), k, mode="valid")
    hp_before = cm_before - base
    cm_after = (raw_fixed_wb + args.black_level).mean(axis=0)
    hp_after = cm_after - np.convolve(np.pad(cm_after, (15, 15), mode="edge"), k, mode="valid")
    W, H = 1280, 560
    plot = Image.new("RGB", (W, H), "white")
    d = ImageDraw.Draw(plot)
    d.text((20, 10), "Column mean raw10 (blue) and 31px smooth baseline (red)", fill="black")
    line_plot(d, cm_before, (40, 35, W - 30, 220), 2.0, 14.0, (0, 0, 210), 1)
    line_plot(d, base, (40, 35, W - 30, 220), 2.0, 14.0, (210, 0, 0), 2)
    d.text((20, 250), "High-pass column profile before fix (red) vs after fix (green), raw10 units",
           fill="black")
    line_plot(d, hp_before, (40, 275, W - 30, 500), -1.5, 1.5, (210, 0, 0), 1)
    line_plot(d, hp_after, (40, 275, W - 30, 500), -1.5, 1.5, (0, 150, 0), 1)
    d.text((20, 525), f"fixed std raw12: {m0['fixed_column_std_raw12']:.3f} -> "
                      f"{fixed_after.std()*4:.3f}; window={args.column_fix} phase columns",
           fill="black")
    plot.save(os.path.join(args.out_dir, args.out_profile))
    print("wrote", os.path.join(args.out_dir, args.out_profile))


if __name__ == "__main__":
    main()
