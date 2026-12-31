# corbian-c906l - C906L user-space stack (ABI v1)

<!-- SPDX-License-Identifier: LicenseRef-CPUL-1.0 -->
<!-- Copyright (c) 2026 CorBian Project <apt@corcor.org>. All rights reserved. -->

Purpose: give the Milk-V Duo S (SG2000) Linux side a bounded, reproducible
path to the C906L real-time core shared memory (heartbeat, command/result,
numeric offload). Shipped by the CorBian package `corbian-c906l` (default in
every CorBian image since package 0.1.1).

## Architecture

Fixed 4 KiB window at 0x9FEF0000, blocks of 16 words (0x40 bytes):

| Block | Offset | Content |
|---|---|---|
| Heartbeat | +0x00 | magic `TCLH`, seq, ticks, running, Kalman/RLS state, last command, reserved, ABI version in word 15 (0 = legacy) |
| Command | +0x40 | magic `CMD!`, seq, opcode, arg0..2, reserved words zeroed |
| Result | +0x80 | magic `RES!`, seq, status, out0..3, ticks, reserved |

ABI v1.0 (header `c906l_abi.h`): opcodes 1 = Kalman, 2 = RLS, 3 = ticks;
0 reserved; 4..15, 16..255 and >=256 reserved for future/system/vendor use.
Status 0 OK, 1 UNSUPPORTED_OP, 2 INVALID_ARGUMENT, 3 BUSY, 4 INTERNAL.
Arguments are finite numbers with |arg| <= 1e6.

## Files and permissions

- `/usr/sbin/c906l-ctrl` - pinned helper (SHA in package changelog).
- `/usr/lib/corbian/c906l_broker.py` - socket-activated broker,
  runs as root via `corbian-c906l.service`, only accepts a fixed argv mapping.
- `/run/corbian-c906l/broker.sock` - socket root:corbian-c906l 0660.
- Group `corbian-c906l`; `corcor` is added by postinst if present.
- `/dev/cvi-rtos-cmdqu` root:corbian-c906l 0660 via 99-corbian-c906l.rules.

## Usage (examples)

Direct helper (root, diagnostics):

```sh
c906l-ctrl --help                       # usage, no /dev/mem access
c906l-ctrl status                       # heartbeat + ticks + abi_version
c906l-ctrl heartbeat
c906l-ctrl ticks
c906l-ctrl kalman 1.2 0.5 0.1           # z q r
c906l-ctrl rls 1.0 0.0 0.5              # p0 p1 y
```

Broker over the systemd socket (one JSON line per connection):

```sh
echo '{"cmd":"status"}'    | socat - UNIX-CONNECT:/run/corbian-c906l/broker.sock
echo '{"cmd":"heartbeat"}' | socat - UNIX-CONNECT:/run/corbian-c906l/broker.sock
echo '{"cmd":"ticks"}'     | socat - UNIX-CONNECT:/run/corbian-c906l/broker.sock
echo '{"cmd":"kalman","args":[1.2,0.5,0.1]}' | socat - UNIX-CONNECT:/run/corbian-c906l/broker.sock
echo '{"cmd":"rls","args":[1.0,0.0,0.5]}'    | socat - UNIX-CONNECT:/run/corbian-c906l/broker.sock
```

## Errors

Errors are JSON with `"status":"error"` and an `"error"` message:
`unknown command (supported: status, heartbeat, ticks, kalman, rls; ABI v1)`,
`unsupported op`, `firmware rejected op N (status=S NAME)`,
`invalid argument` (non-finite, |arg| > 1e6, wrong count), `heartbeat magic
missing`. Client-side validation happens before any /dev/mem mapping.

## ABI version and compatibility

`status` reports `abi_version` (`legacy-unversioned` when heartbeat word 15 is
0 or unknown ABI), `abi_raw` and `abi_compatible`. Older firmware without the
version word stays usable (compat fallback); higher major versions are
reported as `unknown-0x...`, `abi_compatible:false`, and are not silently
used for new opcodes. Adding fields uses reserved slots; changing existing
offsets requires a new major version.

## Troubleshooting

- `systemctl status corbian-c906l.socket corbian-c906l.service`
- `journalctl -u corbian-c906l.service`
- `systemd-tmpfiles --create /etc/tmpfiles.d/corbian-c906l.conf`
- check group membership: `id -nG corcor`
- permissions: `ls -l /run/corbian-c906l /dev/cvi-rtos-cmdqu`
- `c906l-ctrl status` as root distinguishes firmware/ABI problems from
  permission problems.

## Safety boundaries

The helper never maps memory outside the fixed window, never resets the C906L
core, never loads firmware, and never executes arbitrary arguments. The broker
never invokes a shell. Write actions in plant control are out of scope
(`plant_write=BLOCKED`, `executed=0` semantics in CorBian/coragent stay).
