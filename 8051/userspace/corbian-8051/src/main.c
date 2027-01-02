/* SPDX-License-Identifier: LicenseRef-CPUL-1.1 */
/*
 * corbian-8051 - clean-room userspace tool for the SG2000 MCU51 (8051).
 *
 * Stage 1. Read-only diagnostics (probe/info/plan/inspect) and UNVALIDATED
 * write commands (load/start/stop). Probe/status/SRAM reads use only bounded
 * kernel driver ioctls; raw-devmem is never opened or read.
 */
#define _POSIX_C_SOURCE 200809L
#include <errno.h>
#include <fcntl.h>
#include <inttypes.h>
#include <stdbool.h>
#include <stdint.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <time.h>
#include <unistd.h>

#include "corbian_8051.h"
#include "pinned_fw.h"
#include "sha256.h"

struct regdef {
    const char *name;
    const char *label;
};

/* fixed order identical to driver C8051_PROBE_REGS */
static const struct regdef probe_regs[C8051_PROBE_REGS] = {
    {"RST_CTRL", "0x05025018"},
    {"CLKMUX", "0x0502501c"},
    {"MCU51_CTRL0", "0x05025020"},
    {"MCU51_CTRL1", "0x05025024"},
    {"PMU", "0x05025028"},
    {"STATUS", "0x0502502c"},
    {"CLK_EN", "0x05025034"},
    {"PWR_REQ", "0x05025080"},
    {"ISO_CTRL", "0x05025084"},
    {"SRAM_CTRL", "0x05025098"},
};

static const char *state_name(uint32_t s)
{
    switch (s) {
    case C8051_STATE_STOPPED: return "stopped";
    case C8051_STATE_HELD_RESET: return "held-reset";
    case C8051_STATE_LOADED: return "loaded";
    case C8051_STATE_RUNNING: return "running";
    case C8051_STATE_FAULT: return "fault";
    case C8051_STATE_STARTING: return "starting";
    case C8051_STATE_FOREIGN: return "foreign-running";
    case C8051_STATE_UNKNOWN: return "unknown";
    default: return "invalid";
    }
}

static const char *err_name(uint32_t e)
{
    switch (e) {
    case C8051_ERR_NONE: return "none";
    case C8051_ERR_BUSY: return "busy";
    case C8051_ERR_STATE: return "bad-state";
    case C8051_ERR_HW_READY: return "hw-not-ready";
    case C8051_ERR_IMAGE: return "image-rejected";
    case C8051_ERR_VERIFY: return "verify-failed";
    case C8051_ERR_REG: return "register-profile-mismatch";
    case C8051_ERR_RESET: return "reset-failed";
    case C8051_ERR_HEARTBEAT: return "heartbeat-still-running";
    case C8051_ERR_LOCKED: return "write-locked";
    case C8051_ERR_FOREIGN: return "foreign-running";
    case C8051_ERR_OWNERSHIP: return "ownership-required";
    case C8051_ERR_SRAM: return "sram-unavailable";
    case C8051_ERR_TIMEOUT: return "start-timeout";
    case C8051_ERR_TEARING: return "sample-tearing";
    default: return "unknown";
    }
}

static bool parse_u32(const char *s, uint32_t *out)
{
    char *end = NULL;
    unsigned long long v;

    if (s == NULL || *s == '\0' || s[0] == '-')
        return false;
    errno = 0;
    v = strtoull(s, &end, 0);
    if (errno != 0 || end == s || *end != '\0' || v > 0xffffffffULL)
        return false;
    *out = (uint32_t)v;
    return true;
}

static ssize_t read_text(const char *path, char *buf, size_t cap)
{
    int fd;
    ssize_t n;

    if (cap == 0)
        return -1;
    fd = open(path, O_RDONLY | O_CLOEXEC);
    if (fd < 0)
        return -1;
    n = read(fd, buf, cap - 1);
    close(fd);
    if (n < 0)
        return -1;
    buf[n] = '\0';
    while (n > 0 && (buf[n - 1] == '\n' || buf[n - 1] == '\0'))
        buf[--n] = '\0';
    return n;
}

static bool str_has_ci(const char *hay, const char *needle)
{
    size_t nl = strlen(needle);
    size_t i, j;

    if (nl == 0)
        return true;
    for (i = 0; hay[i] != '\0'; i++) {
        for (j = 0; j < nl; j++) {
            char a = hay[i + j];
            char b = needle[j];
            if (a >= 'A' && a <= 'Z')
                a = (char)(a - 'A' + 'a');
            if (b >= 'A' && b <= 'Z')
                b = (char)(b - 'A' + 'a');
            if (a != b || a == '\0')
                break;
        }
        if (j == nl)
            return true;
    }
    return false;
}

static void print_clk_summary(void)
{
    char buf[8192];
    char *line, *save = NULL;
    int shown = 0;

    if (read_text("/sys/kernel/debug/clk/clk_summary", buf, sizeof buf) < 0) {
        printf("clk: clk_summary unavailable (%s)\n", strerror(errno));
        return;
    }
    for (line = strtok_r(buf, "\n", &save); line != NULL && shown < 6;
         line = strtok_r(NULL, "\n", &save)) {
        if (str_has_ci(line, "rtc") || str_has_ci(line, "mcu") || str_has_ci(line, "8051")) {
            printf("clk: %s\n", line);
            shown++;
        }
    }
    if (shown == 0)
        printf("clk: no rtc/mcu/8051 rows in clk_summary\n");
}

static void json_str(const char *s)
{
    const unsigned char *p = (const unsigned char *)s;

    if (s == NULL) {
        printf("null");
        return;
    }
    putchar('"');
    for (; *p != '\0'; p++) {
        if (*p == '"' || *p == '\\')
            printf("\\%c", *p);
        else if (*p == '\n')
            printf("\\n");
        else if (*p == '\r')
            printf("\\r");
        else if (*p == '\t')
            printf("\\t");
        else if (*p < 0x20)
            printf("\\u%04x", *p);
        else
            putchar(*p);
    }
    putchar('"');
}

