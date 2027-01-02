#!/usr/bin/env python3
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Copyright (c) 2027 CorBian Project <apt@corcor.org>. All rights reserved.
"""Deterministic clean-room assembler for corbian heartbeat-v2 (MCS-51).

Reads the .a51 listing as the single authoritative source. Writes artifacts
only to --out DIR (never modifies the repository). Supports the small
instruction subset used by heartbeat-v2 and enforces the firmware contract:
  - CODE [0,0x1000), reset vector LJMP < 0x1000
  - MOVX data refs only inside STATUS block [0x1600,0x1640)
  - SFR 0xfc/0xfd explicitly written to 0 before the first MOVX
  - no other SFR writes
"""
import argparse
import hashlib
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent
LIMIT, CODE_HI = 0x1800, 0x1000
ST_LO, ST_HI = 0x1600, 0x1640
PROFILE = "corbian/sg2000/8051/heartbeat-v2"
VERSION = 2


def parse_num(tok):
    tok = tok.strip()
    if tok.startswith("#"):
        tok = tok[1:].strip()
    if len(tok) >= 3 and tok[0] == "'" and tok[-1] == "'":
        return ord(tok[1])
    if tok.lower().startswith("0x"):
        return int(tok, 16)
    if tok.lower().endswith("h"):
        return int(tok[:-1], 16)
    if re.fullmatch(r"[0-9]+", tok):
        return int(tok, 10)
    raise SystemExit("bad number: %r" % tok)


def parse_source(path):
    stmts = []
    labels = {}
    pc = 0
    in_text = False
    for lineno, raw in enumerate(path.read_text().splitlines(), 1):
        line = raw.split(";", 1)[0].strip()
        if not line:
            continue
        while True:
            m = re.match(r"^([A-Za-z_][A-Za-z0-9_]*):\s*(.*)$", line)
            if not m:
                break
            name, line = m.group(1), m.group(2).strip()
            if name in labels:
                raise SystemExit("line %d: duplicate label %s" % (lineno, name))
            labels[name] = pc
            if not line:
                break
        if not line:
            continue
        parts = line.split(None, 1)
        mnem = parts[0].upper()
        ops = [x.strip() for x in parts[1].split(",")] if len(parts) > 1 else []
        if mnem == "END":
            break
        if mnem == "ORG":
            if len(ops) != 1:
                raise SystemExit("line %d: ORG operand" % lineno)
            val = parse_num(ops[0])
            if val < pc:
                raise SystemExit("line %d: ORG backwards" % lineno)
            pc = val
            continue
        size = instr_size(mnem, ops, lineno)
        stmts.append((lineno, pc, mnem, ops))
        if not in_text and pc >= 0x10:
            in_text = True
        pc += size
    return stmts, labels


def instr_size(mnem, ops, lineno):
    if mnem in ("LJMP",):
        return 3
    if mnem in ("SJMP", "JNZ", "DJNZ"):
        return 2
    if mnem == "MOV":
        if len(ops) != 2:
            raise SystemExit("line %d: MOV operands" % lineno)
        dst = ops[0].upper()
        if dst == "DPTR":
            return 3
        if dst == "A":
            return 2
        if re.fullmatch(r"R[0-7]", dst):
            return 2
        if dst in ("0FC", "0FCH", "0FDH") or parse_is_direct(ops[0]):
            return 2
        raise SystemExit("line %d: unsupported MOV dest %r" % (lineno, ops[0]))
    if mnem == "MOVX":
        if len(ops) != 2:
            raise SystemExit("line %d: MOVX operands" % lineno)
        if ops[0].upper() in ("@DPTR", "A") and ops[1].upper() in ("A", "@DPTR"):
            return 1
        raise SystemExit("line %d: unsupported MOVX operands" % lineno)
    if mnem in ("CLR", "INC"):
        return 1
    raise SystemExit("line %d: unsupported mnemonic %s" % (lineno, mnem))


def parse_is_direct(tok):
    try:
        v = parse_num(tok)
    except SystemExit:
        return False
    return 0x80 <= v <= 0xFF


