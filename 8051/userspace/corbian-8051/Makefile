# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# Copyright (c) 2027 CorBian Project <apt@corcor.org>. All rights reserved.
# Cross compilers; override ARM64_CC for a custom toolchain or sysroot.
ARM64_CC ?= aarch64-linux-gnu-gcc
RISCV_CC ?= riscv64-linux-gnu-gcc
CFLAGS ?= -O2 -g -std=c11 -Wall -Wextra -Werror -pedantic
CPPFLAGS += -Iinclude -Isrc -I../../shared
HOST_CPPFLAGS = -Iinclude -Isrc -I../../shared
LDFLAGS ?= -static
BIN = build/corbian-8051
RISCV_BIN = build/riscv64/corbian-8051
HOST_BIN = build/corbian-8051-host
SRCS = src/main.c src/sha256.c
OBJS = $(patsubst src/%.c,build/obj/%.o,$(SRCS))
RISCV_OBJS = $(patsubst src/%.c,build/riscv64/obj/%.o,$(SRCS))
HDRS = include/corbian_8051.h src/sha256.h src/pinned_fw.h

.PHONY: all arm64 riscv64 host clean
all: arm64 riscv64
arm64: $(BIN)
riscv64: $(RISCV_BIN)
host: $(HOST_BIN)
build/obj/%.o: src/%.c $(HDRS) | build/obj
	$(ARM64_CC) $(CPPFLAGS) $(CFLAGS) -c -o $@ $<
$(BIN): $(OBJS) | build
	$(ARM64_CC) $(LDFLAGS) -o $@ $(OBJS)
build/riscv64/obj/%.o: src/%.c $(HDRS) | build/riscv64/obj
	$(RISCV_CC) $(CPPFLAGS) $(CFLAGS) -c -o $@ $<
$(RISCV_BIN): $(RISCV_OBJS) | build/riscv64
	$(RISCV_CC) $(LDFLAGS) -o $@ $(RISCV_OBJS)
$(HOST_BIN): $(SRCS) $(HDRS) | build/obj
	cc $(HOST_CPPFLAGS) -O2 -g -std=c11 -Wall -Wextra -Werror -pedantic -o $@ $(SRCS)
build:
	mkdir -p build
build/obj:
	mkdir -p build/obj
build/riscv64:
	mkdir -p build/riscv64
build/riscv64/obj:
	mkdir -p build/riscv64/obj
clean:
	rm -rf build/obj build/riscv64/obj build/corbian-8051 build/riscv64/corbian-8051 build/corbian-8051-host