static void print_reg_decode(const char *name, uint32_t v)
{
    if (!strcmp(name, "RST_CTRL")) {
        printf("    decode: mcu_reset=%s(bit1) ictl=%u(bit5) mbox=%u(bit6) bridges(8:7)=%u ahb_sram_logic(bit9)=%u\n",
               (v & 2u) ? "RELEASED" : "HELD", (v >> 5) & 1u, (v >> 6) & 1u,
               (v >> 7) & 3u, (v >> 9) & 1u);
    } else if (!strcmp(name, "CLKMUX")) {
        printf("    decode: fabric_sel(7:4)=%u apb_sel(13:12)=%u\n", (v >> 4) & 0x0fu, (v >> 12) & 3u);
    } else if (!strcmp(name, "MCU51_CTRL0")) {
        printf("    decode: n(4:0)=%u ea_n(5)=%u xdata_clk_mode(6)=%u rom_def(7)=%u ext_code_base=0x%08" PRIx32 "\n",
               v & 0x1fu, (v >> 5) & 1u, (v >> 6) & 1u, (v >> 7) & 1u, (v >> 11) << 11);
    } else if (!strcmp(name, "MCU51_CTRL1")) {
        printf("    decode: irom_offset(4:0)=%u prefetch(9:6)=%u ext_xdata_base=0x%08" PRIx32 "\n",
               v & 0x1fu, (v >> 6) & 0x0fu, (v >> 11) << 11);
    } else if (!strcmp(name, "PMU")) {
        printf("    decode: ahb_sram_auto_sleep(21)=%u mcu_clk_off_idle(29)=%u clear_pulses(25:24)=%u\n",
               (v >> 21) & 1u, (v >> 29) & 1u, (v >> 24) & 3u);
    } else if (!strcmp(name, "STATUS")) {
        printf("    decode: range(0)=%u (%s)\n", v & 1u,
               (v & 1u) ? "full RTC->AP view" : "local [0x05000000,0x06000000)");
    } else if (!strcmp(name, "CLK_EN")) {
        printf("    decode: mcu(3)=%u hs2rtc(4)=%u rtc2ap(5)=%u ahb_sram(7)=%u ictl(14)=%u mbox(15)=%u\n",
               (v >> 3) & 1u, (v >> 4) & 1u, (v >> 5) & 1u, (v >> 7) & 1u,
               (v >> 14) & 1u, (v >> 15) & 1u);
    } else if (!strcmp(name, "PWR_REQ")) {
        printf("    decode: req1(2)=%u ack1(18)=%u req2(3)=%u ack2(19)=%u\n",
               (v >> 2) & 1u, (v >> 18) & 1u, (v >> 3) & 1u, (v >> 19) & 1u);
    } else if (!strcmp(name, "ISO_CTRL")) {
        printf("    decode: mcu_isolated(1)=%u\n", (v >> 1) & 1u);
    } else if (!strcmp(name, "SRAM_CTRL")) {
        printf("    decode: ahb[sleep(0)=%u shutdown(1)=%u override(2)=%u] mcu_iram[6=%u 7=%u 8=%u] rtc_sram[9=%u 10=%u 11=%u]\n",
               v & 1u, (v >> 1) & 1u, (v >> 2) & 1u, (v >> 6) & 1u,
               (v >> 7) & 1u, (v >> 8) & 1u, (v >> 9) & 1u, (v >> 10) & 1u,
               (v >> 11) & 1u);
    }
}

static bool flag_set(uint32_t flags, uint32_t bit)
{
    return (flags & bit) != 0;
}

static const char *sram_block_reason(uint32_t flags)
{
    if (!flag_set(flags, C8051_PFLAG_BOARD_OK))
        return "board-mismatch";
    if (!flag_set(flags, C8051_PFLAG_REGS_OK))
        return "register-error";
    if (flag_set(flags, C8051_PFLAG_ISOLATED))
        return "isolation";
    if (!flag_set(flags, C8051_PFLAG_CLKS_OK))
        return "clocks-missing";
    if (!flag_set(flags, C8051_PFLAG_POWER1_ACKED) ||
        !flag_set(flags, C8051_PFLAG_POWER2_CONFIRMED))
        return flag_set(flags, C8051_PFLAG_POWER2_UNKNOWN) ?
               "power-unknown" : "power-unconfirmed";
    if (!flag_set(flags, C8051_PFLAG_SRAM_AVAILABLE))
        return "sram-unavailable";
    if (!flag_set(flags, C8051_PFLAG_PMU_OK))
        return "pmu-state-unsafe";
    if (!flag_set(flags, C8051_PFLAG_BRIDGE_OK))
        return "bridge-not-ready";
    if (!flag_set(flags, C8051_PFLAG_RESOURCE_OK))
        return "resource-too-small";
    if (!flag_set(flags, C8051_PFLAG_ADDRESS_OK) ||
        (!flag_set(flags, C8051_PFLAG_PROFILE_OK) &&
         !flag_set(flags, C8051_PFLAG_PROFILE_PRELOAD_OK)))
        return "profile-or-address-mismatch";
    if (!flag_set(flags, C8051_PFLAG_OWNER_READ_OK) ||
        flag_set(flags, C8051_PFLAG_FOREIGN_RUNNING))
        return "foreign-or-unowned";
    return "sram-unavailable";
}

struct probe_result {
    const char *device;
    bool json;
    bool dev_open;
    bool status_ok;
    bool probe_ok;
    struct c8051_status st;
    struct c8051_probe pr;
    bool reg_ok[C8051_PROBE_REGS];
    uint32_t regs[C8051_PROBE_REGS];
    bool model_ok, compat_ok, rtc_compat_ok, rtc_status_ok;
    char model[160], compat[320], rtc_compat[160], rtc_status[96];
    bool sram_requested;
    bool sram_status_requested;
    uint32_t sram_len;
    bool sram_ok;
    const char *sram_error;
    uint8_t *sram_data;
    bool hs_ok;
    const char *hs_error;
    struct c8051_sram_status hs;
    bool hs_valid;
    uint32_t hs_magic, hs_version, hs_hostkey, hs_echo, hs_counter, hs_seq, hs_state;
    bool result_ok;
    const char *block_reason;
};

static int open_driver(const char *devpath, int flags, int *fd_out)
{
    int fd = open(devpath, flags | O_CLOEXEC);

    if (fd < 0) {
        fprintf(stderr, "driver-unavailable: cannot open %s: %s (module corbian-8051 not loaded/bound)\n",
                devpath, strerror(errno));
        return -1;
    }
    *fd_out = fd;
    return 0;
}