def assemble(stmts, labels):
    mem = {}
    data_refs = set()
    dptr = None
    a_known = None
    sfr_zero = 0
    reset_target = None

    def emit(addr, *bs):
        for i, b in enumerate(bs):
            p = addr + i
            if not (0 <= b <= 0xFF):
                raise SystemExit("byte out of range at 0x%04x" % p)
            if p in mem:
                raise SystemExit("overlap at 0x%04x" % p)
            mem[p] = b

    def resolve(lab, lineno):
        if lab not in labels:
            raise SystemExit("line %d: undefined label %s" % (lineno, lab))
        return labels[lab]

    for lineno, pc, mnem, ops in stmts:
        if mnem == "LJMP":
            tgt = resolve(ops[0], lineno)
            emit(pc, 0x02, (tgt >> 8) & 0xFF, tgt & 0xFF)
            if pc == 0:
                reset_target = tgt
        elif mnem == "SJMP":
            tgt = resolve(ops[0], lineno)
            rel = tgt - (pc + 2)
            if not -128 <= rel <= 127:
                raise SystemExit("line %d: SJMP out of range" % lineno)
            emit(pc, 0x80, rel & 0xFF)
        elif mnem == "JNZ":
            tgt = resolve(ops[0], lineno)
            rel = tgt - (pc + 2)
            if not -128 <= rel <= 127:
                raise SystemExit("line %d: JNZ out of range" % lineno)
            emit(pc, 0x70, rel & 0xFF)
        elif mnem == "DJNZ":
            if len(ops) != 2:
                raise SystemExit("line %d: DJNZ operands" % lineno)
            m = re.fullmatch(r"R([0-7])", ops[0].upper())
            if not m:
                raise SystemExit("line %d: DJNZ reg" % lineno)
            tgt = resolve(ops[1], lineno)
            rel = tgt - (pc + 2)
            if not -128 <= rel <= 127:
                raise SystemExit("line %d: DJNZ out of range" % lineno)
            emit(pc, 0xD8 + int(m.group(1)), rel & 0xFF)
        elif mnem == "MOV":
            dst, src = ops[0].upper(), ops[1]
            if dst == "DPTR":
                if not src.strip().startswith("#"):
                    raise SystemExit("line %d: DPTR needs immediate" % lineno)
                val = parse_num(src)
                if not (0 <= val <= 0xFFFF):
                    raise SystemExit("line %d: DPTR immediate" % lineno)
                emit(pc, 0x90, (val >> 8) & 0xFF, val & 0xFF)
                dptr = val
            elif dst == "A":
                if not src.strip().startswith("#"):
                    raise SystemExit("line %d: A needs immediate" % lineno)
                val = parse_num(src) & 0xFF
                emit(pc, 0x74, val)
                a_known = val
            elif re.fullmatch(r"R[0-7]", dst):
                if not src.strip().startswith("#"):
                    raise SystemExit("line %d: Rn needs immediate" % lineno)
                val = parse_num(src) & 0xFF
                emit(pc, 0x78 + int(dst[1]), val)
            elif src.strip().upper() == "A":
                direct = parse_num(ops[0])
                if direct not in (0xFC, 0xFD):
                    raise SystemExit("line %d: forbidden SFR write 0x%02x" % (lineno, direct))
                if a_known != 0:
                    raise SystemExit("line %d: SFR 0x%02x must be written with A=0" % (lineno, direct))
                emit(pc, 0xF5, direct)
                sfr_zero |= (1 << (direct - 0xFC))
            else:
                raise SystemExit("line %d: unsupported MOV" % lineno)
        elif mnem == "MOVX":
            dst, src = ops[0].upper(), ops[1].upper()
            if dptr is None:
                raise SystemExit("line %d: MOVX before MOV DPTR" % lineno)
            if sfr_zero != 3 and not (pc >= labels.get("main", 0) and False):
                if not (0x1600 <= dptr < 0x1640):
                    pass
                raise SystemExit("line %d: MOVX before SFR 0xfc/0xfd zeroed" % lineno)
            if not (ST_LO <= dptr < ST_HI):
                raise SystemExit("line %d: MOVX address 0x%04x outside status block" % (lineno, dptr))
            data_refs.add(dptr)
            if dst == "@DPTR" and src == "A":
                emit(pc, 0xF0)
            elif dst == "A" and src == "@DPTR":
                emit(pc, 0xE0)
                a_known = None
            else:
                raise SystemExit("line %d: MOVX operands" % lineno)
        elif mnem == "CLR":
            if ops[0].upper() != "A":
                raise SystemExit("line %d: only CLR A" % lineno)
            emit(pc, 0xE4)
            a_known = 0
        elif mnem == "INC":
            op = ops[0].upper()
            if op == "A":
                emit(pc, 0x04)
                a_known = None if a_known is None else (a_known + 1) & 0xFF
            elif op == "DPTR":
                emit(pc, 0xA3)
                if dptr is None:
                    raise SystemExit("line %d: INC DPTR before MOV DPTR" % lineno)
                dptr = (dptr + 1) & 0xFFFF
            else:
                raise SystemExit("line %d: unsupported INC %s" % (lineno, op))
        else:
            raise SystemExit("line %d: unexpected %s" % (lineno, mnem))
    return mem, data_refs, reset_target


