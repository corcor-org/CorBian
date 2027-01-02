/* SPDX-License-Identifier: LicenseRef-CPUL-1.1 (kernel copy: GPL-2.0-only) */
#ifndef CORBIAN_8051_LOGIC_H
#define CORBIAN_8051_LOGIC_H

#ifdef __KERNEL__
#include <linux/types.h>
typedef u32 c8051_u32;
typedef u16 c8051_u16;
typedef s32 c8051_s32;
#else
#include <stdint.h>
typedef uint32_t c8051_u32;
typedef uint16_t c8051_u16;
typedef int32_t c8051_s32;
#endif

#define C8051_ABI_VERSION 2u
#define C8051_PROFILE_VERSION 2u
#define C8051_PINNED_PROFILE_NAME "corbian/sg2000/8051/heartbeat-v2"

/* ABI states */
#define C8051_STATE_STOPPED    0u
#define C8051_STATE_HELD_RESET 1u
#define C8051_STATE_LOADED     2u
#define C8051_STATE_RUNNING    3u
#define C8051_STATE_FAULT      4u
#define C8051_STATE_STARTING   5u
#define C8051_STATE_FOREIGN    6u
#define C8051_STATE_UNKNOWN    7u

/* ABI error codes */
#define C8051_ERR_NONE      0u
#define C8051_ERR_BUSY      1u
#define C8051_ERR_STATE     2u
#define C8051_ERR_HW_READY  3u
#define C8051_ERR_IMAGE     4u
#define C8051_ERR_VERIFY    5u
#define C8051_ERR_REG       6u
#define C8051_ERR_RESET     7u
#define C8051_ERR_HEARTBEAT 8u
#define C8051_ERR_LOCKED    9u
#define C8051_ERR_FOREIGN   10u
#define C8051_ERR_OWNERSHIP 11u
#define C8051_ERR_SRAM      12u
#define C8051_ERR_TIMEOUT   13u
#define C8051_ERR_TEARING   14u

/* status.flags */
#define C8051_SFLAG_ALLOW_WRITE      (1u << 0)
#define C8051_SFLAG_OWNER_CONFIRMED  (1u << 1)
#define C8051_SFLAG_OWNED_ACTIVE     (1u << 2)

/* probe flags */
#define C8051_PFLAG_BOARD_OK          (1u << 0)
#define C8051_PFLAG_REGS_OK           (1u << 1)
#define C8051_PFLAG_RESET_HELD        (1u << 2)
#define C8051_PFLAG_FOREIGN_RUNNING   (1u << 3)
#define C8051_PFLAG_ISOLATED          (1u << 4)
#define C8051_PFLAG_CLKS_OK           (1u << 5)
#define C8051_PFLAG_POWER1_ACKED      (1u << 6)
#define C8051_PFLAG_POWER2_CONFIRMED  (1u << 7)
#define C8051_PFLAG_POWER2_UNKNOWN    (1u << 8)
#define C8051_PFLAG_SRAM_AVAILABLE    (1u << 9)
#define C8051_PFLAG_RESOURCE_OK       (1u << 10)
#define C8051_PFLAG_CODE_BASE_OK      (1u << 11)
#define C8051_PFLAG_XDATA_BASE_OK     (1u << 12)
#define C8051_PFLAG_CTRL1_FLAGS_OK    (1u << 13)
#define C8051_PFLAG_CTRL0_MODE_OK     (1u << 14)
#define C8051_PFLAG_PROFILE_OK        (1u << 15)
#define C8051_PFLAG_ADDRESS_OK        (1u << 16)
#define C8051_PFLAG_BRIDGE_OK         (1u << 17)
#define C8051_PFLAG_OWNER_CONFIRMED   (1u << 18)
#define C8051_PFLAG_SRAM_READ_ALLOWED (1u << 19)
#define C8051_PFLAG_LOAD_ALLOWED      (1u << 20)
#define C8051_PFLAG_START_READY       (1u << 21)
#define C8051_PFLAG_PMU_OK            (1u << 22)
#define C8051_PFLAG_BASES_LOADABLE      (1u << 23)
#define C8051_PFLAG_OWNER_READ_OK       (1u << 24)
#define C8051_PFLAG_PROFILE_PRELOAD_OK  (1u << 25)