static void print_driver_status_struct(const struct c8051_status *st)
{
    printf("driver: abi=%" PRIu32 " state=%s(%" PRIu32 ") last_error=%s(%" PRIu32 ") bootkey=0x%08" PRIx32
           " image_size=%" PRIu32 " flags=0x%08" PRIx32 "\n",
           st->abi, state_name(st->state), st->state, err_name(st->last_error),
           st->last_error, st->bootkey, st->image_size, st->flags);
}

static int print_driver_status(int fd)
{
    struct c8051_status st;

    memset(&st, 0, sizeof st);
    if (ioctl(fd, C8051_IOC_STATUS, &st) != 0) {
        fprintf(stderr, "status-ioctl failed: %s\n", strerror(errno));
        return -1;
    }
    print_driver_status_struct(&st);
    return 0;
}

static int cmd_probe(int argc, char **argv)
{
    struct probe_result r;
    const char *devpath = C8051_DEVICE_PATH;
    bool json = false, do_sram = false, do_sram_status = false;
    uint32_t sram_len = 64;
    uint32_t flags = 0;
    int fd = -1, i;
    size_t k;

    memset(&r, 0, sizeof r);
    r.device = devpath;

    for (i = 0; i < argc; i++) {
        if (!strcmp(argv[i], "--json")) {
            json = true;
        } else if (!strcmp(argv[i], "--sram")) {
            do_sram = true;
        } else if (!strcmp(argv[i], "--sram-status")) {
            do_sram_status = true;
        } else if (!strcmp(argv[i], "--sram-len") && i + 1 < argc) {
            if (!parse_u32(argv[++i], &sram_len)) {
                fprintf(stderr, "probe: --sram-len ungueltig (Ueberlauf/Restzeichen)\n");
                return 2;
            }
        } else if (!strcmp(argv[i], "--device") && i + 1 < argc) {
            devpath = argv[++i];
        } else {
            fprintf(stderr, "probe: unbekanntes Argument '%s'\n", argv[i]);
            return 2;
        }
    }
    r.json = json;
    r.device = devpath;
    r.sram_len = sram_len;
    if (sram_len == 0 || sram_len > C8051_MAX_IMAGE) {
        fprintf(stderr, "probe: --sram-len muss in 1..0x%x liegen\n", C8051_MAX_IMAGE);
        return 2;
    }

    r.model_ok = read_text("/proc/device-tree/model", r.model, sizeof r.model) >= 0;
    r.compat_ok = read_text("/proc/device-tree/compatible", r.compat, sizeof r.compat) >= 0;
    r.rtc_compat_ok = read_text("/proc/device-tree/soc/rtc@5025000/compatible",
                                r.rtc_compat, sizeof r.rtc_compat) >= 0;
    r.rtc_status_ok = read_text("/proc/device-tree/soc/rtc@5025000/status",
                                r.rtc_status, sizeof r.rtc_status) >= 0;

    fd = open(devpath, O_RDONLY | O_CLOEXEC);
    if (fd < 0) {
        r.dev_open = false;
        r.block_reason = "driver-unavailable";
    } else {
        r.dev_open = true;
        memset(&r.st, 0, sizeof r.st);
        if (ioctl(fd, C8051_IOC_STATUS, &r.st) == 0)
            r.status_ok = true;
        else
            r.block_reason = "status-ioctl-failed";
        if (r.status_ok && r.st.abi != C8051_ABI_VERSION)
            r.block_reason = "abi-mismatch";
        if (r.block_reason == NULL) {
            memset(&r.pr, 0, sizeof r.pr);
            if (ioctl(fd, C8051_IOC_PROBE, &r.pr) == 0)
                r.probe_ok = true;
            else
                r.block_reason = "probe-ioctl-failed";
        }
        if (r.probe_ok) {
            if (r.pr.abi != C8051_ABI_VERSION)
                r.block_reason = "abi-mismatch";
            for (k = 0; k < C8051_PROBE_REGS; k++) {
                r.reg_ok[k] = (r.pr.regs_ok_mask & (1u << k)) != 0;
                r.regs[k] = r.reg_ok[k] ? r.pr.regs[k] : 0;
            }
            flags = r.pr.flags;
        }
    }

    r.sram_requested = do_sram;
    r.sram_status_requested = do_sram_status;
    r.sram_ok = true;
    r.hs_ok = true;

    if (do_sram && r.block_reason == NULL) {
        if (!flag_set(flags, C8051_PFLAG_SRAM_READ_ALLOWED)) {
            r.sram_ok = false;
            r.sram_error = sram_block_reason(flags);
        } else {
            struct c8051_sram_read *sr = calloc(1, sizeof *sr);
            if (sr == NULL) {
                r.sram_ok = false;
                r.sram_error = "out-of-memory";
            } else {
                sr->offset = 0;
                sr->len = sram_len;
                if (ioctl(fd, C8051_IOC_SRAM_READ, sr) != 0) {
                    r.sram_ok = false;
                    r.sram_error = "sram-ioctl-failed";
                } else if (sr->result != C8051_ERR_NONE) {
                    r.sram_ok = false;
                    r.sram_error = err_name(sr->result);
                    if (!strcmp(r.sram_error, "unknown"))
                        r.sram_error = "sram-unavailable";
                } else if (sr->len != sram_len) {
                    r.sram_ok = false;
                    r.sram_error = "short-read";
                } else {
                    r.sram_data = sr->data;
                }
                if (!r.sram_ok && sr != NULL)
                    free(sr);
            }
        }
    }
    if (do_sram_status && r.block_reason == NULL) {
        if (!flag_set(flags, C8051_PFLAG_SRAM_READ_ALLOWED)) {
            r.hs_ok = false;
            r.hs_error = sram_block_reason(flags);
        } else {
            memset(&r.hs, 0, sizeof r.hs);
            if (ioctl(fd, C8051_IOC_SRAM_STATUS, &r.hs) != 0) {
                r.hs_ok = false;
                r.hs_error = "status-ioctl-failed";
            } else if (r.hs.error != C8051_ERR_NONE || !r.hs.coherent ||
                       r.hs.len != C8051_STATUS_LEN) {
                r.hs_ok = false;
                r.hs_error = r.hs.error == C8051_ERR_NONE ?
                             "short-read" : err_name(r.hs.error);
            } else {
                r.hs_magic = c8051_le32(r.hs.data + C8051_HB_OFF_MAGIC);
                r.hs_version = c8051_le32(r.hs.data + C8051_HB_OFF_VERSION);
                r.hs_hostkey = c8051_le32(r.hs.data + C8051_HB_OFF_HOSTKEY);
                r.hs_echo = c8051_le32(r.hs.data + C8051_HB_OFF_ECHO);
                r.hs_counter = c8051_le32(r.hs.data + C8051_HB_OFF_COUNTER);
                r.hs_seq = c8051_le32(r.hs.data + C8051_HB_OFF_SEQ);
                r.hs_state = c8051_le16(r.hs.data + C8051_HB_OFF_STATE);
                r.hs_valid = (r.hs_magic == C8051_HB_MAGIC_LE &&
                              r.hs_version == C8051_HB_VERSION &&
                              r.hs_hostkey == r.hs_echo &&
                              r.hs_state == C8051_HB_STATE_RUNNING &&
                              (r.hs_seq & 1u) == 0u);
            }
        }
    }

    if (r.block_reason == NULL) {
        if (!r.status_ok || !r.probe_ok)
            r.block_reason = "driver-unavailable";
        else if (!flag_set(flags, C8051_PFLAG_BOARD_OK))
            r.block_reason = "board-mismatch";
        else if (!flag_set(flags, C8051_PFLAG_REGS_OK))
            r.block_reason = "register-error";
        else if (flag_set(flags, C8051_PFLAG_FOREIGN_RUNNING))
            r.block_reason = "foreign-running";
        else if (flag_set(flags, C8051_PFLAG_ISOLATED))
            r.block_reason = "isolation";
        else if (!flag_set(flags, C8051_PFLAG_CLKS_OK))
            r.block_reason = "clocks-missing";
        else if (!flag_set(flags, C8051_PFLAG_POWER1_ACKED) ||
                 !flag_set(flags, C8051_PFLAG_POWER2_CONFIRMED))
            r.block_reason = flag_set(flags, C8051_PFLAG_POWER2_UNKNOWN) ?
                             "power-unknown" : "power-unconfirmed";
        else if (!flag_set(flags, C8051_PFLAG_SRAM_AVAILABLE))
            r.block_reason = "sram-unavailable";
        else if (!flag_set(flags, C8051_PFLAG_PMU_OK))
            r.block_reason = "pmu-state-unsafe";
        else if (!flag_set(flags, C8051_PFLAG_BRIDGE_OK))
            r.block_reason = "bridge-not-ready";
        else if (!flag_set(flags, C8051_PFLAG_ADDRESS_OK) ||
                 (!flag_set(flags, C8051_PFLAG_PROFILE_OK) &&
                  !flag_set(flags, C8051_PFLAG_PROFILE_PRELOAD_OK)))
            r.block_reason = "profile-or-address-mismatch";
        else if (!r.sram_ok)
            r.block_reason = r.sram_error ? r.sram_error : "sram-unavailable";
        else if (!r.hs_ok)
            r.block_reason = r.hs_error ? r.hs_error : "handshake-unavailable";
        else if (do_sram_status && !r.hs_valid)
            r.block_reason = "handshake-invalid";
    }
    r.result_ok = (r.block_reason == NULL);
    if (r.block_reason == NULL)
        r.block_reason = NULL;

    if (json) {
        printf("{\"probe\":\"%s\",\"result\":\"%s\",\"readonly\":true,\"abi\":%" PRIu32,
               r.result_ok ? "ok" : "blocked", r.result_ok ? "ok" : "blocked",
               r.probe_ok ? r.pr.abi : 0u);
        printf(",\"device\":");
        json_str(devpath);
        printf(",\"driver\":{\"open\":%s,\"status_ok\":%s,\"probe_ok\":%s,\"state\":",
               r.dev_open ? "true" : "false", r.status_ok ? "true" : "false",
               r.probe_ok ? "true" : "false");
        if (r.status_ok) {
            printf("%" PRIu32 ",\"last_error\":%" PRIu32 ",\"flags\":%" PRIu32,
                   r.st.state, r.st.last_error, r.st.flags);
        } else {
            printf("null,\"last_error\":null,\"flags\":null");
        }
        printf("},\"probe_flags\":%" PRIu32 ",\"registers\":[", flags);
        for (k = 0; k < C8051_PROBE_REGS; k++) {
            const bool have = r.probe_ok && r.reg_ok[k];
            printf("%s{\"addr\":\"%s\",\"name\":\"%s\",\"ok\":%s,\"value\":",
                   k ? "," : "", probe_regs[k].label, probe_regs[k].name,
                   have ? "true" : "false");
            if (have)
                printf("\"0x%08" PRIx32 "\"", r.regs[k]);
            else
                printf("null");
            printf("}");
        }
        printf("],\"bases\":{\"code\":\"0x%08" PRIx32 "\",\"xdata\":\"0x%08" PRIx32
               "\",\"status_offset\":%" PRIu32 ",\"sram_size\":%" PRIu32 "}",
               r.probe_ok ? r.pr.code_base : 0u,
               r.probe_ok ? r.pr.xdata_base : 0u,
               r.probe_ok ? r.pr.status_offset : 0u,
               r.probe_ok ? r.pr.sram_size : 0u);
        printf(",\"dt\":{\"model\":");
        if (r.model_ok) json_str(r.model); else printf("null");
        printf(",\"compatible\":");
        if (r.compat_ok) json_str(r.compat); else printf("null");
        printf(",\"rtc_compatible\":");
        if (r.rtc_compat_ok) json_str(r.rtc_compat); else printf("null");
        printf(",\"rtc_status\":");
        if (r.rtc_status_ok) json_str(r.rtc_status); else printf("null");
        printf("}");
        if (do_sram || do_sram_status) {
            printf(",\"sram\":{\"requested\":%s,\"status_requested\":%s,\"len\":%" PRIu32
                   ",\"ok\":%s,\"error\":",
                   do_sram ? "true" : "false", do_sram_status ? "true" : "false",
                   sram_len, (r.sram_ok && r.block_reason == NULL) ? "true" : "false");
            if (r.sram_ok && r.block_reason == NULL)
                printf("null");
            else {
                const char *se = r.sram_error ? r.sram_error :
                                 (r.block_reason ? r.block_reason : "sram-unavailable");
                json_str(se);
            }
            printf(",\"hex\":");
            if (do_sram && r.sram_ok && r.block_reason == NULL && r.sram_data != NULL) {
                putchar('"');
                for (k = 0; k < sram_len; k++)
                    printf("%02x", r.sram_data[k]);
                putchar('"');
            } else {
                printf("null");
            }
            printf("}");
            printf(",\"handshake\":{\"requested\":%s,\"ok\":%s,\"error\":",
                   do_sram_status ? "true" : "false",
                   (do_sram_status && r.hs_ok && r.block_reason == NULL) ? "true" : "false");
            if (do_sram_status && r.hs_ok && r.block_reason == NULL) {
                printf("null}");
                printf(",\"handshake_data\":{\"magic\":\"%.4s\",\"version\":%" PRIu32
                       ",\"host_bootkey\":\"0x%08" PRIx32 "\",\"echo\":\"0x%08" PRIx32
                       "\",\"counter\":%" PRIu32 ",\"seq\":%" PRIu32 ",\"state\":%" PRIu32
                       ",\"valid\":%s}",
                       (const char *)r.hs.data, r.hs_version, r.hs_hostkey, r.hs_echo,
                       r.hs_counter, r.hs_seq, r.hs_state,
                       r.hs_valid ? "true" : "false");
            } else {
                if (do_sram_status && !r.hs_ok)
                    json_str(r.hs_error ? r.hs_error : "handshake-unavailable");
                else if (do_sram_status && r.block_reason != NULL)
                    json_str(r.block_reason);
                else
                    printf("null");
                printf("},\"handshake_data\":null");
            }
        }
        printf(",\"write_path\":\"locked-unvalidated\",\"error\":");
        if (r.result_ok) printf("null"); else json_str(r.block_reason);
        printf("}\n");
        if (fd >= 0) close(fd);
        if (do_sram && r.sram_data != NULL)
            free(r.sram_data - offsetof(struct c8051_sram_read, data));
        return r.result_ok ? 0 : 3;
    }

    printf("corbian-8051 probe (read-only, v%s)\n", C8051_TOOL_VERSION);
    printf("device: %s (%s)\n", devpath, r.dev_open ? "opened O_RDONLY" : "unavailable");
    if (r.status_ok)
        print_driver_status_struct(&r.st);
    printf("dt: model=%s compatible=%s\n",
           r.model_ok ? r.model : "unavailable", r.compat_ok ? r.compat : "unavailable");
    printf("dt: rtc@5025000 compatible=%s status=%s\n",
           r.rtc_compat_ok ? r.rtc_compat : "unavailable",
           r.rtc_status_ok ? r.rtc_status : "unavailable");
    print_clk_summary();
    if (r.probe_ok) {
        printf("probe flags: 0x%08" PRIx32 " (board=%s regs=%s reset_held=%s foreign=%s isolated=%s clocks=%s power1=%s power2_confirmed=%s pmu_ok=%s sram_avail=%s bridge=%s profile=%s preload=%s owner_read=%s)\n",
               flags,
               flag_set(flags, C8051_PFLAG_BOARD_OK) ? "yes" : "no",
               flag_set(flags, C8051_PFLAG_REGS_OK) ? "yes" : "no",
               flag_set(flags, C8051_PFLAG_RESET_HELD) ? "yes" : "no",
               flag_set(flags, C8051_PFLAG_FOREIGN_RUNNING) ? "yes" : "no",
               flag_set(flags, C8051_PFLAG_ISOLATED) ? "yes" : "no",
               flag_set(flags, C8051_PFLAG_CLKS_OK) ? "yes" : "no",
               flag_set(flags, C8051_PFLAG_POWER1_ACKED) ? "yes" : "no",
               flag_set(flags, C8051_PFLAG_POWER2_CONFIRMED) ? "yes" : "no",
               flag_set(flags, C8051_PFLAG_PMU_OK) ? "yes" : "no",
               flag_set(flags, C8051_PFLAG_SRAM_AVAILABLE) ? "yes" : "no",
               flag_set(flags, C8051_PFLAG_BRIDGE_OK) ? "yes" : "no",
               flag_set(flags, C8051_PFLAG_PROFILE_OK) ? "yes" : "no",
               flag_set(flags, C8051_PFLAG_PROFILE_PRELOAD_OK) ? "yes" : "no",
               flag_set(flags, C8051_PFLAG_OWNER_READ_OK) ? "yes" : "no");
        for (k = 0; k < C8051_PROBE_REGS; k++) {
            if (r.reg_ok[k]) {
                printf("%s %-12s = 0x%08" PRIx32 "\n", probe_regs[k].label,
                       probe_regs[k].name, r.regs[k]);
                print_reg_decode(probe_regs[k].name, r.regs[k]);
            } else {
                printf("%s %-12s = READ-FAILED\n", probe_regs[k].label,
                       probe_regs[k].name);
            }
        }
        printf("effective: code_base=0x%08" PRIx32 " xdata_base=0x%08" PRIx32
               " status_offset=0x%" PRIx32 " sram_size=0x%" PRIx32 "\n",
               r.pr.code_base, r.pr.xdata_base, r.pr.status_offset, r.pr.sram_size);
    } else {
        printf("driver probe: %s\n", r.block_reason ? r.block_reason : "unavailable");
    }
    if (do_sram) {
        if (r.sram_ok && r.block_reason == NULL && r.sram_data != NULL) {
            printf("sram read-only dump at 0x%08" PRIx32 " len=0x%x (%" PRIu32 " bytes):\n",
                   C8051_SRAM_BASE, sram_len, sram_len);
            for (k = 0; k < sram_len; k += 16) {
                uint32_t j;
                printf("  %08" PRIx32 ":", C8051_SRAM_BASE + (uint32_t)k);
                for (j = 0; j < 16 && k + j < sram_len; j++)
                    printf(" %02x", r.sram_data[k + j]);
                printf("\n");
            }
        } else {
            printf("sram dump: BLOCKED (%s)\n",
                   r.sram_error ? r.sram_error :
                   (r.block_reason ? r.block_reason : "sram-unavailable"));
        }
    }
    if (do_sram_status) {
        if (r.hs_ok && r.block_reason == NULL) {
            char magic[5];
            memcpy(magic, r.hs.data, 4);
            magic[4] = '\0';
            printf("handshake @+0x%" PRIx32 ": magic=%s version=%" PRIu32
                   " host_bootkey=0x%08" PRIx32 " echo=0x%08" PRIx32
                   " counter=%" PRIu32 " seq=%" PRIu32 " state=%" PRIu32 " valid=%s\n",
                   C8051_STATUS_OFF, magic, r.hs_version, r.hs_hostkey, r.hs_echo,
                   r.hs_counter, r.hs_seq, r.hs_state,
                   r.hs_valid ? "yes" : "no");
        } else {
            printf("handshake: BLOCKED (%s)\n",
                   r.hs_error ? r.hs_error :
                   (r.block_reason ? r.block_reason : "handshake-unavailable"));
        }
    }
    printf("result: %s%s%s; write_path=LOCKED (unvalidated)\n",
           r.result_ok ? "ok" : "blocked",
           r.result_ok ? "" : " (", r.result_ok ? "" : r.block_reason);
    if (!r.result_ok)
        printf(")\n");
    if (fd >= 0)
        close(fd);
    if (do_sram && r.sram_data != NULL)
        free(r.sram_data - offsetof(struct c8051_sram_read, data));
    return r.result_ok ? 0 : 3;
}

