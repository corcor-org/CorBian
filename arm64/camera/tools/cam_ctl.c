// SPDX-License-Identifier: GPL-2.0-only
/*
 * cam_ctl - list/set OV5647 V4L2 sensor controls before starting a stream.
 * Static AArch64 helper for the Milk-V Duo S ARM64 camera stack.
 */
#include <errno.h>
#include <fcntl.h>
#include <linux/videodev2.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <unistd.h>

static int xioctl(int fd, unsigned long req, void *arg)
{
	int r;

	do {
		r = ioctl(fd, req, arg);
	} while (r == -1 && errno == EINTR);
	return r;
}

static void print_ctrl(int fd, uint32_t id, const char *label)
{
	struct v4l2_queryctrl qc;
	struct v4l2_control c;

	memset(&qc, 0, sizeof(qc));
	qc.id = id;
	if (xioctl(fd, VIDIOC_QUERYCTRL, &qc) < 0) {
		printf("  %-16s id=0x%x: not available (%s)\n", label, id, strerror(errno));
		return;
	}
	memset(&c, 0, sizeof(c));
	c.id = id;
	if (xioctl(fd, VIDIOC_G_CTRL, &c) < 0)
		printf("  %-16s id=0x%x '%s' min=%d max=%d def=%d cur=n/a (%s)\n",
		       label, id, qc.name, qc.minimum, qc.maximum, qc.default_value,
		       strerror(errno));
	else
		printf("  %-16s id=0x%x '%s' min=%d max=%d step=%d def=%d cur=%d\n",
		       label, id, qc.name, qc.minimum, qc.maximum, qc.step,
		       qc.default_value, c.value);
}

static int set_ctrl(int fd, uint32_t id, int value, const char *label)
{
	struct v4l2_queryctrl qc;
	struct v4l2_control c;

	memset(&qc, 0, sizeof(qc));
	qc.id = id;
	if (xioctl(fd, VIDIOC_QUERYCTRL, &qc) < 0) {
		fprintf(stderr, "set %s: QUERYCTRL 0x%x: %s\n", label, id, strerror(errno));
		return -1;
	}
	if (value < qc.minimum || value > qc.maximum) {
		fprintf(stderr, "set %s=%d out of range [%d,%d] (%s)\n",
			label, value, qc.minimum, qc.maximum, qc.name);
		return -1;
	}
	memset(&c, 0, sizeof(c));
	c.id = id;
	c.value = value;
	if (xioctl(fd, VIDIOC_S_CTRL, &c) < 0) {
		fprintf(stderr, "set %s=%d: S_CTRL: %s\n", label, value, strerror(errno));
		return -1;
	}
	memset(&c, 0, sizeof(c));
	c.id = id;
	if (xioctl(fd, VIDIOC_G_CTRL, &c) == 0)
		printf("SET %-16s id=0x%x '%s' = %d (range %d..%d)\n",
		       label, id, qc.name, c.value, qc.minimum, qc.maximum);
	else
		printf("SET %-16s id=0x%x = %d (readback failed: %s)\n",
		       label, id, value, strerror(errno));
	return 0;
}

static void list_all(int fd)
{
	struct v4l2_queryctrl qc;
	unsigned int next = V4L2_CTRL_FLAG_NEXT_CTRL;

	printf("Controls:\n");
	while (1) {
		memset(&qc, 0, sizeof(qc));
		qc.id = next;
		if (xioctl(fd, VIDIOC_QUERYCTRL, &qc) < 0)
			break;
		if (qc.flags & V4L2_CTRL_FLAG_DISABLED) {
			next = qc.id | V4L2_CTRL_FLAG_NEXT_CTRL;
			continue;
		}
		printf("  id=0x%x type=%u '%s' min=%d max=%d step=%d def=%d",
		       qc.id, qc.type, qc.name, qc.minimum, qc.maximum,
		       qc.step, qc.default_value);
		if (qc.type == V4L2_CTRL_TYPE_INTEGER ||
		    qc.type == V4L2_CTRL_TYPE_BOOLEAN ||
		    qc.type == V4L2_CTRL_TYPE_MENU ||
		    qc.type == V4L2_CTRL_TYPE_INTEGER_MENU) {
			struct v4l2_control c = { .id = qc.id };

			if (xioctl(fd, VIDIOC_G_CTRL, &c) == 0)
				printf(" cur=%d", c.value);
		}
		printf("\n");
		next = qc.id | V4L2_CTRL_FLAG_NEXT_CTRL;
	}
}

