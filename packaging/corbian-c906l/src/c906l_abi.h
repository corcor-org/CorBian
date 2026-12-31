/* SPDX-License-Identifier: LicenseRef-CPUL-1.0 */
/* Copyright (c) 2026 CorBian Project <apt@corcor.org>. All rights reserved. */
/*
 * c906l_abi.h - versioned shared-memory ABI between the Linux side (c906l-ctrl,
 * broker) and the C906L firmware task (hb_task.c) on the Milk-V Duo S.
 *
 * This header defines constants and layouts only. It implements no operation.
 * The current layout is unchanged and backward compatible with every existing
 * firmware image: heartbeat at +0x00, command at +0x40, result at +0x80 inside
 * one 4 KiB page mapped at 0x9FEF0000.
 *
 * Words are little-endian uint32_t. Floats are transferred as IEEE-754 binary32
 * bit patterns (f2u/u2f), never as host struct overlays.
 *
 * Block spacing is 0x40 bytes (16 words) per region; the older prose comment
 * "32 x uint32" described a nominal area but the actual ABI stride is 0x40.
 * Words beyond the defined ones are reserved and MUST be written as zero by
 * new producers and ignored by readers. Never address past +0xBF for this ABI.
 *
 * ABI version advertisement: heartbeat word 15 (offset +0x3C) carries
 * C906L_ABI_VERSION_WORD in firmware that implements it. Older firmware never
 * writes this word; readers must treat 0 or any unrecognised value as
 * "legacy/unversioned" and keep working (no hard failure for reads).
 */
#ifndef C906L_ABI_H
#define C906L_ABI_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/* ---- ABI version --------------------------------------------------------- */
#define C906L_ABI_VERSION_MAJOR 1u
#define C906L_ABI_VERSION_MINOR 0u
#define C906L_ABI_VERSION_WORD  (((uint32_t)C906L_ABI_VERSION_MAJOR << 16) | \
                                 (uint32_t)C906L_ABI_VERSION_MINOR)
#define C906L_ABI_VERSION_MAJOR_OF(w) (((uint32_t)(w)) >> 16)
#define C906L_ABI_VERSION_MINOR_OF(w) (((uint32_t)(w)) & 0xFFFFu)

/* ---- Shared memory window ------------------------------------------------ */
#define C906L_SHM_BASE   0x9FEF0000UL
#define C906L_SHM_SIZE   0x1000UL
#define C906L_BLOCK_BYTES 0x40UL         /* word count per block: 16 */
#define C906L_BLOCK_WORDS (C906L_BLOCK_BYTES / 4u)

#define C906L_HB_OFFSET  0x00UL
#define C906L_CMD_OFFSET 0x40UL
#define C906L_RES_OFFSET 0x80UL
#define C906L_ABI_SPAN   (C906L_RES_OFFSET + C906L_BLOCK_BYTES) /* 0xC0 */

/* ---- Magics ("TCLH", "CMD!", "RES!") ------------------------------------- */
#define C906L_HB_MAGIC  0x54434C48u
#define C906L_CMD_MAGIC 0x434D4421u
#define C906L_RES_MAGIC 0x52455321u

/* ---- Heartbeat block (base + 0x00, 16 words) ----------------------------- */
#define C906L_HB_MAGIC_W     0u
#define C906L_HB_SEQ_W       1u  /* increments every firmware tick */
#define C906L_HB_TICKS_W     2u
#define C906L_HB_RUNNING_W   3u  /* 1 = task running */
#define C906L_HB_KALMAN_X_W  4u  /* float bits */
#define C906L_HB_RLS_TH0_W   5u  /* float bits */
#define C906L_HB_RLS_TH1_W   6u  /* float bits */
#define C906L_HB_LAST_CMD_W  7u  /* last processed command seq */
#define C906L_HB_KALMAN_P_W  8u  /* float bits */
/* words 9..14 reserved (write 0, ignore on read) */
#define C906L_HB_ABI_VER_W   15u /* C906L_ABI_VERSION_WORD or 0 (legacy) */

