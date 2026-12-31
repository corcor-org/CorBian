// SPDX-License-Identifier: LicenseRef-CPUL-1.0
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

#define SHM_BASE   0x9FEF0000UL
#define SHM_SIZE   0x1000UL
#define HB_MAGIC   0x54434C48u   /* "TCLH" */
#define CMD_MAGIC  0x434D4421u   /* "CMD!" */
#define RES_MAGIC  0x52455321u   /* "RES!" */
#define LOCK_FILE  "/run/thermalclaw/c906l.lock"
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

static int run_op(uint32_t op, float a, float b, float c, uint32_t *res)
{
	uint32_t seq = next_seq();

	shm[0x40 / 4] = CMD_MAGIC;
	shm[0x44 / 4] = seq;
	shm[0x48 / 4] = op;
	shm[0x4c / 4] = f2u(a);
	shm[0x50 / 4] = f2u(b);
	shm[0x54 / 4] = f2u(c);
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

int main(int argc, char **argv)
{
	uint32_t res[8];

	if (argc < 2)
		fail("usage: c906l-ctrl status|heartbeat|ticks|kalman z q r|rls p0 p1 y");

	open_shm();

	if (!strcmp(argv[1], "status")) {
		if (shm[0] != HB_MAGIC)
			fail("heartbeat magic missing");
		printf("{\"status\":\"ok\",\"magic\":\"TCLH\",\"seq\":%u,\"ticks\":%u,"
		       "\"running\":%u,\"kalman_x\":%.6f,\"rls_theta0\":%.6f,"
		       "\"rls_theta1\":%.6f,\"kalman_p\":%.6f,\"last_cmd\":%u}\n",
		       shm[1], shm[2], shm[3], u2f(shm[4]), u2f(shm[5]), u2f(shm[6]),
		       u2f(shm[8]), shm[7]);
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
		if (run_op(3, 0, 0, 0, res))
			fail("timeout waiting for ticks");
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
		if (run_op(1, z, q, r, res))
			fail("timeout waiting for kalman");
		printf("{\"status\":\"ok\",\"op\":1,\"seq\":%u,\"filter_status\":%u,"
		       "\"x\":%.6f,\"p\":%.6f}\n", res[1], res[2], u2f(res[3]), u2f(res[4]));
		return 0;
	}

	if (!strcmp(argv[1], "rls")) {
		float p0, p1, y;
		if (argc != 5 || parse_float(argv[2], &p0) || parse_float(argv[3], &p1) ||
		    parse_float(argv[4], &y))
			fail("rls needs numeric p0 p1 y");
		if (run_op(2, p0, p1, y, res))
			fail("timeout waiting for rls");
		printf("{\"status\":\"ok\",\"op\":2,\"seq\":%u,\"filter_status\":%u,"
		       "\"theta0\":%.6f,\"theta1\":%.6f,\"ticks\":%u}\n",
		       res[1], res[2], u2f(res[3]), u2f(res[4]), res[7]);
		return 0;
	}

	fail("unknown command");
	return 2;
}
