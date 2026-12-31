#!/usr/bin/env python3
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
# Copyright (c) 2026 CorBian Project <apt@corcor.org>. All rights reserved.
"""EcoEVO P0.9 OPT v5 - bounded C906L broker (socket-activated by systemd).

Runs as root in ecoevo-c906l.service with a single fixed ExecStart. It accepts
one JSON request line per connection on the systemd socket, verifies the peer
uid is corcor (socket mode 0660 root:ecoevo-c906l), maps the request to a fixed
argv for the existing /usr/sbin/c906l-ctrl binary and executes it without a
shell. No arbitrary arguments, no /dev/mem access from Python, no free shell.

Pinned binary: /usr/sbin/c906l-ctrl
SHA-256: fdb0748ab231232d275b5cd2031d2df300fb2fe028b623ec700e88acc4e6c370
(from CorBian packaging/corbian-c906l (ABI v1, headers added 31.12.2026))
"""
from __future__ import annotations

import hashlib
import json
import math
import os
import re
import socket
import stat
import struct
import subprocess
import sys
import time
from pathlib import Path

C906L_CTRL = "/usr/sbin/c906l-ctrl"
C906L_CTRL_SHA256 = "fdb0748ab231232d275b5cd2031d2df300fb2fe028b623ec700e88acc4e6c370"
LOCK_DIR = Path("/run/thermalclaw")
TARGET_USER = "corcor"
MAX_REQUEST = 4096
MAX_RESPONSE = 65536
COMMAND_TIMEOUT = 5
NUM_RE = re.compile(r"^[+-]?(?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)$")


def validate_number(value):
    """Return a canonical finite decimal string in [-1e6, 1e6] or raise."""
    if isinstance(value, bool):
        raise ValueError("boolean is not a number")
    if isinstance(value, int):
        if abs(value) > 1000000:
            raise ValueError("number out of range")
        return str(value)
    if isinstance(value, float):
        if not math.isfinite(value) or abs(value) > 1000000:
            raise ValueError("number out of range")
        return repr(value)
    if not isinstance(value, str):
        raise ValueError("number must be string or number")
    if len(value) > 32 or not NUM_RE.match(value):
        raise ValueError("bad number")
    parsed = float(value)
    if not math.isfinite(parsed) or abs(parsed) > 1000000:
        raise ValueError("number out of range")
    return value


def build_argv(request):
    """Validate a decoded request and return fixed argv for c906l-ctrl."""
    if not isinstance(request, dict):
        raise ValueError("request must be a JSON object")
    cmd = request.get("cmd")
    if not isinstance(cmd, str):
        raise ValueError("missing cmd")
    if cmd in ("status", "heartbeat", "ticks"):
        if set(request) != {"cmd"}:
            raise ValueError("unexpected fields")
        return [C906L_CTRL, cmd]
    if cmd == "kalman":
        if set(request) != {"cmd", "z", "q", "r"}:
            raise ValueError("kalman needs z, q, r")
        z = validate_number(request["z"])
        q = validate_number(request["q"])
        r = validate_number(request["r"])
        if float(r) <= 0:
            raise ValueError("r must be > 0")
        return [C906L_CTRL, "kalman", z, q, r]
    if cmd == "rls":
        if set(request) != {"cmd", "p0", "p1", "y"}:
            raise ValueError("rls needs p0, p1, y")
        p0 = validate_number(request["p0"])
        p1 = validate_number(request["p1"])
        y = validate_number(request["y"])
        return [C906L_CTRL, "rls", p0, p1, y]
    raise ValueError("unsupported command (supported: status, heartbeat, ticks, kalman, rls; ABI v1)")


def _reject_constant(text):
    raise ValueError("non-finite number: " + text)


def decode_request(raw):
    """Decode one bounded UTF-8 JSON request line."""
    if isinstance(raw, bytes):
        if len(raw) > MAX_REQUEST:
            raise ValueError("request too large")
        try:
            raw = raw.decode("utf-8")
        except UnicodeDecodeError:
            raise ValueError("request is not UTF-8")
    if not isinstance(raw, str) or len(raw.encode("utf-8")) > MAX_REQUEST:
        raise ValueError("request too large")
    if "\n" in raw:
        raw = raw.split("\n", 1)[0]
    if not raw.strip():
        raise ValueError("empty request")
    return json.loads(raw, parse_constant=_reject_constant)


def sha256_fd(fd):
    h = hashlib.sha256()
    while True:
        chunk = os.read(fd, 1 << 16)
        if not chunk:
            break
        h.update(chunk)
    return h.hexdigest()


def check_trusted_chain(path):
    """Reject symlinks, non-root ownership or writable parents for a root file."""
    for item in [path, *path.parents]:
        st = item.lstat()
        if stat.S_ISLNK(st.st_mode):
            raise RuntimeError("symlink in path: " + str(item))
        if item == path:
            continue
        if st.st_uid != 0 or stat.S_IMODE(st.st_mode) & 0o022:
            raise RuntimeError("untrusted parent: " + str(item))


