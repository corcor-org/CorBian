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
import mmap
import os
import struct
import sys
from pathlib import Path

MAGIC = b"CIMG"
VERSION = 1
HEADER_SIZE = 64
CHUNK_DATA = 16 * 1024 * 1024
LABEL_SIZE = 32
U32_MAX = 0xFFFFFFFF
BLOCK_ALIGN = 4096


def _iter_direct(path, size):
    """Yield the file content via O_DIRECT, bypassing the page cache."""
    fd = os.open(path, os.O_RDONLY | os.O_DIRECT)
    buf = mmap.mmap(-1, CHUNK_DATA)
    view = memoryview(buf)
    try:
        off = 0
        while off < size:
            want = min(CHUNK_DATA, size - off)
            req = min(CHUNK_DATA, ((want + BLOCK_ALIGN - 1) // BLOCK_ALIGN) * BLOCK_ALIGN)
            got = 0
            while got < want:
                n = os.readv(fd, [view[got:req]])
                if n <= 0:
                    raise ValueError("unexpected end of file in %s" % path)
                got += n
            yield buf[:want]
            off += want
    finally:
        view.release()
        buf.close()
        os.close(fd)


def _fsync_path(path):
    """Flush buffered writes before O_DIRECT reads see final data."""
    try:
        fd = os.open(path, os.O_RDONLY)
    except OSError:
        return
    try:
        os.fsync(fd)
    except OSError:
        pass
    finally:
        os.close(fd)


class _DirectWriter:
    """Write a file through O_DIRECT in aligned blocks, then truncate."""

    def __init__(self, path, block=4 * 1024 * 1024):
        self.path = str(path)
        self.block = block
        self.size = 0
        self.pos = 0
        self.direct = False
        self.buf = None
        self.view = None
        try:
            self.fd = os.open(self.path, os.O_WRONLY | os.O_CREAT | os.O_TRUNC | os.O_DIRECT, 0o644)
            self.buf = mmap.mmap(-1, block)
            self.view = memoryview(self.buf)
            self.direct = True
        except OSError:
            self.fd = open(self.path, "wb")

    def _flush_block(self, length):
        written = 0
        while written < length:
            written += os.write(self.fd, self.view[written:length])
        self.pos = 0

    def write(self, data):
        self.size += len(data)
        if not self.direct:
            self.fd.write(data)
            return
        mv = memoryview(data)
        off = 0
        while off < len(mv):
            take = min(len(mv) - off, self.block - self.pos)
            self.view[self.pos:self.pos + take] = mv[off:off + take]
            self.pos += take
            off += take
            if self.pos == self.block:
                self._flush_block(self.block)

    def close(self):
        if self.direct:
            if self.pos:
                plen = ((self.pos + BLOCK_ALIGN - 1) // BLOCK_ALIGN) * BLOCK_ALIGN
                self.view[self.pos:plen] = b"\x00" * (plen - self.pos)
                self._flush_block(plen)
            os.ftruncate(self.fd, self.size)
            os.fsync(self.fd)
            self.view.release()
            self.buf.close()
            os.close(self.fd)
        else:
            self.fd.flush()
            os.fsync(self.fd.fileno())
            self.fd.close()


def _iter_file(path, chunk=CHUNK_DATA):
    """Yield file content without trusting cached pages.

    The build host has shown sporadic single-byte page-cache corruption.
    Read via O_DIRECT where supported; otherwise evict cached pages first.
    """
    _fsync_path(path)
    size = os.path.getsize(path)
    if size > 0:
        it = _iter_direct(path, size)
        try:
            first = next(it)
        except StopIteration:
            return
        except OSError:
            pass
        else:
            yield first
            yield from it
            return
    fd = os.open(path, os.O_RDONLY)
    try:
        os.posix_fadvise(fd, 0, 0, os.POSIX_FADV_DONTNEED)
    except OSError:
        pass
    finally:
        os.close(fd)
    with open(path, "rb") as f:
        while True:
            data = f.read(chunk)
            if not data:
                break
            yield data


class _Reader:
    """Streaming reader over _iter_file with read()/tell()."""

    def __init__(self, path):
        self._it = _iter_file(path)
        self._buf = b""
        self._pos = 0
        self._offset = 0

    def __enter__(self):
        return self

    def __exit__(self, *exc):
        return False

    def read(self, n):
        if self._pos >= len(self._buf):
            try:
                self._buf = next(self._it)
                self._pos = 0
            except StopIteration:
                self._buf = b""
                self._pos = 0
                return b""
        avail = len(self._buf) - self._pos
        if avail >= n:
            out = self._buf[self._pos:self._pos + n]
            self._pos += len(out)
            self._offset += len(out)
            return out
        parts = [self._buf[self._pos:]]
        have = avail
        while have < n:
            try:
                c = next(self._it)
            except StopIteration:
                break
            parts.append(c)
            have += len(c)
        joined = b"".join(parts)
        out = joined[:n]
        self._buf = joined[len(out):]
        self._pos = 0
        self._offset += len(out)
        return out

    def tell(self):
        return self._offset


def _sha256_file(path):
    h = hashlib.sha256()
    for data in _iter_file(path):
        h.update(data)
    return h.hexdigest()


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
    for _attempt in range(3):
        image_hash = hashlib.sha256()
        cimg_hash = hashlib.sha256(header)
        fout = _DirectWriter(dst_path)
        try:
            fout.write(header)
            index = 0
            for data in _iter_file(src):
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
        finally:
            fout.close()
        expected = cimg_hash.hexdigest()
        # Verify the written file through O_DIRECT: a flaky page cache can
        # otherwise return flipped bytes from freshly written cached pages.
        if _sha256_file(dst_path) == expected:
            return {
                "input": str(src_path),
                "output": str(dst_path),
                "image_size": size,
                "image_sha256": image_hash.hexdigest(),
                "chunk_count": chunks,
                "cimg_size": HEADER_SIZE + payload_size,
                "cimg_sha256": expected,
                "label": label,
                "offset": offset,
                "part_size": part_size,
            }
    raise ValueError("output verification failed after 3 attempts (page-cache corruption?)")


def verify(path, raw_out=None, expected_label=None):
    image_hash = hashlib.sha256()
    cimg_hash = hashlib.sha256()
    chunks_info = []
    total_image = 0
    part_size_declared = None
    base_off = 0
    out = None
    fsize = Path(path).stat().st_size
    with _Reader(path) as f:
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
            out = _DirectWriter(raw_out)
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
    ph = sub.add_parser("hash")
    ph.add_argument("--file", required=True)
    args = ap.parse_args()
    if args.cmd == "hash":
        try:
            print(_sha256_file(args.file))
        except (OSError, ValueError) as exc:
            sys.stderr.write("corbian-cimg: %s\n" % exc)
            return 1
        return 0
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