static int cmd_info(int argc, char **argv)
{
    bool json = false;
    int i;

    for (i = 0; i < argc; i++) {
        if (!strcmp(argv[i], "--json"))
            json = true;
        else {
            fprintf(stderr, "info: unbekanntes Argument '%s'\n", argv[i]);
            return 2;
        }
    }
    if (json) {
        printf("{\"tool\":\"corbian-8051\",\"version\":\"%s\",\"abi\":%u,\"profile\":\"%s\","
               "\"profile_version\":%u,\"pinned_size\":%u,\"pinned_sha256\":\"%s\","
               "\"image_limit\":%u,\"code_limit\":%u,\"status_block\":\"0x1600-0x163f\","
               "\"seq_width\":32,\"device\":\"%s\",\"validated\":false,"
               "\"write_path\":\"locked-unvalidated\"}\n",
               C8051_TOOL_VERSION, C8051_ABI_VERSION, C8051_PINNED_PROFILE,
               C8051_PINNED_VERSION, (unsigned)C8051_PINNED_SIZE,
               C8051_PINNED_SHA256, C8051_MAX_IMAGE, C8051_CODE_LIMIT,
               C8051_DEVICE_PATH);
        return 0;
    }
    printf("corbian-8051 tool %s (clean-room, LicenseRef-CPUL-1.1, kernel module GPL-2.0-only)\n", C8051_TOOL_VERSION);
    printf("abi: %u, device: %s, profile: %s (v%u)\n", C8051_ABI_VERSION,
           C8051_DEVICE_PATH, C8051_PINNED_PROFILE, C8051_PINNED_VERSION);
    printf("pinned firmware: %s, %u bytes, sha256 %s\n", C8051_PINNED_PROFILE,
           (unsigned)C8051_PINNED_SIZE, C8051_PINNED_SHA256);
    printf("limits: image <= 0x%x bytes, code < 0x%x, status block 0x%x..0x%x (base 0x%08x)\n",
           C8051_MAX_IMAGE, C8051_CODE_LIMIT, C8051_STATUS_OFF,
           C8051_STATUS_OFF + C8051_STATUS_LEN - 1u, C8051_SRAM_BASE);
    printf("mapping: code_base=0x05200000 xdata_base=0x05200000 + (SFR 0xfd:0xfc << 16), SFR=0 contract\n");
    printf("probe register set (10 fixed read-only):");
    for (i = 0; i < C8051_PROBE_REGS; i++)
        printf(" %s", probe_regs[i].label);
    printf("\n");
    printf("validation status: UNVALIDATED on board; write path locked (allow_write=0, owner_confirmed=0 default)\n");
    printf("safety: driver-only probe; raw-devmem never opened; RTC core SRAM/RTC_INFO/CMDQU/0x03000248 excluded\n");
    return 0;
}