/* RTC_CTRL register offsets relative to syscon base 0x05025000 */
#define C8051_REG_RST_CTRL    0x18u
#define C8051_REG_CLKMUX      0x1cu
#define C8051_REG_MCU51_CTRL0 0x20u
#define C8051_REG_MCU51_CTRL1 0x24u
#define C8051_REG_PMU         0x28u
#define C8051_REG_STATUS      0x2cu
#define C8051_REG_CLK_EN      0x34u
#define C8051_REG_PWR_REQ     0x80u
#define C8051_REG_ISO_CTRL    0x84u
#define C8051_REG_SRAM_CTRL   0x98u

#define C8051_RST_MCU      (1u << 1)
#define C8051_RST_BRIDGE_MASK 0x380u
#define C8051_RST_RELEASE_MASK 0x380u
#define C8051_ISO_MCU      (1u << 1)
#define C8051_CLK_MCU      (1u << 3)
#define C8051_CLK_HS2RTC   (1u << 4)
#define C8051_CLK_RTC2AP   (1u << 5)
#define C8051_CLK_AHB_SRAM (1u << 7)
#define C8051_CLK_REQUIRED (C8051_CLK_MCU | C8051_CLK_HS2RTC | C8051_CLK_RTC2AP | C8051_CLK_AHB_SRAM)
#define C8051_PWR_REQ1     (1u << 2)
#define C8051_PWR_ACK1     (1u << 18)
#define C8051_PWR_REQ2     (1u << 3)
#define C8051_PWR_ACK2     (1u << 19)
#define C8051_SRAM_AHB_OFF_MASK 0x00000003u   /* bits 0 slp, 1 shutdown */
#define C8051_SRAM_IRAM_OFF_MASK 0x000000c0u  /* bits 6 slp, 7 shutdown */
/* Reset-default override bits (AHB bit2, SDIO bit5, MCU-IRAM bit8, RTC-SRAM bit11)
 * select register control instead of the PMU FSM. With slp/shutdown=0 they keep
 * SRAM accessible and must not block. Blocking bits stay 0,1,6,7 only. */
#define C8051_SRAM_CTRL_OVERRIDE_MASK 0x00000924u
#define C8051_SRAM_CTRL_BLOCK_MASK (C8051_SRAM_AHB_OFF_MASK | C8051_SRAM_IRAM_OFF_MASK)
/* PMU bit21 ahb_sram_auto_slp_en blocks. Bit29 mcu_clkoff_by_pmu is the TRM
 * reset default (1) and only gates the MCU clock when the MCU enters idle
 * mode; our firmware never executes IDL and PMU is never written back. */
#define C8051_PMU_UNSAFE_MASK (1u << 21)
#define C8051_PMU_IDLE_GATE_MASK (1u << 29)

/* SRAM/profile layout */
#define C8051_SRAM_BASE_ADDR 0x05200000u
#define C8051_SRAM_MAX       0x2000u
#define C8051_PROFILE_LIMIT  0x1800u
#define C8051_CODE_LIMIT     0x1000u
#define C8051_STATUS_OFF     0x1600u
#define C8051_STATUS_LEN     0x40u
#define C8051_RES_MIN        (C8051_STATUS_OFF + C8051_STATUS_LEN) /* 0x1640 */
#define C8051_MAX_IMAGE      0x1800u
#define C8051_PROBE_REGS     10

