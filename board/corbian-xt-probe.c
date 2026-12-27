// SPDX-License-Identifier: LicenseRef-CPUL-1.0
// CorBian diagnostic: reports riscv_hwprobe vendor key 11 (T-Head) and XTheadVector bit.
#include <errno.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>
#include <sys/syscall.h>

#define KEY_VENDOR_THEAD 11
struct hwprobe_pair { uint64_t key; uint64_t value; };
static long hwprobe(struct hwprobe_pair *pairs, size_t n) {
    return syscall(258, pairs, n, 0, 0, 0);
}
int main(void) {
    struct hwprobe_pair p = { .key = KEY_VENDOR_THEAD, .value = 0 };
    if (hwprobe(&p, 1) != 0) {
        printf("hwprobe error: %s\n", strerror(errno));
        return 2;
    }
    printf("RISCV_HWPROBE_KEY_VENDOR_EXT_THEAD_0=%llu (0x%llx)\n",
           (unsigned long long)p.value, (unsigned long long)p.value);
    if (p.key == 0 || (p.value & 1ULL) == 0) {
        printf("XTheadVector vendor bit 0: MISSING/UNSUPPORTED\n");
        return 1;
    }
    printf("XTheadVector vendor bit 0: PRESENT\n");
    return 0;
}
