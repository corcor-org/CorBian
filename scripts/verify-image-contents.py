#!/usr/bin/env python3
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Copyright (c) 2026 CorBian Project <apt@corcor.org>. All rights reserved.
# Full gate: every file listed by dpkg for installed corbian packages must exist
# in the rootfs tar, plus fixed content/version checks. Exit 1 on any failure.
import sys, tarfile, subprocess, tempfile, os, re
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
tar = sys.argv[1]
pool = root + "/apt/pool/main"
ok = True
def fail(msg):
    global ok; ok = False; print("FAIL", msg)
t = tarfile.open(tar)
members = {m.name.lstrip("./"): m for m in t.getnames()[:-1]} if False else None
names = set()
for n in t.getnames():
    names.add(n.lstrip("./"))
def member(rel):
    return t.extractfile("./" + rel).read() if ("./" + rel) in t.getnames() else None
# 1. Read installed corbian package versions from status
status = t.extractfile("./var/lib/dpkg/status").read().decode("utf-8", "replace")
versions = {}
for block in status.split("\n\n"):
    m = re.search(r"^Package: (corbian-[^\n]+)", block, re.M)
    if m and "\nStatus: install ok installed" in block:
        v = re.search(r"^Version: (\S+)", block, re.M)
        if v: versions[m.group(1)] = v.group(1)
print("installed:", versions)
# 2. For each installed corbian package, find matching deb and compare file list + md5
for pkg, ver in sorted(versions.items()):
    cands = []
    for dirpath, _, files in os.walk(pool):
        for f in files:
            if f.startswith(pkg + "_" + ver + "_") and f.endswith(".deb"):
                cands.append(os.path.join(dirpath, f))
    if not cands:
        fail(f"{pkg} {ver}: no deb in apt pool"); continue
    deb = cands[0]
    out = subprocess.check_output(["dpkg-deb", "-c", deb], text=True)
    missing = []; badmd5 = []
    for line in out.splitlines():
        parts = line.split()
        if not parts: continue
        path = parts[-1].lstrip("./")
        if path.endswith("/") or not path: continue
        if "/" not in path: continue
        alt = path
        for pre in ("lib/","bin/","sbin/"):
            if path.startswith(pre): alt = "usr/" + path
        if path not in names and alt not in names:
            missing.append(path)
    if missing:
        fail(f"{pkg} {ver}: files in deb missing from rootfs: {missing[:10]}")
    print(f"OK {pkg} {ver}: deb file list present in rootfs")
# 3. Content checks
def check(rel, cond, desc):
    if not cond: fail(f"{rel}: {desc}")
d = member("usr/bin/corbian-doctor")
if d is None: fail("corbian-doctor missing")
else:
    if b"armbianEnv" in d: fail("doctor still references armbianEnv")
    if b"corbian.env" not in d: fail("doctor missing corbian.env")
    print("OK doctor uses corbian.env only")
ctrl = member("usr/sbin/c906l-ctrl")
if ctrl is None or b"/run/corbian-c906l/c906l.lock" not in ctrl:
    fail("c906l-ctrl lock path not /run/corbian-c906l/c906l.lock")
else:
    print("OK c906l-ctrl lock path")
for tool in ("usr/bin/corbian-mailbox-ping", "usr/bin/corbian-hw-smoke.sh"):
    m = member(tool)
    if m is None or len(m) == 0: fail(tool + " missing/empty in rootfs")
    else: print("OK", tool, len(m), "bytes")
sh = member("etc/shadow")
if sh:
    rootline = [l for l in sh.decode().splitlines() if l.startswith("root:")]
    if not rootline or not re.match(r"^root:\$[a-z0-9]+\$", rootline[0]):
        fail("etc/shadow root has no valid hash: " + (rootline[0][:30] if rootline else "none"))
    else: print("OK etc/shadow root hash present")
else: fail("etc/shadow missing")
print("image-medium marker: assigned per medium by build-media (expected absent in ROOTFS)")
# 4. md5 content check for all files tracked by corbian packages
import hashlib
for n in [x for x in t.getnames() if x.lstrip("./").startswith("var/lib/dpkg/info/corbian-") and x.endswith(".md5sums")]:
    content = t.extractfile(n).read().decode("utf-8", "replace")
    for line in content.splitlines():
        parts = line.split(None, 1)
        if len(parts) != 2: continue
        md5, rel = parts
        rel = rel.lstrip("./")
        if rel.startswith(("lib/", "bin/", "sbin/")) and rel not in names and ("usr/" + rel) in names:
            rel = "usr/" + rel
        m = member(rel)
        if m is None: continue
        if hashlib.md5(m).hexdigest() != md5:
            fail("md5 mismatch vs dpkg md5sums: " + rel)
print("md5 check corbian packages done")
print("RESULT", "PASS" if ok else "FAIL")
sys.exit(0 if ok else 1)
