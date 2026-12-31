// SPDX-License-Identifier: LicenseRef-CPUL-1.1
// Copyright (c) 2026 CorBian Project <apt@corcor.org>. All rights reserved.
// c906l-ctrl - controlled userspace access to the C906L math shared memory.
//
// The C906L firmware (FreeRTOS heartbeat build) owns 0x9FEF0000 inside the
// reserved 2 MiB window at 0x9FE00000. This tool is the only user-space
// program that maps that page. It serialises every access with flock(2), so
// concurrent agents cannot interleave a command/result pair.
//
// Scope: read status, read heartbeat, query ticks, run Kalman (op 1) or RLS
// (op 2). It never touches other physical memory, never resets the core and
// never loads firmware.
//
// Build: gcc -O2 -Wall -Wextra -o c906l-ctrl c906l-ctrl.c
// Run as root. Output is one JSON object per invocation.

#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/file.h>
#include <sys/mman.h>
#include <time.h>
#include <unistd.h>

#include "c906l_abi.h"

#define SHM_BASE   C906L_SHM_BASE
#define SHM_SIZE   C906L_SHM_SIZE
#define HB_MAGIC   C906L_HB_MAGIC
#define CMD_MAGIC  C906L_CMD_MAGIC
#define RES_MAGIC  C906L_RES_MAGIC
#define LOCK_FILE  "/run/corbian-c906l/c906l.lock"
#define TIMEOUT_MS 500

static int fd_mem = -1;
static int fd_lock = -1;
static volatile uint32_t *shm;

static uint32_t f2u(float f)
{
	union { float f; uint32_t u; } x;
	x.f = f;
	return x.u;
}

static float u2f(uint32_t u)
{
	union { float f; uint32_t u; } x;
	x.u = u;
	return x.f;
}

static void fail(const char *msg)
{
	printf("{\"status\":\"error\",\"error\":\"%s\"}\n", msg);
	exit(1);
}

static void open_shm(void)
{
	fd_mem = open("/dev/mem", O_RDWR | O_SYNC);
	if (fd_mem < 0)
		fail("open /dev/mem failed");
	shm = mmap(NULL, SHM_SIZE, PROT_READ | PROT_WRITE, MAP_SHARED, fd_mem,
		   (off_t)SHM_BASE);
	if (shm == MAP_FAILED)
		fail("mmap failed");
	fd_lock = open(LOCK_FILE, O_RDWR | O_CREAT | O_CLOEXEC, 0600);
	if (fd_lock < 0)
		fail("open lock file failed");
	if (flock(fd_lock, LOCK_EX) != 0)
		fail("flock failed");
}

static uint32_t next_seq(void)
{
	struct timespec ts;
	clock_gettime(CLOCK_MONOTONIC, &ts);
	uint32_t s = (uint32_t)(ts.tv_nsec ^ (ts.tv_sec << 12));
	return s ? s : 1;
}

static int wait_result(uint32_t seq, uint32_t *out)
{
	int waited = 0;
	while (waited < TIMEOUT_MS) {
		if (shm[0x80 / 4] == RES_MAGIC && shm[0x84 / 4] == seq) {
			for (int i = 0; i < 8; i++)
				out[i] = shm[(0x80 + 4 * i) / 4];
			return 0;
		}
		usleep(2000);
		waited += 2;
	}
	return -1;
}

static const char *status_name(uint32_t st)
{
	switch (st) {
	case C906L_STATUS_OK: return "ok";
	case C906L_STATUS_UNSUPPORTED_OP: return "unsupported_op";
	case C906L_STATUS_INVALID_ARGUMENT: return "invalid_argument";
	case C906L_STATUS_BUSY: return "busy";
	case C906L_STATUS_INTERNAL: return "internal";
	default: return "unknown";
	}
}

static void fmt_abi(uint32_t abi, char *buf, size_t n, int *compat)
{
	if (abi == 0) {
		snprintf(buf, n, "legacy-unversioned");
		*compat = 1;
	} else if (C906L_ABI_VERSION_MAJOR_OF(abi) == C906L_ABI_VERSION_MAJOR) {
		snprintf(buf, n, "%u.%u", C906L_ABI_VERSION_MAJOR_OF(abi),
			 C906L_ABI_VERSION_MINOR_OF(abi));
		*compat = 1;
	} else {
		snprintf(buf, n, "unknown-0x%08x", abi);
		*compat = 0;
	}
}

static void result_status(uint32_t op, uint32_t st)
{
	if (st == C906L_STATUS_OK)
		return;
	char msg[160];
	snprintf(msg, sizeof(msg),
		 "firmware rejected op %u (status=%u %s)",
		 op, st, status_name(st));
	fail(msg);
}

static int run_op(uint32_t op, float a, float b, float c, uint32_t *res)
{
	uint32_t seq = next_seq();

	if (!C906L_OP_IS_DEFINED(op))
		return -2;
	shm[C906L_CMD_MAGIC_W] = CMD_MAGIC;
	shm[C906L_CMD_SEQ_W] = seq;
	shm[C906L_CMD_OP_W] = op;
	shm[C906L_CMD_ARG0_W] = f2u(a);
	shm[C906L_CMD_ARG1_W] = f2u(b);
	shm[C906L_CMD_ARG2_W] = f2u(c);
	for (uint32_t w = 6; w < C906L_BLOCK_WORDS; w++)
		shm[C906L_CMD_OFFSET / 4 + w] = 0; /* reserved words zero */
	__sync_synchronize();
	return wait_result(seq, res);
}

