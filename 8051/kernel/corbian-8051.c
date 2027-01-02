// SPDX-License-Identifier: GPL-2.0-only
/*
 * corbian-8051 - clean-room stage-1 platform driver for the SG2000
 * RTC-subsystem MCU51 (8051). UNVALIDATED on hardware.
 *
 * Safety model (see ../docs/8051-SPEC.md):
 *  - Board compatibility must confirm "milkv,duo-s" and "sophgo,sg2000"
 *    before any MMIO use; the own platform device provides only the SRAM
 *    window 0x05200000..0x05201fff (resource must cover 0x1640..0x1640).
 *  - RTC registers are accessed read-only via the shared syscon regmap
 *    ("sophgo,cv1800b-rtc"). Writes only masked fields of RST_CTRL[1],
 *    MCU51_CTRL0 profile/offset and MCU51_CTRL1 external data offset,
 *    only while owning a held-reset core and only with allow_write=1.
 *  - allow_write and owner_confirmed are load-time parameters (sysfs 0400,
 *    default 0). Without both, LOAD/START/STOP return -EACCES/OWNERSHIP and
 *    perform zero writes.
 *  - A released reset (RST_CTRL[1]=1) is treated as foreign firmware and is
 *    never stopped or changed. Held reset alone is not ownership.
 *  - SRAM reads go through bounded probe/status/read ioctls and are refused
 *    when isolation, clocks, supply (req2/ack2 confirmed), SRAM power state,
 *    profile/address mapping or resource bounds fail. Preflight accepts the
 *    TRM reset-default CTRL0 mode 0x0c (later rewritten masked to 0x84 by LOAD
 *    under held reset with read-back), the reset-default PMU bit29 idle clock
 *    gate (read-only, never written), and reset-default SRAM_CTRL override bits
 *    (sleep/shutdown bits 0,1,6,7 remain blocking).
 *  - START enters STARTING and requires two time-separated, seqlock-coherent
 *    heartbeat-v2 samples with fresh bootkey/echo/state and progressing
 *    32-bit counter/sequence before RUNNING. Any timeout/tearing rolls back
 *    to held reset and leaves FAULT.
 *  - No access to RTC core SRAM, RTC_INFO, AP-CMDQU, 0x03000248 or DDR.
 */
#include <linux/atomic.h>
#include <linux/bitops.h>
#include <linux/clk.h>
#include <linux/delay.h>
#include <linux/err.h>
#include <linux/fs.h>
#include <linux/io.h>
#include <linux/ioctl.h>
#include <linux/ioport.h>
#include <linux/jiffies.h>
#include <linux/kernel.h>
#include <linux/mfd/syscon.h>
#include <linux/miscdevice.h>
#include <linux/module.h>
#include <linux/mutex.h>
#include <linux/of.h>
#include <linux/platform_device.h>
#include <linux/pm.h>
#include <linux/regmap.h>
#include <linux/slab.h>
#include <linux/string.h>
#include <linux/uaccess.h>
#include <linux/wait.h>

#include "c8051_logic.h"
#include "pinned_fw.h"

#define C8051_HB_TIMEOUT_MS 2000u
#define C8051_HB_POLL_MS    10u
#define C8051_HB_SNAP_TRIES 8
#define C8051_STOP_SETTLE_MS 20u

/* fixed-width ABI (identical to userspace include/corbian_8051.h) */
#define C8051_STATE_STOPPED_L    C8051_STATE_STOPPED
#define C8051_IOC_MAGIC 0xB5

struct c8051_status {
	__u32 abi;
	__u32 state;
	__u32 last_error;
	__u32 bootkey;
	__u32 image_size;
	__u32 flags;
};

struct c8051_load {
	__u32 size;
	__u32 reserved;
	__u8 image[C8051_MAX_IMAGE];
};

struct c8051_start {
	__u32 bootkey;
	__u32 reserved;
};

struct c8051_probe_arg {
	__u32 abi;
	__u32 flags;
	__u32 regs_ok_mask;
	__u32 regs[C8051_PROBE_REGS];
	__u32 code_base;
	__u32 xdata_base;
	__u32 status_offset;
	__u32 sram_size;
	__u32 bridge_baseline;
	__u32 reserved;
};

struct c8051_sram_status_arg {
	__u32 abi;
	__u32 error;
	__u32 coherent;
	__u32 len;
	__u8 data[C8051_STATUS_LEN];
};

struct c8051_sram_read_arg {
	__u32 offset;
	__u32 len;
	__u32 result;
	__u32 reserved;
	__u8 data[C8051_MAX_IMAGE];
};

#define C8051_IOC_STATUS      _IOR(C8051_IOC_MAGIC, 1, struct c8051_status)
#define C8051_IOC_LOAD        _IOW(C8051_IOC_MAGIC, 2, struct c8051_load)
#define C8051_IOC_START       _IOW(C8051_IOC_MAGIC, 3, struct c8051_start)
#define C8051_IOC_STOP        _IO(C8051_IOC_MAGIC, 4)
#define C8051_IOC_PROBE       _IOR(C8051_IOC_MAGIC, 5, struct c8051_probe_arg)
#define C8051_IOC_SRAM_STATUS _IOR(C8051_IOC_MAGIC, 6, struct c8051_sram_status_arg)
#define C8051_IOC_SRAM_READ   _IOWR(C8051_IOC_MAGIC, 7, struct c8051_sram_read_arg)

