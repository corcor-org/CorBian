# corbian-hw-detect

<!-- SPDX-License-Identifier: LicenseRef-CPUL-1.0 -->
<!-- Copyright (c) 2026 CorBian Project <apt@corcor.org>. All rights reserved. -->

Package `corbian-hw-detect` (version 0.1.0) provides two read-only tools:

- `/usr/bin/corbian-hw-detect` - strict whitelist hardware profile detection.
  It reads device tree `model`/`compatible`, all `/proc/device-tree/cpus/cpu@*`
  nodes (`compatible`, `riscv,isa-extensions`, optional `riscv,isa` and
  `thead,vlenb`), `/proc/cpuinfo` and an optional `riscv_hwprobe` helper.
  Profile `milkv-duos-sg2000-c906` is reported only for a Milk-V Duo S
  (Sophgo SG2000) with every CPU node `thead,c906` and consistent extension
  sets including `xtheadvector`; everything else is `unsupported`.
  Output: human, JSON, or single profile line (`--format profile`).
  Exit codes: 0 supported, 1 unsupported (fail-closed), 2 usage error.
  Tests: `tests/test-hw-detect.sh` (fixture roots, no root/board needed).
- `/usr/bin/corbian-kernel-select` - kernel channel and package selection.
  The conservative channel (`7.3.10-corevo`) is the default. The experimental
  XTheadVector kernel and DTB (`7.3.10-corevo-xtheadvector-exp`) are selected
  only when profile `milkv-duos-sg2000-c906` is confirmed AND explicit opt-in
  is active (`CORBIAN_EXPERIMENTAL_KERNEL=1` or config
  `experimental_kernel=1`). Missing or unsupported profile data always falls
  back to the conservative channel.
  Tests: `tests/test-kernel-select.sh`.

The tools are read-only and require no root privileges. For tests, a fixture
root can be passed via `--root PATH` or `CORBIAN_DETECT_ROOT`.

Build: `packaging/build-packages.sh` (output in `apt/pool/main/c/corbian-hw-detect/`).
