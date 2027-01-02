/* SPDX-License-Identifier: LicenseRef-CPUL-1.1 */
#include <stdio.h>
#include <string.h>
#include "c8051_logic.h"
static int fails;
#define CHECK(x) do { if (!(x)) { printf("FAIL %s line %d: %s\n", __func__, __LINE__, #x); fails++; } } while (0)
static struct c8051_reg_snapshot base(void) {
    struct c8051_reg_snapshot s;
    memset(&s, 0, sizeof s);
    s.board_ok=1; s.owner_confirmed=1; s.regs_ok=1; s.sram_size=0x2000;
    s.sfr_ext=0; s.owned=1; s.state=C8051_STATE_LOADED;
    s.rst_ctrl=0x380; s.clkmux=0; s.ctrl0=0x05200084; s.ctrl1=0x05200000;
    s.pmu=0; s.status=0; s.clk_en=0xb8; s.pwr_req=0xc000c; s.iso_ctrl=0;
    s.sram_ctrl=0; s.bridge_baseline=0x380; s.bridge_baseline_valid=1;
    return s;
}
/* Exact live register snapshot from Milk-V Duo S (RISC-V, 2027-01-02), before any write. */
static struct c8051_reg_snapshot live_board(void) {
    struct c8051_reg_snapshot s;
    memset(&s, 0, sizeof s);
    s.board_ok=1; s.owner_confirmed=0; s.regs_ok=1; s.sram_size=0x2000;
    s.sfr_ext=0; s.owned=0; s.state=C8051_STATE_UNKNOWN;
    s.rst_ctrl=0x001ffffd; s.clkmux=0x00001000;
    s.ctrl0=0x0520000c; s.ctrl1=0x05200000;
    s.pmu=0x20128c00; s.status=0; s.clk_en=0xffffffff;
    s.pwr_req=0x000f000f; s.iso_ctrl=0x00030000; s.sram_ctrl=0x10024924;
    s.bridge_baseline=0x380; s.bridge_baseline_valid=1;
    return s;
}
static void eval(const struct c8051_reg_snapshot *s, struct c8051_eval *e) { c8051_eval_regs(s, e); }
static void test_base(void) {
    struct c8051_reg_snapshot s=base(); struct c8051_eval e; eval(&s,&e);
    CHECK(e.regs_ok==1); CHECK(e.bridge_ok==1); CHECK(e.safe_regs==1);
    CHECK(e.profile_ok==1); CHECK(e.profile_preload_ok==1);
    CHECK(e.load_allowed==1); CHECK(e.start_ready==1);
    CHECK(e.sram_read_allowed==1); CHECK(e.foreign_running==0);
}
static void test_live_snapshot(void) {
    struct c8051_reg_snapshot s=live_board(); struct c8051_eval e;
    eval(&s,&e);
    CHECK(e.board_ok==1); CHECK(e.regs_ok==1); CHECK(e.reset_held==1);
    CHECK(!e.reset_released); CHECK(!e.foreign_running); CHECK(!e.isolated);
    CHECK(e.clks_ok==1); CHECK(e.power1_acked==1); CHECK(e.power2_confirmed==1);
    CHECK(e.pmu_ok==1); CHECK(e.sram_available==1); CHECK(e.resource_ok==1);
    CHECK(e.bridge_ok==1); CHECK(e.safe_regs==1);
    CHECK(e.code_base==0x05200000u); CHECK(e.code_base_ok==1);
    CHECK(e.xdata_base==0x05200000u); CHECK(e.xdata_base_ok==1);
    CHECK(e.ctrl0_mode_ok==0); CHECK(e.ctrl0_mode_preload_ok==1);
    CHECK(e.ctrl0_reserved_ok==1); CHECK(e.ctrl1_flags_ok==1);
    CHECK(e.address_ok==1); CHECK(e.profile_ok==0);
    CHECK(e.profile_preload_ok==1); CHECK(e.bases_loadable==1);
    CHECK(e.owner_read_ok==1); CHECK(e.sram_read_allowed==1);
    /* read-only module defaults: owner_confirmed=0 -> load/start denied */
    CHECK(e.load_allowed==0); CHECK(e.start_ready==0);
    CHECK((e.flags & C8051_PFLAG_PROFILE_PRELOAD_OK)!=0);
    CHECK((e.flags & C8051_PFLAG_PROFILE_OK)==0);
    CHECK((e.flags & C8051_PFLAG_CTRL0_MODE_OK)==0);
    CHECK((e.flags & C8051_PFLAG_SRAM_READ_ALLOWED)!=0);
    CHECK((e.flags & C8051_PFLAG_OWNER_READ_OK)!=0);
    /* write-enabled module param but still unowned/held: load allowed, start not */
    s.owner_confirmed=1; eval(&s,&e);
    CHECK(e.load_allowed==1); CHECK(e.start_ready==0); CHECK(e.profile_ok==0);
    /* after LOAD rewrites CTRL0=0x05200084 under held reset and claims ownership */
    s.owned=1; s.state=C8051_STATE_LOADED; s.ctrl0=0x05200084; eval(&s,&e);
    CHECK(e.profile_ok==1); CHECK(e.profile_preload_ok==1);
    CHECK(e.load_allowed==1); CHECK(e.start_ready==1); CHECK(e.sram_read_allowed==1);
    /* CTRL0 reserve bits [10:8] must read 0; base 0 is no longer loadable */
    s=live_board(); s.owner_confirmed=1; s.ctrl0=0x0520010c; eval(&s,&e);
    CHECK(!e.ctrl0_reserved_ok); CHECK(!e.bases_loadable);
    CHECK(!e.profile_preload_ok); CHECK(!e.load_allowed); CHECK(!e.sram_read_allowed);
    s=live_board(); s.owner_confirmed=1; s.ctrl0=0x00000084; eval(&s,&e);
    CHECK(!e.code_base_ok); CHECK(!e.bases_loadable); CHECK(!e.load_allowed);
    CHECK(!e.sram_read_allowed);
}
static void test_baseline(void) {
    struct c8051_reg_snapshot s=base(); struct c8051_eval e;
    s.bridge_baseline=0; s.bridge_baseline_valid=1; eval(&s,&e);
    CHECK(!e.bridge_ok); CHECK(!e.load_allowed); CHECK(!e.start_ready); CHECK(!e.sram_read_allowed);
    s=base(); s.bridge_baseline=0; s.bridge_baseline_valid=0; eval(&s,&e);
    CHECK(!e.bridge_ok); CHECK(!e.load_allowed); CHECK(!e.start_ready); CHECK(!e.sram_read_allowed);
}
static void test_rst_bits(void) {
    unsigned bits[3]={0x80,0x100,0x200};
    for (int i=0;i<3;i++) { struct c8051_reg_snapshot s=base(); struct c8051_eval e; s.rst_ctrl &= ~bits[i]; eval(&s,&e);
        CHECK(!e.bridge_ok); CHECK(!e.load_allowed); CHECK(!e.start_ready); CHECK(!e.sram_read_allowed); }
    struct c8051_reg_snapshot s=base(); struct c8051_eval e; s.rst_ctrl=0; s.bridge_baseline=0; eval(&s,&e);
    CHECK(!e.bridge_ok); CHECK(!e.load_allowed); CHECK(!e.start_ready); CHECK(!e.sram_read_allowed);
}
static void test_sizes(void) {
    unsigned sizes[3]={0x1604,0x163f,0x2001};
    for (int i=0;i<3;i++) { struct c8051_reg_snapshot s=base(); struct c8051_eval e; s.sram_size=sizes[i]; eval(&s,&e);
        CHECK(!e.resource_ok); CHECK(!e.load_allowed); CHECK(!e.start_ready); CHECK(!e.sram_read_allowed); }
}
static void test_bases(void) {
    struct c8051_reg_snapshot s=base(); struct c8051_eval e;
    s.ctrl0=0x05400084; s.ctrl1=0x05400000; eval(&s,&e);
    CHECK(!e.code_base_ok); CHECK(!e.xdata_base_ok); CHECK(!e.bases_loadable);
    CHECK(!e.load_allowed); CHECK(!e.start_ready); CHECK(!e.sram_read_allowed);
    s=base(); s.sfr_ext=0x00010000; eval(&s,&e);
    CHECK(!e.xdata_base_ok); CHECK(!e.bases_loadable); CHECK(!e.load_allowed); CHECK(!e.sram_read_allowed);
    s=base(); s.ctrl0=0x05200085; s.ctrl1=0x05200001; eval(&s,&e);
    CHECK(!e.ctrl0_mode_ok); CHECK(!e.ctrl0_mode_preload_ok); CHECK(!e.ctrl1_flags_ok);
    CHECK(!e.profile_ok); CHECK(!e.bases_loadable); CHECK(!e.sram_read_allowed);
    /* known TRM reset-default CTRL0 mode 0x0c is pre-load only, never profile_ok */
    s=base(); s.ctrl0=0x0520000c; eval(&s,&e);
    CHECK(!e.ctrl0_mode_ok); CHECK(e.ctrl0_mode_preload_ok); CHECK(e.bases_loadable);
    CHECK(e.profile_preload_ok); CHECK(!e.profile_ok); CHECK(e.load_allowed);
    CHECK(!e.start_ready); CHECK(e.sram_read_allowed);
    /* unknown CTRL0 mode must fail closed */
    s=base(); s.ctrl0=0x0520000d; eval(&s,&e);
    CHECK(!e.ctrl0_mode_preload_ok); CHECK(!e.bases_loadable); CHECK(!e.load_allowed);
    CHECK(!e.profile_preload_ok); CHECK(!e.sram_read_allowed);
}
static void test_power_clocks(void) {
    struct c8051_reg_snapshot s=base(); struct c8051_eval e;
    s.pwr_req=0x40004; eval(&s,&e); CHECK(!e.power2_confirmed); CHECK(e.power2_unknown); CHECK(!e.load_allowed); CHECK(!e.sram_read_allowed);
    s=base(); s.pwr_req=0x4000c; eval(&s,&e); CHECK(!e.power2_consistent); CHECK(!e.load_allowed); CHECK(!e.sram_read_allowed);
    s=base(); s.iso_ctrl=2; eval(&s,&e); CHECK(e.isolated); CHECK(!e.load_allowed); CHECK(!e.sram_read_allowed);
    unsigned bits[4]={0x08,0x10,0x20,0x80};
    for (int i=0;i<4;i++) { s=base(); s.clk_en &= ~bits[i]; eval(&s,&e); CHECK(!e.clks_ok); CHECK(!e.load_allowed); CHECK(!e.sram_read_allowed); }
    /* reset-default override bits 2/5/8/11 (mask 0x924) are accepted */
    s=base(); s.sram_ctrl=0x104; eval(&s,&e); CHECK(e.sram_available); CHECK(e.load_allowed); CHECK(e.sram_read_allowed);
    s=base(); s.sram_ctrl=0x10024924u; eval(&s,&e); CHECK(e.sram_available); CHECK(e.load_allowed); CHECK(e.sram_read_allowed);
    /* only sleep/shutdown bits 0,1,6,7 block SRAM availability */
    unsigned sb[4]={1,2,0x40,0x80};
    for (int i=0;i<4;i++) { s=base(); s.sram_ctrl=sb[i]; eval(&s,&e); CHECK(!e.sram_available); CHECK(!e.load_allowed); CHECK(!e.sram_read_allowed); }
    s=base(); s.sram_ctrl=0x800; eval(&s,&e); CHECK(e.sram_available);
    s=base(); s.pmu=1u<<21; eval(&s,&e); CHECK(!e.pmu_ok); CHECK(!e.load_allowed); CHECK(!e.sram_read_allowed);
    /* bit29 is the reset-default idle clock gate: accepted, never blocking */
    s=base(); s.pmu=1u<<29; eval(&s,&e); CHECK(e.pmu_ok); CHECK(e.load_allowed); CHECK(e.sram_read_allowed);
    s=base(); s.pmu=0x20128c00u; eval(&s,&e); CHECK(e.pmu_ok); CHECK(e.load_allowed); CHECK(e.sram_read_allowed);
}
static void test_owner_foreign(void) {
    struct c8051_reg_snapshot s=base(); struct c8051_eval e;
    s.owned=0; s.state=C8051_STATE_STOPPED; s.rst_ctrl=0x380|0x2; eval(&s,&e);
    CHECK(e.reset_released); CHECK(e.foreign_running); CHECK(!e.sram_read_allowed);
    s=base(); s.owned=1; s.state=C8051_STATE_LOADED; s.rst_ctrl=0x380|0x2; eval(&s,&e);
    CHECK(e.foreign_running); CHECK(!e.sram_read_allowed); CHECK(!e.load_allowed); CHECK(!e.start_ready);
    /* unowned held-reset core (fresh read-only probe) is safe for diagnostic reads */
    s=base(); s.owned=0; s.state=C8051_STATE_UNKNOWN; eval(&s,&e);
    CHECK(e.owner_read_ok); CHECK(e.sram_read_allowed);
    s=base(); s.owned=0; s.state=C8051_STATE_UNKNOWN; s.rst_ctrl=0x380|0x2; eval(&s,&e);
    CHECK(e.foreign_running); CHECK(!e.owner_read_ok); CHECK(!e.sram_read_allowed);
    s=base(); s.owned=0; s.state=C8051_STATE_STOPPED; eval(&s,&e);
    CHECK(e.owner_read_ok); CHECK(e.sram_read_allowed);
    s=base(); s.owned=1; s.state=C8051_STATE_FOREIGN; s.rst_ctrl=0x380|0x2; eval(&s,&e);
    CHECK(!e.sram_read_allowed); CHECK(!e.load_allowed); CHECK(!e.start_ready);
    s=base(); s.owned=0; s.state=C8051_STATE_FOREIGN; eval(&s,&e);
    CHECK(!e.owner_read_ok); CHECK(!e.sram_read_allowed);
    s=base(); s.owned=1; s.state=C8051_STATE_RUNNING; s.rst_ctrl=0x380|0x2; eval(&s,&e);
    CHECK(!e.foreign_running); CHECK(e.owner_read_ok); CHECK(e.sram_read_allowed);
}
static void put32(unsigned char *b, c8051_u32 v){ b[0]=v; b[1]=v>>8; b[2]=v>>16; b[3]=v>>24; }
static void test_heartbeat(void) {
    unsigned char b[26]; memset(b,0,sizeof b);
    put32(b+0,0x31354243u); put32(b+4,2); put32(b+8,0x11223344u); put32(b+12,0x11223344u);
    put32(b+16,100); put32(b+20,2); b[24]=1; b[25]=0;
    struct c8051_hb_sample a,c; CHECK(c8051_hb_parse(b,0x11223344u,&a)); CHECK(a.counter==100); CHECK(a.seq==2);
    put32(b+20,3); CHECK(!c8051_hb_parse(b,0x11223344u,&a));
    put32(b+20,2); put32(b+12,0xdeadbeefu); CHECK(!c8051_hb_parse(b,0x11223344u,&a));
    put32(b+12,0x11223344u); b[24]=0; CHECK(!c8051_hb_parse(b,0x11223344u,&a));
    b[24]=1; CHECK(c8051_hb_parse(b,0x11223344u,&a)); CHECK(!c8051_hb_parse(b,0x55667788u,&a));
    CHECK(c8051_hb_torn(2,3,2)); CHECK(!c8051_hb_torn(2,2,2)); CHECK(c8051_hb_torn(2,2,4));
    a.valid=1; c.valid=1; a.counter=0xfffffffeu; a.seq=0xfffffffeu; c.counter=2; c.seq=2; CHECK(c8051_hb_progress(&a,&c));
    c.counter=0xfffffffeu; CHECK(!c8051_hb_progress(&a,&c));
    c.counter=2; c.seq=0xfffffffeu; CHECK(!c8051_hb_progress(&a,&c));
    CHECK(c8051_effective_code_base(0x05200084u)==0x05200000u);
    CHECK(C8051_SRAM_CTRL_BLOCK_MASK==0x000000c3u);
    CHECK((C8051_SRAM_CTRL_OVERRIDE_MASK & C8051_SRAM_CTRL_BLOCK_MASK)==0);
    CHECK(C8051_CTRL0_PROFILE_VAL==0x05200084u);
    CHECK(C8051_CTRL0_MODE_RESET==0x0000000cu);
    CHECK(C8051_PMU_UNSAFE_MASK==(1u<<21));
    c8051_u32 xd=0; CHECK(c8051_effective_xdata_base(0x05200000u,0,&xd)==0); CHECK(xd==0x05200000u);
    CHECK(c8051_effective_xdata_base(0x05200000u,1,&xd)==0); CHECK(xd==0x05210000u); CHECK(c8051_effective_xdata_base(0x05200000u,0x10000u,&xd)!=0);
}
int main(void) {
    test_base(); test_live_snapshot(); test_baseline(); test_rst_bits(); test_sizes();
    test_bases(); test_power_clocks(); test_owner_foreign(); test_heartbeat();
    if (fails) { printf("test_logic FAIL count=%d\n",fails); return 1; }
    printf("test_logic PASS\n"); return 0;
}