struct c8051_dev {
	struct device *dev;
	struct regmap *rtc;
	void __iomem *sram;
	u32 sram_size;
	struct mutex lock;
	bool board_ok;
	bool owner_confirmed_param;
	bool owned;
	bool module_ref;
	bool removing;
	bool pm_busy;
	bool bridge_baseline_valid;
	u32 bridge_baseline;
	u32 state;
	u32 last_error;
	u32 bootkey;
	u32 image_size;
	atomic_t open_count;
	wait_queue_head_t open_wq;
	wait_queue_head_t pm_wq;
	struct miscdevice misc;
};

static struct c8051_dev *c8051_single;
static bool allow_write;
module_param(allow_write, bool, 0400);
MODULE_PARM_DESC(allow_write,
		 "Enable the UNVALIDATED write path (load/start/stop). Load-time only, default off.");
static bool owner_confirmed;
module_param(owner_confirmed, bool, 0400);
MODULE_PARM_DESC(owner_confirmed,
		 "Explicit owner confirmation required in addition to allow_write. Load-time only, default off.");

/* fixed probe register list (no free physical addresses accepted) */
static const u32 c8051_probe_offsets[C8051_PROBE_REGS] = {
	C8051_REG_RST_CTRL, C8051_REG_CLKMUX, C8051_REG_MCU51_CTRL0,
	C8051_REG_MCU51_CTRL1, C8051_REG_PMU, C8051_REG_STATUS,
	C8051_REG_CLK_EN, C8051_REG_PWR_REQ, C8051_REG_ISO_CTRL,
	C8051_REG_SRAM_CTRL,
};

static void c8051_ref_put(struct c8051_dev *d);

static void c8051_mark_foreign(struct c8051_dev *d)
{
	d->owned = false;
	d->bootkey = 0;
	d->state = C8051_STATE_FOREIGN;
	c8051_ref_put(d);
}

static int c8051_eval_hw(struct c8051_dev *d, struct c8051_reg_snapshot *snap,
			 struct c8051_eval *e)
{
	u32 v, rst = 0;
	int i, err = 0;

	memset(snap, 0, sizeof *snap);
	snap->board_ok = d->board_ok ? 1 : 0;
	snap->owner_confirmed = d->owner_confirmed_param ? 1 : 0;
	snap->sram_size = d->sram_size;
	snap->sfr_ext = 0; /* heartbeat-v2 firmware contract: SFR 0xfd:0xfc=0 */
	snap->bridge_baseline = d->bridge_baseline;
	snap->bridge_baseline_valid = d->bridge_baseline_valid ? 1 : 0;
	snap->owned = d->owned ? 1 : 0;
	snap->state = d->state;

	for (i = 0; i < C8051_PROBE_REGS; i++) {
		if (regmap_read(d->rtc, c8051_probe_offsets[i], &v)) {
			err = C8051_ERR_REG;
			continue;
		}
		switch (i) {
		case 0: rst = v; snap->rst_ctrl = v; break;
		case 1: snap->clkmux = v; break;
		case 2: snap->ctrl0 = v; break;
		case 3: snap->ctrl1 = v; break;
		case 4: snap->pmu = v; break;
		case 5: snap->status = v; break;
		case 6: snap->clk_en = v; break;
		case 7: snap->pwr_req = v; break;
		case 8: snap->iso_ctrl = v; break;
		case 9: snap->sram_ctrl = v; break;
		}
	}
	snap->regs_ok = err ? 0 : 1;
	if (!err && !d->bridge_baseline_valid) {
		d->bridge_baseline = rst & C8051_RST_BRIDGE_MASK;
		d->bridge_baseline_valid = true;
		snap->bridge_baseline = d->bridge_baseline;
		snap->bridge_baseline_valid = 1;
	}
	c8051_eval_regs(snap, e);
	if (!err && e->foreign_running && d->owned &&
	    d->state != C8051_STATE_RUNNING &&
	    d->state != C8051_STATE_STARTING)
		c8051_mark_foreign(d);
	return err;
}

static u32 c8051_hb_read32(struct c8051_dev *d, u32 off)
{
	u8 b[4];
	int i;

	for (i = 0; i < 4; i++)
		b[i] = ioread8(d->sram + C8051_STATUS_OFF + off + i);
	return c8051_le32(b);
}

/* Bounded, seqlock-coherent snapshot; returns exactly the verified buffer. */
static u32 c8051_snapshot_hb(struct c8051_dev *d, u8 *b, u32 len, bool *torn)
{
	int try;

	*torn = false;
	if (len < C8051_HB_NEEDED || len > C8051_STATUS_LEN)
		return C8051_ERR_IMAGE;
	for (try = 0; try < C8051_HB_SNAP_TRIES; try++) {
		u32 seq1, seq2, seq_in;
		u32 i;

		seq1 = c8051_hb_read32(d, C8051_HB_OFF_SEQ);
		if (seq1 & 1u)
			continue;
		for (i = 0; i < len; i++)
			b[i] = ioread8(d->sram + C8051_STATUS_OFF + i);
		seq2 = c8051_hb_read32(d, C8051_HB_OFF_SEQ);
		seq_in = c8051_le32(b + C8051_HB_OFF_SEQ);
		if (!c8051_hb_torn(seq1, seq_in, seq2))
			return C8051_ERR_NONE;
	}
	*torn = true;
	return C8051_ERR_TEARING;
}

static int c8051_set_reset(struct c8051_dev *d, bool release
			    __maybe_unused, u32 *errp)
{
	u32 val = 0;

	if (regmap_update_bits(d->rtc, C8051_REG_RST_CTRL, C8051_RST_MCU,
			       release ? C8051_RST_MCU : 0u)) {
		*errp = C8051_ERR_RESET;
		return -EIO;
	}
	if (regmap_read(d->rtc, C8051_REG_RST_CTRL, &val)) {
		*errp = C8051_ERR_RESET;
		return -EIO;
	}
	if (release) {
		if (!(val & C8051_RST_MCU)) {
			*errp = C8051_ERR_RESET;
			return -EIO;
		}
	} else {
		if (val & C8051_RST_MCU) {
			*errp = C8051_ERR_RESET;
			return -EIO;
		}
	}
	return 0;
}

