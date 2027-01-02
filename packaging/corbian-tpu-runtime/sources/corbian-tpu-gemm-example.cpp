// SPDX-License-Identifier: LicenseRef-CPUL-1.1
// CorBian ARM64 TPU GEMM example (real cviruntime/cvikernel path)
// Links against libcviruntime.so/libcvikernel.so (CVITEK SDK, GPL-2.0 per project owner decision 2027-01-02).
// Runs INT8 x INT8 -> INT32 GEMM on /dev/cvi-tpu0 via cvikernel JIT
// (CVI_NN_PrepareMatrixMulKernelFunc / CVI_NN_RunKernelFunc).
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <cstdint>
#include <vector>
#include <string>
#include <sys/stat.h>
#include "cviruntime.h"
#include "cviruntime_context.h"
#include "cviruntime_extra.h"

static void usage(const char *prog) {
  printf("Usage: %s [--m N] [--k N] [--n N] [--iterations N] [--help]\n"
         "  Real TPU INT8 GEMM diagnostic via cviruntime + cvikernel JIT.\n"
         "  Defaults: m=16 k=16 n=16 iterations=1 (m,k,n must be multiples of 16).\n"
         "  Requires /dev/cvi-tpu0 and /dev/dma_heap/default_cma_region.\n"
         "  Exit: 0 PASS, 1 runtime/IO error, 2 usage error, 3 mismatch.\n", prog);
}

static bool parse_u32(const char *s, uint32_t &out) {
  char *end = nullptr;
  unsigned long v = strtoul(s, &end, 10);
  if (!s[0] || !end || *end != '\0' || v == 0 || v > 1024) return false;
  out = (uint32_t)v;
  return true;
}

