#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Build the CorBian dual-core (C906 Linux + C906L RTOS) benchmark statically.
set -euo pipefail
cd "$(dirname "$0")"
CC="${CC:-riscv64-linux-gnu-gcc}"
$CC -O2 -Wall -Wextra -march=rv64gc -mabi=lp64d -static -o corbian-dualcore-bench corbian-dualcore-bench.c
sha256sum corbian-dualcore-bench
