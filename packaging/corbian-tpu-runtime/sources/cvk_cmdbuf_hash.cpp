// SPDX-License-Identifier: LicenseRef-CPUL-1.1
// CorBian ARM64 cvikernel command-buffer parity hash helper.
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <cstdint>
#include <algorithm>
#include <vector>
#include "cvikernel/cvikernel.h"

static inline int ceiling_func(int n, int d) { return (n + d - 1) / d; }
static inline uint64_t align_up(uint64_t x, uint64_t n) { return (x + n - 1) / n * n; }

static void tdma_load_stride(cvk_context_t* cvk, cvk_ml_t* ml, uint64_t ga_src, cvk_mg_stride_t mg_stride, uint32_t reg_idx) {
  cvk_mg_t src; memset(&src, 0, sizeof(src));
  src.base_reg_index = reg_idx; src.fmt = CVK_FMT_U8; src.shape = {ml->shape.n, ml->shape.col};
  src.start_address = ga_src; src.stride = mg_stride;
  cvk_tdma_g2l_matrix_copy_param_t p; memset(&p, 0, sizeof(p));
  p.src = &src; p.dst = ml; p.layer_id = 0;
  cvk->ops->tdma_g2l_matrix_copy(cvk, &p);
}
static void tdma_store_stride(cvk_context_t* cvk, cvk_ml_t* ml, uint64_t ga_dst, cvk_mg_stride_t mg_stride) {
  cvk_mg_t dst; memset(&dst, 0, sizeof(dst));
  dst.base_reg_index = 4; dst.fmt = CVK_FMT_U8; dst.start_address = ga_dst; dst.shape = {ml->shape.n, ml->shape.col}; dst.stride = mg_stride;
  cvk_tdma_l2g_matrix_copy_param_t p; memset(&p, 0, sizeof(p));
  p.src = ml; p.dst = &dst; p.layer_id = 0;
  cvk->ops->tdma_l2g_matrix_copy(cvk, &p);
}
static void convert_result_and_store(cvk_context_t *cvk, cvk_ml_t *ps32, uint64_t gaddr, uint32_t res_col) {
  auto row = ps32->shape.n; auto c = ps32->shape.c; auto w = ps32->shape.w; auto col = ps32->shape.col;
  cvk_tl_shape_t shape = {row, c, 1, w};
  cvk_tl_stride_t stride = cvk->ops->tl_default_stride(cvk, shape, CVK_FMT_U8, 1);
  int size = cvk->ops->lmem_tensor_to_size(cvk, shape, CVK_FMT_U8, 1);
  auto laddr_src = ps32->start_address; auto laddr_dst = laddr_src + 4 * size;
  cvk_tl_t src = {}; src.shape = shape; src.stride = stride; src.fmt = CVK_FMT_U8; src.start_address = laddr_src;
  cvk_tl_t dst = {}; dst.shape = shape; uint32_t lane_num = cvk->info.npu_num; uint32_t c_per_lane = ceiling_func(c, lane_num);
  dst.stride = {c_per_lane * w * 4, w * 4, w * 4, 4}; dst.fmt = CVK_FMT_U8; dst.start_address = laddr_dst;
  for (int i = 0; i < 4; ++i) {
    src.start_address = laddr_src + i * size; dst.start_address = laddr_dst + i;
    cvk_tiu_copy_param_t param; memset(&param, 0, sizeof(param)); param.src = &src; param.dst = &dst;
    cvk->ops->tiu_copy(cvk, &param);
  }
  cvk_ml_t res = {}; res.shape = {row, c, 4 * w, 4 * col}; res.fmt = CVK_FMT_U8;
  res.stride = cvk->ops->ml_default_stride(cvk, res.shape, CVK_FMT_U8, 0); res.start_address = laddr_dst;
  cvk_mg_stride_t mg_stride; mg_stride.row = 4 * res_col;
  tdma_store_stride(cvk, &res, gaddr, mg_stride);
}

