// SPDX-License-Identifier: GPL-2.0-only
/*
 * cam_diag - static AArch64 media topology, subdev and RAW capture diagnostic
 * for the SG2000 OV5647 + CSI-2 + ISP RAW path.
 */
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <linux/media.h>
#include <linux/media-bus-format.h>
#include <linux/v4l2-subdev.h>
#include <linux/videodev2.h>
#include <poll.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <unistd.h>

struct options {
	const char *sensor;
	const char *csi;
	const char *video;
	const char *media;
	const char *out;
	unsigned int width;
	unsigned int height;
	unsigned int timeout_ms;
	unsigned int frames;
	unsigned int code;
	unsigned int skip_frames;
	unsigned int warmup_ms;
	int pattern;
	int vblank;
	int exposure;
	int gain;
	int auto_exposure;
	int auto_gain;
	int hflip;
	int vflip;
	int diag_only;
	int fix_links;
	int no_scan;
};

static int xioctl(int fd, unsigned long req, void *arg)
{
	int r;

	do {
		r = ioctl(fd, req, arg);
	} while (r == -1 && errno == EINTR);
	return r;
}

static void sensor_ctrl_state(int fd, const char *label)
{
	static const struct {
		uint32_t id;
		const char *name;
	} ids[] = {
		{ V4L2_CID_VBLANK, "vblank" },
		{ V4L2_CID_EXPOSURE, "exposure" },
		{ V4L2_CID_ANALOGUE_GAIN, "gain" },
		{ V4L2_CID_EXPOSURE_AUTO, "auto_exposure" },
		{ V4L2_CID_AUTOGAIN, "auto_gain" },
		{ V4L2_CID_TEST_PATTERN, "test_pattern" },
		{ V4L2_CID_HFLIP, "hflip" },
		{ V4L2_CID_VFLIP, "vflip" },
	};
	unsigned int i;

	printf("SENSOR_STATE %s:\n", label);
	for (i = 0; i < sizeof(ids) / sizeof(ids[0]); i++) {
		struct v4l2_queryctrl qc;
		struct v4l2_control c;

		memset(&qc, 0, sizeof(qc));
		qc.id = ids[i].id;
		if (xioctl(fd, VIDIOC_QUERYCTRL, &qc) < 0)
			continue;
		memset(&c, 0, sizeof(c));
		c.id = ids[i].id;
		if (xioctl(fd, VIDIOC_G_CTRL, &c) == 0)
			printf("  %-14s id=0x%x range=%d..%d cur=%d\n",
			       ids[i].name, ids[i].id, qc.minimum, qc.maximum, c.value);
	}
}

static int sensor_set_one(int fd, uint32_t id, int value, const char *name)
{
	struct v4l2_queryctrl qc;
	struct v4l2_control c;

	memset(&qc, 0, sizeof(qc));
	qc.id = id;
	if (xioctl(fd, VIDIOC_QUERYCTRL, &qc) < 0) {
		fprintf(stderr, "SENSOR_CTRL %s: QUERYCTRL 0x%x: %s\n",
			name, id, strerror(errno));
		return -1;
	}
	if (value < qc.minimum || value > qc.maximum) {
		fprintf(stderr, "SENSOR_CTRL %s=%d out of range %d..%d\n",
			name, value, qc.minimum, qc.maximum);
		return -1;
	}
	memset(&c, 0, sizeof(c));
	c.id = id;
	c.value = value;
	if (xioctl(fd, VIDIOC_S_CTRL, &c) < 0) {
		fprintf(stderr, "SENSOR_CTRL %s=%d: S_CTRL: %s\n",
			name, value, strerror(errno));
		return -1;
	}
	if (xioctl(fd, VIDIOC_G_CTRL, &c) == 0)
		printf("SENSOR_CTRL_SET %-14s id=0x%x range=%d..%d val=%d (readback=%d)\n",
		       name, id, qc.minimum, qc.maximum, value, c.value);
	else
		printf("SENSOR_CTRL_SET %-14s id=0x%x val=%d (readback failed)\n",
		       name, id, value);
	return 0;
}

static int apply_sensor_controls(int fd, const struct options *o,
				 const char *phase, int include_flip)
{
	int any = 0, errs = 0;

	if (o->vblank >= 0) {
		any = 1;
		if (sensor_set_one(fd, V4L2_CID_VBLANK, o->vblank, "vblank"))
			errs++;
	}
	if (o->auto_exposure >= 0) {
		any = 1;
		if (sensor_set_one(fd, V4L2_CID_EXPOSURE_AUTO,
				   o->auto_exposure, "auto_exposure"))
			errs++;
	}
	if (o->auto_gain >= 0) {
		any = 1;
		if (sensor_set_one(fd, V4L2_CID_AUTOGAIN,
				   o->auto_gain, "auto_gain"))
			errs++;
	}
	if (o->exposure >= 0) {
		any = 1;
		if (sensor_set_one(fd, V4L2_CID_EXPOSURE,
				   o->exposure, "exposure"))
			errs++;
	}
	if (o->gain >= 0) {
		any = 1;
		if (sensor_set_one(fd, V4L2_CID_ANALOGUE_GAIN,
				   o->gain, "gain"))
			errs++;
	}
	if (include_flip && o->hflip >= 0) {
		any = 1;
		if (sensor_set_one(fd, V4L2_CID_HFLIP, o->hflip, "hflip"))
			errs++;
	}
	if (include_flip && o->vflip >= 0) {
		any = 1;
		if (sensor_set_one(fd, V4L2_CID_VFLIP, o->vflip, "vflip"))
			errs++;
	}
	if (o->pattern >= 0) {
		any = 1;
		if (sensor_set_one(fd, V4L2_CID_TEST_PATTERN,
				   o->pattern, "test_pattern"))
			errs++;
	}
	if (any)
		printf("SENSOR_CTRL phase=%s errors=%d\n", phase, errs);
	return errs;
}