static int c8051_hold_reset_verified(struct c8051_dev *d, u32 *errp)
{
	int ret = c8051_set_reset(d, false, errp);
	return ret;
}

static void c8051_ref_get(struct c8051_dev *d)
{
	if (!d->module_ref && try_module_get(THIS_MODULE)) {
		d->module_ref = true;
	}
}

static void c8051_ref_put(struct c8051_dev *d)
{
	if (d->module_ref) {
		d->module_ref = false;
		module_put(THIS_MODULE);
	}
}

static u32 c8051_do_load(struct c8051_dev *d, const u8 *image, u32 size)
{
	struct c8051_reg_snapshot snap;
	struct c8051_eval e;
	u32 rounded, words, i, val, err;

	if (d->state == C8051_STATE_FOREIGN)
		return C8051_ERR_FOREIGN;
	if (d->state == C8051_STATE_RUNNING || d->state == C8051_STATE_STARTING ||
	    d->state == C8051_STATE_LOADED || d->state == C8051_STATE_FAULT ||
	    d->state == C8051_STATE_HELD_RESET)
		return C8051_ERR_BUSY;
	if (!d->owner_confirmed_param)
		return C8051_ERR_OWNERSHIP;

	if (size == 0 || size > C8051_MAX_IMAGE || size != C8051_PINNED_SIZE ||
	    memcmp(image, c8051_pinned_image, C8051_PINNED_SIZE) != 0)
		return C8051_ERR_IMAGE;
	rounded = (size + 3u) & ~3u;
	if (rounded < size || rounded > C8051_MAX_IMAGE || rounded > d->sram_size)
		return C8051_ERR_IMAGE;
	if (size < 3 || image[0] != 0x02)
		return C8051_ERR_IMAGE;
	if ((((u32)image[1] << 8) | image[2]) >= C8051_CODE_LIMIT)
		return C8051_ERR_IMAGE;

	err = c8051_eval_hw(d, &snap, &e);
	if (err)
		return err;
	if (e.foreign_running) {
		c8051_mark_foreign(d);
		return C8051_ERR_FOREIGN;
	}
	if (!e.load_allowed) {
		if (!e.board_ok || !e.regs_ok)
			return C8051_ERR_REG;
		if (e.isolated || !e.clks_ok || !e.power1_acked ||
		    !e.power2_confirmed || !e.sram_available || !e.pmu_ok ||
		    !e.bridge_ok)
			return C8051_ERR_HW_READY;
		if (!e.resource_ok || !e.bases_loadable)
			return C8051_ERR_REG;
		return C8051_ERR_OWNERSHIP;
	}
	/* preserve profile constraints: IROM offset and reserved bits must be 0 */
	if ((snap.ctrl1 & (C8051_CTRL1_IROM_MASK | C8051_CTRL1_RESERVED_MASK)) != 0)
		return C8051_ERR_REG;

	/* claim ownership only now, under held reset and confirmed owner */
	d->owned = true;
	err = c8051_hold_reset_verified(d, &val);
	if (err) {
		d->state = C8051_STATE_FAULT;
		return val;
	}
	d->state = C8051_STATE_HELD_RESET;

	words = rounded / 4u;
	for (i = 0; i < words; i++) {
		u32 w = 0, k;
		for (k = 0; k < 4u; k++) {
			u32 off = i * 4u + k;
			if (off < size)
				w |= (u32)image[off] << (8u * k);
		}
		iowrite32(w, d->sram + i * 4u);
	}
	for (i = 0; i < words; i++) {
		u32 w = 0, k;
		for (k = 0; k < 4u; k++) {
			u32 off = i * 4u + k;
			if (off < size)
				w |= (u32)image[off] << (8u * k);
		}
		if (ioread32(d->sram + i * 4u) != w) {
			d->state = C8051_STATE_FAULT;
			return C8051_ERR_VERIFY;
		}
	}
	for (i = 0; i < C8051_STATUS_LEN; i += 4u)
		iowrite32(0u, d->sram + C8051_STATUS_OFF + i);
	for (i = 0; i < C8051_STATUS_LEN; i += 4u) {
		if (ioread32(d->sram + C8051_STATUS_OFF + i) != 0u) {
			d->state = C8051_STATE_FAULT;
			return C8051_ERR_VERIFY;
		}
	}

	/* configure effective CODE and XDATA bases under held reset, preserve reserved bits */
	if (regmap_update_bits(d->rtc, C8051_REG_MCU51_CTRL0,
			       C8051_CTRL0_PROFILE_MASK, C8051_CTRL0_PROFILE_VAL) ||
	    regmap_read(d->rtc, C8051_REG_MCU51_CTRL0, &val) ||
	    (val & C8051_CTRL0_PROFILE_MASK) != C8051_CTRL0_PROFILE_VAL ||
	    (val & C8051_CTRL0_RESERVED_MASK) != 0) {
		d->state = C8051_STATE_FAULT;
		return C8051_ERR_REG;
	}
	if (regmap_update_bits(d->rtc, C8051_REG_MCU51_CTRL1,
			       C8051_CTRL1_CONFIG_MASK, C8051_CTRL1_CONFIG_VAL) ||
	    regmap_read(d->rtc, C8051_REG_MCU51_CTRL1, &val) ||
	    (val & C8051_CTRL1_CHECK_MASK) != C8051_CTRL1_CHECK_VAL) {
		d->state = C8051_STATE_FAULT;
		return C8051_ERR_REG;
	}
	/* re-evaluate profile before accepting LOADED */
	err = c8051_eval_hw(d, &snap, &e);
	if (err || !e.profile_ok || !e.address_ok || e.foreign_running) {
		d->state = e.foreign_running ? C8051_STATE_FOREIGN : C8051_STATE_FAULT;
		return e.foreign_running ? C8051_ERR_FOREIGN : C8051_ERR_REG;
	}
	d->image_size = size;
	d->state = C8051_STATE_LOADED;
	return C8051_ERR_NONE;
}