/* MCU51_CTRL0/1 masks and profile */
#define C8051_CTRL0_MODE_MASK 0x000000ffu
#define C8051_CTRL0_MODE_VAL  0x00000084u /* Mars rom_def=1, n=4, EA_n=0, xdata mode 0 */
#define C8051_CTRL0_MODE_RESET 0x0000000cu /* TRM reset value: n=12 Mercury, rom_def=0, EA_n=0 */
#define C8051_CTRL0_RESERVED_MASK 0x00000700u /* bits [10:8], preserved and must read 0 */
#define C8051_CTRL0_EXT_MASK  0xfffff800u
#define C8051_CTRL0_EXT_VAL   0x05200000u
#define C8051_CTRL0_PROFILE_MASK (C8051_CTRL0_EXT_MASK | C8051_CTRL0_MODE_MASK)
#define C8051_CTRL0_PROFILE_VAL  ((C8051_CTRL0_EXT_MASK & C8051_CTRL0_EXT_VAL) | C8051_CTRL0_MODE_VAL)
#define C8051_CTRL1_EXT_MASK  0xfffff800u
#define C8051_CTRL1_EXT_VAL   0x05200000u
#define C8051_CTRL1_IROM_MASK 0x0000001fu
#define C8051_CTRL1_RESERVED_MASK 0x00000420u
#define C8051_CTRL1_CHECK_MASK (C8051_CTRL1_EXT_MASK | C8051_CTRL1_IROM_MASK | C8051_CTRL1_RESERVED_MASK)
#define C8051_CTRL1_CHECK_VAL  (C8051_CTRL1_EXT_MASK & C8051_CTRL1_EXT_VAL)
#define C8051_CTRL1_CONFIG_MASK C8051_CTRL1_EXT_MASK
#define C8051_CTRL1_CONFIG_VAL  (C8051_CTRL1_EXT_MASK & C8051_CTRL1_EXT_VAL)

/* Heartbeat-v2 status block layout */
#define C8051_HB_OFF_MAGIC   0x00u
#define C8051_HB_OFF_VERSION 0x04u
#define C8051_HB_OFF_HOSTKEY 0x08u
#define C8051_HB_OFF_ECHO    0x0cu
#define C8051_HB_OFF_COUNTER 0x10u
#define C8051_HB_OFF_SEQ     0x14u
#define C8051_HB_OFF_STATE   0x18u
#define C8051_HB_NEEDED      0x1au
#define C8051_HB_MAGIC_LE    0x31354243u /* "CB51" little-endian */
#define C8051_HB_VERSION     2u
#define C8051_HB_STATE_RUNNING 1u

struct c8051_reg_snapshot {
	c8051_u32 rst_ctrl;
	c8051_u32 clkmux;
	c8051_u32 ctrl0;
	c8051_u32 ctrl1;
	c8051_u32 pmu;
	c8051_u32 status;
	c8051_u32 clk_en;
	c8051_u32 pwr_req;
	c8051_u32 iso_ctrl;
	c8051_u32 sram_ctrl;
	c8051_u32 sfr_ext;       /* SFR 0xfd:0xfc (must be 0 in v2 contract) */
	c8051_u32 sram_size;
	c8051_u32 bridge_baseline;
	int board_ok;
	int regs_ok;
	int owner_confirmed;
	int bridge_baseline_valid;
	int owned;
	c8051_u32 state;
};

struct c8051_eval {
	int board_ok;
	int regs_ok;
	int reset_held;
	int reset_released;
	int foreign_running;
	int isolated;
	int clks_ok;
	int power1_acked;
	int power2_consistent;
	int power2_confirmed;
	int power2_unknown;
	int sram_available;
	int pmu_ok;
	int resource_ok;
	int bridge_ok;
	int bases_loadable;
	int owner_read_ok;
	c8051_u32 code_base;
	int code_base_ok;
	int ctrl0_mode_ok;
	int ctrl0_mode_preload_ok;
	int ctrl0_reserved_ok;
	c8051_u32 xdata_base;
	int xdata_base_ok;
	int ctrl1_flags_ok;
	int address_ok;
	int profile_ok;
	int profile_preload_ok;
	int safe_regs;
	int owner_confirmed;
	int load_allowed;
	int start_ready;
	int sram_read_allowed;
	c8051_u32 flags;
};