static int cmd_plan(int argc, char **argv)
{
    bool json = false;
    int i;

    for (i = 0; i < argc; i++) {
        if (!strcmp(argv[i], "--json"))
            json = true;
        else {
            fprintf(stderr, "plan: unbekanntes Argument '%s'\n", argv[i]);
            return 2;
        }
    }
    if (json) {
        printf("{\"plan\":["
               "\"step0: load module read-only (allow_write=0 default), verify board milkv,duo-s/sophgo,sg2000 and abi=2\","
               "\"step1: probe via module only (bounded ioctls, no raw-devmem); abort on board/profile/isolation/power/reset mismatch\","
               "\"step2: owner approval gate required before any write/load/start\","
               "\"step3: load requires allow_write=1 owner_confirmed=1, held reset, verified image recheck, masked CTRL0/CTRL1 profile\","
               "\"step4: start requires fresh bootkey, STARTING with two coherent seqlock-shifted 32-bit heartbeat samples, timeout rollback to held reset\","
               "\"step5: stop only own core; foreign released reset is never touched\"],"
               "\"write_allowed_now\":false}\n");
        return 0;
    }
    printf("corbian-8051 test plan (stage 1, no board access from this session)\n");
    printf("step0: load module read-only (allow_write default 0, owner_confirmed default 0):\n");
    printf("       insmod corbian-8051.ko ; check dmesg bound + /dev/corbian-8051\n");
    printf("step1: read-only probe via module (no raw-devmem):\n");
    printf("       corbian-8051 probe [--json] [--sram] [--sram-len 64] [--sram-status]\n");
    printf("       abort: board mismatch, register read fail, reset released -> foreign,\n");
    printf("              isolation, clocks missing, power2 unconfirmed/unknown, SRAM off,\n");
    printf("              PMU auto-sleep, bridge required bits, profile/base mismatch\n");
    printf("       (reset-default CTRL0 mode 0x0c, PMU idle-gate bit29 and SRAM override bits accepted;\n");
    printf("        LOAD configures CTRL0=0x05200084 with read-back under held reset)\n");
    printf("step2: write/start requires EXPLICIT owner approval and insmod allow_write=1 owner_confirmed=1\n");
    printf("step3: load/start/stop only with --allow-write; image byte whitelist heartbeat-v2\n");
    printf("step4: start confirms only after coherent bootkey/echo/state + progressing 32-bit counter and seq\n");
    printf("step5: stop verifies reset held and stopped counter; timeout rolls back to held reset + FAULT\n");
    printf("write_allowed_now: false\n");
    return 0;
}