static u32 c8051_do_start(struct c8051_dev *d, u32 bootkey)
{
	struct c8051_reg_snapshot snap;
	struct c8051_eval e;
	struct c8051_hb_sample first, cur;
	bool have_first = false, torn_seen = false;
	unsigned long deadline;
	u32 val, err, rb_err = C8051_ERR_NONE;

	if (d->state != C8051_STATE_LOADED)
		return (d->state == C8051_STATE_FOREIGN) ?
			C8051_ERR_FOREIGN : C8051_ERR_STATE;
	if (!d->owned)
		return C8051_ERR_OWNERSHIP;
	if (bootkey == 0)
		return C8051_ERR_IMAGE;

	err = c8051_eval_hw(d, &snap, &e);
	if (err)
		return err;
	if (e.foreign_running) {
		c8051_mark_foreign(d);
		return C8051_ERR_FOREIGN;
	}
	if (!e.start_ready) {
		if (!e.board_ok || !e.regs_ok || !e.resource_ok)
			return C8051_ERR_REG;
		if (e.isolated || !e.clks_ok || !e.power1_acked ||
		    !e.power2_confirmed || !e.sram_available || !e.pmu_ok ||
		    !e.bridge_ok)
			return C8051_ERR_HW_READY;
		if (!e.profile_ok || !e.address_ok)
			return C8051_ERR_REG;
		return C8051_ERR_OWNERSHIP;
	}

	/* re-verify loaded image and cleared status block before START */
	{
		u32 rounded = (C8051_PINNED_SIZE + 3u) & ~3u;
		u32 i, k;

		for (i = 0; i < rounded; i += 4u) {
			u32 w = 0;
			for (k = 0; k < 4u; k++) {
				u32 off = i + k;
				if (off < C8051_PINNED_SIZE)
					w |= (u32)c8051_pinned_image[off] << (8u * k);
			}
			if (ioread32(d->sram + i) != w) {
				d->state = C8051_STATE_FAULT;
				return C8051_ERR_VERIFY;
			}
		}
		for (i = 0; i < C8051_STATUS_LEN; i++) {
			if (ioread8(d->sram + C8051_STATUS_OFF + i) != 0) {
				d->state = C8051_STATE_FAULT;
				return C8051_ERR_VERIFY;
			}
		}
	}
	/* fresh bootkey in private handshake block, verified by read-back */
	iowrite32(bootkey, d->sram + C8051_STATUS_OFF + C8051_HB_OFF_HOSTKEY);
	for (val = 0; val < 4u; val++) {
		if (ioread8(d->sram + C8051_STATUS_OFF + C8051_HB_OFF_HOSTKEY + val) !=
		    ((bootkey >> (8u * val)) & 0xffu)) {
			d->state = C8051_STATE_FAULT;
			return C8051_ERR_VERIFY;
		}
	}

	/* release reset; from here on keep a module reference while core may run */
	d->bootkey = bootkey;
	c8051_ref_get(d);
	if (c8051_set_reset(d, true, &err)) {
		/* rollback attempt: hold reset again */
		if (c8051_hold_reset_verified(d, &rb_err) == 0) {
			d->state = C8051_STATE_FAULT;
			d->bootkey = 0;
			c8051_ref_put(d);
			return err ? err : C8051_ERR_RESET;
		}
		d->state = C8051_STATE_FAULT;
		return C8051_ERR_RESET;
	}
	d->state = C8051_STATE_STARTING;

	deadline = jiffies + msecs_to_jiffies(C8051_HB_TIMEOUT_MS);
	while (time_before(jiffies, deadline)) {
		u8 b[C8051_STATUS_LEN];
		bool torn = false;
		struct c8051_reg_snapshot psnap;
		struct c8051_eval peval;

		/* active-operation access preconditions before any SRAM read */
		err = c8051_eval_hw(d, &psnap, &peval);
		if (err || !peval.sram_read_allowed || peval.foreign_running) {
			err = peval.foreign_running ? C8051_ERR_FOREIGN :
				(err ? err : C8051_ERR_SRAM);
			break;
		}
		err = c8051_snapshot_hb(d, b, sizeof b, &torn);
		if (err == C8051_ERR_NONE) {
			if (c8051_hb_parse(b, bootkey, &cur)) {
				if (!have_first) {
					first = cur;
					have_first = true;
				} else if (c8051_hb_progress(&first, &cur)) {
					d->state = C8051_STATE_RUNNING;
					d->image_size = d->image_size;
					return C8051_ERR_NONE;
				}
			}
		} else if (torn) {
			torn_seen = true;
		}
		msleep(C8051_HB_POLL_MS);
	}

	/* timeout/abort: rollback own core to held reset and verify.
	 * A FOREIGN transition discards ownership and must never write reset.
	 */
	if (err == C8051_ERR_FOREIGN) {
		c8051_mark_foreign(d);
		return C8051_ERR_FOREIGN;
	}
	if (!err)
		err = torn_seen ? C8051_ERR_TEARING : C8051_ERR_TIMEOUT;
	if (!d->owned) {
		d->state = C8051_STATE_FAULT;
		return C8051_ERR_OWNERSHIP;
	}
	if (c8051_hold_reset_verified(d, &rb_err) == 0) {
		d->state = C8051_STATE_FAULT;
		d->bootkey = 0;
		c8051_ref_put(d);
		return err;
	}
	d->state = C8051_STATE_FAULT;
	d->bootkey = 0;
	return C8051_ERR_RESET;
}

