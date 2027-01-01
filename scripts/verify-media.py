#!/usr/bin/env python3
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Copyright (c) 2026 CorBian Project <apt@corcor.org>. All rights reserved.
"""Post-build gate for CorBian media artifacts (SD xz, eMMC USB zip).

Verifies artifact hashes, raw disk hashes, partition table, filesystem
cleanliness, medium-specific config, and that key binaries/kernel inside the
media byte-match the packages in the APT pool. Exit 1 on any mismatch.
"""
import sys, os, json, hashlib, lzma, zipfile, zlib, struct, subprocess, tempfile, shutil, re, glob

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
POOL = os.path.join(ROOT, "apt/pool/main")
KERNEL = "7.3.10-corevo-xtheadvector-exp"
DEBUGFS = "/usr/sbin/debugfs"
FAILS = []

def fail(m):
    FAILS.append(m); print("FAIL", m)

def sha256_file(path, limit=None):
    h = hashlib.sha256(); n = 0
    with open(path, "rb") as f:
        while True:
            b = f.read(4 * 1024 * 1024)
            if not b: break
            if limit is not None and n + len(b) > limit:
                b = b[:limit - n]
            h.update(b); n += len(b)
            if limit is not None and n >= limit: break
    return h.hexdigest()

def deb_member(pattern, member_suffix):
    for deb in glob.glob(os.path.join(POOL, "**", pattern), recursive=True):
        out = subprocess.run(["dpkg-deb", "--fsys-tarfile", deb], capture_output=True, check=True).stdout
        with open(deb, "rb") as fh: pass
        import io, tarfile
        t = tarfile.open(fileobj=io.BytesIO(out))
        for n in t.getnames():
            if n.lstrip("./") == member_suffix.lstrip("./"):
                return t.extractfile(n).read()
    raise FileNotFoundError(f"{pattern}:{member_suffix}")

def check_partitions(raw):
    with open(raw, "rb") as f:
        mbr = f.read(512)
    if mbr[510:512] != b"\x55\xaa":
        fail("MBR signature missing"); return False
    def part(i):
        e = mbr[446 + 16 * i: 446 + 16 * (i + 1)]
        ptype = e[4]; start, size = struct.unpack_from("<II", e, 8)
        return ptype, start, size
    p1 = part(0); p2 = part(1)
    print("partitions:", p1, p2)
    if p1 != (0x0c, 2048, 524288): fail("partition 1 layout unexpected: %r" % (p1,))
    if p2 != (0x83, 526336, 2621440): fail("partition 2 layout unexpected: %r" % (p2,))
    return True

def debugfs_cat(p2, path):
    r = subprocess.run([DEBUGFS, "-R", f"cat {path}", p2], capture_output=True)
    if r.returncode != 0: fail(f"debugfs cat {path}: rc={r.returncode} {r.stderr[-120:]!r}")
    return r.stdout