struct valid_report {
    bool ok;
    char reason[40];
    uint8_t img[C8051_MAX_IMAGE];
    uint32_t size;
    uint32_t rounded;
    uint32_t reset_target;
    bool have_target;
    char sha[65];
};

static void validate_image(const char *path, struct valid_report *rep)
{
    int fd;
    ssize_t n;
    uint8_t raw[C8051_MAX_IMAGE + 16];
    struct sha256_ctx sc;
    uint8_t dig[SHA256_DIGEST_LEN];
    uint32_t target = 0;

    memset(rep, 0, sizeof *rep);
    snprintf(rep->reason, sizeof rep->reason, "ok");
    fd = open(path, O_RDONLY | O_CLOEXEC);
    if (fd < 0) {
        snprintf(rep->reason, sizeof rep->reason, "open-failed");
        return;
    }
    n = read(fd, raw, sizeof raw);
    close(fd);
    if (n < 0) {
        snprintf(rep->reason, sizeof rep->reason, "read-failed");
        return;
    }
    if (n == 0) {
        snprintf(rep->reason, sizeof rep->reason, "empty-image");
        return;
    }
    if (n > (ssize_t)C8051_MAX_IMAGE) {
        rep->size = (uint32_t)C8051_MAX_IMAGE + 1u;
        snprintf(rep->reason, sizeof rep->reason, "size-overflow");
        return;
    }
    rep->size = (uint32_t)n;
    memcpy(rep->img, raw, rep->size);
    rep->rounded = (rep->size + 3u) & ~3u;
    sha256_init(&sc);
    sha256_update(&sc, rep->img, rep->size);
    sha256_final(&sc, dig);
    sha256_hex(dig, rep->sha);
    if (rep->rounded > C8051_MAX_IMAGE) {
        snprintf(rep->reason, sizeof rep->reason, "rounded-size-overflow");
        return;
    }
    if (rep->size < 3 || rep->img[0] != 0x02) {
        snprintf(rep->reason, sizeof rep->reason, "invalid-reset-vector");
        return;
    }
    target = ((uint32_t)rep->img[1] << 8) | rep->img[2];
    rep->have_target = true;
    rep->reset_target = target;
    if (target >= C8051_CODE_LIMIT) {
        snprintf(rep->reason, sizeof rep->reason, "reset-target-outside-code");
        return;
    }
    if (rep->size != C8051_PINNED_SIZE || strcmp(rep->sha, C8051_PINNED_SHA256) != 0) {
        snprintf(rep->reason, sizeof rep->reason, "hash-mismatch");
        return;
    }
    rep->ok = true;
}