static u32 c8051_do_stop(struct c8051_dev *d)
{
	struct c8051_reg_snapshot snap;
	struct c8051_eval e;
	u32 val = 0;

	if (d->state == C8051_STATE_STOPPED && !d->owned)
		return C8051_ERR_NONE;
	if (!d->owned)
		return (d->state == C8051_STATE_FOREIGN) ?
			C8051_ERR_FOREIGN : C8051_ERR_OWNERSHIP;
	/* Never reset a foreign core: re-check under lock before any write. */
	if (c8051_eval_hw(d, &snap, &e))
		return C8051_ERR_REG;
	if (e.foreign_running) {
		c8051_mark_foreign(d);
		return C8051_ERR_FOREIGN;
	}
	if (d->state == C8051_STATE_FOREIGN || !d->owned)
		return C8051_ERR_FOREIGN;

	if (c8051_hold_reset_verified(d, &val)) {
		d->state = C8051_STATE_FAULT;
		return val ? val : C8051_ERR_RESET;
	}
	if (d->state == C8051_STATE_RUNNING || d->state == C8051_STATE_STARTING) {
		/* only read SRAM when access preconditions still hold */
		if (e.sram_read_allowed) {
			u32 c1 = c8051_hb_read32(d, C8051_HB_OFF_COUNTER);
			u32 c2;

			msleep(C8051_STOP_SETTLE_MS);
			c2 = c8051_hb_read32(d, C8051_HB_OFF_COUNTER);
			if (c1 != c2) {
				d->state = C8051_STATE_FAULT;
				return C8051_ERR_HEARTBEAT;
			}
		}
	}
	d->state = C8051_STATE_STOPPED;
	d->owned = false;
	d->bootkey = 0;
	c8051_ref_put(d);
	return C8051_ERR_NONE;
}

static int c8051_errno(u32 err)
{
	switch (err) {
	case C8051_ERR_NONE:
		return 0;
	case C8051_ERR_LOCKED:
	case C8051_ERR_OWNERSHIP:
		return -EACCES;
	case C8051_ERR_BUSY:
	case C8051_ERR_STATE:
	case C8051_ERR_FOREIGN:
		return -EBUSY;
	case C8051_ERR_IMAGE:
		return -EINVAL;
	case C8051_ERR_HW_READY:
	case C8051_ERR_SRAM:
		return -EAGAIN;
	default:
		return -EIO;
	}
}

static int c8051_fill_status(struct c8051_dev *d, struct c8051_status *st)
{
	memset(st, 0, sizeof *st);
	st->abi = C8051_ABI_VERSION;
	st->state = d->state;
	st->last_error = d->last_error;
	st->bootkey = d->bootkey;
	st->image_size = d->image_size;
	st->flags = 0;
	if (allow_write)
		st->flags |= C8051_SFLAG_ALLOW_WRITE;
	if (owner_confirmed)
		st->flags |= C8051_SFLAG_OWNER_CONFIRMED;
	if (d->owned)
		st->flags |= C8051_SFLAG_OWNED_ACTIVE;
	return 0;
}

static int c8051_open(struct inode *inode, struct file *fp)
{
	struct miscdevice *misc = fp->private_data;
	struct c8051_dev *d = container_of(misc, struct c8051_dev, misc);

	mutex_lock(&d->lock);
	if (d->removing) {
		mutex_unlock(&d->lock);
		return -ENODEV;
	}
	if (d->pm_busy) {
		mutex_unlock(&d->lock);
		return -EBUSY;
	}
	atomic_inc(&d->open_count);
	mutex_unlock(&d->lock);
	return 0;
}

static int c8051_release(struct inode *inode, struct file *fp)
{
	struct miscdevice *misc = fp->private_data;
	struct c8051_dev *d = container_of(misc, struct c8051_dev, misc);

	if (atomic_dec_and_test(&d->open_count))
		wake_up_all(&d->open_wq);
	return 0;
}

