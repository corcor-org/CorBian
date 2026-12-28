# Dual-core benchmark (C906 Linux + C906L RTOS) - 2026-12-28

Board state: `7.3.10-corevo-xtheadvector-exp` (`#2` lineage), boot_id
`c9269f32-0c79-40d5-b67f-eee1ddd279f6`, `nproc=1` (only the C906 Linux core
is visible to Linux; the C906L is reached through the CMDQU mailbox). Two
consecutive runs of `board/run-dualcore-bench.sh` were archived (`run2/` for
the second run). All mailbox calls returned `ok=count`, `bad=0`, `err=0`.

## Tool and method

- `board/corbian-dualcore-bench.c` (static, `rv64gc`/`lp64d`):
  - `--mailbox COUNT` sends the standard 8-byte CMDQU wire header
    (`ip_id=6`/`IP_SYSTEM`, `cmd=0x80|0x56`/`SYS_CMD_INFO_RTOS`, `block=1`,
    timeout 1000 ms, `param_ptr=0`) on `/dev/cvi-rtos-cmdqu` via
    `CMDQU_SEND_WAIT` and validates ip_id/cmd/block, both valid bytes
    (`resv=0x0101`) and `param_ptr=0`. It prints count/ok/bad/err, min, avg,
    p50, p95, p99, max in microseconds and round-trips/s. Percentiles use
    nearest-rank sorted valid samples.
  - `--cpu-bench SECONDS` runs a dependent 64-bit multiply/xorshift chain
    with a compiler barrier; one iteration is one loop step. It reports
    elapsed seconds, iterations and iterations/s. This is a local
    scalar-throughput unit, not a GOPS benchmark and not comparable across
    CPUs without the same binary.
- `board/run-dualcore-bench.sh` captures `/proc/stat`, `/proc/interrupts`,
  `/proc/cpuinfo`, runs idle mailbox samples, CPU bench alone, CPU bench
  during a 100000-call mailbox flood, `xt_bench_scalar --quick --impl=scalar`
  alone and during a 150000-call flood, and mailbox samples while a 6 s CPU
  bench runs in the background.
- CPU frequency is not exposed on this board: no
  `/sys/devices/system/cpu/cpu0/cpufreq/scaling_{cur,max}_freq`, no cpufreq
  entries and no clock value in `/proc/cpuinfo` (`uarch: thead,c906`).
  Therefore results are reported as iterations/s, not Hz or cycles.
- Round-trip time includes user space, Linux CMDQU driver, PLIC interrupt,
  mailbox transport, C906L response and Linux wakeup/scheduling. It is not an
  RTOS-internal latency measurement; RTOS-internal load, frequency and ISR
  time are not observable from Linux and are not claimed. Only command 0x56
  was exercised; no other CMDQU command was assumed or invented.

## Results (run 1 / run 2)

### C906L mailbox round-trip on `/dev/cvi-rtos-cmdqu`

| Scenario | n | min us | avg us | p50 us | p95 us | p99 us | max us | pps |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| idle 1000 | 1000 | 32.4 / 34.2 | 52.9 / 54.1 | 67.0 / 67.7 | 73.2 / 74.0 | 112.3 / 113.5 | 213.3 / 387.3 | 18739.6 / 18195.2 |
| idle 5000 | 5000 | 32.2 / 32.5 | 52.7 / 65.1 | 65.6 / 66.6 | 71.6 / 73.9 | 115.1 / 701.7 | 686.1 / 947.1 | 18835.2 / 15226.2 |
| CPU load 5000 | 5000 | 33.7 / 31.2 | 103.8 / 120.1 | 80.2 / 81.4 | 511.9 / 534.2 | 577.1 / 831.5 | 2046.9 / 2056.9 | 9584.3 / 8266.9 |
| flood during CPU bench | 100000 | 30.1 / 29.6 | 68.2 / 79.7 | 66.7 / 66.2 | 95.2 / 149.8 | 531.7 / 600.7 | 2044.1 / 2479.1 | 14476.5 / 12446.5 |
| flood during xt_bench | 150000 | 29.1 / 30.3 | 59.1 / 58.8 | 66.4 / 66.1 | 83.8 / 84.3 | 322.6 / 327.3 | 3324.5 / 1441.8 | 16733.8 / 16832.5 |

The C906L answered every one of the 5000 round-trips while the C906 Linux
core was running the 6 s CPU bench (`wall_ms=604 / 698`), and every call of
the 100000/150000-call floods succeeded. Relative to idle, loaded mailbox
tail latency rises (p50 ~80-81 vs ~66-68 us, p99 ~577-832 vs ~115-702 us) and
throughput falls (~8.3-9.6k vs ~15.2-18.8k pps). This is consistent with the
Linux core being shared between the benchmark process, the mailbox caller and
the CMDQU IRQ; it shows that C906L keeps responding in parallel, not that
the RTOS has zero latency impact.

### C906 Linux single-core CPU bench

| Scenario | seconds | iterations | iterations/s |
|---|---:|---:|---:|
| CPU bench alone | 3.000 / 3.001 | 200540160 / 201588736 | 66841223.2 / 67175840.4 |
| CPU bench during mailbox flood | 3.001 / 3.001 | 71434240 / 71696384 | 23804851.3 / 23890333.9 |
| CPU load background (6 s) | 6.001 / 6.001 | 327811072 / 378470400 | 54629177.7 / 63072231.0 |

During the 100000-call mailbox flood, the CPU bench rate drops to about 35.5%
of the alone rate (23.8M vs 66.8-67.2M iterations/s) because the mailbox
benchmark process and CMDQU interrupts compete with the CPU bench on the
single Linux-visible core. `xt_bench_scalar --quick --impl=scalar` (16 cases)
passed 16/16 alone and 16/16 during the 150000-call flood in both runs;
individual case medians are load-dependent (for example `gemm_fp32_sgemm`
0.1802 -> 0.0577 GOPS in run 1) and are not a general performance claim.

### `/proc` counters

- `/proc/interrupts` line `30: cvi-rtos-cmdqu`: run 1 changed 1 -> 261001
  (delta 261000); run 2 changed 261001 -> 522001 (delta 261000). The deltas
  equal the total mailbox calls in each run (1000 + 5000 + 100000 + 150000 +
  5000 = 261000), i.e. one CMDQU interrupt per round-trip in this workload.
- `/proc/stat` over the complete run: run 1 CPU busy (`user+nice+system+
  softirq`) 2149 of 2619 jiffies = 82.07%; run 2 2371 of 2743 jiffies =
  86.40% (see `proc-stat-before/after.txt`). These are whole-run totals, not
  per-phase utilization.

## Limits

- Single board, single boot, two runs; system services (WLAN, LLM loopback,
  other board agents) remain active and add run-to-run noise, especially in
  p99/max tails (idle 5000 p99 115 vs 702 us).
- The C906L's internal load, frequency and RTOS scheduling latency are not
  observable; only the Linux-side mailbox round-trip is measured.
- No CPU frequency reading is available; iterations/s is not a calibrated
  clock or GOPS measurement, and no speedup/performance claim is made from
  the small CPU bench alone.
- Only one mailbox command (0x56) is verified; no other CMDQU services are
  inferred. RPMSG/remoteproc remains inactive (see watchdog/rpmsg evidence).
