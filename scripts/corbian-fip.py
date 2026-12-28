#!/usr/bin/env python3
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
"""Build and verify CorBian Sophgo/CVITEK FIP images with C906L BLCP_2ND.

Container layout (derived from the Qualcomm/Sophgo CVBL01/CVLD02 boot image
headers):
  param1 (4096 bytes, fields fixed offsets, CVBL01 magic)
  optional BLCP1 + BL2 data (BLCP1 size 0 in the pinned templates)
  param2 (4096 bytes, CVLD02 magic)
  DDR_PARAM (optional), BLCP_2ND, MONITOR (OpenSBI), LOADER_2ND (U-Boot)

Each image CRC is binascii.crc_hqx(data, 0) as little-endian u16 followed by
0xFE 0xCA. This script only injects BLCP_2ND into an existing template and
recomputes the affected header fields/checksums; it does not modify BL2,
OpenSBI or U-Boot.
"""
import argparse
import binascii
import hashlib
import json
import lzma
import struct
import sys
from pathlib import Path

PARAM1_SIZE = 4096
PARAM2_SIZE = 4096
ALIGN = 512
CVBL01 = b"CVBL01\n\x00"
CVLD02 = b"CVLD02\n\x00"


def u32(data, off):
    return struct.unpack_from("<I", data, off)[0]


def p32(data, off, value):
    struct.pack_into("<I", data, off, value & 0xFFFFFFFF)


def image_crc(data):
    crc = binascii.crc_hqx(data, 0)
    return struct.pack("<H", crc) + b"\xfe\xca"


def pad(data, align=ALIGN):
    return data + b"\x00" * (-len(data) % align)


def parse(data, strict=True):
    if len(data) < PARAM1_SIZE + PARAM2_SIZE:
        raise ValueError("FIP too small")
    if data[:8] != CVBL01:
        raise ValueError("bad param1 magic")
    if u32(data, 12) != int.from_bytes(image_crc(data[16:0x800]), "little"):
        raise ValueError("param1 checksum mismatch")
    blcp1_size = u32(data, 196)
    bl2_size = u32(data, 216)
    if blcp1_size != 0:
        raise ValueError("BLCP1 is not expected in template FIP")
    bl2_off = PARAM1_SIZE
    param2_off = u32(data, 224)
    if param2_off != bl2_off + bl2_size:
        raise ValueError("unexpected param2 offset")
    p2 = data[param2_off:param2_off + PARAM2_SIZE]
    if len(p2) != PARAM2_SIZE or p2[:8] != CVLD02:
        raise ValueError("bad param2 header")
    if u32(p2, 8) != int.from_bytes(image_crc(p2[12:]), "little"):
        raise ValueError("param2 checksum mismatch")
    ddr_size = u32(p2, 24)
    if ddr_size:
        raise ValueError("DDR_PARAM is not supported by this tool")
    blcp2_size = u32(p2, 40)
    blcp2_off = u32(p2, 36)
    blcp2_run = u32(p2, 44)
    mon_size = u32(p2, 56)
    mon_off = u32(p2, 52)
    loader_off = u32(p2, 68)
    if blcp2_size:
        if blcp2_off != param2_off + PARAM2_SIZE:
            raise ValueError("BLCP2 offset mismatch")
        if u32(p2, 32) != int.from_bytes(image_crc(data[blcp2_off:blcp2_off + blcp2_size]), "little"):
            raise ValueError("BLCP2 checksum mismatch")
        expect_mon = blcp2_off + blcp2_size
    else:
        if blcp2_off != 0 or blcp2_run != 0:
            raise ValueError("unexpected empty BLCP2 fields")
        expect_mon = param2_off + PARAM2_SIZE
    if mon_off != expect_mon or mon_off + mon_size != loader_off:
        raise ValueError("MONITOR placement mismatch")
    if u32(p2, 48) != int.from_bytes(image_crc(data[mon_off:mon_off + mon_size]), "little"):
        raise ValueError("MONITOR checksum mismatch")
    if loader_off < mon_off + mon_size or loader_off % ALIGN:
        raise ValueError("LOADER placement mismatch")
    tail = data[loader_off:]
    if len(tail) < 32 or tail[4:8] != b"B3MA":
        raise ValueError("LOADER_2ND is not an LZMA image")
    if u32(tail, 12) != len(tail):
        raise ValueError("LOADER_2ND size mismatch")
    if tail[8:12] != image_crc(tail[12:]):
        raise ValueError("LOADER_2ND checksum mismatch")
    if struct.unpack_from("<Q", tail, 16)[0] != 0x80200000:
        raise ValueError("LOADER_2ND run address mismatch")
    try:
        uboot = lzma.LZMADecompressor().decompress(tail[32:], max_length=0x200000)
    except lzma.LZMAError as exc:
        raise ValueError("U-Boot LZMA decode failed: %s" % exc) from exc
    if strict and len(uboot) < 300000:
        raise ValueError("U-Boot image looks truncated")
    info = {
        "size": len(data),
        "sha256": hashlib.sha256(data).hexdigest(),
        "param2_offset": param2_off,
        "bl2_size": bl2_size,
        "blcp2_offset": blcp2_off,
        "blcp2_size": blcp2_size,
        "blcp2_runaddr": "0x%08x" % blcp2_run,
        "monitor_offset": mon_off,
        "monitor_size": mon_size,
        "loader_offset": loader_off,
        "loader_size": len(tail),
        "uboot_raw_size": len(uboot),
        "uboot_sha256": hashlib.sha256(uboot).hexdigest(),
        "bootcmd_cvi_update": b"bootcmd=cvi_update" in uboot,
        "has_emmc_node": b"cv-emmc" in uboot,
        "has_sd_node": b"cv-sd@" in uboot,
    }
    return info