int main(int argc, char **argv) {
  uint32_t m = 16, k = 16, n = 16, iterations = 1;
  for (int i = 1; i < argc; i++) {
    std::string a = argv[i];
    const char *val = (i + 1 < argc) ? argv[i + 1] : nullptr;
    if (a == "--help" || a == "-h") { usage(argv[0]); return 0; }
    if (a == "--m" && val) { if (!parse_u32(val, m)) { fprintf(stderr, "bad --m\n"); return 2; } i++; continue; }
    if (a == "--k" && val) { if (!parse_u32(val, k)) { fprintf(stderr, "bad --k\n"); return 2; } i++; continue; }
    if (a == "--n" && val) { if (!parse_u32(val, n)) { fprintf(stderr, "bad --n\n"); return 2; } i++; continue; }
    if (a == "--iterations" && val) { if (!parse_u32(val, iterations)) { fprintf(stderr, "bad --iterations\n"); return 2; } i++; continue; }
    fprintf(stderr, "unknown or incomplete option: %s\n", a.c_str());
    usage(argv[0]);
    return 2;
  }
  if ((m % 16) || (k % 16) || (n % 16)) {
    fprintf(stderr, "m, k, n must be multiples of 16 for this diagnostic (got %u %u %u)\n", m, k, n);
    return 2;
  }

  printf("corbian-tpu-gemm-example (ARM64 cviruntime JIT) m=%u k=%u n=%u iterations=%u\n",
         m, k, n, iterations);
  struct stat st;
  int have_dev = (stat("/dev/cvi-tpu0", &st) == 0);
  int have_heap = (stat("/dev/dma_heap/default_cma_region", &st) == 0);
  if (!have_dev || !have_heap) {
    printf("device precheck: /dev/cvi-tpu0=%s /dev/dma_heap/default_cma_region=%s\n",
           have_dev ? "present" : "missing", have_heap ? "present" : "missing");
    printf("result: SKIP (device or dma_heap missing)\n");
    return 2;
  }

  std::vector<int8_t> L((size_t)m * k), R((size_t)k * n);
  std::vector<int32_t> Y((size_t)m * n, 0), expect((size_t)m * n, 0);
  for (uint32_t i = 0; i < m; i++)
    for (uint32_t j = 0; j < k; j++)
      L[(size_t)i * k + j] = (int8_t)(((int)(i * 13 + j * 7) % 11) - 5);
  for (uint32_t i = 0; i < k; i++)
    for (uint32_t j = 0; j < n; j++)
      R[(size_t)i * n + j] = (int8_t)(((int)(i * 5 + j * 3) % 9) - 4);
  for (uint32_t i = 0; i < m; i++) {
    for (uint32_t j = 0; j < n; j++) {
      int64_t sum = 0;
      for (uint32_t t = 0; t < k; t++)
        sum += (int64_t)L[(size_t)i * k + t] * (int64_t)R[(size_t)t * n + j];
      expect[(size_t)i * n + j] = (int32_t)sum;
    }
  }

  CVI_RT_HANDLE ctx = nullptr;
  CVI_RC rc = CVI_RT_Init(&ctx);
  if (rc != CVI_RC_SUCCESS || !ctx) {
    fprintf(stderr, "CVI_RT_Init failed rc=%d\n", rc);
    return 1;
  }
  printf("runtime init: OK (ctx=%p)\n", ctx);

  CVI_RT_MEM lmem = CVI_RT_MemAlloc(ctx, L.size());
  CVI_RT_MEM rmem = CVI_RT_MemAlloc(ctx, R.size());
  CVI_RT_MEM ymem = CVI_RT_MemAlloc(ctx, Y.size() * sizeof(int32_t));
  if (!lmem || !rmem || !ymem) {
    fprintf(stderr, "CVI_RT_MemAlloc failed (L=%p R=%p Y=%p)\n", (void*)lmem, (void*)rmem, (void*)ymem);
    if (lmem) CVI_RT_MemFree(ctx, lmem);
    if (rmem) CVI_RT_MemFree(ctx, rmem);
    if (ymem) CVI_RT_MemFree(ctx, ymem);
    CVI_RT_DeInit(ctx);
    return 1;
  }
  uint64_t pl = CVI_RT_MemGetPAddr(lmem);
  uint64_t pr = CVI_RT_MemGetPAddr(rmem);
  uint64_t py = CVI_RT_MemGetPAddr(ymem);
  printf("mem: L paddr=0x%llx size=%zu, R paddr=0x%llx size=%zu, Y paddr=0x%llx size=%zu\n",
         (unsigned long long)pl, L.size(), (unsigned long long)pr, R.size(),
         (unsigned long long)py, Y.size() * sizeof(int32_t));

  rc = CVI_RT_MemCopyS2D(ctx, lmem, (uint8_t*)L.data());
  if (rc == CVI_RC_SUCCESS) rc = CVI_RT_MemCopyS2D(ctx, rmem, (uint8_t*)R.data());
  if (rc != CVI_RC_SUCCESS) {
    fprintf(stderr, "CVI_RT_MemCopyS2D failed rc=%d\n", rc);
    CVI_RT_MemFree(ctx, lmem); CVI_RT_MemFree(ctx, rmem); CVI_RT_MemFree(ctx, ymem);
    CVI_RT_DeInit(ctx);
    return 1;
  }

  CVI_KFUNC_HANDLE kfun = CVI_NN_PrepareMatrixMulKernelFunc(ctx, CVI_FMT_INT8, m, k, n);
  if (!kfun) {
    fprintf(stderr, "CVI_NN_PrepareMatrixMulKernelFunc failed\n");
    CVI_RT_MemFree(ctx, lmem); CVI_RT_MemFree(ctx, rmem); CVI_RT_MemFree(ctx, ymem);
    CVI_RT_DeInit(ctx);
    return 1;
  }
  printf("kernel prepare: OK (kfun=%p)\n", (void*)kfun);

  for (uint32_t it = 0; it < iterations; it++) {
    rc = CVI_NN_RunKernelFunc(kfun, 3, (uint64_t)pl, (uint64_t)pr, (uint64_t)py);
    if (rc != CVI_RC_SUCCESS) {
      fprintf(stderr, "CVI_NN_RunKernelFunc failed at iter %u rc=%d\n", it, rc);
      CVI_NN_DestroyKernelFunc(kfun);
      CVI_RT_MemFree(ctx, lmem); CVI_RT_MemFree(ctx, rmem); CVI_RT_MemFree(ctx, ymem);
      CVI_RT_DeInit(ctx);
      return 1;
    }
  }
  printf("kernel run: OK (%u iterations)\n", iterations);

  rc = CVI_RT_MemCopyD2S(ctx, (uint8_t*)Y.data(), ymem);
  if (rc != CVI_RC_SUCCESS) {
    fprintf(stderr, "CVI_RT_MemCopyD2S failed rc=%d\n", rc);
    CVI_NN_DestroyKernelFunc(kfun);
    CVI_RT_MemFree(ctx, lmem); CVI_RT_MemFree(ctx, rmem); CVI_RT_MemFree(ctx, ymem);
    CVI_RT_DeInit(ctx);
    return 1;
  }

  size_t bad = 0;
  int64_t maxdiff = 0;
  for (size_t i = 0; i < expect.size(); i++) {
    int64_t d = (int64_t)Y[i] - (int64_t)expect[i];
    if (d) {
      if (bad < 8)
        printf("mismatch[%zu]: got=%d expected=%d\n", i, Y[i], expect[i]);
      bad++;
      if (llabs(d) > maxdiff) maxdiff = llabs(d);
    }
  }
  printf("verify: %s (%zu/%zu mismatches, max_abs_diff=%lld), sample Y[0]=%d expect[0]=%d\n",
         bad == 0 ? "PASS" : "FAIL", bad, expect.size(), (long long)maxdiff, Y[0], expect[0]);

  CVI_NN_DestroyKernelFunc(kfun);
  CVI_RT_MemFree(ctx, lmem);
  CVI_RT_MemFree(ctx, rmem);
  CVI_RT_MemFree(ctx, ymem);
  CVI_RT_DeInit(ctx);
  return bad == 0 ? 0 : 3;
}