static void print_valid_report(const char *path, const struct valid_report *rep, bool json)
{
    if (json) {
        printf("{\"file\":");
        json_str(path);
        printf(",\"result\":\"%s\",\"reason\":\"%s\",\"size\":%u,\"rounded\":%u,"
               "\"sha256\":\"%s\",\"expected_sha256\":\"%s\",\"profile\":\"%s\","
               "\"write_path\":\"locked-unvalidated\"}\n",
               rep->ok ? "valid" : "rejected", rep->reason, rep->size, rep->rounded,
               rep->sha, C8051_PINNED_SHA256, C8051_PINNED_PROFILE);
        return;
    }
    printf("file: %s\n", path);
    printf("  size: %u (0x%x), rounded-words: %u, image-limit: 0x%x\n",
           rep->size, rep->size, rep->rounded, C8051_MAX_IMAGE);
    if (rep->have_target)
        printf("  reset-vector: LJMP 0x%04x (code-limit 0x%x)\n", rep->reset_target, C8051_CODE_LIMIT);
    printf("  sha256: %s\n", rep->sha[0] ? rep->sha : "(not computed)");
    printf("  pinned: %s size=%u\n", C8051_PINNED_SHA256, (unsigned)C8051_PINNED_SIZE);
    if (rep->ok)
        printf("  result: VALID (profile %s; still UNVALIDATED on hardware)\n", C8051_PINNED_PROFILE);
    else
        printf("  result: REJECTED reason=%s\n", rep->reason);
}

static int cmd_inspect(int argc, char **argv)
{
    const char *path = NULL;
    bool json = false;
    struct valid_report rep;
    int i;

    for (i = 0; i < argc; i++) {
        if (!strcmp(argv[i], "--json"))
            json = true;
        else if (argv[i][0] == '-') {
            fprintf(stderr, "inspect: unbekanntes Argument '%s'\n", argv[i]);
            return 2;
        } else
            path = argv[i];
    }
    if (path == NULL) {
        fprintf(stderr, "inspect: <datei> fehlt\n");
        return 2;
    }
    validate_image(path, &rep);
    print_valid_report(path, &rep, json);
    return rep.ok ? 0 : 4;
}