static int parse_float(const char *s, float *out)
{
	char *end = NULL;
	double v;

	if (!s || !*s)
		return -1;
	errno = 0;
	v = strtod(s, &end);
	if (errno || !end || *end != '\0' || !isfinite(v) || fabs(v) > 1e6)
		return -1;
	*out = (float)v;
	return 0;
}

static void usage(FILE *out)
{
	fprintf(out,
	    "usage: c906l-ctrl <command> [args]\n"
	    "commands:\n"
	    "  status                         heartbeat, ticks, ABIs and state\n"
	    "  heartbeat                      C906L heartbeat area\n"
	    "  ticks                          C906L tick counters\n"
	    "  kalman <z> <q> <r>             run Kalman step (op 1)\n"
	    "  rls <p0> <p1> <y>              run RLS step (op 2)\n"
	    "  -h, --help                     show this help (no /dev/mem access)\n"
	    "ABI v%d.%d; args are finite numbers, |arg| <= %.0f; output is one JSON object.\n",
	    C906L_ABI_VERSION_MAJOR, C906L_ABI_VERSION_MINOR, (double)C906L_ARG_MAX_ABS);
}

int main(int argc, char **argv)
{
	uint32_t res[8];

	if (argc >= 2 && (!strcmp(argv[1], "-h") || !strcmp(argv[1], "--help"))) {
		usage(stdout);
		return 0;
	}
	if (argc < 2)
		fail("usage: c906l-ctrl status|heartbeat|ticks|kalman z q r|rls p0 p1 y");

	if (strcmp(argv[1], "status") && strcmp(argv[1], "heartbeat") &&
	    strcmp(argv[1], "ticks") && strcmp(argv[1], "kalman") &&
	    strcmp(argv[1], "rls"))
		fail("unknown command (supported: status, heartbeat, ticks, kalman, rls; ABI v1)");

	open_shm();

	if (!strcmp(argv[1], "status")) {
		if (shm[0] != HB_MAGIC)
			fail("heartbeat magic missing");
		uint32_t abi = shm[C906L_HB_OFFSET / 4 + C906L_HB_ABI_VER_W];
		char abibuf[48];
		int abi_compat;
		fmt_abi(abi, abibuf, sizeof(abibuf), &abi_compat);
		printf("{\"status\":\"ok\",\"magic\":\"TCLH\",\"seq\":%u,\"ticks\":%u,"
		       "\"running\":%u,\"kalman_x\":%.6f,\"rls_theta0\":%.6f,"
		       "\"rls_theta1\":%.6f,\"kalman_p\":%.6f,\"last_cmd\":%u,"
		       "\"abi_version\":\"%s\",\"abi_raw\":%u,"
		       "\"abi_compatible\":%s}\n",
		       shm[1], shm[2], shm[3], u2f(shm[4]), u2f(shm[5]), u2f(shm[6]),
		       u2f(shm[8]), shm[7], abibuf, abi, abi_compat ? "true" : "false");
		return 0;
	}

	if (!strcmp(argv[1], "heartbeat")) {
		if (shm[0] != HB_MAGIC)
			fail("heartbeat magic missing");
		uint32_t s0 = shm[1], t0 = shm[2];
		usleep(1000000);
		uint32_t s1 = shm[1], t1 = shm[2];
		printf("{\"status\":\"ok\",\"seq_start\":%u,\"seq_end\":%u,"
		       "\"ticks_start\":%u,\"ticks_end\":%u,\"running\":%u}\n",
		       s0, s1, t0, t1, shm[3]);
		return 0;
	}

	if (!strcmp(argv[1], "ticks")) {
		int _rc = run_op(3, 0, 0, 0, res);
		if (_rc == -2)
			fail("unsupported op");
		else if (_rc)
			fail("timeout waiting for ticks");
		result_status(3, res[C906L_RES_STATUS_W]);
		printf("{\"status\":\"ok\",\"op\":3,\"seq\":%u,\"ticks\":%.0f,"
		       "\"fw_ticks\":%u}\n", res[1], u2f(res[3]), res[7]);
		return 0;
	}

	if (!strcmp(argv[1], "kalman")) {
		float z, q, r;
		if (argc != 5 || parse_float(argv[2], &z) || parse_float(argv[3], &q) ||
		    parse_float(argv[4], &r))
			fail("kalman needs numeric z q r");
		if (r <= 0)
			fail("r must be > 0");
		int _rc = run_op(1, z, q, r, res);
		if (_rc == -2)
			fail("unsupported op");
		else if (_rc)
			fail("timeout waiting for kalman");
		result_status(1, res[C906L_RES_STATUS_W]);
		printf("{\"status\":\"ok\",\"op\":1,\"seq\":%u,\"filter_status\":%u,"
		       "\"x\":%.6f,\"p\":%.6f}\n", res[1], res[2], u2f(res[3]), u2f(res[4]));
		return 0;
	}

	if (!strcmp(argv[1], "rls")) {
		float p0, p1, y;
		if (argc != 5 || parse_float(argv[2], &p0) || parse_float(argv[3], &p1) ||
		    parse_float(argv[4], &y))
			fail("rls needs numeric p0 p1 y");
		int _rc = run_op(2, p0, p1, y, res);
		if (_rc == -2)
			fail("unsupported op");
		else if (_rc)
			fail("timeout waiting for rls");
		result_status(2, res[C906L_RES_STATUS_W]);
		printf("{\"status\":\"ok\",\"op\":2,\"seq\":%u,\"filter_status\":%u,"
		       "\"theta0\":%.6f,\"theta1\":%.6f,\"ticks\":%u}\n",
		       res[1], res[2], u2f(res[3]), u2f(res[4]), res[7]);
		return 0;
	}

	fail("unknown command");
	return 2;
}
