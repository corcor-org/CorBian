# TPU measurements - 2026-12-28

Target: Milk-V Duo S, kernel `7.3.10-corevo-xtheadvector-exp #2`,
XTheadVector test-channel packages `1.0.0~exp2`, boot_id
`c9269f32-0c79-40d5-b67f-eee1ddd279f6`; `nproc=1`.

## Inventory

- Only one `.cvimodel` is present in the board's CorBian test set:
  `/opt/corbian/tests/model_tpu_bf16.cvimodel`, SHA256
  `701c4a470a4d23d5f10aa6ec7b4829283ee88a9a42a19e6550109cfe7cfa9957`
  (tiny BF16 GEMM: input `<1,24,1,1>` fp32, output `<1,2,1,1>` fp32).
- No other `.cvimodel`/TPU test model was found on the board. Other
  `.cvimodel` files on the development server belong to a separate project
  and were not imported or tested for this CorBian evidence set (project
  separation); no broad model zoo is available or claimed.
- Userspace runtime: Cvitek-derived runtime 1.4.0 (local build
  `6f8962c3-dirty@20261210`, not packaged in CorBian APT). The optional
  test-board `ion_shim.so` had SHA256
  `499b5586775ed71874de69a1d91ca00e0a6e8338c92edf9023822b44c4fe3c73`
  during the shim runs; it is not a CorBian-packaged component.

## Method

- `board/run-tpu-bench.sh` ran `model_runner --model <cvimodel> --count
  1|100 --enable-timer` five times per configuration, without and with
  `ion_shim.so` (via `LD_PRELOAD`). Raw outputs are in `tpu/`.
- `board/run-llm-bench.sh` sent five fixed non-streaming completion requests
  (`prompt="The capital of France is"`, `max_tokens=16`, `temperature=0`)
  to the local OpenAI-compatible endpoint of the test-board
  `llama-server-hybrid` process; only sanitized response fields (`usage`,
  `timings`, `choices` finish/text, wall time) are stored in `llm/`.
- These are functional/micro-measurements on one board in one boot;
  system services and scheduling add variance. No speedup or general
  performance/model-zoo claim is derived.

## BF16 GEMM cvimodel results

| Configuration | runs | per-run ms values | avg ms | median ms | min-max ms | median fps |
|---|---:|---|---:|---:|---:|---:|
| single, no shim | 5 | 1.307, 1.521, 0.759, 0.845, 0.888 | 1.064 | 0.888 | 0.759-1.521 | 1126.1 |
| 100-run average, no shim | 5 | 0.631, 0.384, 0.384, 0.394, 0.382 | 0.435 | 0.384 | 0.382-0.631 | 2604.2 |
| single, with shim | 5 | 1.787, 1.291, 0.932, 1.774, 0.459 | 1.249 | 1.291 | 0.459-1.787 | 774.6 |
| 100-run average, with shim | 5 | 0.391, 0.405, 0.388, 0.393, 0.394 | 0.394 | 0.393 | 0.388-0.405 | 2544.5 |

The 100-run averages are clustered near 0.38-0.41 ms except for one 0.631 ms
outlier; single-run invocation values fluctuate strongly (0.459-1.787 ms).
These values supersede no earlier record: the 2026-12-28 validation run
logged 0.482 ms single and the 2026-12-27 run 1.232 ms; all are repeated
observations of the same tiny functional cvimodel, not a stable benchmark.

## Local LLM inference result (`llama-server-hybrid` endpoint)

Five runs, 16 generated tokens each, fixed prompt, temperature 0:
- predicted throughput: 10.57, 10.12, 10.54, 10.37, 10.59 tok/s
  (avg 10.44, min 10.12, max 10.59 tok/s; predicted time avg 1437.6 ms)
- prompt throughput: 9.67-10.29 tok/s (avg 9.92; 1 new prompt token per
  request, prefix cache hit `cache_n=4`)
- total wall time per request: 1875.6-1946.1 ms (avg 1901.8 ms)
- finish reason `length` in all five runs; deterministic fixed prompt only.

This measures the currently deployed test-board LLM stack (hybrid backend)
without changing its configuration. It is not a comparison against CPU-only
inference and no general speedup claim is made.

## Limits

- One small cvimodel only; no broader model zoo, accuracy, power or thermal
  measurements; single board/boot and active board services add variance.
- The `ion_shim.so`, `llama-server-hybrid` and runtime binaries are
  test-board components, not CorBian APT packages; their internal paths are
  not part of this evidence.
- The local LLM endpoint uses an internal model name; it is intentionally
  omitted from this sanitized evidence, and only generic timing/usage values
  are recorded.