def build(template_path, blcp_path, out_path, runaddr):
    data = bytearray(Path(template_path).read_bytes())
    info = parse(bytes(data))
    if info["blcp2_size"] != 0:
        raise ValueError("template already contains BLCP_2ND")
    blcp = pad(Path(blcp_path).read_bytes())
    if len(blcp) > 0x200000:
        raise ValueError("BLCP_2ND exceeds 2 MiB window")
    param2_off = info["param2_offset"]
    mon_off = info["monitor_offset"]
    loader_off = info["loader_offset"]
    mon_size = info["monitor_size"]
    blcp_off = param2_off + PARAM2_SIZE
    new_mon_off = blcp_off + len(blcp)
    new_loader_off = new_mon_off + mon_size
    if blcp_off % ALIGN or new_mon_off % ALIGN or new_loader_off % ALIGN:
        raise ValueError("placement not aligned")
    out = bytearray()
    out += data[:param2_off + PARAM2_SIZE]
    out += blcp
    out += data[mon_off:mon_off + mon_size]
    out += data[loader_off:]
    # update param2 fields
    p2 = param2_off
    out[p2 + 32:p2 + 36] = image_crc(blcp)
    p32(out, p2 + 36, blcp_off)
    p32(out, p2 + 40, len(blcp))
    p32(out, p2 + 44, runaddr)
    p32(out, p2 + 52, new_mon_off)
    p32(out, p2 + 68, new_loader_off)
    out[p2 + 8:p2 + 12] = image_crc(out[p2 + 12:p2 + PARAM2_SIZE])
    # update param1 checksum
    p32(out, 224, param2_off)
    out[12:16] = image_crc(out[16:0x800])
    result = parse(bytes(out))
    if result["blcp2_size"] != len(blcp) or result["blcp2_runaddr"] != "0x%08x" % runaddr:
        raise ValueError("internal verification failed")
    Path(out_path).write_bytes(out)
    return result


def verify(path, blcp_path, medium):
    data = Path(path).read_bytes()
    info = parse(data)
    blcp = pad(Path(blcp_path).read_bytes())
    if info["blcp2_size"] != len(blcp):
        raise ValueError("BLCP2 size mismatch")
    off = info["blcp2_offset"]
    if data[off:off + len(blcp)] != blcp:
        raise ValueError("BLCP2 content mismatch")
    if info["blcp2_runaddr"] != "0x9fe00000":
        raise ValueError("BLCP2 run address is not 0x9fe00000")
    if medium == "emmc":
        if not info["bootcmd_cvi_update"] or not info["has_emmc_node"]:
            raise ValueError("FIP is not the eMMC bootloader variant")
    elif medium == "sd":
        if info["bootcmd_cvi_update"] or info["has_emmc_node"] or not info["has_sd_node"]:
            raise ValueError("FIP is not the SD bootloader variant")
    else:
        raise ValueError("unknown medium")
    info["medium"] = medium
    return info


def main():
    ap = argparse.ArgumentParser()
    sub = ap.add_subparsers(dest="cmd", required=True)
    pb = sub.add_parser("build")
    pb.add_argument("--template", required=True)
    pb.add_argument("--blcp", required=True)
    pb.add_argument("--runaddr", type=lambda v: int(v, 0), default=0x9FE00000)
    pb.add_argument("--out", required=True)
    pv = sub.add_parser("verify")
    pv.add_argument("--file", required=True)
    pv.add_argument("--blcp", required=True)
    pv.add_argument("--medium", choices=["sd", "emmc"], required=True)
    pa = sub.add_parser("parse")
    pa.add_argument("--file", required=True)
    args = ap.parse_args()
    try:
        if args.cmd == "build":
            info = build(args.template, args.blcp, args.out, args.runaddr)
        elif args.cmd == "verify":
            info = verify(args.file, args.blcp, args.medium)
        else:
            info = parse(Path(args.file).read_bytes())
    except (OSError, ValueError) as exc:
        sys.stderr.write("corbian-fip: %s\n" % exc)
        return 1
    print(json.dumps(info, sort_keys=True))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