static int cmd_load(int argc, char **argv)
{
    const char *path = NULL, *devpath = C8051_DEVICE_PATH;
    bool allow_write = false;
    struct valid_report rep;
    struct c8051_load *ld;
    int fd, i;

    for (i = 0; i < argc; i++) {
        if (!strcmp(argv[i], "--allow-write"))
            allow_write = true;
        else if (!strcmp(argv[i], "--device") && i + 1 < argc)
            devpath = argv[++i];
        else if (argv[i][0] == '-') {
            fprintf(stderr, "load: unbekanntes Argument '%s'\n", argv[i]);
            return 2;
        } else
            path = argv[i];
    }
    if (path == NULL) {
        fprintf(stderr, "load: <datei> fehlt\n");
        return 2;
    }
    validate_image(path, &rep);
    print_valid_report(path, &rep, false);
    if (!rep.ok)
        return 4;
    if (!allow_write) {
        fprintf(stderr, "write-path-locked: load ist UNVALIDATED und braucht --allow-write plus geladenes Modul (allow_write=1 owner_confirmed=1)\n");
        return 5;
    }
    if (open_driver(devpath, O_RDWR, &fd) != 0)
        return 3;
    ld = calloc(1, sizeof *ld);
    if (ld == NULL) {
        fprintf(stderr, "oom\n");
        close(fd);
        return 1;
    }
    ld->size = rep.size;
    memcpy(ld->image, rep.img, rep.size);
    if (ioctl(fd, C8051_IOC_LOAD, ld) != 0) {
        fprintf(stderr, "load-ioctl failed: %s\n", strerror(errno));
        print_driver_status(fd);
        free(ld);
        close(fd);
        return 6;
    }
    free(ld);
    print_driver_status(fd);
    close(fd);
    return 0;
}

static int cmd_start(int argc, char **argv)
{
    const char *devpath = C8051_DEVICE_PATH;
    bool allow_write = false;
    bool have_key = false;
    uint32_t bootkey = 0;
    struct c8051_start st_arg;
    int fd, i;

    for (i = 0; i < argc; i++) {
        if (!strcmp(argv[i], "--allow-write"))
            allow_write = true;
        else if (!strcmp(argv[i], "--device") && i + 1 < argc)
            devpath = argv[++i];
        else if (!strcmp(argv[i], "--bootkey") && i + 1 < argc) {
            if (!parse_u32(argv[++i], &bootkey)) {
                fprintf(stderr, "start: bootkey ungueltig (Ueberlauf/Restzeichen)\n");
                return 2;
            }
            have_key = true;
        } else {
            fprintf(stderr, "start: unbekanntes Argument '%s'\n", argv[i]);
            return 2;
        }
    }
    if (!allow_write) {
        fprintf(stderr, "write-path-locked: start ist UNVALIDATED und braucht --allow-write\n");
        return 5;
    }
    if (!have_key) {
        int rfd = open("/dev/urandom", O_RDONLY | O_CLOEXEC);
        if (rfd < 0 || read(rfd, &bootkey, sizeof bootkey) != (ssize_t)sizeof bootkey) {
            if (rfd >= 0)
                close(rfd);
            fprintf(stderr, "start: bootkey nicht erzeugbar\n");
            return 1;
        }
        close(rfd);
    }
    if (bootkey == 0) {
        fprintf(stderr, "start: bootkey 0 unzulaessig\n");
        return 2;
    }
    if (open_driver(devpath, O_RDWR, &fd) != 0)
        return 3;
    memset(&st_arg, 0, sizeof st_arg);
    st_arg.bootkey = bootkey;
    if (ioctl(fd, C8051_IOC_START, &st_arg) != 0) {
        fprintf(stderr, "start-ioctl failed: %s\n", strerror(errno));
        print_driver_status(fd);
        close(fd);
        return 6;
    }
    /* Driver confirmed RUNNING only after coherent heartbeat samples. */
    print_driver_status(fd);
    close(fd);
    return 0;
}

static int cmd_stop(int argc, char **argv)
{
    const char *devpath = C8051_DEVICE_PATH;
    bool allow_write = false;
    int fd, i;

    for (i = 0; i < argc; i++) {
        if (!strcmp(argv[i], "--allow-write"))
            allow_write = true;
        else if (!strcmp(argv[i], "--device") && i + 1 < argc)
            devpath = argv[++i];
        else {
            fprintf(stderr, "stop: unbekanntes Argument '%s'\n", argv[i]);
            return 2;
        }
    }
    if (!allow_write) {
        fprintf(stderr, "write-path-locked: stop ist UNVALIDATED und braucht --allow-write\n");
        return 5;
    }
    if (open_driver(devpath, O_RDWR, &fd) != 0)
        return 3;
    if (ioctl(fd, C8051_IOC_STOP) != 0) {
        fprintf(stderr, "stop-ioctl failed: %s\n", strerror(errno));
        print_driver_status(fd);
        close(fd);
        return 6;
    }
    print_driver_status(fd);
    close(fd);
    return 0;
}

static void usage(void)
{
    fprintf(stderr,
            "corbian-8051 %s (clean-room, LicenseRef-CPUL-1.1) - SG2000 MCU51 stage 1\n"
            "usage:\n"
            "  corbian-8051 probe [--json] [--sram] [--sram-len N] [--sram-status] [--device PATH]\n"
            "  corbian-8051 info [--json]\n"
            "  corbian-8051 plan [--json]\n"
            "  corbian-8051 inspect <file> [--json]\n"
            "  corbian-8051 load <file> --allow-write [--device PATH]\n"
            "  corbian-8051 start --allow-write [--device PATH] [--bootkey HEX]\n"
            "  corbian-8051 stop --allow-write [--device PATH]\n"
            "probe/info/plan/inspect are read-only (driver ioctls only, no raw-devmem).\n"
            "load/start/stop are UNVALIDATED on hardware and locked by default.\n",
            C8051_TOOL_VERSION);
}

int main(int argc, char **argv)
{
    if (argc < 2) {
        usage();
        return 2;
    }
    if (!strcmp(argv[1], "probe"))
        return cmd_probe(argc - 2, argv + 2);
    if (!strcmp(argv[1], "info"))
        return cmd_info(argc - 2, argv + 2);
    if (!strcmp(argv[1], "plan"))
        return cmd_plan(argc - 2, argv + 2);
    if (!strcmp(argv[1], "inspect"))
        return cmd_inspect(argc - 2, argv + 2);
    if (!strcmp(argv[1], "load"))
        return cmd_load(argc - 2, argv + 2);
    if (!strcmp(argv[1], "start"))
        return cmd_start(argc - 2, argv + 2);
    if (!strcmp(argv[1], "stop"))
        return cmd_stop(argc - 2, argv + 2);
    if (!strcmp(argv[1], "--version") || !strcmp(argv[1], "version")) {
        printf("corbian-8051 %s\n", C8051_TOOL_VERSION);
        return 0;
    }
    fprintf(stderr, "unbekannter Unterbefehl '%s'\n", argv[1]);
    usage();
    return 2;
}
