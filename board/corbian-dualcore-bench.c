// SPDX-License-Identifier: LicenseRef-CPUL-1.1
/*
 * corbian-dualcore-bench - measurements for the two SG2000 cores.
 *
 * The C906 Linux core is exercised with a tight scalar dependency chain
 * (--cpu-bench SECONDS); the C906L RTOS core is exercised through the CMDQU
 * mailbox on /dev/cvi-rtos-cmdqu (--mailbox COUNT) using the standard 8-byte
 * wire header: ip_id=6 (IP_SYSTEM), cmd_id=0x56 (SYS_CMD_INFO_RTOS),
 * block=1, timeout in resv, param_ptr=0. The round-trip time measured here
 * includes Linux driver, IRQ and mailbox transfer time; it is not an RTOS
 * internal latency measurement.
 */
#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <time.h>
#include <unistd.h>

#define CMDQU_DEV "/dev/cvi-rtos-cmdqu"
#define CMDQU_SEND_WAIT _IOW('r', 4, unsigned long)

typedef struct __attribute__((packed)) {
	uint8_t ip_id;
	uint8_t cmd;		/* bits 0..6: cmd_id, bit 7: block */
	uint16_t resv;		/* request: timeout ms; reply: two valid bytes */
	uint32_t param_ptr;
} cmdqu_wire_t;

static uint64_t now_ns(void)
{
	struct timespec ts;

	clock_gettime(CLOCK_MONOTONIC, &ts);
	return (uint64_t)ts.tv_sec * 1000000000ull + (uint64_t)ts.tv_nsec;
}

static int cmp_u64(const void *a, const void *b)
{
	uint64_t x = *(const uint64_t *)a;
	uint64_t y = *(const uint64_t *)b;

	return (x > y) - (x < y);
}

static uint64_t pct(const uint64_t *s, size_t n, unsigned int p)
{
	size_t rank;

	if (!n)
		return 0;
	rank = ((size_t)p * n + 99) / 100;	/* nearest-rank */
	if (!rank)
		rank = 1;
	if (rank > n)
		rank = n;
	return s[rank - 1];
}

static int run_mailbox(int count)
{
	uint64_t *samples;
	uint64_t t_start, t_end, sum = 0;
	int fd, ok = 0, bad = 0, err = 0;

	if (count < 1)
		count = 1;
	samples = calloc((size_t)count, sizeof(*samples));
	if (!samples) {
		fprintf(stderr, "out of memory\n");
		return 2;
	}
	fd = open(CMDQU_DEV, O_RDWR);
	if (fd < 0) {
		perror("open " CMDQU_DEV);
		free(samples);
		return 2;
	}
	t_start = now_ns();
	for (int i = 0; i < count; i++) {
		cmdqu_wire_t w;
		uint64_t t0, dt;
		uint8_t cmd_id, block, lv, rv;
		int rc;

		memset(&w, 0, sizeof(w));
		w.ip_id = 6;
		w.cmd = 0x80 | 0x56;
		w.resv = 1000;
		w.param_ptr = 0;
		t0 = now_ns();
		rc = ioctl(fd, CMDQU_SEND_WAIT, &w);
		dt = now_ns() - t0;
		if (rc < 0) {
			err++;
			continue;
		}
		cmd_id = w.cmd & 0x7f;
		block = (w.cmd >> 7) & 1;
		lv = w.resv & 0xff;
		rv = (w.resv >> 8) & 0xff;
		if (w.ip_id == 6 && cmd_id == 0x56 && block == 1 &&
		    lv == 1 && rv == 1 && w.param_ptr == 0) {
			samples[ok++] = dt;
			sum += dt;
		} else {
			if (bad < 3)
				fprintf(stderr,
					"bad reply[%d]: ip=%u cmd=0x%02x resv=0x%04x ptr=0x%08x\n",
					i, w.ip_id, w.cmd, w.resv, w.param_ptr);
			bad++;
		}
	}
	t_end = now_ns();
	close(fd);
	if (ok) {
		double elapsed_s = (double)(t_end - t_start) / 1e9;

		qsort(samples, (size_t)ok, sizeof(*samples), cmp_u64);
		printf("mailbox: n=%d ok=%d bad=%d err=%d min_us=%.1f "
		       "avg_us=%.1f p50_us=%.1f p95_us=%.1f p99_us=%.1f "
		       "max_us=%.1f throughput_pps=%.1f\n",
		       count, ok, bad, err,
		       (double)samples[0] / 1000.0,
		       (double)sum / (double)ok / 1000.0,
		       (double)pct(samples, (size_t)ok, 50) / 1000.0,
		       (double)pct(samples, (size_t)ok, 95) / 1000.0,
		       (double)pct(samples, (size_t)ok, 99) / 1000.0,
		       (double)samples[ok - 1] / 1000.0,
		       elapsed_s > 0.0 ? (double)ok / elapsed_s : 0.0);
	} else {
		printf("mailbox: n=%d ok=0 bad=%d err=%d\n", count, bad, err);
	}
	free(samples);
	return (ok == count) ? 0 : 1;
}

static int run_cpu_bench(double seconds)
{
	const uint64_t chunk = 1u << 16;
	uint64_t t_start, t_end, total = 0, x = 0x9e3779b97f4a7c15ull;
	volatile uint64_t sink;

	if (seconds <= 0.0)
		seconds = 1.0;
	t_start = now_ns();
	for (;;) {
		for (uint64_t i = 0; i < chunk; i++) {
			x = x * 6364136223846793005ull + 1442695040888963407ull;
			x ^= x >> 29;
			__asm__ volatile("" : "+r"(x));
		}
		total += chunk;
		t_end = now_ns();
		if ((double)(t_end - t_start) / 1e9 >= seconds)
			break;
	}
	sink = x;
	(void)sink;
	printf("cpu_bench: secs=%.3f iterations=%llu iterations_per_sec=%.1f checksum=0x%016llx\n",
	       (double)(t_end - t_start) / 1e9,
	       (unsigned long long)total,
	       (double)total / ((double)(t_end - t_start) / 1e9),
	       (unsigned long long)x);
	return 0;
}

int main(int argc, char **argv)
{
	if (argc < 3) {
		fprintf(stderr,
			"usage: %s --mailbox COUNT | --cpu-bench SECONDS\n",
			argv[0]);
		return 2;
	}
	if (!strcmp(argv[1], "--mailbox"))
		return run_mailbox(atoi(argv[2]));
	if (!strcmp(argv[1], "--cpu-bench"))
		return run_cpu_bench(atof(argv[2]));
	fprintf(stderr, "unknown mode: %s\n", argv[1]);
	return 2;
}
