// SPDX-License-Identifier: LicenseRef-CPUL-1.1
/*
 * XTheadVector helpers for corbian-xt-context-test.
 * This translation unit MUST be compiled with -march=rv64gc_xtheadvector.
 *
 * Canary registers v16..v23 are never touched by the arithmetic helper
 * (which uses v1..v3), so a canary mismatch indicates that the kernel lost
 * vector state across preemption or signal delivery/return.  The clobber
 * helper overwrites v1..v31 and is called from the signal handler to prove
 * that the kernel restores the interrupted task's vector state on sigreturn.
 */
#include <stdint.h>
#include <stddef.h>

#define CX_STR_IMPL(x) #x
#define CX_STR(x) CX_STR_IMPL(x)

static long get_reg(int i)
{
	long r = -1;

	asm volatile("th.vsetvli t0, zero, e32, m1" ::: "t0", "memory");
	switch (i) {
#define CX_GET(N) \
	case N: asm volatile("th.vmv.x.s %0, v" CX_STR(N) : "=&r"(r) : : "memory"); break;
	CX_GET(16) CX_GET(17) CX_GET(18) CX_GET(19)
	CX_GET(20) CX_GET(21) CX_GET(22) CX_GET(23)
#undef CX_GET
	default:
		break;
	}
	return r;
}

void corbian_xt_canary_set(uint32_t seed)
{
	asm volatile("th.vsetvli t0, zero, e32, m1" ::: "t0", "memory");
	for (int i = 16; i <= 23; i++) {
		uint32_t val = seed + (uint32_t)i * 0x1111u;

		switch (i) {
#define CX_SET(N) \
		case N: asm volatile("th.vmv.v.x v" CX_STR(N) ", %0" \
				     :: "r"(val) : "v" CX_STR(N), "memory"); break;
		CX_SET(16) CX_SET(17) CX_SET(18) CX_SET(19)
		CX_SET(20) CX_SET(21) CX_SET(22) CX_SET(23)
#undef CX_SET
		default:
			break;
		}
	}
}

int corbian_xt_canary_check(uint32_t seed)
{
	int mism = 0;

	asm volatile("th.vsetvli t0, zero, e32, m1" ::: "t0", "memory");
	for (int i = 16; i <= 23; i++) {
		uint32_t expect = seed + (uint32_t)i * 0x1111u;

		if ((uint32_t)get_reg(i) != expect)
			mism++;
	}
	return mism;
}

/* Small e32,m1 vector add using v1..v3 (n = 16 elements, any VLEN). */
int corbian_xt_vadd_check(uint32_t iter)
{
	int32_t a[16], b[16], out[16];
	size_t n = 16;
	const int32_t *pa = a, *pb = b;
	int32_t *po = out;

	for (int j = 0; j < 16; j++) {
		a[j] = (int32_t)(iter * 16u + (uint32_t)j);
		b[j] = (int32_t)((uint32_t)j * 3u + 7u);
		out[j] = 0;
	}
	while (n) {
		long vl;

		asm volatile(
			"th.vsetvli %[vl], %[avl], e32, m1\n\t"
			"th.vle.v v1, (%[pa])\n\t"
			"th.vle.v v2, (%[pb])\n\t"
			"th.vadd.vv v3, v1, v2\n\t"
			"th.vse.v v3, (%[po])"
			: [vl] "=&r"(vl)
			: [avl] "r"(n), [pa] "r"(pa), [pb] "r"(pb), [po] "r"(po)
			: "v1", "v2", "v3", "memory");
		pa += vl;
		pb += vl;
		po += vl;
		n -= (size_t)vl;
	}
	for (int j = 0; j < 16; j++) {
		if (out[j] != a[j] + b[j])
			return 1;
	}
	return 0;
}

/* Overwrite v1..v31 with a known pattern; called from the signal handler. */
void corbian_xt_clobber_all(void)
{
	uint32_t val = 0xdeadbeefu;

	asm volatile(
		"th.vsetvli t0, zero, e32, m1\n\t"
#define CX_CLOB(N) "th.vmv.v.x v" CX_STR(N) ", %0\n\t"
		CX_CLOB(1) CX_CLOB(2) CX_CLOB(3) CX_CLOB(4) CX_CLOB(5) CX_CLOB(6)
		CX_CLOB(7) CX_CLOB(8) CX_CLOB(9) CX_CLOB(10) CX_CLOB(11) CX_CLOB(12)
		CX_CLOB(13) CX_CLOB(14) CX_CLOB(15) CX_CLOB(16) CX_CLOB(17) CX_CLOB(18)
		CX_CLOB(19) CX_CLOB(20) CX_CLOB(21) CX_CLOB(22) CX_CLOB(23) CX_CLOB(24)
		CX_CLOB(25) CX_CLOB(26) CX_CLOB(27) CX_CLOB(28) CX_CLOB(29) CX_CLOB(30)
		CX_CLOB(31)
#undef CX_CLOB
		: : "r"(val)
		: "t0",
		  "v1", "v2", "v3", "v4", "v5", "v6", "v7", "v8", "v9", "v10",
		  "v11", "v12", "v13", "v14", "v15", "v16", "v17", "v18", "v19",
		  "v20", "v21", "v22", "v23", "v24", "v25", "v26", "v27", "v28",
		  "v29", "v30", "v31", "memory");
}
