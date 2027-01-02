// SPDX-License-Identifier: LicenseRef-CPUL-1.1
// CorBian ARM64 TPU isolated kernel latency benchmark (cviruntime/cvikernel JIT).
// Measures per-call CVI_NN_RunKernelFunc time with CLOCK_MONOTONIC after warmup.
#include <cstdio>
#include <cstdlib>
#include <cstdint>
#include <cstring>
#include <vector>
#include <string>
#include <algorithm>
#include <sys/stat.h>
#include <time.h>
#include "cviruntime.h"
#include "cviruntime_context.h"
#include "cviruntime_extra.h"

static uint64_t now_ns(void) {
  struct timespec ts;
  clock_gettime(CLOCK_MONOTONIC, &ts);
  return (uint64_t)ts.tv_sec * 1000000000ull + (uint64_t)ts.tv_nsec;
}

static void usage(const char *p) {
  printf("Usage: %s [--m N] [--k N] [--n N] [--warmup N] [--iterations N]\n"
         "  Isolated per-call latency of CVI_NN_RunKernelFunc (INT8 GEMM JIT).\n"
         "  Defaults: m=64 k=64 n=64 warmup=10 iterations=200.\n"
         "  Exit: 0 OK, 1 runtime error, 2 usage, 3 verify mismatch.\n", p);
}

static bool parse_u32(const char *s, uint32_t &out) {
  char *end = nullptr;
  unsigned long v = strtoul(s, &end, 10);
  if (!s[0] || !end || *end || v == 0 || v > 2048) return false;
  out = (uint32_t)v;
  return true;
}

static double us(uint64_t ns) { return (double)ns / 1000.0; }

