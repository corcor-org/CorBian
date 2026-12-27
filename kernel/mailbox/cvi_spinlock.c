// SPDX-License-Identifier: GPL-2.0-only
/*
 * Copyright (c) 2026 CorBian contributors.
 * Original CorBian implementation of the SG2000 spinlock helper,
 * licensed under GPL-2.0-only for Linux kernel compatibility.
 * See LICENSES/GPL-2.0.
 */
#include <linux/delay.h>
#include "cvi_spinlock.h"

/* Process context, one Linux sender. Never take this from an IRQ. */
int cvi_lock_acquire(struct cvi_lock *lock)
{
	int i;

	if (!++lock->tag)
		++lock->tag;
	for (i = 0; i < 64; i++) {
		writew(lock->tag, lock->field);
		if (readw(lock->field) == lock->tag)
			return 0;
		udelay(1);
	}
	return -EBUSY;
}

int cvi_lock_release(struct cvi_lock *lock)
{
	if (readw(lock->field) != lock->tag)
		return -EIO;
	writew(lock->tag, lock->field);
	return 0;
}
