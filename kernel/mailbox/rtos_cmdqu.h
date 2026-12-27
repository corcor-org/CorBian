/* SPDX-License-Identifier: LicenseRef-CPUL-1.0 */
/* Copyright (c) 2026 CorBian contributors. All rights reserved. Original CorBian implementation under CPUL-1.0; private Personal Edition only for natural persons. */
#ifndef CORBIAN_C906L_RTOS_CMDQU_H
#define CORBIAN_C906L_RTOS_CMDQU_H

#include <linux/ioctl.h>
#include <linux/types.h>

enum IP_TYPE {
	IP_ISP = 0,
	IP_VCODEC,
	IP_VIP,
	IP_VI,
	IP_RGN,
	IP_AUDIO,
	IP_SYSTEM,
	IP_CAMERA,
	IP_LIMIT,
};

enum SYS_CMD_ID {
	SYS_CMD_INFO_TRANS = 0x50,
	SYS_CMD_INFO_LINUX_INIT_DONE,
	SYS_CMD_INFO_RTOS_INIT_DONE,
	SYS_CMD_INFO_STOP_ISR,
	SYS_CMD_INFO_STOP_ISR_DONE,
	SYS_CMD_INFO_LINUX,
	SYS_CMD_INFO_RTOS,
	SYS_CMD_SYNC_TIME,
	SYS_CMD_INFO_DUMP_MSG,
	SYS_CMD_INFO_DUMP_EN,
	SYS_CMD_INFO_DUMP_DIS,
	SYS_CMD_INFO_DUMP_JPG,
	SYS_CMD_INFO_TRACE_SNAPSHOT_START,
	SYS_CMD_INFO_TRACE_SNAPSHOT_STOP,
	SYS_CMD_INFO_TRACE_STREAM_START,
	SYS_CMD_INFO_TRACE_STREAM_STOP,
	SYS_CMD_INFO_LIMIT,
};

struct valid_t {
	__u8 linux_valid;
	__u8 rtos_valid;
} __attribute__((packed));

typedef union {
	struct valid_t valid;
	__u16 mstime;
} resv_t;

/*
 * Must be 8 bytes. The C906L and the mailbox context use this exact layout.
 * cmd_id is 7 bits; block is the high bit of byte 1.
 */
typedef struct cmdqu_t {
	__u8 ip_id;
	__u8 cmd_id:7;
	__u8 block:1;
	resv_t resv;
	__u32 param_ptr;
} __attribute__((packed)) __attribute__((aligned(8))) cmdqu_t;

#define RTOS_CMDQU_DEV_NAME "cvi-rtos-cmdqu"

#define CMDQU_SEND          1
#define CMDQU_REQUEST       2
#define CMDQU_REQUEST_FREE  3
#define CMDQU_SEND_WAIT     4
#define CMDQU_SEND_WAKEUP   5
#define CMDQU_SYSTEM_LIMIT  20

#define RTOS_CMDQU_SEND                         _IOW('r', CMDQU_SEND, unsigned long)
#define RTOS_CMDQU_REQUEST                      _IOW('r', CMDQU_REQUEST, unsigned long)
#define RTOS_CMDQU_REQUEST_FREE                 _IOW('r', CMDQU_REQUEST_FREE, unsigned long)
#define RTOS_CMDQU_SEND_WAIT                    _IOW('r', CMDQU_SEND_WAIT, unsigned long)
#define RTOS_CMDQU_SEND_WAKEUP                  _IOW('r', CMDQU_SEND_WAKEUP, unsigned long)

#define RTOS_CMDQU_SNAPSHOT _IOR('r', 6, __u8[40])
#endif
