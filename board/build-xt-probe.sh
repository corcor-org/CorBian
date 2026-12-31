#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Build the CorBian diagnostic helper statically for riscv64 (test tool only).
set -euo pipefail
cd "$(dirname "$0")"
riscv64-linux-gnu-gcc -O2 -static -o corbian-xt-probe corbian-xt-probe.c
sha256sum corbian-xt-probe
