// SPDX-License-Identifier: LicenseRef-CPUL-1.0
/*
 * corbian-mailbox-ping - SG2000 Linux <-> C906L CMDQU mailbox round-trip test.
 *
 * Uses the standard 8-byte CMDQU wire header on /dev/cvi-rtos-cmdqu:
 *   ip_id = 6 (IP_SYSTEM), cmd_id = 0x56 (SYS_CMD_INFO_RTOS), block = 1,
 *   resv = timeout in ms, param_ptr = 0.
 * A successful reply must keep ip_id/cmd/block, report both valid bytes
 * (linux_valid=1, rtos_valid=1) in resv and return param_ptr = 0.
 * Usage: corbian-mailbox-ping [count]   (default 1000)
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

int main(int argc, char **argv)
{
	int count = argc > 1 ? atoi(argv[1]) : 1000;
	int fd, ok = 0, bad = 0, err = 0;
	uint64_t sum = 0, min = ~0ull, max = 0;

	if (count < 1)
		count = 1;
	fd = open(CMDQU_DEV, O_RDWR);
	if (fd < 0) {
		perror("open " CMDQU_DEV);
		return 2;
	}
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
			ok++;
			sum += dt;
			if (dt < min)
				min = dt;
			if (dt > max)
				max = dt;
		} else {
			if (bad < 3)
				fprintf(stderr,
					"bad reply[%d]: ip=%u cmd=0x%02x resv=0x%04x ptr=0x%08x\n",
					i, w.ip_id, w.cmd, w.resv, w.param_ptr);
			bad++;
		}
	}
	printf("mailbox ping: n=%d ok=%d bad=%d err=%d avg=%.1fus min=%.1fus max=%.1fus\n",
	       count, ok, bad, err,
	       ok ? (double)sum / ok / 1000.0 : 0.0,
	       ok ? (double)min / 1000.0 : 0.0,
	       ok ? (double)max / 1000.0 : 0.0);
	close(fd);
	return (ok == count) ? 0 : 1;
}