static void fourcc_str(uint32_t v, char out[5])
{
	out[0] = v & 0xff;
	out[1] = (v >> 8) & 0xff;
	out[2] = (v >> 16) & 0xff;
	out[3] = (v >> 24) & 0xff;
	out[4] = '\0';
}

static const char *mbus_name(uint32_t code)
{
	static char buf[32];

	switch (code) {
	case MEDIA_BUS_FMT_SBGGR8_1X8: return "SBGGR8_1X8";
	case MEDIA_BUS_FMT_SGBRG8_1X8: return "SGBRG8_1X8";
	case MEDIA_BUS_FMT_SGRBG8_1X8: return "SGRBG8_1X8";
	case MEDIA_BUS_FMT_SRGGB8_1X8: return "SRGGB8_1X8";
	case MEDIA_BUS_FMT_SBGGR10_1X10: return "SBGGR10_1X10";
	case MEDIA_BUS_FMT_SGBRG10_1X10: return "SGBRG10_1X10";
	case MEDIA_BUS_FMT_SGRBG10_1X10: return "SGRBG10_1X10";
	case MEDIA_BUS_FMT_SRGGB10_1X10: return "SRGGB10_1X10";
	case MEDIA_BUS_FMT_SBGGR12_1X12: return "SBGGR12_1X12";
	case MEDIA_BUS_FMT_SGBRG12_1X12: return "SGBRG12_1X12";
	case MEDIA_BUS_FMT_SGRBG12_1X12: return "SGRBG12_1X12";
	case MEDIA_BUS_FMT_SRGGB12_1X12: return "SRGGB12_1X12";
	default:
		snprintf(buf, sizeof(buf), "0x%x", code);
		return buf;
	}
}

static uint32_t pixfmt_for_mbus(uint32_t code)
{
	switch (code) {
	case MEDIA_BUS_FMT_SBGGR10_1X10: return V4L2_PIX_FMT_SBGGR12P;
	case MEDIA_BUS_FMT_SGBRG10_1X10: return V4L2_PIX_FMT_SGBRG12P;
	case MEDIA_BUS_FMT_SGRBG10_1X10: return V4L2_PIX_FMT_SGRBG12P;
	case MEDIA_BUS_FMT_SRGGB10_1X10: return V4L2_PIX_FMT_SRGGB12P;
	default: return 0;
	}
}

static const char *intf_type_name(uint32_t t)
{
	switch (t) {
	case MEDIA_INTF_T_V4L_VIDEO: return "video";
	case MEDIA_INTF_T_V4L_VBI: return "vbi";
	case MEDIA_INTF_T_V4L_RADIO: return "radio";
	case MEDIA_INTF_T_V4L_SUBDEV: return "subdev";
	case MEDIA_INTF_T_V4L_SWRADIO: return "swradio";
	default: return "other";
	}
}