int main(int argc, char **argv) {
  if (argc < 2) { fprintf(stderr, "usage: %s out.cmdbuf [m k n]\n", argv[0]); return 2; }
  uint32_t m = argc >= 5 ? atoi(argv[2]) : 16, k = argc >= 5 ? atoi(argv[3]) : 16, n = argc >= 5 ? atoi(argv[4]) : 16;
  cvk_reg_info_t req; memset(&req, 0, sizeof(req));
  strncpy(req.chip_ver_str, "cv181x", sizeof(req.chip_ver_str) - 1);
  req.cmdbuf_size = 200000; req.cmdbuf = (uint8_t*)malloc(req.cmdbuf_size);
  cvk_context_t *cvk = cvikernel_register(&req);
  if (!cvk) { fprintf(stderr, "cvikernel_register failed\n"); return 1; }
  cvk_fmt_t fmt = CVK_FMT_I8;
  uint64_t l_ga = 0, r_ga = 0, y_ga = 0;
  cvk_ml_shape_t ls = cvk->ops->ml_default_shape(cvk, m, k, fmt);
  cvk_ml_shape_t rs = cvk->ops->ml_default_shape(cvk, k, n, fmt);
  cvk_ml_shape_t ys = cvk->ops->ml_default_shape(cvk, m, n, fmt);
  cvk_ml_t L = {}, R = {}, Y = {};
  L.start_address = 0; L.fmt = fmt; L.shape = ls; L.stride = cvk->ops->ml_default_stride(cvk, ls, fmt, 1);
  uint32_t lmem = cvk->ops->lmem_matrix_to_size(cvk, ls, fmt, 1);
  R.start_address = lmem; R.fmt = fmt; R.shape = rs; R.stride = cvk->ops->ml_default_stride(cvk, rs, fmt, 1);
  lmem += cvk->ops->lmem_matrix_to_size(cvk, rs, fmt, 1);
  Y.start_address = lmem; Y.fmt = fmt; Y.shape = ys; Y.stride = cvk->ops->ml_default_stride(cvk, ys, fmt, 1);
  cvk_mg_stride_t mgL; mgL.row = k; cvk_mg_stride_t mgR; mgR.row = n;
  tdma_load_stride(cvk, &L, l_ga, mgL, 2);
  tdma_load_stride(cvk, &R, r_ga, mgR, 3);
  cvk_tiu_matrix_multiplication_param_t p; memset(&p, 0, sizeof(p));
  p.res = &Y; p.left = &L; p.right = &R; p.bias = nullptr;
  p.lshift_bits = 0; p.rshift_bits = 0; p.res_is_int8 = 0; p.add_result = 0; p.relu_enable = 0; p.ps32_mode = 2; p.layer_id = 0;
  cvk->ops->tiu_matrix_multiplication(cvk, &p);
  cvk_ml_t Y2 = Y; (void)Y2;
  // Store ps32 result like convert_result_and_store from runtime JIT
  {
    auto ps32 = &Y;
    auto row = ps32->shape.n; auto c = ps32->shape.c; auto w = ps32->shape.w; auto col = ps32->shape.col;
    cvk_tl_shape_t shape = {row, c, 1, w};
    cvk_tl_stride_t stride = cvk->ops->tl_default_stride(cvk, shape, CVK_FMT_U8, 1);
    int size = cvk->ops->lmem_tensor_to_size(cvk, shape, CVK_FMT_U8, 1);
    auto laddr_src = ps32->start_address; auto laddr_dst = laddr_src + 4 * size;
    cvk_tl_t src = {}; src.shape = shape; src.stride = stride; src.fmt = CVK_FMT_U8; src.start_address = laddr_src;
    cvk_tl_t dst = {}; dst.shape = shape; uint32_t lane_num = cvk->info.npu_num; uint32_t c_per_lane = ceiling_func(c, lane_num);
    dst.stride = {c_per_lane * w * 4, w * 4, w * 4, 4}; dst.fmt = CVK_FMT_U8; dst.start_address = laddr_dst;
    for (int i = 0; i < 4; ++i) {
      src.start_address = laddr_src + i * size; dst.start_address = laddr_dst + i;
      cvk_tiu_copy_param_t param; memset(&param, 0, sizeof(param)); param.src = &src; param.dst = &dst;
      cvk->ops->tiu_copy(cvk, &param);
    }
    cvk_ml_t res = {}; res.shape = {row, c, 4 * w, 4 * col}; res.fmt = CVK_FMT_U8;
    res.stride = cvk->ops->ml_default_stride(cvk, res.shape, CVK_FMT_U8, 0); res.start_address = laddr_dst;
    cvk_mg_stride_t mg_stride; mg_stride.row = 4 * n;
    tdma_store_stride(cvk, &res, y_ga, mg_stride);
  }
  uint32_t len = 0; uint8_t *buf = cvk->ops->acquire_cmdbuf(cvk, &len);
  FILE *f = fopen(argv[1], "wb"); if (!f) return 1; fwrite(buf, 1, len, f); fclose(f);
  uint64_t h = 1469598103934665603ULL;
  for (uint32_t i = 0; i < len; i++) { h ^= buf[i]; h *= 1099511628211ULL; }
  printf("m=%u k=%u n=%u cmdbuf_len=%u fnv1a64=%016llx\n", m, k, n, len, (unsigned long long)h);
  cvk->ops->cleanup(cvk);
  free(req.cmdbuf);
  return 0;
}
