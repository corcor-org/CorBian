# Board validation 2026-12-27 (Milk-V Duo S)

- Kernel: `7.3.10-corevo-xtheadvector-exp #2 PREEMPT Sun Dec 27 19:32:54 CET 2026`
- boot_id: `d4c24e43-88d4-4383-9c54-652c279ad583`
- Packages: `corbian-linux-image-7.3.10-corevo-xtheadvector-exp 1.0.0~exp2`,
  `corbian-linux-dtb-7.3.10-corevo-xtheadvector-exp 1.0.0~exp2`
- `/boot/Image` SHA256: `4518a6b7b565e38f651304662e24a0a4b1f98a926f7fd7e50491f0cd8a136b1d`
- DTB SHA256: `fc6e97b7e482563ed45219a5e9562a1e3a75374a25454dc7480f2e808595e507`
- Verification: `PASS=24 FAIL=0 SKIP=0` (`verify-final.log`)
- XTheadVector: DT xtheadvector + thead,vlenb=16 (VLEN 128), hwprobe key 11
  bit 0 present, ghostwrite Not affected; xt_regress 8/8 applicable cases;
  corbian-xt-context-test 4/4 (preemption + 741/697 signals, 0 bad canaries);
  xt_bench 32/32 cases pass.
- Mailbox: CMDQU `SYS_CMD_INFO_RTOS` 1000/1000 replies, 0 errors, avg 106 us.
- TPU: Cvitek-derived runtime 1.4.0 (local build
  `6f8962c3-dirty@20261210`, not CorBian-packaged) `model_runner` BF16 GEMM
  cvimodel (SHA256
  `701c4a470a4d23d5f10aa6ec7b4829283ee88a9a42a19e6550109cfe7cfa9957`),
  single run 1.232 ms (fps 811.7); functional check only, no performance
  claim.
- WLAN: AIC8800 modules loaded, wlan0 active, SSH over WLAN.
- Boot time: 80 % faster on the test board after disabling unrelated board
  services; raw `systemd-analyze` data is in `boot-time.txt`.

Packages published in the signed APT repository on 2026-12-27:
- corbian-linux-image-7.3.10-corevo-xtheadvector-exp_1.0.0~exp2_riscv64.deb
  SHA256 `2a3a2cef9b3ea918fa77b21a6b1a392cc7cbad65be1659951e5119e38988d5c1`
- corbian-linux-dtb-7.3.10-corevo-xtheadvector-exp_1.0.0~exp2_riscv64.deb
  SHA256 `9274f53e61a7b59aec6266ba6c71d9114ed220bc4961d873a6c8be382db9bce8`