static inline c8051_u32 c8051_le32(const unsigned char *p)
{
	return (c8051_u32)p[0] | ((c8051_u32)p[1] << 8) |
	       ((c8051_u32)p[2] << 16) | ((c8051_u32)p[3] << 24);
}

static inline c8051_u16 c8051_le16(const unsigned char *p)
{
	return (c8051_u16)p[0] | ((c8051_u16)p[1] << 8);
}

static inline c8051_u32 c8051_effective_code_base(c8051_u32 ctrl0)
{
	return ctrl0 & C8051_CTRL0_EXT_MASK;
}

/* Returns 0 on success, -1 on 32-bit overflow. */
static inline int c8051_effective_xdata_base(c8051_u32 ctrl1, c8051_u32 sfr_ext,
					     c8051_u32 *out)
{
	c8051_u32 base = ctrl1 & C8051_CTRL1_EXT_MASK;
	c8051_u32 contrib;
	if (sfr_ext > 0xffffu)
		return -1;
	contrib = sfr_ext << 16;
	if (base > 0xffffffffu - contrib)
		return -1;
	*out = base + contrib;
	return 0;
}

static inline void c8051_eval_regs(const struct c8051_reg_snapshot *r,
				   struct c8051_eval *e)
{
	c8051_u32 xd = 0;
	int xd_rc;

	e->board_ok = r->board_ok ? 1 : 0;
	e->regs_ok = r->regs_ok ? 1 : 0;
	e->reset_released = (r->rst_ctrl & C8051_RST_MCU) ? 1 : 0;
	e->reset_held = !e->reset_released;
	{
		int own_active = (r->owned &&
				  (r->state == C8051_STATE_STARTING ||
				   r->state == C8051_STATE_RUNNING)) ? 1 : 0;
		e->foreign_running = (e->reset_released && !own_active) ? 1 : 0;
	}
	e->isolated = (r->iso_ctrl & C8051_ISO_MCU) ? 1 : 0;
	e->clks_ok = ((r->clk_en & C8051_CLK_REQUIRED) == C8051_CLK_REQUIRED);
	e->power1_acked = ((r->pwr_req & C8051_PWR_REQ1) &&
			   (r->pwr_req & C8051_PWR_ACK1)) ? 1 : 0;
	e->power2_consistent =
		(!!(r->pwr_req & C8051_PWR_REQ2) == !!(r->pwr_req & C8051_PWR_ACK2));
	e->power2_confirmed =
		(e->power2_consistent &&
		 (r->pwr_req & C8051_PWR_REQ2) &&
		 (r->pwr_req & C8051_PWR_ACK2)) ? 1 : 0;
	e->power2_unknown =
		(e->power2_consistent && !(r->pwr_req & C8051_PWR_REQ2)) ? 1 : 0;
	e->sram_available = !(r->sram_ctrl & C8051_SRAM_CTRL_BLOCK_MASK) ? 1 : 0;
	e->pmu_ok = !(r->pmu & C8051_PMU_UNSAFE_MASK) ? 1 : 0;
	e->resource_ok = (r->sram_size >= C8051_RES_MIN &&
			  r->sram_size <= C8051_SRAM_MAX) ? 1 : 0;
	e->bridge_ok = (r->bridge_baseline_valid &&
			((r->rst_ctrl & C8051_RST_RELEASE_MASK) ==
			 C8051_RST_RELEASE_MASK) &&
			((r->rst_ctrl & C8051_RST_RELEASE_MASK) ==
			 (r->bridge_baseline & C8051_RST_RELEASE_MASK))) ? 1 : 0;

