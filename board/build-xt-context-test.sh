#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Build the CorBian XTheadVector context preservation test statically.
set -euo pipefail
cd "$(dirname "$0")"

CC="${CC:-riscv64-linux-gnu-gcc}"
ABI="-mabi=lp64d"
CFLAGS="-O2 -Wall -Wextra ${ABI}"

$CC $CFLAGS -march=rv64gc -pthread -c corbian-xt-context-test.c -o /tmp/corbian-xt-context-test.o
$CC $CFLAGS -march=rv64gc_xtheadvector -ffp-contract=off -c corbian-xt-context-vec.c -o /tmp/corbian-xt-context-vec.o
$CC -march=rv64gc_xtheadvector ${ABI} -static -pthread -o corbian-xt-context-test \
    /tmp/corbian-xt-context-test.o /tmp/corbian-xt-context-vec.o
rm -f /tmp/corbian-xt-context-test.o /tmp/corbian-xt-context-vec.o
sha256sum corbian-xt-context-test