static long c8051_ioctl(struct file *fp, unsigned int cmd, unsigned long arg)
{
	struct miscdevice *misc = fp->private_data;
	struct c8051_dev *d = container_of(misc, struct c8051_dev, misc);
	void __user *uarg = (void __user *)arg;
	u32 err = C8051_ERR_NONE;
	int ret = 0;
	bool clear_on_success = false;

	if (mutex_lock_interruptible(&d->lock))
		return -ERESTARTSYS;
	if (d->removing) {
		mutex_unlock(&d->lock);
		return -ENODEV;
	}
	if (d->pm_busy) {
		mutex_unlock(&d->lock);
		return -EBUSY;
	}

	switch (cmd) {
	case C8051_IOC_STATUS: {
		struct c8051_status st;

		c8051_fill_status(d, &st);
		if (copy_to_user(uarg, &st, sizeof st))
			ret = -EFAULT;
		break;
	}
	case C8051_IOC_PROBE: {
		struct c8051_probe_arg pa;
		struct c8051_reg_snapshot snap;
		struct c8051_eval e;
		int i;

		memset(&pa, 0, sizeof pa);
		memset(&snap, 0, sizeof snap);
		pa.abi = C8051_ABI_VERSION;
		snap.board_ok = d->board_ok;
		snap.owner_confirmed = d->owner_confirmed_param;
		snap.sram_size = d->sram_size;
		snap.sfr_ext = 0;
		snap.bridge_baseline = d->bridge_baseline;
		snap.bridge_baseline_valid = d->bridge_baseline_valid;
		snap.owned = d->owned ? 1 : 0;
		snap.state = d->state;
		snap.regs_ok = 1;
		for (i = 0; i < C8051_PROBE_REGS; i++) {
			u32 v = 0;
			if (regmap_read(d->rtc, c8051_probe_offsets[i], &v) == 0) {
				pa.regs_ok_mask |= (1u << i);
				pa.regs[i] = v;
			} else {
				snap.regs_ok = 0;
			}
			switch (i) {
			case 0: snap.rst_ctrl = pa.regs[i]; if (pa.regs_ok_mask & 1u) break; break;
			case 1: snap.clkmux = pa.regs[i]; break;
			case 2: snap.ctrl0 = pa.regs[i]; break;
			case 3: snap.ctrl1 = pa.regs[i]; break;
			case 4: snap.pmu = pa.regs[i]; break;
			case 5: snap.status = pa.regs[i]; break;
			case 6: snap.clk_en = pa.regs[i]; break;
			case 7: snap.pwr_req = pa.regs[i]; break;
			case 8: snap.iso_ctrl = pa.regs[i]; break;
			case 9: snap.sram_ctrl = pa.regs[i]; break;
			}
		}
		if (!(pa.regs_ok_mask & 1u) || snap.regs_ok) {
			if (!d->bridge_baseline_valid &&
			    (pa.regs_ok_mask & 1u)) {
				d->bridge_baseline = snap.rst_ctrl & C8051_RST_BRIDGE_MASK;
				d->bridge_baseline_valid = true;
				snap.bridge_baseline = d->bridge_baseline;
				snap.bridge_baseline_valid = 1;
			}
		}
		c8051_eval_regs(&snap, &e);
		if (e.foreign_running && d->owned &&
		    d->state != C8051_STATE_RUNNING &&
		    d->state != C8051_STATE_STARTING)
			c8051_mark_foreign(d);
		pa.flags = e.flags;
		pa.code_base = e.code_base;
		pa.xdata_base = e.xdata_base;
		pa.status_offset = C8051_STATUS_OFF;
		pa.sram_size = d->sram_size;
		pa.bridge_baseline = d->bridge_baseline;
		if (!d->owned) {
			if (e.foreign_running)
				d->state = C8051_STATE_FOREIGN;
			else if (d->state == C8051_STATE_FOREIGN)
				d->state = C8051_STATE_UNKNOWN;
		}
		if (copy_to_user(uarg, &pa, sizeof pa))
			ret = -EFAULT;
		break;
	}
	case C8051_IOC_SRAM_STATUS: {
		struct c8051_sram_status_arg sa;
		struct c8051_reg_snapshot snap;
		struct c8051_eval e;

		memset(&sa, 0, sizeof sa);
		sa.abi = C8051_ABI_VERSION;
		sa.len = C8051_STATUS_LEN;
		err = c8051_eval_hw(d, &snap, &e);
		if (err || !e.sram_read_allowed) {
			sa.error = err ? err : C8051_ERR_SRAM;
			if (copy_to_user(uarg, &sa, sizeof sa))
				ret = -EFAULT;
			break;
		}
		{
			bool torn = false;
			u32 se = c8051_snapshot_hb(d, sa.data, C8051_STATUS_LEN, &torn);
			if (se != C8051_ERR_NONE) {
				memset(sa.data, 0, sizeof sa.data);
				sa.error = se;
				sa.coherent = 0;
			} else {
				sa.coherent = 1;
				sa.error = C8051_ERR_NONE;
			}
		}
		if (copy_to_user(uarg, &sa, sizeof sa))
			ret = -EFAULT;
		break;
	}
	case C8051_IOC_SRAM_READ: {
		struct c8051_sram_read_arg *sa;
		struct c8051_reg_snapshot snap;
		struct c8051_eval e;

		sa = kmalloc(sizeof *sa, GFP_KERNEL);
		if (!sa) {
			ret = -ENOMEM;
			break;
		}
		if (copy_from_user(sa, uarg, sizeof *sa)) {
			kfree(sa);
			ret = -EFAULT;
			break;
		}
		sa->result = C8051_ERR_NONE;
		err = c8051_eval_hw(d, &snap, &e);
		if (err || !e.sram_read_allowed) {
			sa->result = err ? err : C8051_ERR_SRAM;
			sa->len = 0;
		} else if (sa->len == 0 || sa->len > C8051_MAX_IMAGE ||
			   sa->offset > C8051_MAX_IMAGE - sa->len ||
			   sa->offset > d->sram_size ||
			   sa->len > d->sram_size - sa->offset) {
			sa->result = C8051_ERR_IMAGE;
			sa->len = 0;
		} else {
			u32 i;
			for (i = 0; i < sa->len; i++)
				sa->data[i] = ioread8(d->sram + sa->offset + i);
			sa->result = C8051_ERR_NONE;
		}
		if (copy_to_user(uarg, sa, sizeof *sa))
			ret = -EFAULT;
		kfree(sa);
		break;
	}
	case C8051_IOC_LOAD: {
		struct c8051_load *ld;

		if (!allow_write) {
			err = C8051_ERR_LOCKED;
			break;
		}
		ld = kmalloc(sizeof *ld, GFP_KERNEL);
		if (!ld) {
			ret = -ENOMEM;
			break;
		}
		if (copy_from_user(ld, uarg, sizeof *ld)) {
			kfree(ld);
			ret = -EFAULT;
			break;
		}
		err = c8051_do_load(d, ld->image, ld->size);
		kfree(ld);
		clear_on_success = true;
		break;
	}
	case C8051_IOC_START: {
		struct c8051_start st;

		if (!allow_write) {
			err = C8051_ERR_LOCKED;
			break;
		}
		if (copy_from_user(&st, uarg, sizeof st)) {
			ret = -EFAULT;
			break;
		}
		err = c8051_do_start(d, st.bootkey);
		clear_on_success = true;
		break;
	}
	case C8051_IOC_STOP:
		if (!allow_write) {
			err = C8051_ERR_LOCKED;
			break;
		}
		err = c8051_do_stop(d);
		clear_on_success = true;
		break;
	default:
		ret = -ENOTTY;
		break;
	}

	if (!ret && err != C8051_ERR_NONE) {
		if (d->state == C8051_STATE_HELD_RESET)
			d->state = C8051_STATE_FAULT;
		d->last_error = err;
		ret = c8051_errno(err);
	} else if (!ret && clear_on_success) {
		d->last_error = C8051_ERR_NONE;
	}
	mutex_unlock(&d->lock);
	return ret;
}