	e->code_base = c8051_effective_code_base(r->ctrl0);
	e->code_base_ok = (e->code_base == C8051_CTRL0_EXT_VAL) ? 1 : 0;
	e->ctrl0_mode_ok =
		((r->ctrl0 & C8051_CTRL0_MODE_MASK) == C8051_CTRL0_MODE_VAL) ? 1 : 0;
	e->ctrl0_mode_preload_ok =
		(e->ctrl0_mode_ok ||
		 ((r->ctrl0 & C8051_CTRL0_MODE_MASK) == C8051_CTRL0_MODE_RESET)) ? 1 : 0;
	e->ctrl0_reserved_ok =
		((r->ctrl0 & C8051_CTRL0_RESERVED_MASK) == 0) ? 1 : 0;
	xd_rc = c8051_effective_xdata_base(r->ctrl1, r->sfr_ext, &xd);
	e->xdata_base = xd;
	e->xdata_base_ok =
		(xd_rc == 0 && xd == C8051_CTRL1_EXT_VAL &&
		 r->sfr_ext == 0) ? 1 : 0;
	e->ctrl1_flags_ok =
		((r->ctrl1 & C8051_CTRL1_CHECK_MASK) == C8051_CTRL1_CHECK_VAL) ? 1 : 0;
	/* Pre-load state: bases must already point to 0x05200000, CTRL1 IROM-offset
	 * and reserved bits must be 0, SFR extension 0, reserved CTRL0 bits 0.
	 * CTRL0 mode may be the TRM reset default 0x0c (n=12, Mercury) or the
	 * target 0x84; LOAD rewrites the mode under held reset with read-back. */
	e->bases_loadable = (e->code_base_ok && e->ctrl0_mode_preload_ok &&
			     e->ctrl0_reserved_ok && e->ctrl1_flags_ok &&
			     e->xdata_base_ok && r->sfr_ext == 0) ? 1 : 0;
	e->address_ok = (e->code_base_ok && e->xdata_base_ok) ? 1 : 0;
	e->profile_ok = (e->address_ok && e->ctrl0_mode_ok &&
			 e->ctrl0_reserved_ok && e->ctrl1_flags_ok &&
			 e->resource_ok) ? 1 : 0;
	e->profile_preload_ok = (e->bases_loadable && e->address_ok &&
				 e->ctrl1_flags_ok && e->resource_ok) ? 1 : 0;
	e->safe_regs = (e->board_ok && e->regs_ok && !e->isolated &&
			e->clks_ok && e->power1_acked && e->power2_confirmed &&
			e->sram_available && e->pmu_ok && e->bridge_ok) ? 1 : 0;
	e->owner_confirmed = r->owner_confirmed ? 1 : 0;
	e->load_allowed = (e->safe_regs && e->owner_confirmed && e->reset_held &&
			   e->resource_ok && e->bases_loadable) ? 1 : 0;
	e->start_ready = (e->load_allowed && e->profile_ok && r->owned) ? 1 : 0;
	{
		int own_active = (r->owned &&
				  (r->state == C8051_STATE_STARTING ||
				   r->state == C8051_STATE_RUNNING)) ? 1 : 0;
		/* Safe ownership/reset condition for reads: our own active core, or
		 * any non-foreign held-reset core (unowned/unknown/stopped is not
		 * running; a released unowned reset is foreign_running). */
		e->owner_read_ok = (!e->foreign_running &&
				    r->state != C8051_STATE_FOREIGN &&
				    (r->owned || own_active || !e->reset_released)) ? 1 : 0;
	}
	e->sram_read_allowed = (e->safe_regs && e->profile_preload_ok &&
				e->owner_read_ok) ? 1 : 0;

