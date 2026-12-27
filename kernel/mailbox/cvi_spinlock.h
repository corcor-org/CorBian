/* SPDX-License-Identifier: GPL-2.0-only */
/* Copyright (c) 2026 CorBian contributors. Original CorBian implementation; GPL-2.0-only. */
#ifndef CORBIAN_CVI_SPINLOCK_H
#define CORBIAN_CVI_SPINLOCK_H
#include <linux/io.h>
/* SPIN_MBOX is field 4. Linux uses the low byte, RTOS the high byte. */
struct cvi_lock {
	void __iomem *field;
	u8 tag;
};
int cvi_lock_acquire(struct cvi_lock *lock);
int cvi_lock_release(struct cvi_lock *lock);
#endif
