#!/usr/bin/env python3
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
"""Create and verify Sophgo/CVITEK CIMG containers for eMMC/USB flashing.

CIMG layout (32-bit variant used by the vendor bootloader):
  global header (64 bytes): magic "CIMG", version 1, chunk header size 64,
    chunk count, payload size (file size - 64), NUL-padded label (32 bytes).
  chunk header (64 bytes): type (1=check CRC), data size, destination byte
    offset, min(partition size, bytes through this chunk), zlib CRC32, zero.
  chunk data: every chunk except the last is exactly 16 MiB; the reader uses a
    fixed stride and does not parse chunk headers to seek.
  Chunk destination offsets must be 512-byte aligned; payload/offset/partition
    fields are 32-bit.
"""
import argparse
import binascii
import hashlib
import json
import struct
import sys
from pathlib import Path

MAGIC = b"CIMG"
VERSION = 1
HEADER_SIZE = 64
CHUNK_DATA = 16 * 1024 * 1024
LABEL_SIZE = 32
U32_MAX = 0xFFFFFFFF


def pack(src_path, dst_path, offset, label, part_size=None):
    src = Path(src_path)
    size = src.stat().st_size
    if size == 0:
        raise ValueError("input image is empty")
    if part_size is None:
        part_size = size
    if part_size < size:
        raise ValueError("partition size smaller than image")
    if offset < 0 or offset % 512:
        raise ValueError("destination offset must be non-negative and 512-byte aligned")
    if offset + size > U32_MAX:
        raise ValueError("image exceeds 32-bit target offset range")
    if part_size > U32_MAX:
        raise ValueError("partition size exceeds 32-bit field")
    chunks = (size + CHUNK_DATA - 1) // CHUNK_DATA
    payload_size = size + chunks * HEADER_SIZE
    if payload_size > U32_MAX:
        raise ValueError("payload size exceeds 32-bit field")
    encoded = label.encode("ascii")
    if len(encoded) >= LABEL_SIZE:
        raise ValueError("label too long")
    header = struct.pack("<4sIIII", MAGIC, VERSION, HEADER_SIZE, chunks, payload_size)
    header += encoded.ljust(LABEL_SIZE, b"\x00")
    header = header.ljust(HEADER_SIZE, b"\x00")
    image_hash = hashlib.sha256()
    cimg_hash = hashlib.sha256(header)
    with src.open("rb") as fin, Path(dst_path).open("wb") as fout:
        fout.write(header)
        index = 0
        while True:
            data = fin.read(CHUNK_DATA)
            if not data:
                break
            image_hash.update(data)
            crc32 = binascii.crc32(data) & U32_MAX
            dest = offset + index * CHUNK_DATA
            psize = min(part_size, (index + 1) * CHUNK_DATA)
            ch = struct.pack("<IIIII", 1, len(data), dest, psize, crc32).ljust(HEADER_SIZE, b"\x00")
            fout.write(ch)
            fout.write(data)
            cimg_hash.update(ch)
            cimg_hash.update(data)
            index += 1
        if index != chunks:
            raise ValueError("input size changed while reading")
    return {
        "input": str(src_path),
        "output": str(dst_path),
        "image_size": size,
        "image_sha256": image_hash.hexdigest(),
        "chunk_count": chunks,
        "cimg_size": HEADER_SIZE + payload_size,
        "cimg_sha256": cimg_hash.hexdigest(),
        "label": label,
        "offset": offset,
        "part_size": part_size,
    }