	e->flags = 0;
	if (e->board_ok) e->flags |= C8051_PFLAG_BOARD_OK;
	if (e->regs_ok) e->flags |= C8051_PFLAG_REGS_OK;
	if (e->reset_held) e->flags |= C8051_PFLAG_RESET_HELD;
	if (e->foreign_running) e->flags |= C8051_PFLAG_FOREIGN_RUNNING;
	if (e->isolated) e->flags |= C8051_PFLAG_ISOLATED;
	if (e->clks_ok) e->flags |= C8051_PFLAG_CLKS_OK;
	if (e->power1_acked) e->flags |= C8051_PFLAG_POWER1_ACKED;
	if (e->power2_confirmed) e->flags |= C8051_PFLAG_POWER2_CONFIRMED;
	if (e->power2_unknown) e->flags |= C8051_PFLAG_POWER2_UNKNOWN;
	if (e->sram_available) e->flags |= C8051_PFLAG_SRAM_AVAILABLE;
	if (e->pmu_ok) e->flags |= C8051_PFLAG_PMU_OK;
	if (e->resource_ok) e->flags |= C8051_PFLAG_RESOURCE_OK;
	if (e->bases_loadable) e->flags |= C8051_PFLAG_BASES_LOADABLE;
	if (e->owner_read_ok) e->flags |= C8051_PFLAG_OWNER_READ_OK;
	if (e->code_base_ok) e->flags |= C8051_PFLAG_CODE_BASE_OK;
	if (e->xdata_base_ok) e->flags |= C8051_PFLAG_XDATA_BASE_OK;
	if (e->ctrl1_flags_ok) e->flags |= C8051_PFLAG_CTRL1_FLAGS_OK;
	if (e->ctrl0_mode_ok) e->flags |= C8051_PFLAG_CTRL0_MODE_OK;
	if (e->profile_ok) e->flags |= C8051_PFLAG_PROFILE_OK;
	if (e->profile_preload_ok) e->flags |= C8051_PFLAG_PROFILE_PRELOAD_OK;
	if (e->address_ok) e->flags |= C8051_PFLAG_ADDRESS_OK;
	if (e->bridge_ok) e->flags |= C8051_PFLAG_BRIDGE_OK;
	if (e->owner_confirmed) e->flags |= C8051_PFLAG_OWNER_CONFIRMED;
	if (e->sram_read_allowed) e->flags |= C8051_PFLAG_SRAM_READ_ALLOWED;
	if (e->load_allowed) e->flags |= C8051_PFLAG_LOAD_ALLOWED;
	if (e->start_ready) e->flags |= C8051_PFLAG_START_READY;
}

struct c8051_hb_sample {
	c8051_u32 magic;
	c8051_u32 version;
	c8051_u32 hostkey;
	c8051_u32 echo;
	c8051_u32 counter;
	c8051_u32 seq;
	c8051_u32 state;
	int valid;
};

static inline int c8051_hb_torn(c8051_u32 seq_before, c8051_u32 seq_inside,
				c8051_u32 seq_after)
{
	if (seq_before & 1u)
		return 1;
	if (seq_before != seq_after)
		return 1;
	if (seq_inside != seq_before)
		return 1;
	return 0;
}

static inline int c8051_hb_parse(const unsigned char *b, c8051_u32 expected_key,
				 struct c8051_hb_sample *s)
{
	s->magic = c8051_le32(b + C8051_HB_OFF_MAGIC);
	s->version = c8051_le32(b + C8051_HB_OFF_VERSION);
	s->hostkey = c8051_le32(b + C8051_HB_OFF_HOSTKEY);
	s->echo = c8051_le32(b + C8051_HB_OFF_ECHO);
	s->counter = c8051_le32(b + C8051_HB_OFF_COUNTER);
	s->seq = c8051_le32(b + C8051_HB_OFF_SEQ);
	s->state = c8051_le16(b + C8051_HB_OFF_STATE);
	s->valid = (s->magic == C8051_HB_MAGIC_LE &&
		    s->version == C8051_HB_VERSION &&
		    s->hostkey == expected_key &&
		    s->echo == expected_key &&
		    s->state == C8051_HB_STATE_RUNNING &&
		    (s->seq & 1u) == 0u) ? 1 : 0;
	return s->valid;
}

static inline int c8051_hb_progress(const struct c8051_hb_sample *a,
				    const struct c8051_hb_sample *b)
{
	c8051_s32 dc = (c8051_s32)(b->counter - a->counter);
	c8051_s32 ds = (c8051_s32)(b->seq - a->seq);
	if (!a->valid || !b->valid)
		return 0;
	return (dc > 0 && ds > 0) ? 1 : 0;
}

#endif
