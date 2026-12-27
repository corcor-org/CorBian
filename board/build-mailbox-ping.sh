#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
# Build the CorBian CMDQU mailbox round-trip test statically.
set -euo pipefail
cd "$(dirname "$0")"
CC="${CC:-riscv64-linux-gnu-gcc}"
$CC -O2 -Wall -Wextra -march=rv64gc -mabi=lp64d -static -o corbian-mailbox-ping corbian-mailbox-ping.c
sha256sum corbian-mailbox-ping
