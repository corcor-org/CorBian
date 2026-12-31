// SPDX-License-Identifier: LicenseRef-CPUL-1.1
/*
 * corbian-xt-context-test - XTheadVector kernel context preservation test.
 *
 * Why this test exists:
 *   Linux/RISC-V intentionally discards user vector registers on every
 *   syscall entry (riscv_v_vstate_discard() in do_trap_ecall_u), and the
 *   psABI treats vector registers as caller-saved.  Therefore a test that
 *   expects vector register values to survive fork()/raise() checks only
 *   that kernel policy, not context save/restore.  This test checks the
 *   kernel paths that MUST preserve vector state:
 *     1. local set/read (baseline, no kernel transition)
 *     2. involuntary preemption between two threads (no syscalls in loop)
 *     3. asynchronous timer signal, handler without vector instructions
 *     4. asynchronous timer signal whose handler clobbers v1..v31
 *   The canary lives in v16..v23; arithmetic helpers use v1..v3 only.
 */
#define _GNU_SOURCE
#include <pthread.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <sys/time.h>
#include <unistd.h>

void corbian_xt_canary_set(uint32_t seed);
int corbian_xt_canary_check(uint32_t seed);
int corbian_xt_vadd_check(uint32_t iter);
void corbian_xt_clobber_all(void);

static int pass, fail;

static void report(const char *name, int ok, const char *detail)
{
	printf("%s  %s%s%s\n", ok ? "PASS" : "FAIL", name,
	       detail && *detail ? ": " : "", detail ? detail : "");
	fflush(stdout);
	if (ok)
		pass++;
	else
		fail++;
}

struct worker_arg {
	uint32_t seed;
	unsigned long iterations;
	unsigned long bad_canary;
	unsigned long bad_ops;
	pthread_barrier_t *barrier;
};

static void *worker(void *p)
{
	struct worker_arg *a = p;

	/* Barrier before setting the canary; no syscalls after this point. */
	pthread_barrier_wait(a->barrier);
	corbian_xt_canary_set(a->seed);
	for (unsigned long i = 0; i < a->iterations; i++) {
		if (corbian_xt_vadd_check((uint32_t)i))
			a->bad_ops++;
		if (corbian_xt_canary_check(a->seed))
			a->bad_canary++;
	}
	return NULL;
}

static volatile sig_atomic_t sig_count;
static volatile sig_atomic_t sig_clobber;

static void sig_handler(int sig)
{
	(void)sig;
	if (sig_clobber)
		corbian_xt_clobber_all();
	sig_count++;
}

static int timer_signal_test(int clobber, int *signals_out,
			     unsigned long *bad_out)
{
	struct sigaction sa;
	struct itimerval it, off;
	unsigned long bad = 0;
	unsigned long iterations = 5000000UL;
	uint32_t seed = 0x13572468u;

	memset(&sa, 0, sizeof(sa));
	sa.sa_handler = sig_handler;
	sigemptyset(&sa.sa_mask);
	if (sigaction(SIGALRM, &sa, NULL) != 0)
		return -1;
	memset(&it, 0, sizeof(it));
	it.it_value.tv_usec = 2000;
	it.it_interval.tv_usec = 2000;
	sig_count = 0;
	sig_clobber = clobber;
	if (setitimer(ITIMER_REAL, &it, NULL) != 0)
		return -1;
	/* Syscalls done; canary must survive all signal round trips now. */
	corbian_xt_canary_set(seed);
	for (unsigned long i = 0; i < iterations; i++) {
		if (corbian_xt_canary_check(seed))
			bad++;
	}
	memset(&off, 0, sizeof(off));
	setitimer(ITIMER_REAL, &off, NULL);
	if (signals_out)
		*signals_out = (int)sig_count;
	if (bad_out)
		*bad_out = bad;
	return 0;
}

int main(void)
{
	char detail[160];

	/* 1: baseline */
	corbian_xt_canary_set(0x11110000u);
	report("local vector canary v16..v23",
	       corbian_xt_canary_check(0x11110000u) == 0,
	       "no kernel transition");

	/* 2: preemption between two threads, no syscalls inside loop */
	pthread_t th[2];
	struct worker_arg args[2];
	pthread_barrier_t barrier;

	memset(args, 0, sizeof(args));
	pthread_barrier_init(&barrier, NULL, 2);
	for (int i = 0; i < 2; i++) {
		args[i].seed = (i == 0) ? 0xaaa00000u : 0xbbb00000u;
		args[i].iterations = 400000UL;
		args[i].barrier = &barrier;
	}
	pthread_create(&th[0], NULL, worker, &args[0]);
	pthread_create(&th[1], NULL, worker, &args[1]);
	pthread_join(th[0], NULL);
	pthread_join(th[1], NULL);
	pthread_barrier_destroy(&barrier);
	snprintf(detail, sizeof(detail),
		 "thread0 canary_bad=%lu op_bad=%lu; thread1 canary_bad=%lu op_bad=%lu",
		 args[0].bad_canary, args[0].bad_ops,
		 args[1].bad_canary, args[1].bad_ops);
	report("preemption context switch (2 threads, no syscalls in loop)",
	       args[0].bad_canary == 0 && args[1].bad_canary == 0 &&
	       args[0].bad_ops == 0 && args[1].bad_ops == 0, detail);

	/* 3: timer signals, handler does not touch vector registers */
	int signals = 0;
	unsigned long bad = 0;

	if (timer_signal_test(0, &signals, &bad) == 0) {
		snprintf(detail, sizeof(detail), "signals=%d bad_checks=%lu",
			 signals, bad);
		report("signal context (handler without vector ops)",
		       bad == 0 && signals > 0, detail);
	} else {
		report("signal context (handler without vector ops)", 0,
		       "setitimer/sigaction failed");
	}

	/* 4: timer signals, handler clobbers v1..v31 */
	signals = 0;
	bad = 0;
	if (timer_signal_test(1, &signals, &bad) == 0) {
		snprintf(detail, sizeof(detail), "signals=%d bad_checks=%lu",
			 signals, bad);
		report("signal context (handler clobbers v1..v31)",
		       bad == 0 && signals > 0, detail);
	} else {
		report("signal context (handler clobbers v1..v31)", 0,
		       "setitimer/sigaction failed");
	}

	printf("SUMMARY pass=%d fail=%d\n", pass, fail);
	return fail == 0 ? 0 : 1;
}