def check_media(raw, medium, work, kernel_md5, mailbox_md5, hw_md5, ctrl_md5):
    if not check_partitions(raw): return
    with open(raw, "rb") as f:
        f.seek(2048 * 512); p1 = os.path.join(work, "p1.fat")
        with open(p1, "wb") as o:
            left = 524288 * 512
            while left:
                b = f.read(min(left, 4 * 1024 * 1024))
                if not b: break
                o.write(b); left -= len(b)
        f.seek(526336 * 512); p2 = os.path.join(work, "p2.ext4")
        with open(p2, "wb") as o:
            left = 2621440 * 512
            while left:
                b = f.read(min(left, 4 * 1024 * 1024))
                if not b: break
                o.write(b); left -= len(b)
    try:
        r = subprocess.run(["/usr/sbin/e2fsck", "-fn", p2], capture_output=True, text=True)
        if r.returncode != 0: fail(f"e2fsck p2 rc={r.returncode}: {r.stdout[-200:]}")
        else: print("OK e2fsck p2 clean")
        mp = debugfs_cat(p2, "/usr/bin/corbian-mailbox-ping")
        if hashlib.md5(mp).hexdigest() != mailbox_md5: fail("p2 mailbox-ping md5 != package")
        hw = debugfs_cat(p2, "/usr/bin/corbian-hw-smoke.sh")
        if hashlib.md5(hw).hexdigest() != hw_md5: fail("p2 hw-smoke md5 != package")
        ctrl = debugfs_cat(p2, "/usr/sbin/c906l-ctrl")
        if hashlib.md5(ctrl).hexdigest() != ctrl_md5: fail("p2 c906l-ctrl md5 != package")
        if b"/run/corbian-c906l/c906l.lock" not in ctrl: fail("p2 c906l-ctrl lock path wrong")
        doc = debugfs_cat(p2, "/usr/bin/corbian-doctor")
        if b"armbianEnv" in doc or b"corbian.env" not in doc: fail("p2 doctor not fixed")
        shadow = debugfs_cat(p2, "/etc/shadow").decode("utf-8", "replace")
        rl = [l for l in shadow.splitlines() if l.startswith("root:")]
        if not rl or not re.match(r"^root:\$[a-z0-9]+\$", rl[0]): fail("p2 shadow root has no valid hash")
        else: print("OK p2 shadow root hash, tools, doctor, c906l")
        med = debugfs_cat(p2, "/etc/corbian/image-medium").decode("utf-8", "replace")
        if f"medium={medium}" not in med: fail(f"p2 image-medium not {medium}: {med[:60]!r}")
        root_uuid = "c0b1a001-0000-4000-8000-000000000001" if medium == "sd" else "c0b1a002-0000-4000-8000-000000000002"
        fstab = debugfs_cat(p2, "/etc/fstab").decode("utf-8", "replace")
        if f"UUID={root_uuid} / ext4" not in fstab: fail("p2 fstab root wrong")
        # FAT (p1) checks: kernel, bootloader files, boot config
        envp = os.path.join(work, "fat-corbian.env")
        r = subprocess.run(["mcopy", "-i", p1, "::/corbian.env", envp], capture_output=True, text=True)
        if r.returncode != 0: fail("p1 mcopy corbian.env failed: " + r.stderr[-120:])
        else:
            fat_env = open(envp).read()
            if f"rootdev=UUID={root_uuid}" not in fat_env: fail("p1 corbian.env rootdev wrong")
            if "overlays=" not in fat_env or "corbian-c906l" not in fat_env: fail("p1 corbian.env overlays missing c906l")
            if "extraargs=cma=192M" not in fat_env: fail("p1 corbian.env extraargs wrong")
        fatimg = os.path.join(work, "fat-Image")
        r = subprocess.run(["mcopy", "-i", p1, "::/Image", fatimg], capture_output=True, text=True)
        if r.returncode != 0: fail("p1 mcopy Image failed")
        elif hashlib.md5(open(fatimg, "rb").read()).hexdigest() != kernel_md5: fail("p1 FAT Image md5 != package")
        else: print("OK p1 FAT Image + corbian.env match")
        r = subprocess.run(["mdir", "-b", "-i", p1, "::/"], capture_output=True, text=True)
        for need in ("::/boot.scr", "::/boot.cmd", "::/uInitrd", "::/fip.bin", "::/dtb"):
            if need not in r.stdout: fail(f"p1 missing {need}")
        if not FAILS: print(f"OK media {medium} content verified")
    finally:
        for x in (p1, p2):
            try: os.remove(x)
            except OSError: pass