def verify_ctrl():
    """Verify the existing c906l-ctrl binary metadata and pinned SHA-256."""
    p = Path(C906L_CTRL)
    for item in [p, *p.parents]:
        st = item.lstat()
        if stat.S_ISLNK(st.st_mode):
            raise RuntimeError("symlink in c906l-ctrl path: " + str(item))
    for item in p.parents:
        st = item.lstat()
        if st.st_uid != 0 or stat.S_IMODE(st.st_mode) & 0o022:
            raise RuntimeError("untrusted parent: " + str(item))
    st = p.lstat()
    if (not stat.S_ISREG(st.st_mode) or st.st_uid != 0 or st.st_gid != 0
            or stat.S_IMODE(st.st_mode) & (0o022 | 0o6000)):
        raise RuntimeError("untrusted c906l-ctrl metadata")
    if not os.access(p, os.X_OK):
        raise RuntimeError("c906l-ctrl not executable")
    fd = os.open(p, os.O_RDONLY | os.O_NOFOLLOW | os.O_CLOEXEC)
    try:
        digest = sha256_fd(fd)
    finally:
        os.close(fd)
    if digest != C906L_CTRL_SHA256:
        raise RuntimeError("c906l-ctrl hash mismatch, review pinned binary")


def ensure_lock_dir():
    """Ensure /run/thermalclaw exists as a root-only real directory."""
    try:
        st = LOCK_DIR.lstat()
    except FileNotFoundError:
        os.mkdir(LOCK_DIR, 0o750)
        os.chmod(LOCK_DIR, 0o750)
        return
    if (stat.S_ISLNK(st.st_mode) or not stat.S_ISDIR(st.st_mode)
            or st.st_uid != 0 or st.st_gid != 0
            or stat.S_IMODE(st.st_mode) & 0o022):
        raise RuntimeError("unsafe /run/thermalclaw")


def execute_request(raw):
    """Validate and execute one request; return a JSON-serialisable response."""
    try:
        request = decode_request(raw)
        argv = build_argv(request)
        verify_ctrl()
        ensure_lock_dir()
        env = {
            "PATH": "/usr/sbin:/usr/bin:/sbin:/bin",
            "LC_ALL": "C",
            "HOME": "/nonexistent",
        }
        started = time.monotonic()
        proc = subprocess.run(
            argv,
            shell=False,
            stdin=subprocess.DEVNULL,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
            timeout=COMMAND_TIMEOUT,
            cwd="/",
            env=env,
            close_fds=True,
        )
        elapsed = round(time.monotonic() - started, 3)
        stdout = proc.stdout.strip()[:MAX_RESPONSE]
        stderr = proc.stderr.strip()[:1024]
        result = None
        if stdout:
            try:
                result = json.loads(stdout)
            except ValueError:
                result = None
        response = {
            "ok": proc.returncode == 0,
            "exit_code": proc.returncode,
            "result": result,
            "stdout": stdout if result is None else None,
            "stderr": stderr,
            "elapsed_s": elapsed,
        }
        if result is None and not stdout:
            response["error"] = "c906l-ctrl produced no JSON output"
        return response
    except subprocess.TimeoutExpired:
        return {"ok": False, "error": "c906l-ctrl timeout"}
    except Exception as exc:  # keep broker alive, return bounded error
        return {"ok": False, "error": str(exc)}


def peer_credentials(conn):
    raw = conn.getsockopt(socket.SOL_SOCKET, socket.SO_PEERCRED,
                          struct.calcsize("3i"))
    pid, uid, gid = struct.unpack("3i", raw)
    return pid, uid, gid


def read_request_line(conn):
    conn.settimeout(5.0)
    chunks = []
    size = 0
    while True:
        chunk = conn.recv(1024)
        if not chunk:
            break
        chunks.append(chunk)
        size += len(chunk)
        if size > MAX_REQUEST:
            raise ValueError("request too large")
        if b"\n" in chunk:
            break
    return b"".join(chunks)


def send_response(conn, payload):
    data = (json.dumps(payload, sort_keys=True, separators=(",", ":")) + "\n")
    conn.sendall(data.encode("utf-8")[:MAX_RESPONSE + 1024])


def serve(listen_socket, target_uid):
    while True:
        conn, _addr = listen_socket.accept()
        with conn:
            try:
                _pid, uid, _gid = peer_credentials(conn)
                if uid != target_uid:
                    send_response(conn, {"ok": False, "error": "unauthorized peer"})
                    continue
                raw = read_request_line(conn)
                send_response(conn, execute_request(raw))
            except Exception as exc:
                try:
                    send_response(conn, {"ok": False, "error": str(exc)})
                except Exception:
                    pass


def get_listen_socket():
    if os.environ.get("LISTEN_PID") != str(os.getpid()):
        raise SystemExit("c906l_broker: LISTEN_PID mismatch; run via systemd socket")
    if os.environ.get("LISTEN_FDS") != "1":
        raise SystemExit("c906l_broker: expected exactly one socket fd")
    try:
        os.set_inheritable(3, False)
        return socket.socket(fileno=3)
    except OSError as exc:
        raise SystemExit("c906l_broker: listen fd invalid: %s" % exc)


def main():
    if os.geteuid() != 0:
        raise SystemExit("c906l_broker: root required for c906l-ctrl fixed operations")
    import pwd
    user = pwd.getpwnam(TARGET_USER)
    sock = get_listen_socket()
    try:
        serve(sock, user.pw_uid)
    except KeyboardInterrupt:
        return 0
    return 0


if __name__ == "__main__":
    sys.exit(main())