static const struct file_operations c8051_fops = {
	.owner = THIS_MODULE,
	.open = c8051_open,
	.release = c8051_release,
	.unlocked_ioctl = c8051_ioctl,
	.llseek = noop_llseek,
};

static unsigned long c8051_clk_rate(struct device_node *np, const char *name)
{
	struct clk *clk;
	unsigned long rate;

	if (!np)
		return 0;
	clk = of_clk_get_by_name(np, name);
	if (IS_ERR(clk))
		return 0;
	rate = clk_get_rate(clk);
	clk_put(clk);
	return rate;
}

static int c8051_probe(struct platform_device *pdev)
{
	struct device *dev = &pdev->dev;
	struct device_node *rtc_np;
	struct c8051_dev *d;
	struct resource *res;
	unsigned long rtc_rate = 0, mcu_rate = 0;
	int ret;

	if (c8051_single)
		return dev_err_probe(dev, -EBUSY, "only one MCU51 instance supported\n");

	if (!of_machine_is_compatible("milkv,duo-s") ||
	    !of_machine_is_compatible("sophgo,sg2000"))
		return dev_err_probe(dev, -ENODEV,
				     "board is not confirmed as milkv,duo-s / sophgo,sg2000\n");

	d = devm_kzalloc(dev, sizeof *d, GFP_KERNEL);
	if (!d)
		return -ENOMEM;
	d->dev = dev;
	d->board_ok = true;
	d->owner_confirmed_param = owner_confirmed;
	d->state = C8051_STATE_UNKNOWN;

	d->rtc = syscon_regmap_lookup_by_compatible("sophgo,cv1800b-rtc");
	if (IS_ERR(d->rtc))
		return dev_err_probe(dev, PTR_ERR(d->rtc),
				     "RTC syscon \"sophgo,cv1800b-rtc\" not available\n");

	res = platform_get_resource(pdev, IORESOURCE_MEM, 0);
	if (!res)
		return dev_err_probe(dev, -ENODEV, "missing SRAM resource\n");
	if (platform_get_resource(pdev, IORESOURCE_MEM, 1))
		return dev_err_probe(dev, -EINVAL, "exactly one SRAM resource allowed\n");
	if (res->start != C8051_SRAM_BASE_ADDR)
		return dev_err_probe(dev, -EINVAL,
				     "SRAM window start 0x%pa does not match profile\n", &res->start);
	if (resource_size(res) < C8051_RES_MIN ||
	    resource_size(res) > C8051_SRAM_MAX)
		return dev_err_probe(dev, -EINVAL,
				     "SRAM window size %llu outside [0x%x, 0x%x]\n",
				     (unsigned long long)resource_size(res),
				     C8051_RES_MIN, C8051_SRAM_MAX);
	d->sram = devm_platform_ioremap_resource(pdev, 0);
	if (IS_ERR(d->sram))
		return PTR_ERR(d->sram);
	d->sram_size = (u32)resource_size(res);

	rtc_np = of_find_compatible_node(NULL, NULL, "sophgo,cv1800b-rtc");
	if (rtc_np) {
		rtc_rate = c8051_clk_rate(rtc_np, "rtc");
		mcu_rate = c8051_clk_rate(rtc_np, "mcu");
		of_node_put(rtc_np);
	}

	mutex_init(&d->lock);
	atomic_set(&d->open_count, 0);
	init_waitqueue_head(&d->open_wq);
	init_waitqueue_head(&d->pm_wq);
	d->last_error = C8051_ERR_NONE;
	d->misc.minor = MISC_DYNAMIC_MINOR;
	d->misc.name = "corbian-8051";
	d->misc.fops = &c8051_fops;
	d->misc.parent = dev;
	d->misc.mode = 0600;
	c8051_single = d;
	ret = misc_register(&d->misc);
	if (ret) {
		c8051_single = NULL;
		return dev_err_probe(dev, ret, "misc_register failed\n");
	}
	platform_set_drvdata(pdev, d);
	dev_info(dev, "stage-1 bound (UNVALIDATED, allow_write=%d owner_confirmed=%d), sram_size=0x%x rtc_rate=%lu mcu_rate=%lu\n",
		 allow_write ? 1 : 0, owner_confirmed ? 1 : 0,
		 d->sram_size, rtc_rate, mcu_rate);
	return 0;
}

