/* SPDX-License-Identifier: LicenseRef-CPUL-1.1 */
/* CorBian ARM64 TPU runtime health probe (links against libcviruntime.so).
 * On board: CVI_RT_Init, dma-heap alloc via runtime, S2D/D2S copy + verify,
 * free/deinit. Read-only on disk; allocates 4 KiB device buffer via dma_heap. */
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <unistd.h>
#include <sys/stat.h>
#include "cviruntime.h"
#include "cviruntime_context.h"

static int exists(const char *p) {
  struct stat st;
  return stat(p, &st) == 0;
}

int main(int argc, char **argv) {
  for (int i = 1; i < argc; i++) {
    if (!strcmp(argv[i], "--help") || !strcmp(argv[i], "-h")) {
      printf("Usage: %s [--help]\n"
             "Checks /dev/cvi-tpu0 and /dev/dma_heap/default_cma_region,\n"
             "then initializes libcviruntime, allocates 4096 bytes, copies a\n"
             "pattern S2D and back D2S and verifies it.\n"
             "Exit: 0 PASS, 2 device/heap missing, 1 runtime error.\n", argv[0]);
      return 0;
    }
    fprintf(stderr, "unknown option: %s\n", argv[i]);
    return 2;
  }
  int have_dev = exists("/dev/cvi-tpu0");
  int have_heap = exists("/dev/dma_heap/default_cma_region");
  printf("corbian-tpu-runtime-health: tpu_dev=%s dma_heap=%s\n",
         have_dev ? "present" : "missing", have_heap ? "present" : "missing");
  if (!have_dev || !have_heap) {
    printf("result: SKIP (device or dma_heap missing)\n");
    return 2;
  }

  CVI_RT_HANDLE ctx = NULL;
  CVI_RC rc = CVI_RT_Init(&ctx);
  if (rc != CVI_RC_SUCCESS || !ctx) {
    printf("CVI_RT_Init: FAIL rc=%d\n", rc);
    return 1;
  }
  printf("CVI_RT_Init: OK\n");

  const size_t sz = 4096;
  CVI_RT_MEM mem = CVI_RT_MemAlloc(ctx, sz);
  if (!mem) {
    printf("CVI_RT_MemAlloc(%zu): FAIL\n", sz);
    CVI_RT_DeInit(ctx);
    return 1;
  }
  uint64_t pa = CVI_RT_MemGetPAddr(mem);
  uint8_t *va = CVI_RT_MemGetVAddr(mem);
  printf("CVI_RT_MemAlloc: OK paddr=0x%llx vaddr=%p size=%llu\n",
         (unsigned long long)pa, (void*)va, (unsigned long long)CVI_RT_MemGetSize(mem));

  uint8_t src[sz], dst[sz];
  for (size_t i = 0; i < sz; i++) src[i] = (uint8_t)((i * 37 + 11) & 0xff);
  memset(dst, 0, sizeof(dst));
  rc = CVI_RT_MemCopyS2D(ctx, mem, src);
  if (rc != CVI_RC_SUCCESS) {
    printf("CVI_RT_MemCopyS2D: FAIL rc=%d\n", rc);
    CVI_RT_MemFree(ctx, mem); CVI_RT_DeInit(ctx); return 1;
  }
  rc = CVI_RT_MemCopyD2S(ctx, dst, mem);
  if (rc != CVI_RC_SUCCESS) {
    printf("CVI_RT_MemCopyD2S: FAIL rc=%d\n", rc);
    CVI_RT_MemFree(ctx, mem); CVI_RT_DeInit(ctx); return 1;
  }
  int ok = memcmp(src, dst, sz) == 0;
  printf("copy S2D+D2S: %s\n", ok ? "PASS" : "FAIL");
  CVI_RT_MemFree(ctx, mem);
  CVI_RT_DeInit(ctx);
  printf("result: %s\n", ok ? "PASS" : "FAIL");
  return ok ? 0 : 1;
}