static void media_topology(const char *path, int fix_links)
{
	struct media_device_info info;
	struct media_v2_topology t;
	struct media_v2_entity *ents = NULL;
	struct media_v2_interface *intfs = NULL;
	struct media_v2_pad *pads = NULL;
	struct media_v2_link *links = NULL;
	unsigned int i, j;
	int fd, ret;

	fd = open(path, O_RDWR | O_CLOEXEC);
	if (fd < 0) {
		printf("MEDIA %s: open failed: %s\n", path, strerror(errno));
		return;
	}

	memset(&info, 0, sizeof(info));
	if (xioctl(fd, MEDIA_IOC_DEVICE_INFO, &info) == 0)
		printf("MEDIA %s driver=%s model=%s version=%u.%u.%u media_version=0x%x\n",
		       path, info.driver, info.model,
		       (info.driver_version >> 16) & 0xff,
		       (info.driver_version >> 8) & 0xff,
		       info.driver_version & 0xff, info.media_version);
	else
		printf("MEDIA %s: DEVICE_INFO failed: %s\n", path, strerror(errno));

	memset(&t, 0, sizeof(t));
	if (xioctl(fd, MEDIA_IOC_G_TOPOLOGY, &t) < 0) {
		printf("MEDIA %s: G_TOPOLOGY failed: %s\n", path, strerror(errno));
		close(fd);
		return;
	}

	if (t.num_entities) {
		ents = calloc(t.num_entities, sizeof(*ents));
		if (!ents) goto oom;
	}
	if (t.num_interfaces) {
		intfs = calloc(t.num_interfaces, sizeof(*intfs));
		if (!intfs) goto oom;
	}
	if (t.num_pads) {
		pads = calloc(t.num_pads, sizeof(*pads));
		if (!pads) goto oom;
	}
	if (t.num_links) {
		links = calloc(t.num_links, sizeof(*links));
		if (!links) goto oom;
	}

	/* Save counts; the ioctl overwrites num_* with the same values. */
	{
		uint32_t ne = t.num_entities, ni = t.num_interfaces;
		uint32_t np = t.num_pads, nl = t.num_links;

		memset(&t, 0, sizeof(t));
		t.num_entities = ne;
		t.ptr_entities = (uintptr_t)ents;
		t.num_interfaces = ni;
		t.ptr_interfaces = (uintptr_t)intfs;
		t.num_pads = np;
		t.ptr_pads = (uintptr_t)pads;
		t.num_links = nl;
		t.ptr_links = (uintptr_t)links;
	}

	if (xioctl(fd, MEDIA_IOC_G_TOPOLOGY, &t) < 0) {
		printf("MEDIA %s: G_TOPOLOGY(2) failed: %s\n", path, strerror(errno));
		goto out;
	}

	printf("TOPOLOGY entities=%u interfaces=%u pads=%u links=%u\n",
	       t.num_entities, t.num_interfaces, t.num_pads, t.num_links);

	for (i = 0; i < t.num_entities; i++) {
		const struct media_v2_entity *e = &ents[i];

		printf("  ENTITY id=%u function=0x%x flags=0x%x name=\"%s\"\n",
		       e->id, e->function, e->flags, e->name);
	}

	for (i = 0; i < t.num_interfaces; i++) {
		const struct media_v2_interface *it = &intfs[i];

		printf("  INTERFACE id=%u type=%s(%u) devnode=%u:%u\n",
		       it->id, intf_type_name(it->intf_type), it->intf_type,
		       it->devnode.major, it->devnode.minor);
	}

	for (i = 0; i < t.num_pads; i++) {
		const struct media_v2_pad *p = &pads[i];
		const char *pname = "?";

		for (j = 0; j < t.num_entities; j++)
			if (ents[j].id == p->entity_id)
				pname = ents[j].name;
		printf("  PAD id=%u entity=%u(%s) index=%u flags=0x%x%s%s\n",
		       p->id, p->entity_id, pname, p->index, p->flags,
		       p->flags & MEDIA_PAD_FL_SINK ? " SINK" : "",
		       p->flags & MEDIA_PAD_FL_SOURCE ? " SOURCE" : "");
	}

	for (i = 0; i < t.num_links; i++) {
		const struct media_v2_link *l = &links[i];
		const struct media_v2_pad *sp = NULL, *dp = NULL;
		const char *sn = "?", *dn = "?";
		uint32_t se = 0, de = 0;

		for (j = 0; j < t.num_pads; j++) {
			if (pads[j].id == l->source_id) sp = &pads[j];
			if (pads[j].id == l->sink_id) dp = &pads[j];
		}
		if (sp) {
			se = sp->entity_id;
			for (j = 0; j < t.num_entities; j++)
				if (ents[j].id == se) sn = ents[j].name;
		}
		if (dp) {
			de = dp->entity_id;
			for (j = 0; j < t.num_entities; j++)
				if (ents[j].id == de) dn = ents[j].name;
		}
		printf("  LINK id=%u %s:%s(%u) -> %s:%s(%u) flags=0x%x%s%s%s\n",
		       l->id, sn, sp ? "" : "?", sp ? sp->index : 0,
		       dn, dp ? "" : "?", dp ? dp->index : 0, l->flags,
		       l->flags & MEDIA_LNK_FL_ENABLED ? " ENABLED" : " DISABLED",
		       l->flags & MEDIA_LNK_FL_IMMUTABLE ? " IMMUTABLE" : "",
		       (l->flags & MEDIA_LNK_FL_LINK_TYPE) == MEDIA_LNK_FL_INTERFACE_LINK ?
		       " INTERFACE" : "");

		if (fix_links && sp && dp &&
		    !(l->flags & MEDIA_LNK_FL_ENABLED) &&
		    (l->flags & MEDIA_LNK_FL_LINK_TYPE) == MEDIA_LNK_FL_DATA_LINK) {
			struct media_link_desc ld;

			memset(&ld, 0, sizeof(ld));
			ld.source.entity = se;
			ld.source.index = sp->index;
			ld.sink.entity = de;
			ld.sink.index = dp->index;
			ld.flags = MEDIA_LNK_FL_ENABLED;
			ret = xioctl(fd, MEDIA_IOC_SETUP_LINK, &ld);
			printf("    SETUP_LINK %s:%u -> %s:%u: %s (flags=0x%x)\n",
			       sn, sp->index, dn, dp->index,
			       ret == 0 ? "OK" : strerror(errno), ld.flags);
		}
	}

out:
	free(ents);
	free(intfs);
	free(pads);
	free(links);
	close(fd);
	return;
oom:
	printf("MEDIA %s: out of memory\n", path);
	goto out;
}

