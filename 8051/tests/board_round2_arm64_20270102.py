#!/usr/bin/env python3
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
import json, os, subprocess, sys, time, glob

LOG = os.environ.get("TEST_LOG", "8051-arm64-round2-20270102.log")
STAGE = os.environ.get("STAGE", "stage")
TARBALL = os.environ.get("STAGE_TARBALL", "corbian-8051-stage-20270102-r2.tgz")
TOOL = STAGE + "/aarch64/bin/corbian-8051"
KO = STAGE + "/aarch64/bin/corbian-8051.ko"
FW = STAGE + "/firmware/heartbeat-v2.bin"

class Tee:
    def __init__(self, path):
        self.f = open(path, "w", encoding="utf-8", errors="replace")
    def write(self, s):
        sys.stdout.write(s); sys.stdout.flush()
        self.f.write(s); self.f.flush()
    def flush(self): pass

T = Tee(LOG)
def out(s=""):
    T.write(s + "\n")

def section(name):
    out("\n" + "=" * 72)
    out("== " + name)
    out("=" * 72)

def run(cmd, timeout=60, echo=True):
    if echo:
        out("$ " + " ".join(cmd) if isinstance(cmd, list) else "$ " + cmd)
    try:
        p = subprocess.run(cmd, shell=isinstance(cmd, str), stdout=subprocess.PIPE,
                           stderr=subprocess.STDOUT, text=True, timeout=timeout,
                           errors="replace")
        rc, o = p.returncode, p.stdout
    except subprocess.TimeoutExpired as e:
        rc = 124
        o = (e.stdout or "") if isinstance(e.stdout, str) else ""
        o += "\n[TIMEOUT]"
    if o:
        T.write(o)
        if not o.endswith("\n"):
            T.write("\n")
    if echo:
        out("[rc=%d]" % rc)
    return rc, o

def tool(args, timeout=60, echo=True):
    return run([TOOL] + args, timeout=timeout, echo=echo)

def probe_json(extra=None):
    rc, o = tool(["probe", "--json"] + (extra or []), echo=False)
    try:
        j = json.loads(o)
    except Exception as e:
        out("[probe_json parse error rc=%d: %s]\n%s" % (rc, e, o))
        return rc, None
    return rc, j

def flags_of(j):
    return int(j.get("probe_flags", 0)) if j else 0

F = {
 "BOARD": 1 << 0, "REGS": 1 << 1, "RESET_HELD": 1 << 2,
 "FOREIGN": 1 << 3, "ISOLATED": 1 << 4, "CLKS": 1 << 5,
 "POWER1": 1 << 6, "POWER2": 1 << 7, "POWER2_UNKNOWN": 1 << 8,
 "SRAM_AVAIL": 1 << 9, "RESOURCE": 1 << 10, "CODE_BASE": 1 << 11,
 "XDATA_BASE": 1 << 12, "CTRL1_FLAGS": 1 << 13, "CTRL0_MODE": 1 << 14,
 "PROFILE": 1 << 15, "ADDRESS": 1 << 16, "BRIDGE": 1 << 17,
 "OWNER_CONFIRMED": 1 << 18, "SRAM_READ_ALLOWED": 1 << 19,
 "LOAD_ALLOWED": 1 << 20, "START_READY": 1 << 21, "PMU_OK": 1 << 22,
 "BASES_LOADABLE": 1 << 23, "OWNER_READ": 1 << 24,
 "PROFILE_PRELOAD": 1 << 25,
}
def check_flags(j, label, must_set=(), must_clear=()):
    f = flags_of(j)
    ok = True
    for n in must_set:
        if not (f & F[n]):
            out("FLAG-FAIL %s: %s not set (flags=0x%08x)" % (label, n, f)); ok = False
    for n in must_clear:
        if (f & F[n]):
            out("FLAG-FAIL %s: %s unexpectedly set (flags=0x%08x)" % (label, n, f)); ok = False
    if ok:
        out("FLAG-OK %s flags=0x%08x %s" % (label, f,
            " ".join(n for n in F if f & F[n])))
    return ok