def verify(path, raw_out=None, expected_label=None):
    image_hash = hashlib.sha256()
    cimg_hash = hashlib.sha256()
    chunks_info = []
    total_image = 0
    part_size_declared = None
    base_off = 0
    out = None
    fsize = Path(path).stat().st_size
    with Path(path).open("rb") as f:
        header = f.read(HEADER_SIZE)
        if len(header) < HEADER_SIZE:
            raise ValueError("CIMG too small")
        magic, version, hsz, count, payload = struct.unpack_from("<4sIIII", header, 0)
        if magic != MAGIC or version != VERSION or hsz != HEADER_SIZE:
            raise ValueError("bad global header")
        label = header[20:20 + LABEL_SIZE].split(b"\x00", 1)[0].decode("ascii", "strict")
        if header[20 + LABEL_SIZE:HEADER_SIZE] != b"\x00" * (HEADER_SIZE - 20 - LABEL_SIZE):
            raise ValueError("global header reserved bytes not zero")
        if payload != fsize - HEADER_SIZE:
            raise ValueError("payload size mismatch")
        if count < 1:
            raise ValueError("empty chunk count")
        if expected_label is not None and label != expected_label:
            raise ValueError("unexpected label %r" % label)
        cimg_hash.update(header)
        remaining = payload
        if raw_out is not None:
            out = Path(raw_out).open("wb")
        try:
            for i in range(count):
                if remaining < HEADER_SIZE:
                    raise ValueError("truncated chunk header")
                ch = f.read(HEADER_SIZE)
                if len(ch) != HEADER_SIZE:
                    raise ValueError("truncated chunk header")
                cimg_hash.update(ch)
                ctype, csize, doff, psize, crc = struct.unpack_from("<IIIII", ch, 0)
                if ch[20:] != b"\x00" * (HEADER_SIZE - 20):
                    raise ValueError("chunk header reserved bytes not zero")
                if ctype != 1:
                    raise ValueError("chunk %d is not CRC-checked" % i)
                if csize == 0 or (i < count - 1 and csize != CHUNK_DATA):
                    raise ValueError("chunk %d has invalid data size %d" % (i, csize))
                if doff % 512:
                    raise ValueError("chunk %d destination not 512-byte aligned" % i)
                if i == 0:
                    base_off = doff
                elif doff != base_off + i * CHUNK_DATA:
                    raise ValueError("chunk %d destination offset mismatch" % i)
                if psize > U32_MAX:
                    raise ValueError("chunk %d part size out of range" % i)
                if i == count - 1:
                    part_size_declared = psize
                remaining -= HEADER_SIZE
                if remaining < csize:
                    raise ValueError("truncated chunk data")
                crc_calc = 0
                left = csize
                chunk_hash = hashlib.sha256()
                while left > 0:
                    buf = f.read(min(left, 1024 * 1024))
                    if not buf:
                        raise ValueError("truncated chunk data")
                    crc_calc = binascii.crc32(buf, crc_calc)
                    image_hash.update(buf)
                    chunk_hash.update(buf)
                    if out is not None:
                        out.write(buf)
                    left -= len(buf)
                    remaining -= len(buf)
                crc_calc &= U32_MAX
                if crc_calc != crc:
                    raise ValueError("chunk %d CRC mismatch" % i)
                total_image += csize
                chunks_info.append({"index": i, "size": csize, "offset": doff,
                                    "part_size": psize, "crc32": "%08x" % crc,
                                    "sha256": chunk_hash.hexdigest()})
                if f.tell() > fsize:
                    raise ValueError("trailing data or chunk size mismatch")
            if remaining != 0 or f.tell() != fsize:
                raise ValueError("trailing data or chunk size mismatch")
        finally:
            if out is not None:
                out.close()
            if raw_out is not None:
                pass
    if part_size_declared is None:
        raise ValueError("no chunks")
    for c in chunks_info:
        expect = min(part_size_declared, (c["index"] + 1) * CHUNK_DATA)
        if c["part_size"] != expect:
            raise ValueError("chunk %d part_size mismatch" % c["index"])
    result = {
        "file": str(path),
        "size": fsize,
        "sha256": cimg_hash.hexdigest(),
        "label": label,
        "chunk_count": count,
        "payload_size": payload,
        "data_offset": base_off,
        "image_size": total_image,
        "image_sha256": image_hash.hexdigest(),
        "part_size": part_size_declared,
        "chunks": chunks_info,
    }
    if raw_out is not None:
        result["extracted"] = str(raw_out)
        result["extracted_sha256"] = image_hash.hexdigest()
        result["extracted_size"] = total_image
    return result

def main():
    ap = argparse.ArgumentParser()
    sub = ap.add_subparsers(dest="cmd", required=True)
    pp = sub.add_parser("pack")
    pp.add_argument("--input", required=True)
    pp.add_argument("--output", required=True)
    pp.add_argument("--label", default="ROOTFS")
    pp.add_argument("--offset", type=lambda v: int(v, 0), default=0)
    pp.add_argument("--part-size", type=lambda v: int(v, 0), default=None)
    pv = sub.add_parser("verify")
    pv.add_argument("--file", required=True)
    pv.add_argument("--label", default=None)
    pv.add_argument("--raw-out", default=None)
    args = ap.parse_args()
    try:
        if args.cmd == "pack":
            info = pack(args.input, args.output, args.offset, args.label, args.part_size)
        else:
            info = verify(args.file, args.raw_out, args.label)
    except (OSError, ValueError) as exc:
        sys.stderr.write("corbian-cimg: %s\n" % exc)
        return 1
    print(json.dumps(info, sort_keys=True))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
