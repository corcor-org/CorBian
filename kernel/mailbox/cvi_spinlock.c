// SPDX-License-Identifier: LicenseRef-CPUL-1.0
/*
 * Copyright (c) 2026 CorBian contributors. All rights reserved.
 * Original CorBian implementation under CPUL-1.0: free Personal Edition
 * only for natural persons for private non-commercial use; organizations
 * (incl. associations) and commercial use require a Professional Edition
 * license; redistribution requires written permission. See LICENSE and
 * LICENSES/CPUL-1.0.txt.
 */
#include <linux/delay.h>
#include "cvi_spinlock.h"

/* Process context, one Linux sender. Never take this from an IRQ. */
int cvi_lock_acquire(struct cvi_lock *lock)
{
	int i;

	if (!++lock->token)
		++lock->token;
	for (i = 0; i < 64; i++) {
		writew(lock->token, lock->field);
		if (readw(lock->field) == lock->token)
			return 0;
		udelay(1);
	}
	return -EBUSY;
}

int cvi_lock_release(struct cvi_lock *lock)
{
	if (readw(lock->field) != lock->token)
		return -EIO;
	writew(lock->token, lock->field);
	return 0;
}