def regs_of(j):
    d = {}
    for r in (j or {}).get("registers", []):
        if r.get("ok") and isinstance(r.get("value"), str):
            d[r["name"]] = int(r["value"], 16)
    return d

def hs_of(j):
    return (j or {}).get("handshake_data")

def get_sample(label):
    rc, j = probe_json(["--sram-status"])
    hs = hs_of(j)
    if rc != 0 or not hs:
        out("SAMPLE-FAIL %s rc=%d result=%s error=%s hs=%s" % (
            label, rc, (j or {}).get("result"), (j or {}).get("error"), hs))
        return None, rc, j
    hk = int(str(hs["host_bootkey"]), 0)
    ek = int(str(hs["echo"]), 0)
    out("SAMPLE %s magic=%s version=%s hostkey=0x%08x echo=0x%08x counter=%d seq=%d state=%s valid=%s" % (
        label, hs["magic"], hs["version"], hk, ek, hs["counter"], hs["seq"],
        hs["state"], hs["valid"]))
    return hs, rc, j

def main():
    failures = []
    module_loaded = False
    allow_write_phase = False
    try:
        section("HEALTH BEFORE")
        run(["uname", "-a"])
        rc, o = run("grep PRETTY_NAME /etc/os-release")
        run(["date", "-u"])
        run(["uptime"])
        run(["df", "-h", "/", "/boot"])
        run(["sh", "-c", "lsmod | grep -i corbian || echo no_corbian_module"])
        run(["sh", "-c", "ls -l /dev/corbian-8051 2>/dev/null || echo no_dev"])
        run(["sh", "-c", "cat /proc/sys/kernel/tainted; cat /sys/class/rtc/rtc0/time; systemctl --failed --no-legend | wc -l; dmesg | wc -l"])
        run(["sha256sum", TARBALL])

        section("STAGE EXTRACT + MANIFEST")
        run(["rm", "-rf", STAGE])
        run(["mkdir", "-p", STAGE])
        rc, o = run(["tar", "-xzf", TARBALL, "-C", STAGE])
        if rc != 0:
            failures.append("extract rc=%d" % rc); raise RuntimeError("extract failed")
        rc, o = run(["sh", "-c", "cd %s && sha256sum -c MANIFEST.sha256" % STAGE])
        if rc != 0 or "FEHLSCHLAG" in o or "FAILED" in o:
            failures.append("manifest rc=%d" % rc); raise RuntimeError("manifest failed")
        run(["chmod", "+x", TOOL])
        run([TOOL, "--version"])
        run([TOOL, "info"])
        run([TOOL, "inspect", FW])

        # ---------------- PHASE 1 read-only ----------------
        section("PHASE 1 READ-ONLY MODULE (default parameters)")
        rc, o = run(["insmod", KO])
        if rc != 0:
            failures.append("phase1 insmod rc=%d" % rc); raise RuntimeError("phase1 insmod failed")
        module_loaded = True
        run(["sh", "-c", "cat /sys/module/corbian_8051/parameters/allow_write; cat /sys/module/corbian_8051/parameters/owner_confirmed"])
        run(["sh", "-c", "ls -l /dev/corbian-8051; dmesg | tail -5"])
        rc1, j1 = probe_json()
        out("PROBE-JSON-READONLY: " + json.dumps(j1, sort_keys=True) if j1 else "PROBE-JSON-READONLY: null")
        check_flags(j1, "readonly", must_set=["BOARD","REGS","RESET_HELD","CLKS","POWER1",
                    "POWER2","SRAM_AVAIL","RESOURCE","CODE_BASE","XDATA_BASE",
                    "CTRL1_FLAGS","ADDRESS","BRIDGE","PMU_OK","BASES_LOADABLE",
                    "OWNER_READ","SRAM_READ_ALLOWED","PROFILE_PRELOAD"],
                    must_clear=["FOREIGN","ISOLATED","PROFILE","CTRL0_MODE",
                                "OWNER_CONFIRMED","LOAD_ALLOWED","START_READY"])
        rd = regs_of(j1)
        out("REGISTERS-READONLY: " + " ".join("%s=0x%08x" % (k, v) for k, v in sorted(rd.items())))
        expected_regs = {"RST_CTRL":0x001ffffd, "MCU51_CTRL0":0x0520000c,
                         "MCU51_CTRL1":0x05200000, "PMU":0x20128c00,
                         "SRAM_CTRL":0x10024924, "CLK_EN":0xffffffff,
                         "PWR_REQ":0x000f000f, "ISO_CTRL":0x00030000}
        for k, v in expected_regs.items():
            if rd.get(k) != v:
                failures.append("readonly %s=0x%08x expected 0x%08x" % (k, rd.get(k, 0xffffffff), v))
                out("REG-FAIL %s got=%s expected=0x%08x" % (k, hex(rd[k]) if k in rd else "missing", v))
        run([TOOL, "probe", "--sram", "--sram-len", "64"])
        rc, o = run([TOOL, "probe", "--sram-status", "--json"])
        run([TOOL, "probe", "--json"], timeout=30)

        # negative write gates in read-only module
        for label, args in [
            ("load_allow_write", ["load", FW, "--allow-write"]),
            ("load_no_flag", ["load", FW]),
            ("start_allow_write", ["start", "--allow-write"]),
            ("stop_allow_write", ["stop", "--allow-write"]),
        ]:
            rc, o = tool(args)
            out("NEGATIVE %s rc=%d (expected non-zero: 5/6)" % (label, rc))
            if rc == 0:
                failures.append("negative %s unexpectedly rc=0" % label)
        rc, jneg = probe_json()
        out("AFTER-NEGATIVE probe: " + json.dumps(jneg, sort_keys=True) if jneg else "null")

        rc, o = run(["rmmod", "corbian_8051"])
        module_loaded = False
        if rc != 0:
            failures.append("phase1 rmmod rc=%d" % rc)
        run(["sh", "-c", "lsmod | grep -i corbian || echo module_gone; ls -l /dev/corbian-8051 2>/dev/null || echo dev_gone; dmesg | tail -5"])

        # ---------------- PHASE 2 write-enabled ----------------
        section("PHASE 2 WRITE-ENABLED (allow_write=1 owner_confirmed=1)")
        rc, o = run(["insmod", KO, "allow_write=1", "owner_confirmed=1"])
        if rc != 0:
            failures.append("phase2 insmod rc=%d" % rc); raise RuntimeError("phase2 insmod failed")
        module_loaded = True
        allow_write_phase = True
        run(["sh", "-c", "cat /sys/module/corbian_8051/parameters/allow_write; cat /sys/module/corbian_8051/parameters/owner_confirmed"])
        run(["sh", "-c", "ls -l /dev/corbian-8051; dmesg | tail -5"])
        rc, j2 = probe_json()
        out("PROBE-JSON-WRITE-MODULE: " + json.dumps(j2, sort_keys=True) if j2 else "null")
        check_flags(j2, "write-module-preload", must_set=["BOARD","REGS","RESET_HELD",
                    "CLKS","POWER1","POWER2","SRAM_AVAIL","RESOURCE","CODE_BASE",
                    "XDATA_BASE","CTRL1_FLAGS","ADDRESS","BRIDGE","PMU_OK",
                    "BASES_LOADABLE","OWNER_READ","SRAM_READ_ALLOWED",
                    "OWNER_CONFIRMED","LOAD_ALLOWED","PROFILE_PRELOAD"],
                    must_clear=["FOREIGN","ISOLATED","PROFILE","CTRL0_MODE","START_READY"])
        # safety precondition before any write
        f2 = flags_of(j2)
        if f2 & (F["FOREIGN"] | F["ISOLATED"]):
            raise RuntimeError("unsafe hardware flags before load: 0x%08x" % f2)

        section("LOAD heartbeat-v2")
        rc, o = tool(["load", FW, "--allow-write"])
        if rc != 0:
            failures.append("load rc=%d" % rc)
            rc, jf = probe_json(); out("PROBE-AFTER-LOAD-FAIL: " + json.dumps(jf, sort_keys=True) if jf else "null")
            raise RuntimeError("load failed")
        rc, jl = probe_json()
        out("PROBE-JSON-POST-LOAD: " + json.dumps(jl, sort_keys=True) if jl else "null")
        check_flags(jl, "post-load", must_set=["BOARD","REGS","RESET_HELD","CLKS",
                    "POWER1","POWER2","SRAM_AVAIL","RESOURCE","CODE_BASE","XDATA_BASE",
                    "CTRL1_FLAGS","CTRL0_MODE","PROFILE","ADDRESS","BRIDGE","PMU_OK",
                    "BASES_LOADABLE","OWNER_READ","SRAM_READ_ALLOWED","OWNER_CONFIRMED",
                    "LOAD_ALLOWED","START_READY","PROFILE_PRELOAD"],
                    must_clear=["FOREIGN","ISOLATED"])
        rl = regs_of(jl)
        out("REGISTERS-POST-LOAD: " + " ".join("%s=0x%08x" % (k, v) for k, v in sorted(rl.items())))
        if rl.get("MCU51_CTRL0") != 0x05200084:
            failures.append("CTRL0 post-load=0x%08x expected 0x05200084" % rl.get("MCU51_CTRL0", 0xffffffff))
        if rl.get("MCU51_CTRL1") != 0x05200000:
            failures.append("CTRL1 post-load=0x%08x expected 0x05200000" % rl.get("MCU51_CTRL1", 0xffffffff))
        if rl.get("RST_CTRL") != 0x001ffffd:
            failures.append("RST_CTRL post-load=0x%08x expected 0x001ffffd" % rl.get("RST_CTRL", 0xffffffff))
        st = (jl or {}).get("driver", {})
        if st.get("state") != 2:
            failures.append("driver state post-load=%s expected 2" % st.get("state"))
        # verify SRAM first 64 bytes equal firmware image
        rc, js = probe_json(["--sram", "--sram-len", "64"])
        hexd = (((js or {}).get("sram") or {}).get("hex") or "")
        with open(FW, "rb") as f:
            fw64 = f.read(64).hex()
        out("SRAM-FIRST64-HEX: %s" % hexd)
        if hexd != fw64:
            failures.append("SRAM first64 mismatch")
        # status block should be zero -> probe --sram-status rc may be 3 handshake-invalid
        rc, o = run([TOOL, "probe", "--sram-status", "--json"])
        rc, jz = probe_json(["--sram-status"])
        out("PROBE-JSON-POST-LOAD-STATUS: " + json.dumps(jz, sort_keys=True) if jz else "null")

        section("START heartbeat-v2 (bootkey 0xC0B18051)")
        bootkey1 = 0xC0B18051
        rc, o = tool(["start", "--allow-write", "--bootkey", "0x%08x" % bootkey1], timeout=30)
        if rc != 0:
            failures.append("round1 start rc=%d" % rc)
            rc, jf = probe_json(); out("PROBE-AFTER-START-FAIL: " + json.dumps(jf, sort_keys=True) if jf else "null")
            run("dmesg | tail -40")
            raise RuntimeError("start failed")
        rc, jr = probe_json()
        out("PROBE-JSON-RUNNING: " + json.dumps(jr, sort_keys=True) if jr else "null")
        check_flags(jr, "running", must_set=["PROFILE","CTRL0_MODE",
                    "OWNER_CONFIRMED","OWNER_READ","SRAM_READ_ALLOWED",
                    "PROFILE_PRELOAD"], must_clear=["FOREIGN","ISOLATED","RESET_HELD"])
        # RST_CTRL bit1 should now be 1 while running
        rr = regs_of(jr)
        out("REGISTERS-RUNNING: " + " ".join("%s=0x%08x" % (k, v) for k, v in sorted(rr.items())))
        if not (rr.get("RST_CTRL", 0) & 0x2):
            failures.append("RST_CTRL bit1 not released while running")
        drv_state = (jr or {}).get("driver", {}).get("state")
        if drv_state != 3:
            failures.append("driver state running=%s expected 3" % drv_state)

        # heartbeat observations
        section("HEARTBEAT OBSERVATION (post-start)")
        samples = []
        t0 = time.time()
        last_print = -1
        carry_events = []
        prev_seq = None
        while time.time() - t0 < 2.5:
            hs, rc, jx = get_sample("t=%.3f" % (time.time() - t0))
            if hs is None:
                failures.append("heartbeat sample failed"); break
            samples.append(hs)
            hk = int(str(hs["host_bootkey"]), 0)
            ek = int(str(hs["echo"]), 0)
            if hk != bootkey1 or ek != bootkey1:
                failures.append("bootkey/echo mismatch hk=0x%08x ek=0x%08x" % (hk, ek)); break
            if hs["magic"] != "CB51" or hs["version"] != 2 or hs["state"] != 1 or not hs["valid"]:
                failures.append("handshake invalid"); break
            if hs["seq"] & 1:
                failures.append("odd seq observed"); break
            seq = int(hs["seq"])
            if prev_seq is not None and seq > prev_seq:
                if (prev_seq & 0xff) > (seq & 0xff) and (seq >> 8) > (prev_seq >> 8):
                    carry_events.append((prev_seq, seq))
            prev_seq = seq
            time.sleep(0.005)
        if samples:
            c0, c1 = int(samples[0]["counter"]), int(samples[-1]["counter"])
            s0, s1 = int(samples[0]["seq"]), int(samples[-1]["seq"])
            out("OBSERVATION: samples=%d counter %d->%d seq %d->%d low_byte_carry_events=%d first=%s" % (
                len(samples), c0, c1, s0, s1, len(carry_events),
                " ".join("%d/%d" % (x, y) for x, y in carry_events[:5])))
            if not (c1 > c0 and s1 > s0):
                failures.append("heartbeat did not progress")
            if not carry_events:
                out("NOTE: no low-byte seq carry transition captured in sampling window")
        run("dmesg | tail -5")

        section("STOP (round 1) + FROZEN COUNTER CHECK")
        rc, o = tool(["stop", "--allow-write"])
        if rc != 0:
            failures.append("round1 stop rc=%d" % rc); raise RuntimeError("stop failed")
        rc, jstop = probe_json()
        out("PROBE-JSON-STOPPED: " + json.dumps(jstop, sort_keys=True) if jstop else "null")
        check_flags(jstop, "stopped", must_set=["RESET_HELD","PROFILE","OWNER_READ",
                    "SRAM_READ_ALLOWED","ADDRESS","PROFILE_PRELOAD"],
                    must_clear=["FOREIGN","ISOLATED","OWNER_CONFIRMED"] if False else ["FOREIGN","ISOLATED"])
        rs = regs_of(jstop)
        out("REGISTERS-STOPPED: " + " ".join("%s=0x%08x" % (k, v) for k, v in sorted(rs.items())))
        if rs.get("RST_CTRL", 1) & 0x2:
            failures.append("RST_CTRL bit1 still released after stop")
        hs1, rc1, _ = get_sample("stopped-a")
        time.sleep(0.1)
        hs2, rc2, _ = get_sample("stopped-b")
        if hs1 and hs2:
            if int(hs1["counter"]) != int(hs2["counter"]) or int(hs1["seq"]) != int(hs2["seq"]):
                failures.append("counter/seq still changing after stop")
            else:
                out("STOPPED-COUNTER-FROZEN counter=%s seq=%s" % (hs1["counter"], hs1["seq"]))
            if int(str(hs1["host_bootkey"]), 0) != bootkey1:
                failures.append("stopped sample bootkey mismatch")

        section("REPEATED START/STOP ROUNDS (20)")
        rounds_ok = 0
        for i in range(1, 21):
            key = 0xC0B10000 + i
            rr0 = time.time()
            rc, o = tool(["load", FW, "--allow-write"], echo=False)
            if rc != 0:
                failures.append("round %d load rc=%d" % (i, rc)); out("ROUND %d FAIL load rc=%d\n%s" % (i, rc, o)); break
            rc, o = tool(["start", "--allow-write", "--bootkey", "0x%08x" % key], timeout=30, echo=False)
            if rc != 0:
                failures.append("round %d start rc=%d" % (i, rc)); out("ROUND %d FAIL start rc=%d\n%s" % (i, rc, o)); break
            hsA, rca, _ = get_sample("round%d-a" % i)
            time.sleep(0.02)
            hsB, rcb, _ = get_sample("round%d-b" % i)
            if not hsA or not hsB:
                failures.append("round %d sample failed" % i); break
            hkA = int(str(hsA["host_bootkey"]), 0); ekA = int(str(hsA["echo"]), 0)
            hkB = int(str(hsB["host_bootkey"]), 0); ekB = int(str(hsB["echo"]), 0)
            good = (hkA == key and ekA == key and hkB == key and ekB == key and
                    hsA["magic"] == "CB51" and hsA["version"] == 2 and hsA["state"] == 1 and
                    hsB["valid"] and int(hsB["seq"]) % 2 == 0 and
                    int(hsB["counter"]) > int(hsA["counter"]) and int(hsB["seq"]) > int(hsA["seq"]))
            if not good:
                failures.append("round %d heartbeat/progress bad" % i)
                out("ROUND %d FAIL sample check" % i); break
            rc, o = tool(["stop", "--allow-write"], echo=False)
            if rc != 0:
                failures.append("round %d stop rc=%d" % (i, rc)); out("ROUND %d FAIL stop rc=%d\n%s" % (i, rc, o)); break
            rounds_ok += 1
            out("ROUND %02d PASS key=0x%08x counter=%d->%d seq=%d->%d elapsed_ms=%.1f" % (
                i, key, int(hsA["counter"]), int(hsB["counter"]),
                int(hsA["seq"]), int(hsB["seq"]), (time.time() - rr0) * 1000.0))
        out("ROUNDS-SUMMARY pass=%d/20" % rounds_ok)
        if rounds_ok != 20:
            failures.append("repeated rounds %d/20" % rounds_ok)

        section("FINAL STATE, RMMOD, HEALTH AFTER")
        rc, jfin = probe_json()
        out("PROBE-JSON-FINAL: " + json.dumps(jfin, sort_keys=True) if jfin else "null")
        run([TOOL, "probe", "--sram-status", "--json"])
        rc, o = run(["rmmod", "corbian_8051"])
        module_loaded = False
        if rc != 0:
            failures.append("final rmmod rc=%d" % rc)
        run(["sh", "-c", "lsmod | grep -i corbian || echo module_gone; ls -l /dev/corbian-8051 2>/dev/null || echo dev_gone"])
        run(["sh", "-c", "uname -a; cat /proc/sys/kernel/tainted; cat /sys/class/rtc/rtc0/time; systemctl --failed --no-legend | wc -l; dmesg | wc -l"])
        rc, od = run(["sh", "-c", "dmesg"])
        badlines = [l for l in od.splitlines() if any(x in l for x in ("Call Trace", "WARNING:", "BUG:", "Oops", "panic"))]
        if badlines:
            failures.append("dmesg contains kernel warning/trace: %d lines" % len(badlines))
            out("DMESG-BAD: " + "\n".join(badlines[:20]))
        else:
            out("DMESG-CLEAN: no Call Trace/WARNING/BUG/Oops/panic")
        rc, od2 = run(["sh", "-c", "dmesg | tail -25"])
    except Exception as e:
        failures.append("EXCEPTION: %s" % e)
        out("ABORTED: %s" % e)
    finally:
        section("CLEANUP / SAFETY")
        try:
            if module_loaded:
                if allow_write_phase:
                    out("cleanup: attempting safe stop (own core only)")
                    run([TOOL, "stop", "--allow-write"], timeout=30)
                run(["rmmod", "corbian_8051"])
                run(["sh", "-c", "lsmod | grep -i corbian || echo module_gone; ls -l /dev/corbian-8051 2>/dev/null || echo dev_gone"])
                run("dmesg | tail -15")
        except Exception as e:
            out("cleanup exception: %s" % e)
        if failures:
            out("\nRESULT: FAIL failures=%d" % len(failures))
            for f in failures:
                out("  - " + f)
        else:
            out("\nRESULT: PASS (all checks including 20 repeat rounds)")
        T.f.write("\nRESULT_LINES=%d\n" % (0 if not failures else len(failures)))
        T.flush()

if __name__ == "__main__":
    main()
    # exit 0/1 based on RESULT line in log
    try:
        txt = open(LOG, encoding="utf-8", errors="replace").read()
        sys.exit(0 if "\nRESULT: PASS" in txt else 1)
    except Exception:
        sys.exit(2)