static void usage(const char *p)
{
	fprintf(stderr,
		"Usage: %s [--sensor PATH] [--list] [options]\n"
		"  --sensor PATH         default /dev/v4l-subdev2\n"
		"  --list                dump all controls\n"
		"  --vblank N            V4L2_CID_VBLANK (set before --exposure if both)\n"
		"  --exposure N          V4L2_CID_EXPOSURE\n"
		"  --gain N              V4L2_CID_ANALOGUE_GAIN (16..1023, default 32)\n"
		"  --auto-exposure 0|1   V4L2_CID_EXPOSURE_AUTO (1=manual)\n"
		"  --auto-gain 0|1       V4L2_CID_AUTOGAIN (0=manual)\n"
		"  --test-pattern N      0 off, 1 bars, 2 squares, 3 random\n"
		"  --hflip 0|1 --vflip 0|1\n"
		"Values are latched when the next stream starts; verify with --list.\n",
		p);
}

int main(int argc, char **argv)
{
	const char *sensor = "/dev/v4l-subdev2";
	int vblank = -1, exposure = -1, gain = -1, auto_exp = -1, auto_gain = -1;
	int pattern = -1, hflip = -1, vflip = -1, list = 0;
	int fd, i, ret = 0;

	for (i = 1; i < argc; i++) {
		if (!strcmp(argv[i], "--sensor") && i + 1 < argc) sensor = argv[++i];
		else if (!strcmp(argv[i], "--list")) list = 1;
		else if (!strcmp(argv[i], "--vblank") && i + 1 < argc) vblank = atoi(argv[++i]);
		else if (!strcmp(argv[i], "--exposure") && i + 1 < argc) exposure = atoi(argv[++i]);
		else if (!strcmp(argv[i], "--gain") && i + 1 < argc) gain = atoi(argv[++i]);
		else if (!strcmp(argv[i], "--auto-exposure") && i + 1 < argc) auto_exp = atoi(argv[++i]);
		else if (!strcmp(argv[i], "--auto-gain") && i + 1 < argc) auto_gain = atoi(argv[++i]);
		else if (!strcmp(argv[i], "--test-pattern") && i + 1 < argc) pattern = atoi(argv[++i]);
		else if (!strcmp(argv[i], "--hflip") && i + 1 < argc) hflip = atoi(argv[++i]);
		else if (!strcmp(argv[i], "--vflip") && i + 1 < argc) vflip = atoi(argv[++i]);
		else if (!strcmp(argv[i], "--help") || !strcmp(argv[i], "-h")) { usage(argv[0]); return 0; }
		else { fprintf(stderr, "unknown argument: %s\n", argv[i]); usage(argv[0]); return 2; }
	}

	setvbuf(stdout, NULL, _IONBF, 0);
	fd = open(sensor, O_RDWR | O_CLOEXEC);
	if (fd < 0) {
		fprintf(stderr, "open %s: %s\n", sensor, strerror(errno));
		return 1;
	}
	printf("sensor %s\n", sensor);
	if (list)
		list_all(fd);
	if (vblank >= 0 && set_ctrl(fd, V4L2_CID_VBLANK, vblank, "vblank")) ret = 1;
	if (exposure >= 0 && set_ctrl(fd, V4L2_CID_EXPOSURE, exposure, "exposure")) ret = 1;
	if (gain >= 0 && set_ctrl(fd, V4L2_CID_ANALOGUE_GAIN, gain, "gain")) ret = 1;
	if (auto_exp >= 0 && set_ctrl(fd, V4L2_CID_EXPOSURE_AUTO, auto_exp, "auto_exposure")) ret = 1;
	if (auto_gain >= 0 && set_ctrl(fd, V4L2_CID_AUTOGAIN, auto_gain, "auto_gain")) ret = 1;
	if (pattern >= 0 && set_ctrl(fd, V4L2_CID_TEST_PATTERN, pattern, "test_pattern")) ret = 1;
	if (hflip >= 0 && set_ctrl(fd, V4L2_CID_HFLIP, hflip, "hflip")) ret = 1;
	if (vflip >= 0 && set_ctrl(fd, V4L2_CID_VFLIP, vflip, "vflip")) ret = 1;

	if (vblank >= 0 || exposure >= 0 || gain >= 0 || auto_exp >= 0 ||
	    auto_gain >= 0 || pattern >= 0 || hflip >= 0 || vflip >= 0) {
		printf("Current sensor state after changes:\n");
		print_ctrl(fd, V4L2_CID_VBLANK, "vblank");
		print_ctrl(fd, V4L2_CID_EXPOSURE, "exposure");
		print_ctrl(fd, V4L2_CID_ANALOGUE_GAIN, "gain");
		print_ctrl(fd, V4L2_CID_EXPOSURE_AUTO, "auto_exposure");
		print_ctrl(fd, V4L2_CID_AUTOGAIN, "auto_gain");
		print_ctrl(fd, V4L2_CID_TEST_PATTERN, "test_pattern");
		print_ctrl(fd, V4L2_CID_HFLIP, "hflip");
		print_ctrl(fd, V4L2_CID_VFLIP, "vflip");
	}
	close(fd);
	return ret;
}
