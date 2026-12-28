# Board validation 2026-12-28 (Milk-V Duo S, XTheadVector channel)

Final verification run after returning the board from the stable-channel
kernel to the XTheadVector test channel.

- Kernel: `7.3.10-corevo-xtheadvector-exp #2 PREEMPT Sun Dec 27 19:32:54 CET 2026`
- boot_id: `d0abdff6-9937-4ef9-9b81-5f625285294f`
- Packages: `corbian-linux-image-7.3.10-corevo-xtheadvector-exp 1.0.0~exp2`,
  `corbian-linux-dtb-7.3.10-corevo-xtheadvector-exp 1.0.0~exp2`
- `/boot/Image` SHA256: `4518a6b7b565e38f651304662e24a0a4b1f98a926f7fd7e50491f0cd8a136b1d`
- DTB SHA256: `fc6e97b7e482563ed45219a5e9562a1e3a75374a25454dc7480f2e808595e507`
- Verification: `PASS=24 FAIL=0 SKIP=0`
- XTheadVector: DT `xtheadvector` + `thead,vlenb=16` (VLEN 128), hwprobe key
  11 bit 0 present, ghostwrite Not affected; `xt_regress` 8/8 applicable
  cases (3 known test artifacts excluded, see `xt_regress_summary.txt`);
  `corbian-xt-context-test` 4/4 (preemption + 743/690 signals, 0 bad
  canaries); `xt_bench` 32/32 cases pass.
- Mailbox: CMDQU `SYS_CMD_INFO_RTOS` 1000/1000 replies, 0 errors,
  avg 51.5 us, min 33.0 us, max 125.3 us.
- TPU: Cvitek-derived runtime 1.4.0 (local build
  `6f8962c3-dirty@20261210`, not CorBian-packaged) `model_runner` BF16 GEMM
  cvimodel, single run 0.482 ms (fps 2074.7). Measurements fluctuate; a
  subsequent 100-run control averaged 0.375-0.407 ms (control runs in
  `tpu_control_runs.txt`). Functional check only, not a performance/speedup
  claim; no model zoo.
- WLAN: AIC8800 modules loaded, wlan0 active, SSH over WLAN.
- Boot time: raw systemd-analyze 11.923 s kernel + 2 min 33.885 s userspace
  (regular board services active).

Earlier XTheadVector validation run (2026-12-27) is archived in
`evidence/2026-12-27-board-validation/`.