static int c8051_pm_suspend(struct device *dev)
{
	struct c8051_dev *d = dev_get_drvdata(dev);

	if (!d)
		return 0;
	mutex_lock(&d->lock);
	if (d->removing) {
		mutex_unlock(&d->lock);
		return -ENODEV;
	}
	if (d->pm_busy) {
		mutex_unlock(&d->lock);
		return -EBUSY;
	}
	if (d->owned || d->state == C8051_STATE_RUNNING ||
	    d->state == C8051_STATE_STARTING || d->state == C8051_STATE_LOADED ||
	    d->state == C8051_STATE_HELD_RESET) {
		mutex_unlock(&d->lock);
		return -EBUSY;
	}
	/* Serialize with ioctl/open: no new operation may start until resume. */
	d->pm_busy = true;
	mutex_unlock(&d->lock);
	return 0;
}

static int c8051_pm_resume(struct device *dev)
{
	struct c8051_dev *d = dev_get_drvdata(dev);
	struct c8051_reg_snapshot snap;
	struct c8051_eval e;
	int err;

	if (!d)
		return 0;
	mutex_lock(&d->lock);
	if (d->removing) {
		d->pm_busy = false;
		wake_up_all(&d->pm_wq);
		mutex_unlock(&d->lock);
		return -ENODEV;
	}
	/* Revalidate hardware before any later access is permitted. */
	err = c8051_eval_hw(d, &snap, &e);
	if (err) {
		d->last_error = C8051_ERR_HW_READY;
		d->state = C8051_STATE_UNKNOWN;
	} else if (e.foreign_running) {
		if (d->owned)
			c8051_mark_foreign(d);
		else
			d->state = C8051_STATE_FOREIGN;
	} else if (!d->owned) {
		/* Never retain a possibly stale RUNNING/STARTING state across sleep. */
		d->state = C8051_STATE_UNKNOWN;
	}
	d->pm_busy = false;
	wake_up_all(&d->pm_wq);
	mutex_unlock(&d->lock);
	return 0;
}

static const struct dev_pm_ops c8051_pm_ops = {
	.suspend = c8051_pm_suspend,
	.resume = c8051_pm_resume,
	.freeze = c8051_pm_suspend,
	.thaw = c8051_pm_resume,
	.poweroff = c8051_pm_suspend,
	.restore = c8051_pm_resume,
};

static void c8051_shutdown(struct platform_device *pdev)
{
	struct c8051_dev *d = platform_get_drvdata(pdev);
	u32 err;

	if (!d)
		return;
	mutex_lock(&d->lock);
	if (d->removing) {
		mutex_unlock(&d->lock);
		return;
	}
	d->pm_busy = true;
	/* Only a provably owned core may be stopped; foreign/unknown is left untouched. */
	if (d->owned) {
		err = c8051_do_stop(d);
		if (err)
			dev_warn(&pdev->dev, "shutdown: own-core stop failed/refused (%u)\n", err);
	}
	mutex_unlock(&d->lock);
}

static void c8051_remove(struct platform_device *pdev)
{
	struct c8051_dev *d = platform_get_drvdata(pdev);

	if (!d)
		return;
	/* 1. block new opens/ioctls under lock, then remove node */
	mutex_lock(&d->lock);
	d->removing = true;
	mutex_unlock(&d->lock);
	misc_deregister(&d->misc);
	/* wait for any PM transition to finish without holding the ioctl lock */
	wait_event_timeout(d->pm_wq, !READ_ONCE(d->pm_busy),
			   msecs_to_jiffies(2000));
	/* 2. stop only our own core; do_stop never resets a foreign core */
	mutex_lock(&d->lock);
	if (d->owned) {
		u32 err = c8051_do_stop(d);
		if (err)
			dev_warn(&pdev->dev,
				 "unload while owned: stop failed/foreign (code %u)\n", err);
	}
	mutex_unlock(&d->lock);
	/* 3. drain descriptors and detach */
	if (wait_event_timeout(d->open_wq, atomic_read(&d->open_count) == 0,
			       msecs_to_jiffies(2000)) == 0)
		dev_warn(&pdev->dev, "open descriptor still active during remove\n");
	c8051_single = NULL;
	platform_set_drvdata(pdev, NULL);
}

static const struct resource c8051_sram_res[] = {
	DEFINE_RES_MEM(C8051_SRAM_BASE_ADDR, C8051_SRAM_MAX),
};

static struct platform_device *c8051_pdev;

static struct platform_driver c8051_driver = {
	.driver = {
		.name = "corbian-8051",
		.suppress_bind_attrs = true,
		.pm = &c8051_pm_ops,
	},
	.probe = c8051_probe,
	.remove = c8051_remove,
	.shutdown = c8051_shutdown,
};

static int __init c8051_init(void)
{
	int ret;

	ret = platform_driver_register(&c8051_driver);
	if (ret)
		return ret;
	c8051_pdev = platform_device_register_simple("corbian-8051",
			PLATFORM_DEVID_NONE, c8051_sram_res,
			ARRAY_SIZE(c8051_sram_res));
	if (IS_ERR(c8051_pdev)) {
		ret = PTR_ERR(c8051_pdev);
		c8051_pdev = NULL;
		platform_driver_unregister(&c8051_driver);
		pr_err("corbian-8051: cannot register platform device: %d\n", ret);
		return ret;
	}
	return 0;
}

static void __exit c8051_exit(void)
{
	if (c8051_pdev)
		platform_device_unregister(c8051_pdev);
	c8051_pdev = NULL;
	platform_driver_unregister(&c8051_driver);
}

module_init(c8051_init);
module_exit(c8051_exit);

MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("Clean-room stage-1 SG2000 MCU51 (8051) controller, UNVALIDATED");
MODULE_ALIAS("platform:corbian-8051");
MODULE_INFO(corbian_8051_abi, "2");