int main(int argc, char **argv) {
  uint32_t m = 64, k = 64, n = 64, warmup = 10, iterations = 200;
  for (int i = 1; i < argc; i++) {
    std::string a = argv[i];
    const char *v = (i + 1 < argc) ? argv[i + 1] : nullptr;
    if (a == "--help" || a == "-h") { usage(argv[0]); return 0; }
    if (a == "--m" && v) { if (!parse_u32(v, m)) return 2; i++; continue; }
    if (a == "--k" && v) { if (!parse_u32(v, k)) return 2; i++; continue; }
    if (a == "--n" && v) { if (!parse_u32(v, n)) return 2; i++; continue; }
    if (a == "--warmup" && v) { if (!parse_u32(v, warmup)) return 2; i++; continue; }
    if (a == "--iterations" && v) { if (!parse_u32(v, iterations)) return 2; i++; continue; }
    fprintf(stderr, "unknown/incomplete option: %s\n", a.c_str());
    return 2;
  }
  if ((m % 16) || (k % 16) || (n % 16)) { fprintf(stderr, "m,k,n must be multiples of 16\n"); return 2; }
  printf("corbian-tpu-bench m=%u k=%u n=%u warmup=%u iterations=%u\n", m, k, n, warmup, iterations);

  struct stat st;
  if (stat("/dev/cvi-tpu0", &st) != 0 || stat("/dev/dma_heap/default_cma_region", &st) != 0) {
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
  for (uint32_t i = 0; i < m; i++)
    for (uint32_t j = 0; j < n; j++) {
      int64_t s = 0;
      for (uint32_t t = 0; t < k; t++) s += (int64_t)L[(size_t)i * k + t] * R[(size_t)t * n + j];
      expect[(size_t)i * n + j] = (int32_t)s;
    }
  CVI_RT_HANDLE ctx = nullptr;
  CVI_RC rc = CVI_RT_Init(&ctx);
  if (rc != CVI_RC_SUCCESS || !ctx) { fprintf(stderr, "CVI_RT_Init failed rc=%d\n", rc); return 1; }
  CVI_RT_MEM lm = CVI_RT_MemAlloc(ctx, L.size());
  CVI_RT_MEM rm = CVI_RT_MemAlloc(ctx, R.size());
  CVI_RT_MEM ym = CVI_RT_MemAlloc(ctx, Y.size() * 4);
  if (!lm || !rm || !ym) { fprintf(stderr, "MemAlloc failed\n"); return 1; }
  uint64_t pl = CVI_RT_MemGetPAddr(lm), pr = CVI_RT_MemGetPAddr(rm), py = CVI_RT_MemGetPAddr(ym);
  rc = CVI_RT_MemCopyS2D(ctx, lm, (uint8_t*)L.data());
  if (rc == CVI_RC_SUCCESS) rc = CVI_RT_MemCopyS2D(ctx, rm, (uint8_t*)R.data());
  if (rc != CVI_RC_SUCCESS) { fprintf(stderr, "S2D failed rc=%d\n", rc); return 1; }
  CVI_KFUNC_HANDLE kf = CVI_NN_PrepareMatrixMulKernelFunc(ctx, CVI_FMT_INT8, m, k, n);
  if (!kf) { fprintf(stderr, "PrepareMatrixMulKernelFunc failed\n"); return 1; }
  printf("setup: OK L=0x%llx R=0x%llx Y=0x%llx\n", (unsigned long long)pl, (unsigned long long)pr, (unsigned long long)py);

  for (uint32_t i = 0; i < warmup; i++) {
    rc = CVI_NN_RunKernelFunc(kf, 3, pl, pr, py);
    if (rc != CVI_RC_SUCCESS) { fprintf(stderr, "warmup run %u failed rc=%d\n", i, rc); return 1; }
  }
  std::vector<uint64_t> samples(iterations);
  uint64_t loop0 = now_ns();
  for (uint32_t i = 0; i < iterations; i++) {
    uint64_t t0 = now_ns();
    rc = CVI_NN_RunKernelFunc(kf, 3, pl, pr, py);
    uint64_t t1 = now_ns();
    if (rc != CVI_RC_SUCCESS) { fprintf(stderr, "run %u failed rc=%d\n", i, rc); return 1; }
    samples[i] = t1 - t0;
  }
  uint64_t loop1 = now_ns();
  rc = CVI_RT_MemCopyD2S(ctx, (uint8_t*)Y.data(), ym);
  if (rc != CVI_RC_SUCCESS) { fprintf(stderr, "D2S failed rc=%d\n", rc); return 1; }
  size_t bad = 0;
  for (size_t i = 0; i < expect.size(); i++) if (Y[i] != expect[i]) bad++;
  std::vector<uint64_t> sorted = samples;
  std::sort(sorted.begin(), sorted.end());
  uint64_t sum = 0;
  for (size_t i = 0; i < sorted.size(); i++) sum += sorted[i];
  double mean = (double)sum / (double)sorted.size();
  uint64_t p50 = sorted[(size_t)((sorted.size() - 1) * 50 / 100)];
  uint64_t p95 = sorted[(size_t)((sorted.size() - 1) * 95 / 100)];
  uint64_t p99 = sorted[(size_t)((sorted.size() - 1) * 99 / 100)];
  printf("timing (clock_gettime CLOCK_MONOTONIC, per CVI_NN_RunKernelFunc call):\n");
  printf("  samples=%u min=%.2fus p50=%.2fus p95=%.2fus p99=%.2fus max=%.2fus mean=%.2fus\n",
         iterations, us(sorted.front()), us(p50), us(p95), us(p99), us(sorted.back()), mean / 1000.0);
  printf("  loop_total=%.3fms loop_avg=%.2fus\n", (double)(loop1 - loop0) / 1e6, (double)(loop1 - loop0) / (double)iterations / 1000.0);
  printf("verify: %s (%zu/%zu mismatches)\n", bad == 0 ? "PASS" : "FAIL", bad, expect.size());
  CVI_NN_DestroyKernelFunc(kf);
  CVI_RT_MemFree(ctx, lm); CVI_RT_MemFree(ctx, rm); CVI_RT_MemFree(ctx, ym);
  CVI_RT_DeInit(ctx);
  return bad == 0 ? 0 : 3;
}