def ihex(data):
    out = []
    for off in range(0, len(data), 16):
        chunk = data[off:off + 16]
        rec = bytes([len(chunk), (off >> 8) & 0xFF, off & 0xFF, 0]) + chunk
        out.append(":" + rec.hex().upper() + "%02X" % ((-sum(rec)) & 0xFF))
    out.append(":00000001FF")
    return "\n".join(out) + "\n"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--source", default=str(ROOT / "heartbeat-v2.a51"))
    ap.add_argument("--out", help="directory for generated artifacts (repo is never modified)")
    args = ap.parse_args()

    src = pathlib.Path(args.source)
    if not src.is_file():
        raise SystemExit("source not found: %s" % src)
    stmts, labels = parse_source(src)
    mem, data_refs, reset_target = assemble(stmts, labels)
    if not mem:
        raise SystemExit("empty image")
    size = max(mem) + 1
    if size > CODE_HI:
        raise SystemExit("code size outside contract")
    img = bytearray([0] * size)
    for addr, b in mem.items():
        img[addr] = b
    if img[0] != 0x02:
        raise SystemExit("reset vector not LJMP")
    tgt = (img[1] << 8) | img[2]
    if tgt >= CODE_HI or reset_target != tgt:
        raise SystemExit("reset target out of CODE")
    expected_refs = set(range(ST_LO, ST_HI))  # populated check below is per actual use
    if not data_refs or not all(ST_LO <= d < ST_HI for d in data_refs):
        raise SystemExit("data ref outside status block")

    sha = hashlib.sha256(bytes(img)).hexdigest()
    hextext = ihex(bytes(img))
    manifest = {
        "profile": PROFILE,
        "source": src.name,
        "file": "heartbeat-v2.bin",
        "version": VERSION,
        "size": size,
        "sha256": sha,
        "code_limit": CODE_HI,
        "image_limit": LIMIT,
        "status_block": [ST_LO, ST_HI],
        "layout": {
            "magic": "0x1600 u32 \"CB51\"",
            "version": "0x1604 u32 LE (2)",
            "host_bootkey": "0x1608 u32 LE",
            "bootkey_echo": "0x160C u32 LE",
            "counter": "0x1610 u32 LE",
            "seq": "0x1614 u32 LE seqlock",
            "state": "0x1618 u16 LE (1=running)",
        },
        "sfr_contract": {"xdata_extension_sfr": ["0xfc", "0xfd"], "value": 0},
        "data_refs": sorted(data_refs),
        "symbols": {k: v for k, v in sorted(labels.items())},
        "fields": {
            "0x1600": "FW_MAGIC CB51",
            "0x1604": "FW_VERSION=2",
            "0x1608": "HOST_BOOTKEY (host->FW)",
            "0x160C": "FW_BOOTKEY_ECHO",
            "0x1610": "FW_COUNTER u32 LE",
            "0x1614": "FW_SEQ u32 LE",
            "0x1618": "FW_STATE u16 LE",
        },
    }
    manifest_text = json.dumps(manifest, indent=2) + "\n"
    hdr = [
        "/* SPDX-License-Identifier: LicenseRef-CPUL-1.1 (kernel copy: GPL-2.0-only) */",
        "#ifndef CORBIAN_8051_PINNED_FW_H",
        "#define CORBIAN_8051_PINNED_FW_H",
        '#define C8051_PINNED_PROFILE "%s"' % PROFILE,
        "#define C8051_PINNED_VERSION %d" % VERSION,
        "#define C8051_PINNED_SIZE %d" % size,
        '#define C8051_PINNED_SHA256 "%s"' % sha,
        "static const unsigned char c8051_pinned_image[C8051_PINNED_SIZE] = {",
    ]
    for off in range(0, size, 12):
        hdr.append("  " + " ".join("0x%02x," % b for b in img[off:off + 12]))
    hdr += ["};", "#endif", ""]
    htext = "\n".join(hdr)

    print("size=%d sha256=%s" % (size, sha))
    print("code_end=0x%04x reset_target=0x%04x data_refs=%s" %
          (size, tgt, ",".join("0x%04x" % d for d in sorted(data_refs))))

    if args.out:
        out = pathlib.Path(args.out)
        out.mkdir(parents=True, exist_ok=True)
        (out / "heartbeat-v2.bin").write_bytes(bytes(img))
        (out / "heartbeat-v2.hex").write_text(hextext)
        (out / "heartbeat-v2.manifest.json").write_text(manifest_text)
        (out / "heartbeat_v2_blob.h").write_text(htext)
        (out / "pinned_fw.h").write_text(htext)
        sums = []
        for name in ("heartbeat-v2.bin", "heartbeat-v2.hex",
                     "heartbeat-v2.manifest.json", "heartbeat_v2_blob.h", "pinned_fw.h"):
            sums.append(hashlib.sha256((out / name).read_bytes()).hexdigest() + "  " + name)
        (out / "SHA256SUMS").write_text("\n".join(sums) + "\n")


if __name__ == "__main__":
    main()