static void subdev_format_dump(int fd, const char *path, unsigned int pad,
			       int which, const char *which_name)
{
	struct v4l2_subdev_format f;

	memset(&f, 0, sizeof(f));
	f.which = which;
	f.pad = pad;
	if (xioctl(fd, VIDIOC_SUBDEV_G_FMT, &f) == 0)
		printf("    SUBDEV %s pad%u %s fmt: code=0x%x(%s) %ux%u field=%u colorspace=%u\n",
		       path, pad, which_name, f.format.code, mbus_name(f.format.code),
		       f.format.width, f.format.height, f.format.field,
		       f.format.colorspace);
	else
		printf("    SUBDEV %s pad%u %s fmt: n/a (%s)\n",
		       path, pad, which_name, strerror(errno));
}

static void subdev_controls_dump(int fd, const char *path)
{
	struct v4l2_queryctrl qc;
	unsigned int next = V4L2_CTRL_FLAG_NEXT_CTRL;
	int printed = 0;

	while (1) {
		memset(&qc, 0, sizeof(qc));
		qc.id = next;
		if (xioctl(fd, VIDIOC_QUERYCTRL, &qc) < 0)
			break;
		if (qc.flags & V4L2_CTRL_FLAG_DISABLED) {
			next = qc.id | V4L2_CTRL_FLAG_NEXT_CTRL;
			continue;
		}
		if (!printed) {
			printf("    CONTROLS %s:\n", path);
			printed = 1;
		}
		printf("      ctrl 0x%x '%s' type=%u min=%d max=%d step=%d def=%d",
		       qc.id, qc.name, qc.type, qc.minimum, qc.maximum,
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

static void subdev_dump(const char *path)
{
	struct v4l2_subdev_format sf;
	int fd, i;

	fd = open(path, O_RDWR | O_CLOEXEC);
	if (fd < 0)
		return;
	printf("SUBDEV_NODE %s\n", path);

	subdev_format_dump(fd, path, 0, V4L2_SUBDEV_FORMAT_ACTIVE, "ACTIVE");
	subdev_format_dump(fd, path, 1, V4L2_SUBDEV_FORMAT_ACTIVE, "ACTIVE");
	subdev_format_dump(fd, path, 0, V4L2_SUBDEV_FORMAT_TRY, "TRY");

	memset(&sf, 0, sizeof(sf));
	if (xioctl(fd, VIDIOC_SUBDEV_G_FMT, &sf) == 0 && sf.pad == 0) {
		for (i = 0; i < 8; i++) {
			struct v4l2_subdev_mbus_code_enum ce;

			memset(&ce, 0, sizeof(ce));
			ce.pad = 0;
			ce.which = V4L2_SUBDEV_FORMAT_ACTIVE;
			ce.index = i;
			if (xioctl(fd, VIDIOC_SUBDEV_ENUM_MBUS_CODE, &ce) < 0)
				break;
			printf("    ENUM_MBUS pad0[%d] code=0x%x(%s)\n",
			       i, ce.code, mbus_name(ce.code));
		}
	}

	subdev_controls_dump(fd, path);
	close(fd);
}

static void video_dump(const char *path)
{
	struct v4l2_capability cap;
	struct v4l2_format fmt;
	int fd, i;

	fd = open(path, O_RDWR | O_NONBLOCK | O_CLOEXEC);
	if (fd < 0)
		return;
	printf("VIDEO_NODE %s\n", path);

	memset(&cap, 0, sizeof(cap));
	if (xioctl(fd, VIDIOC_QUERYCAP, &cap) == 0)
		printf("    QUERYCAP driver=%s card=%s bus=%s caps=0x%x device_caps=0x%x\n",
		       cap.driver, cap.card, cap.bus_info, cap.capabilities,
		       cap.device_caps);

	for (i = 0; i < 16; i++) {
		struct v4l2_fmtdesc d;
		char fcc[5];

		memset(&d, 0, sizeof(d));
		d.type = V4L2_BUF_TYPE_VIDEO_CAPTURE;
		d.index = i;
		if (xioctl(fd, VIDIOC_ENUM_FMT, &d) < 0)
			break;
		fourcc_str(d.pixelformat, fcc);
		printf("    ENUM_FMT[%d] %s '%s' desc='%s' flags=0x%x\n",
		       i, fcc, fcc, d.description, d.flags);
	}

	memset(&fmt, 0, sizeof(fmt));
	fmt.type = V4L2_BUF_TYPE_VIDEO_CAPTURE;
	if (xioctl(fd, VIDIOC_G_FMT, &fmt) == 0) {
		char fcc[5];

		fourcc_str(fmt.fmt.pix.pixelformat, fcc);
		printf("    G_FMT %s %ux%u bpl=%u size=%u field=%u colorspace=%u\n",
		       fcc, fmt.fmt.pix.width, fmt.fmt.pix.height,
		       fmt.fmt.pix.bytesperline, fmt.fmt.pix.sizeimage,
		       fmt.fmt.pix.field, fmt.fmt.pix.colorspace);
	}
	close(fd);
}

static void scan_nodes(const struct options *o)
{
	char path[64];
	int i;

	for (i = 0; i < 5; i++) {
		snprintf(path, sizeof(path), "/dev/video%d", i);
		if (access(path, F_OK) == 0)
			video_dump(path);
	}
	for (i = 0; i < 7; i++) {
		snprintf(path, sizeof(path), "/dev/v4l-subdev%d", i);
		if (access(path, F_OK) == 0)
			subdev_dump(path);
	}
	(void)o;
}

static void frame_stats(const unsigned char *p, size_t n)
{
	uint64_t sum = 0;
	unsigned int i, min = 255, max = 0, nz = 0, z = 0, ff = 0, distinct = 0;
	unsigned char seen[256] = { 0 };

	for (i = 0; i < n; i++) {
		unsigned int v = p[i];

		sum += v;
		if (v < min) min = v;
		if (v > max) max = v;
		if (v) nz++;
		if (v == 0) z++;
		if (v == 0xff) ff++;
		if (!seen[v]) {
			seen[v] = 1;
			distinct++;
		}
	}
	if (!n) {
		printf("    STATS bytes=0\n");
		return;
	}
	printf("    STATS bytes=%zu min=%u max=%u mean=%.3f nonzero=%u zero=%u ff=%u distinct=%u\n",
	       n, min, max, (double)sum / (double)n, nz, z, ff, distinct);
	printf("    FIRST16:");
	for (i = 0; i < n && i < 16; i++)
		printf(" %02x", p[i]);
	printf("\n");
}

static int set_subdev_fmt(int fd, const char *path, uint32_t code,
			  unsigned int w, unsigned int h, struct v4l2_subdev_format *out)
{
	struct v4l2_subdev_format f;

	memset(&f, 0, sizeof(f));
	f.which = V4L2_SUBDEV_FORMAT_ACTIVE;
	f.pad = 0;
	f.format.code = code;
	f.format.width = w;
	f.format.height = h;
	f.format.field = V4L2_FIELD_NONE;
	if (xioctl(fd, VIDIOC_SUBDEV_S_FMT, &f) < 0) {
		fprintf(stderr, "SUBDEV_S_FMT %s: %s\n", path, strerror(errno));
		return -1;
	}
	printf("SUBDEV_S_FMT %s code=0x%x(%s) %ux%u field=%u\n",
	       path, f.format.code, mbus_name(f.format.code),
	       f.format.width, f.format.height, f.format.field);
	if (out)
		*out = f;
	return 0;
}

static int capture_raw(const struct options *o)
{
	struct v4l2_subdev_format sf;
	struct v4l2_subdev_format cf;
	struct v4l2_capability cap;
	struct v4l2_format fmt;
	struct v4l2_requestbuffers req;
	struct {
		void *start;
		size_t length;
	} bufs[4];
	int sfd = -1, cfd = -1, vfd = -1;
	uint32_t code;
	unsigned int w, h, captured = 0, i;
	int ret = 5;

	memset(&sf, 0, sizeof(sf));
	memset(&cf, 0, sizeof(cf));
	memset(bufs, 0, sizeof(bufs));

	sfd = open(o->sensor, O_RDWR | O_CLOEXEC);
	if (sfd < 0) {
		fprintf(stderr, "open sensor %s: %s\n", o->sensor, strerror(errno));
		goto out;
	}
	memset(&sf, 0, sizeof(sf));
	sf.which = V4L2_SUBDEV_FORMAT_ACTIVE;
	sf.pad = 0;
	if (xioctl(sfd, VIDIOC_SUBDEV_G_FMT, &sf) < 0) {
		fprintf(stderr, "sensor G_FMT %s: %s\n", o->sensor, strerror(errno));
		goto out;
	}
	printf("SENSOR_G_FMT %s code=0x%x(%s) %ux%u field=%u\n",
	       o->sensor, sf.format.code, mbus_name(sf.format.code),
	       sf.format.width, sf.format.height, sf.format.field);

	code = o->code ? o->code : sf.format.code;
	if (set_subdev_fmt(sfd, o->sensor, code, o->width, o->height, &sf) < 0)
		goto out;
	if (xioctl(sfd, VIDIOC_SUBDEV_G_FMT, &sf) < 0) {
		fprintf(stderr, "sensor G_FMT after S_FMT: %s\n", strerror(errno));
		goto out;
	}
	code = sf.format.code;
	w = sf.format.width;
	h = sf.format.height;
	printf("SENSOR_ACTIVE code=0x%x(%s) %ux%u\n", code, mbus_name(code), w, h);

	/*
	 * ov5647_set_pad_fmt() resets VBLANK to the mode default and limits
	 * exposure to mode->vts - 4 (VGA: 500) on every S_FMT.  Therefore
	 * apply all requested controls only after the sensor S_FMT and
	 * before STREAMON.  They are applied again right after STREAMON
	 * (runtime PM active) so VTS is written before exposure and gain.
	 */
	apply_sensor_controls(sfd, o, "post-fmt", 1);
	sensor_ctrl_state(sfd, "post-fmt");

	cfd = open(o->csi, O_RDWR | O_CLOEXEC);
	if (cfd < 0) {
		fprintf(stderr, "open csi %s: %s\n", o->csi, strerror(errno));
		goto out;
	}
	memset(&cf, 0, sizeof(cf));
	cf.which = V4L2_SUBDEV_FORMAT_ACTIVE;
	cf.pad = 0;
	if (xioctl(cfd, VIDIOC_SUBDEV_G_FMT, &cf) == 0)
		printf("CSI_G_FMT %s pad0 code=0x%x(%s) %ux%u\n",
		       o->csi, cf.format.code, mbus_name(cf.format.code),
		       cf.format.width, cf.format.height);
	if (set_subdev_fmt(cfd, o->csi, code, w, h, &cf) < 0)
		goto out;
	memset(&cf, 0, sizeof(cf));
	cf.which = V4L2_SUBDEV_FORMAT_ACTIVE;
	cf.pad = 1;
	if (xioctl(cfd, VIDIOC_SUBDEV_G_FMT, &cf) == 0)
		printf("CSI_SRC_FMT %s pad1 code=0x%x(%s) %ux%u\n",
		       o->csi, cf.format.code, mbus_name(cf.format.code),
		       cf.format.width, cf.format.height);

	vfd = open(o->video, O_RDWR | O_NONBLOCK | O_CLOEXEC);
	if (vfd < 0) {
		fprintf(stderr, "open video %s: %s\n", o->video, strerror(errno));
		goto out;
	}
	memset(&cap, 0, sizeof(cap));
	if (xioctl(vfd, VIDIOC_QUERYCAP, &cap) == 0)
		printf("VIDEO %s QUERYCAP driver=%s card=%s caps=0x%x device_caps=0x%x\n",
		       o->video, cap.driver, cap.card, cap.capabilities,
		       cap.device_caps);

	memset(&fmt, 0, sizeof(fmt));
	fmt.type = V4L2_BUF_TYPE_VIDEO_CAPTURE;
	fmt.fmt.pix.pixelformat = pixfmt_for_mbus(code);
	if (!fmt.fmt.pix.pixelformat) {
		fprintf(stderr, "unsupported mbus code 0x%x\n", code);
		goto out;
	}
	fmt.fmt.pix.width = w;
	fmt.fmt.pix.height = h;
	fmt.fmt.pix.field = V4L2_FIELD_NONE;
	if (xioctl(vfd, VIDIOC_S_FMT, &fmt) < 0) {
		fprintf(stderr, "VIDIOC_S_FMT %s: %s\n", o->video, strerror(errno));
		goto out;
	}
	{
		char fcc[5];

		fourcc_str(fmt.fmt.pix.pixelformat, fcc);
		printf("VIDEO_S_FMT %s %s 0x%x %ux%u bpl=%u size=%u field=%u\n",
		       o->video, fcc, fmt.fmt.pix.pixelformat,
		       fmt.fmt.pix.width, fmt.fmt.pix.height,
		       fmt.fmt.pix.bytesperline, fmt.fmt.pix.sizeimage,
		       fmt.fmt.pix.field);
		if (fmt.fmt.pix.width != w || fmt.fmt.pix.height != h ||
		    fmt.fmt.pix.pixelformat != pixfmt_for_mbus(code)) {
			fprintf(stderr, "S_FMT result does not match requested format\n");
			goto out;
		}
	}

	memset(&req, 0, sizeof(req));
	req.count = 4;
	req.type = V4L2_BUF_TYPE_VIDEO_CAPTURE;
	req.memory = V4L2_MEMORY_MMAP;
	if (xioctl(vfd, VIDIOC_REQBUFS, &req) < 0) {
		fprintf(stderr, "VIDIOC_REQBUFS: %s\n", strerror(errno));
		goto out;
	}
	printf("REQBUFS count=%u\n", req.count);
	if (req.count < 2 || req.count > 4) {
		fprintf(stderr, "unexpected buffer count %u\n", req.count);
		goto out;
	}
	for (i = 0; i < req.count; i++) {
		struct v4l2_buffer b;

		memset(&b, 0, sizeof(b));
		b.type = V4L2_BUF_TYPE_VIDEO_CAPTURE;
		b.memory = V4L2_MEMORY_MMAP;
		b.index = i;
		if (xioctl(vfd, VIDIOC_QUERYBUF, &b) < 0) {
			fprintf(stderr, "QUERYBUF %u: %s\n", i, strerror(errno));
			goto out;
		}
		bufs[i].length = b.length;
		bufs[i].start = mmap(NULL, b.length, PROT_READ | PROT_WRITE,
				     MAP_SHARED, vfd, b.m.offset);
		if (bufs[i].start == MAP_FAILED) {
			fprintf(stderr, "mmap %u: %s\n", i, strerror(errno));
			bufs[i].start = NULL;
			goto out;
		}
		if (xioctl(vfd, VIDIOC_QBUF, &b) < 0) {
			fprintf(stderr, "QBUF %u: %s\n", i, strerror(errno));
			goto out;
		}
	}

	{
		enum v4l2_buf_type type = V4L2_BUF_TYPE_VIDEO_CAPTURE;

		if (xioctl(vfd, VIDIOC_STREAMON, &type) < 0) {
			fprintf(stderr, "VIDIOC_STREAMON: %s\n", strerror(errno));
			goto out;
		}
		printf("STREAMON ok (timeout=%u ms, frames=%u, skip=%u, warmup=%u ms)\n",
		       o->timeout_ms, o->frames, o->skip_frames, o->warmup_ms);

		apply_sensor_controls(sfd, o, "post-streamon", 0);
		sensor_ctrl_state(sfd, "post-streamon");
		if (o->warmup_ms)
			usleep(o->warmup_ms * 1000);

		{
			unsigned int total = o->frames + o->skip_frames;

			for (i = 0; i < total; i++) {
				struct pollfd pfd = {
					.fd = vfd,
					.events = POLLIN,
				};
				struct v4l2_buffer b;
				int pr;

				pr = poll(&pfd, 1, (int)o->timeout_ms);
				if (pr <= 0) {
					fprintf(stderr, "POLL timeout/fail pr=%d revents=0x%x errno=%s\n",
						pr, pfd.revents, strerror(errno));
					break;
				}
				memset(&b, 0, sizeof(b));
				b.type = V4L2_BUF_TYPE_VIDEO_CAPTURE;
				b.memory = V4L2_MEMORY_MMAP;
				if (xioctl(vfd, VIDIOC_DQBUF, &b) < 0) {
					fprintf(stderr, "DQBUF: %s\n", strerror(errno));
					break;
				}
				printf("DQBUF[%u/%u] index=%u bytesused=%u sequence=%u flags=0x%x ts=%ld.%06ld\n",
				       i, total, b.index, b.bytesused, b.sequence, b.flags,
				       (long)b.timestamp.tv_sec, (long)b.timestamp.tv_usec);
				if (i < o->skip_frames) {
					printf("SKIP_FRAME[%u] sequence=%u index=%u\n",
					       i, b.sequence, b.index);
				} else if (b.index < req.count && bufs[b.index].start) {
					size_t n = b.bytesused ? b.bytesused : bufs[b.index].length;

					if (n > bufs[b.index].length)
						n = bufs[b.index].length;
					frame_stats(bufs[b.index].start, n);
					if (captured == 0 && o->out) {
						int ofd = open(o->out, O_WRONLY | O_CREAT |
							       O_TRUNC | O_CLOEXEC, 0644);
						ssize_t wr;

						if (ofd < 0) {
							fprintf(stderr, "open out %s: %s\n",
								o->out, strerror(errno));
						} else {
							wr = write(ofd, bufs[b.index].start, n);
							close(ofd);
							if (wr != (ssize_t)n)
								fprintf(stderr, "write out %s: %s\n",
									o->out, wr < 0 ? strerror(errno) : "short write");
							else
								printf("FRAME_WRITTEN %s %zu bytes\n",
								       o->out, n);
						}
					}
					captured++;
				}
				if (i + 1 < total) {
					if (xioctl(vfd, VIDIOC_QBUF, &b) < 0)
						fprintf(stderr, "requeue QBUF: %s\n", strerror(errno));
				}
			}
		}
		if (xioctl(vfd, VIDIOC_STREAMOFF, &type) < 0)
			printf("STREAMOFF: %s\n", strerror(errno));
		else
			printf("STREAMOFF ok\n");
	}

	if (captured)
		ret = 0;

out:
	if (vfd >= 0) {
		for (i = 0; i < 4; i++)
			if (bufs[i].start && bufs[i].start != MAP_FAILED)
				munmap(bufs[i].start, bufs[i].length);
		close(vfd);
	}
	if (sfd >= 0) close(sfd);
	if (cfd >= 0) close(cfd);
	return ret;
}

static void usage(const char *p)
{
	fprintf(stderr,
		"Usage: %s [options] [out.raw]\n"
		"  --diag              dump media topology/subdev/video only\n"
		"  --fix-links         enable disabled data links via MEDIA_IOC_SETUP_LINK\n"
		"  --no-scan           skip scanning all /dev/video* and /dev/v4l-subdev*\n"
		"  --sensor PATH       sensor subdev (default /dev/v4l-subdev2)\n"
		"  --csi PATH          CSI subdev (default /dev/v4l-subdev1)\n"
		"  --video PATH        capture video node (default /dev/video0)\n"
		"  --media PATH        media device (default /dev/media0)\n"
		"  --width N           width (default 640)\n"
		"  --height N          height (default 480)\n"
		"  --code HEX          mbus code (default sensor current)\n"
		"  --timeout MS        poll timeout (default 10000)\n"
		"  --frames N          frames to save (default 1)\n"
		"  --skip-frames N     discard first N frames before saving (default 0)\n"
		"  --warmup-ms N       wait N ms after STREAMON before polling (default 0)\n"
		"  --vblank N          sensor V4L2_CID_VBLANK (applied after S_FMT)\n"
		"  --exposure N        sensor V4L2_CID_EXPOSURE\n"
		"  --gain N            sensor V4L2_CID_ANALOGUE_GAIN (16..1023)\n"
		"  --auto-exposure 0|1 V4L2_CID_EXPOSURE_AUTO (0=auto, 1=manual)\n"
		"  --auto-gain 0|1     V4L2_CID_AUTOGAIN (0=manual, 1=auto)\n"
		"  --hflip 0|1 --vflip 0|1\n"
		"  --pattern N         sensor test pattern (0 off, 1 bars, 2 squares, 3 random)\n",
		p);
}

int main(int argc, char **argv)
{
	struct options o = {
		.sensor = "/dev/v4l-subdev2",
		.csi = "/dev/v4l-subdev1",
		.video = "/dev/video0",
		.media = "/dev/media0",
		.out = "/tmp/cam_frame.raw",
		.width = 640,
		.height = 480,
		.timeout_ms = 10000,
		.frames = 1,
		.skip_frames = 0,
		.warmup_ms = 0,
		.pattern = -1,
		.vblank = -1,
		.exposure = -1,
		.gain = -1,
		.auto_exposure = -1,
		.auto_gain = -1,
		.hflip = -1,
		.vflip = -1,
	};
	int i, ret;

	setvbuf(stdout, NULL, _IONBF, 0);
	for (i = 1; i < argc; i++) {
		if (!strcmp(argv[i], "--diag")) o.diag_only = 1;
		else if (!strcmp(argv[i], "--fix-links")) o.fix_links = 1;
		else if (!strcmp(argv[i], "--no-scan")) o.no_scan = 1;
		else if (!strcmp(argv[i], "--sensor") && i + 1 < argc) o.sensor = argv[++i];
		else if (!strcmp(argv[i], "--csi") && i + 1 < argc) o.csi = argv[++i];
		else if (!strcmp(argv[i], "--video") && i + 1 < argc) o.video = argv[++i];
		else if (!strcmp(argv[i], "--media") && i + 1 < argc) o.media = argv[++i];
		else if (!strcmp(argv[i], "--width") && i + 1 < argc) o.width = strtoul(argv[++i], NULL, 0);
		else if (!strcmp(argv[i], "--height") && i + 1 < argc) o.height = strtoul(argv[++i], NULL, 0);
		else if (!strcmp(argv[i], "--code") && i + 1 < argc) o.code = strtoul(argv[++i], NULL, 0);
		else if (!strcmp(argv[i], "--timeout") && i + 1 < argc) o.timeout_ms = strtoul(argv[++i], NULL, 0);
		else if (!strcmp(argv[i], "--frames") && i + 1 < argc) o.frames = strtoul(argv[++i], NULL, 0);
		else if (!strcmp(argv[i], "--skip-frames") && i + 1 < argc) o.skip_frames = strtoul(argv[++i], NULL, 0);
		else if (!strcmp(argv[i], "--warmup-ms") && i + 1 < argc) o.warmup_ms = strtoul(argv[++i], NULL, 0);
		else if (!strcmp(argv[i], "--vblank") && i + 1 < argc) o.vblank = atoi(argv[++i]);
		else if (!strcmp(argv[i], "--exposure") && i + 1 < argc) o.exposure = atoi(argv[++i]);
		else if (!strcmp(argv[i], "--gain") && i + 1 < argc) o.gain = atoi(argv[++i]);
		else if (!strcmp(argv[i], "--auto-exposure") && i + 1 < argc) o.auto_exposure = atoi(argv[++i]);
		else if (!strcmp(argv[i], "--auto-gain") && i + 1 < argc) o.auto_gain = atoi(argv[++i]);
		else if (!strcmp(argv[i], "--hflip") && i + 1 < argc) o.hflip = atoi(argv[++i]);
		else if (!strcmp(argv[i], "--vflip") && i + 1 < argc) o.vflip = atoi(argv[++i]);
		else if (!strcmp(argv[i], "--pattern") && i + 1 < argc) o.pattern = atoi(argv[++i]);
		else if (!strcmp(argv[i], "--help") || !strcmp(argv[i], "-h")) {
			usage(argv[0]);
			return 0;
		} else if (argv[i][0] != '-' && i == argc - 1) {
			o.out = argv[i];
		} else {
			fprintf(stderr, "unknown argument: %s\n", argv[i]);
			usage(argv[0]);
			return 2;
		}
	}
	if (!o.frames) o.frames = 1;
	if (!o.timeout_ms) o.timeout_ms = 10000;

	printf("=== cam_diag start ===\n");
	media_topology(o.media, o.fix_links);
	if (!o.no_scan)
		scan_nodes(&o);
	else {
		subdev_dump(o.sensor);
		subdev_dump(o.csi);
		video_dump(o.video);
	}
	if (o.diag_only) {
		printf("=== cam_diag diag-only done ===\n");
		return 0;
	}
	printf("=== capture ===\n");
	ret = capture_raw(&o);
	printf("=== cam_diag exit %d ===\n", ret);
	return ret;
}