def main():
    adir = sys.argv[1]
    man_path = glob.glob(os.path.join(adir, "*build-manifest.json"))[0]
    man = json.load(open(man_path))
    print("manifest:", man.get("build_label"))
    kernel_md5 = hashlib.md5(deb_member("corbian-linux-image-*.deb", f"boot/corbian/{KERNEL}/Image")).hexdigest()
    mailbox_md5 = hashlib.md5(deb_member("corbian-platform_*.deb", "usr/bin/corbian-mailbox-ping")).hexdigest()
    hw_md5 = hashlib.md5(deb_member("corbian-platform_*.deb", "usr/bin/corbian-hw-smoke.sh")).hexdigest()
    ctrl_md5 = hashlib.md5(deb_member("corbian-c906l_*.deb", "usr/sbin/c906l-ctrl")).hexdigest()
    for key in ("rootfs_tar_sha256", "artifacts"):
        if key not in man: fail("manifest missing " + key)
    rsha = sha256_file(os.path.join(adir, "ROOTFS.tar"))
    if rsha != man.get("rootfs_tar_sha256"): fail(f"ROOTFS.tar sha {rsha[:16]} != manifest {man.get('rootfs_tar_sha256','')[:16]}")
    else: print("OK ROOTFS.tar sha")
    work = tempfile.mkdtemp(prefix="verify-media-")
    try:
        for name, meta in man["artifacts"].items():
            path = os.path.join(adir, name)
            if not os.path.exists(path): fail("artifact missing: " + name); continue
            if os.path.getsize(path) != meta["size"]: fail(f"{name} size {os.path.getsize(path)} != {meta['size']}")
            h = sha256_file(path)
            if h != meta["sha256"]: fail(f"{name} sha {h[:16]} != {meta['sha256'][:16]}")
            else: print(f"OK {name} sha256+size")
            if name.endswith(".img.xz"):
                raw = os.path.join(work, "sd.raw")
                hh = hashlib.sha256()
                with lzma.open(path, "rb") as fi, open(raw, "wb") as fo:
                    while True:
                        b = fi.read(4 * 1024 * 1024)
                        if not b: break
                        hh.update(b); fo.write(b)
                if hh.hexdigest() != meta["raw_sha256"]: fail("SD raw sha != manifest")
                if os.path.getsize(raw) != meta["raw_size"]: fail("SD raw size != manifest")
                else: print("OK SD raw sha256+size")
                check_media(raw, "sd", work, kernel_md5, mailbox_md5, hw_md5, ctrl_md5)
                os.remove(raw)
            elif name.endswith("-usb.zip"):
                cimg = os.path.join(work, "armbian.emmc")
                with zipfile.ZipFile(path) as z:
                    with z.open("armbian.emmc") as fi, open(cimg, "wb") as fo:
                        shutil.copyfileobj(fi, fo, 4 * 1024 * 1024)
                raw = os.path.join(work, "emmc.raw")
                hh = hashlib.sha256(); total = 0; badcrc = 0
                with open(cimg, "rb") as fi, open(raw, "wb") as fo:
                    hdr = fi.read(64)
                    if hdr[:4] != b"CIMG": fail("CIMG magic bad")
                    ver, hsz, n, payload = struct.unpack_from("<4I", hdr, 4)
                    for i in range(n):
                        ch = fi.read(64)
                        csize = struct.unpack_from("<I", ch, 4)[0]
                        hcrc = struct.unpack_from("<I", ch, 16)[0]
                        data = fi.read(csize)
                        if (zlib.crc32(data) & 0xffffffff) != hcrc: badcrc += 1
                        hh.update(data); total += len(data); fo.write(data)
                if badcrc: fail(f"CIMG chunk CRC errors: {badcrc}")
                if hh.hexdigest() != meta["raw_sha256"]: fail("eMMC raw sha != manifest")
                if total != meta["raw_size"]: fail(f"eMMC raw size {total} != {meta['raw_size']}")
                if hh.hexdigest() == meta["raw_sha256"] and total == meta["raw_size"] and not badcrc:
                    print("OK eMMC CIMG chunks + raw sha256+size")
                check_media(raw, "emmc", work, kernel_md5, mailbox_md5, hw_md5, ctrl_md5)
                os.remove(raw); os.remove(cimg)
    finally:
        shutil.rmtree(work, ignore_errors=True)
    print("RESULT", "PASS" if not FAILS else "FAIL (%d)" % len(FAILS))
    sys.exit(0 if not FAILS else 1)

if __name__ == "__main__":
    main()
