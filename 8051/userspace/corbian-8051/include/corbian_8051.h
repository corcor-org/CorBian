/* SPDX-License-Identifier: LicenseRef-CPUL-1.1 */
/* Copyright (c) 2027 CorBian Project <apt@corcor.org>. All rights reserved. */
#ifndef CORBIAN_8051_H
#define CORBIAN_8051_H

#include <stdint.h>
#include <sys/ioctl.h>

#include "c8051_logic.h"

#define C8051_TOOL_VERSION "0.2.1"
#define C8051_PROFILE C8051_PINNED_PROFILE_NAME
#define C8051_DEVICE_PATH "/dev/corbian-8051"
#define C8051_SRAM_BASE C8051_SRAM_BASE_ADDR

struct c8051_status {
    uint32_t abi;
    uint32_t state;
    uint32_t last_error;
    uint32_t bootkey;
    uint32_t image_size;
    uint32_t flags;
};

struct c8051_load {
    uint32_t size;
    uint32_t reserved;
    uint8_t image[C8051_MAX_IMAGE];
};

struct c8051_start {
    uint32_t bootkey;
    uint32_t reserved;
};

struct c8051_probe {
    uint32_t abi;
    uint32_t flags;
    uint32_t regs_ok_mask;
    uint32_t regs[C8051_PROBE_REGS];
    uint32_t code_base;
    uint32_t xdata_base;
    uint32_t status_offset;
    uint32_t sram_size;
    uint32_t bridge_baseline;
    uint32_t reserved;
};

struct c8051_sram_status {
    uint32_t abi;
    uint32_t error;
    uint32_t coherent;
    uint32_t len;
    uint8_t data[C8051_STATUS_LEN];
};

struct c8051_sram_read {
    uint32_t offset;
    uint32_t len;
    uint32_t result;
    uint32_t reserved;
    uint8_t data[C8051_MAX_IMAGE];
};

#define C8051_IOC_MAGIC 0xB5
#define C8051_IOC_STATUS      _IOR(C8051_IOC_MAGIC, 1, struct c8051_status)
#define C8051_IOC_LOAD        _IOW(C8051_IOC_MAGIC, 2, struct c8051_load)
#define C8051_IOC_START       _IOW(C8051_IOC_MAGIC, 3, struct c8051_start)
#define C8051_IOC_STOP        _IO(C8051_IOC_MAGIC, 4)
#define C8051_IOC_PROBE       _IOR(C8051_IOC_MAGIC, 5, struct c8051_probe)
#define C8051_IOC_SRAM_STATUS _IOR(C8051_IOC_MAGIC, 6, struct c8051_sram_status)
#define C8051_IOC_SRAM_READ   _IOWR(C8051_IOC_MAGIC, 7, struct c8051_sram_read)

#endif
