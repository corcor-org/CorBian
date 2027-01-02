// SPDX-License-Identifier: LicenseRef-CPUL-1.1
// CorBian ARM64 cvimodel inference diagnostic (CVI_NN_* C API, no cnpy/argparse).
#include <cstdio>
#include <cstdlib>
#include <cstdint>
#include <cstring>
#include <vector>
#include <string>
#include <sys/stat.h>
#include <time.h>
#include "cviruntime.h"

static uint64_t now_ns(void) {
  struct timespec ts;
  clock_gettime(CLOCK_MONOTONIC, &ts);
  return (uint64_t)ts.tv_sec * 1000000000ull + (uint64_t)ts.tv_nsec;
}
static const char *fmt_name(CVI_FMT f) {
  switch (f) {
    case CVI_FMT_FP32: return "fp32"; case CVI_FMT_INT32: return "i32";
    case CVI_FMT_UINT32: return "u32"; case CVI_FMT_BF16: return "bf16";
    case CVI_FMT_INT16: return "i16"; case CVI_FMT_UINT16: return "u16";
    case CVI_FMT_INT8: return "i8"; case CVI_FMT_UINT8: return "u8";
    default: return "?";
  }
}
static uint16_t f2bf16(float v) {
  uint32_t u; memcpy(&u, &v, 4);
  uint32_t lsb = (u >> 16) & 1;
  u += 0x7fff + lsb;
  return (uint16_t)(u >> 16);
}
static float bf162f(uint16_t h) {
  uint32_t u = (uint32_t)h << 16; float f; memcpy(&f, &u, 4); return f;
}
static void usage(const char *p) {
  printf("Usage: %s --model FILE.cvimodel [--input FILE.bin] [--iterations N] [--warmup N] [--dump FILE.bin]\n"
         "  Minimal cvimodel inference tool using cviruntime C API.\n"
         "  Without --input, inputs are filled with a deterministic pattern.\n"
         "  Exit: 0 OK, 1 runtime error, 2 usage error.\n", p);
}
static void print_tensor(const char *kind, int i, CVI_TENSOR *t) {
  printf("%s[%d] name=%s fmt=%s count=%zu mem_size=%zu qscale=%f zp=%d shape=[",
         kind, i, t->name ? t->name : "?", fmt_name(t->fmt), t->count, t->mem_size,
         t->qscale, t->zero_point);
  for (size_t d = 0; d < t->shape.dim_size && d < CVI_DIM_MAX; d++)
    printf("%s%d", d ? "," : "", t->shape.dim[d]);
  printf("]\n");
}
static void fill_input(CVI_TENSOR *t, const std::vector<uint8_t> *raw) {
  uint8_t *p = (uint8_t*)CVI_NN_TensorPtr(t);
  if (!p) return;
  if (raw && !raw->empty()) {
    size_t n = raw->size() < t->mem_size ? raw->size() : t->mem_size;
    memcpy(p, raw->data(), n);
    printf("input %s: copied %zu raw bytes (mem_size %zu)\n", t->name, n, t->mem_size);
    return;
  }
  if (t->fmt == CVI_FMT_BF16) {
    size_t n = t->count;
    for (size_t i = 0; i < n; i++) {
      float v = (float)((int)(i % 9) - 4) * 0.01f;
      ((uint16_t*)p)[i] = f2bf16(v);
    }
  } else if (t->fmt == CVI_FMT_FP32) {
    float *q = (float*)p;
    for (size_t i = 0; i < t->count; i++) q[i] = (float)((int)(i % 9) - 4) * 0.01f;
  } else if (t->fmt == CVI_FMT_INT8) {
    int8_t *q = (int8_t*)p;
    for (size_t i = 0; i < t->count; i++) q[i] = (int8_t)(((int)(i * 13 + 7) % 11) - 5);
  } else if (t->fmt == CVI_FMT_UINT8) {
    uint8_t *q = (uint8_t*)p;
    for (size_t i = 0; i < t->count; i++) q[i] = (uint8_t)((i % 17) + 1);
  } else {
    memset(p, 0, t->mem_size);
  }
}
static void dump_output(CVI_TENSOR *t, const char *path) {
  FILE *f = fopen(path, "wb");
  if (!f) { printf("dump open failed: %s\n", path); return; }
  size_t w = fwrite(CVI_NN_TensorPtr(t), 1, t->mem_size, f);
  fclose(f);
  printf("dumped output %s -> %s (%zu/%zu bytes)\n", t->name, path, w, t->mem_size);
}
int main(int argc, char **argv) {
  const char *model_path = nullptr;
  const char *input_path = nullptr;
  const char *dump_path = nullptr;
  uint32_t iterations = 1, warmup = 0;
  for (int i = 1; i < argc; i++) {
    std::string a = argv[i];
    const char *v = (i + 1 < argc) ? argv[i + 1] : nullptr;
    if (a == "--help" || a == "-h") { usage(argv[0]); return 0; }
    if (a == "--model" && v) { model_path = v; i++; continue; }
    if (a == "--input" && v) { input_path = v; i++; continue; }
    if (a == "--dump" && v) { dump_path = v; i++; continue; }
    if (a == "--iterations" && v) { iterations = (uint32_t)strtoul(v, nullptr, 10); i++; continue; }
    if (a == "--warmup" && v) { warmup = (uint32_t)strtoul(v, nullptr, 10); i++; continue; }
    fprintf(stderr, "unknown/incomplete option: %s\n", a.c_str());
    return 2;
  }
  if (!model_path || !iterations) { usage(argv[0]); return 2; }
  struct stat st;
  if (stat("/dev/cvi-tpu0", &st) != 0) {
    printf("device precheck: /dev/cvi-tpu0 missing\nresult: SKIP\n");
    return 2;
  }
  std::vector<uint8_t> raw;
  if (input_path) {
    FILE *f = fopen(input_path, "rb");
    if (!f) { fprintf(stderr, "cannot open input %s\n", input_path); return 1; }
    fseek(f, 0, SEEK_END); long sz = ftell(f); fseek(f, 0, SEEK_SET);
    if (sz > 0) { raw.resize((size_t)sz); if (fread(raw.data(), 1, raw.size(), f) != raw.size()) { fclose(f); return 1; } }
    fclose(f);
  }
  CVI_MODEL_HANDLE model = nullptr;
  CVI_RC rc = CVI_NN_RegisterModel(model_path, &model);
  if (rc != CVI_RC_SUCCESS || !model) { fprintf(stderr, "CVI_NN_RegisterModel failed rc=%d\n", rc); return 1; }
  int32_t maj = -1, min = -1;
  CVI_NN_GetModelVersion(model, &maj, &min);
  printf("model: %s registered OK (model version %d.%d)\n", model_path, maj, min);
  CVI_TENSOR *ins = nullptr, *outs = nullptr;
  int32_t in_num = 0, out_num = 0;
  rc = CVI_NN_GetInputOutputTensors(model, &ins, &in_num, &outs, &out_num);
  if (rc != CVI_RC_SUCCESS) { fprintf(stderr, "GetInputOutputTensors failed rc=%d\n", rc); CVI_NN_CleanupModel(model); return 1; }
  printf("inputs=%d outputs=%d\n", in_num, out_num);
  for (int32_t i = 0; i < in_num; i++) print_tensor("input", i, &ins[i]);
  for (int32_t i = 0; i < out_num; i++) print_tensor("output", i, &outs[i]);
  for (int32_t i = 0; i < in_num; i++) fill_input(&ins[i], i == 0 ? &raw : nullptr);
  for (uint32_t i = 0; i < warmup; i++) {
    rc = CVI_NN_Forward(model, ins, in_num, outs, out_num);
    if (rc != CVI_RC_SUCCESS) { fprintf(stderr, "warmup forward failed rc=%d\n", rc); CVI_NN_CleanupModel(model); return 1; }
  }
  std::vector<uint64_t> samples;
  uint64_t loop0 = now_ns();
  for (uint32_t i = 0; i < iterations; i++) {
    uint64_t t0 = now_ns();
    rc = CVI_NN_Forward(model, ins, in_num, outs, out_num);
    uint64_t t1 = now_ns();
    if (rc != CVI_RC_SUCCESS) { fprintf(stderr, "forward %u failed rc=%d\n", i, rc); CVI_NN_CleanupModel(model); return 1; }
    samples.push_back(t1 - t0);
  }
  uint64_t loop1 = now_ns();
  printf("forward: OK (%u iterations, warmup %u, total %.3f ms, avg %.3f ms, first %.3f ms)\n",
         iterations, warmup, (double)(loop1 - loop0) / 1e6, (double)(loop1 - loop0) / 1e6 / iterations,
         (double)samples[0] / 1e6);
  for (int32_t i = 0; i < out_num; i++) {
    CVI_TENSOR *t = &outs[i];
    uint8_t *p = (uint8_t*)CVI_NN_TensorPtr(t);
    uint64_t h = 1469598103934665603ull;
    for (size_t b = 0; b < t->mem_size; b++) { h ^= p[b]; h *= 1099511628211ull; }
    printf("output[%d] %s fnv1a64=0x%016llx first:", i, t->name, (unsigned long long)h);
    if (t->fmt == CVI_FMT_BF16) {
      size_t k = t->count < 8 ? t->count : 8;
      for (size_t j = 0; j < k; j++) printf(" %.5f", bf162f(((uint16_t*)p)[j]));
    } else if (t->fmt == CVI_FMT_FP32) {
      size_t k = t->count < 8 ? t->count : 8;
      for (size_t j = 0; j < k; j++) printf(" %.5f", ((float*)p)[j]);
    } else if (t->fmt == CVI_FMT_INT32) {
      size_t k = t->count < 8 ? t->count : 8;
      for (size_t j = 0; j < k; j++) printf(" %d", ((int32_t*)p)[j]);
    } else if (t->fmt == CVI_FMT_INT8) {
      size_t k = t->count < 8 ? t->count : 8;
      for (size_t j = 0; j < k; j++) printf(" %d", ((int8_t*)p)[j]);
    }
    printf("\n");
  }
  if (dump_path && out_num > 0) dump_output(&outs[0], dump_path);
  CVI_NN_CleanupModel(model);
  return 0;
}
