/* SPDX-License-Identifier: LicenseRef-CPUL-1.0 */
/* Copyright (c) 2026 CorBian contributors. All rights reserved. Original CorBian implementation under CPUL-1.0; private Personal Edition only for natural persons. */
#ifndef CORBIAN_CVI_SPINLOCK_H
#define CORBIAN_CVI_SPINLOCK_H
#include <linux/io.h>
/* SPIN_MBOX is field 4. Linux uses the low byte, RTOS the high byte. */
struct cvi_lock {
	void __iomem *field;
	u8 token;
};
int cvi_lock_acquire(struct cvi_lock *lock);
int cvi_lock_release(struct cvi_lock *lock);
#endif