/* ---- Command block (base + 0x40, 16 words) ------------------------------- */
#define C906L_CMD_MAGIC_W    0u
#define C906L_CMD_SEQ_W      1u  /* non-zero, must differ from last seq */
#define C906L_CMD_OP_W       2u  /* opcode, see C906L_OP_* */
#define C906L_CMD_ARG0_W     3u  /* float bits */
#define C906L_CMD_ARG1_W     4u  /* float bits */
#define C906L_CMD_ARG2_W     5u  /* float bits */
/* words 6..15 reserved (must be zero) */

/* ---- Result block (base + 0x80, 16 words) -------------------------------- */
#define C906L_RES_MAGIC_W    0u
#define C906L_RES_SEQ_W      1u  /* echo of C906L_CMD_SEQ_W */
#define C906L_RES_STATUS_W   2u  /* C906L_STATUS_* */
#define C906L_RES_OUT0_W     3u  /* float bits */
#define C906L_RES_OUT1_W     4u  /* float bits */
#define C906L_RES_OUT2_W     5u  /* float bits */
#define C906L_RES_OUT3_W     6u  /* float bits */
#define C906L_RES_TICKS_W    7u
/* words 8..15 reserved (must be zero) */

/* ---- Opcodes ------------------------------------------------------------- */
#define C906L_OP_RESERVED        0u   /* never used on the wire */
#define C906L_OP_KALMAN          1u   /* args z,q,r -> out x,p; r > 0 */
#define C906L_OP_RLS             2u   /* args p0,p1,y -> out theta0,theta1 */
#define C906L_OP_TICKS           3u   /* no args -> out ticks (float), res ticks */
#define C906L_OP_RESV_NUM_FIRST  4u   /* 4..15 reserved for numeric ops */
#define C906L_OP_RESV_NUM_LAST   15u
#define C906L_OP_RESV_SYS_FIRST  16u  /* 16..255 reserved for system ops */
#define C906L_OP_RESV_SYS_LAST   255u
/* >= 256 reserved for future/vendor ops; unknown op -> STATUS_UNSUPPORTED_OP */

#define C906L_OP_IS_DEFINED(op) \
	((op) == C906L_OP_KALMAN || (op) == C906L_OP_RLS || (op) == C906L_OP_TICKS)

/* ---- Result status codes ------------------------------------------------- */
#define C906L_STATUS_OK               0u
#define C906L_STATUS_UNSUPPORTED_OP   1u /* unknown/reserved opcode, no effect */
#define C906L_STATUS_INVALID_ARGUMENT 2u
#define C906L_STATUS_BUSY             3u
#define C906L_STATUS_INTERNAL         4u
#define C906L_STATUS_RESV_FIRST       16u

/* ---- Argument limits (host side validates before writing) ---------------- */
#define C906L_ARG_MAX_ABS 1000000.0f /* |arg| <= 1e6, finite */
/* Kalman requires r > 0. All values must be finite (no NaN/Inf). */
/* Recommended host timeout: 500 ms (C906L task period is 100 ms). */

/* ---- Versioning / compatibility rules ------------------------------------ */
/* - MAJOR change: incompatible layout or semantics of an existing field/op. */
/* - MINOR change: additive only, using reserved words/opcodes/status codes. */
/* - Readers must ignore unknown reserved words and unknown status >= 16.    */
/* - Writers must zero all reserved words they do not own.                  */
/* - Hosts accept firmware with ABI word 0 (legacy) or MAJOR 1; a host      */
/*   requiring a feature must check the corresponding opcode/status/version. */
/* - Unknown opcodes must never have side effects; firmware answers with     */
/*   C906L_STATUS_UNSUPPORTED_OP and echo the sequence number.              */

#ifdef __cplusplus
}
#endif

#endif /* C906L_ABI_H */
