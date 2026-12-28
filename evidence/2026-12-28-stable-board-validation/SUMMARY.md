# Board validation 2026-12-28 (stable channel, Milk-V Duo S)

Status: **PASS=38 FAIL=0 SKIP=1**; the single SKIP is
`corbian-kernel-select not installed` and is not counted as PASS.
The stable kernel was booted only for this validation run; the board was
returned to the XTheadVector experimental channel afterwards.

- Kernel: `7.3.10-corevo #3 PREEMPT Mon Dec 28 00:35:53 CET 2026`
- boot_id: `78ff322e-40be-4cc0-8352-e26d29fe5aa9`
- Packages: `corbian-linux-image-7.3.10-corevo 1.0.0`,
  `corbian-linux-dtb-7.3.10-corevo 1.0.0` (explicit opt-in from
  `experimental`)
- `/boot/Image` SHA256:
  `9b461805863759c32af6c67eed1765795a5fa9fc1f5c842dffcd052c195a609b`
- DTB SHA256:
  `17a501de4b49728a2c52cb79818c4601448a533e1764bd051f93cef20bf6aa1d`
- Boot path: cold boot via U-Boot after a controlled reboot (not kexec)
- Verification: `PASS=38 FAIL=0 SKIP=1` (`verify-stable.log`; archived data
  files from `/var/tmp/corbian-verify-stable-20261228T031630Z`; a duplicate
  consecutive run on the same boot, `20261228T031620Z`, produced the same
  PASS/FAIL/SKIP counts)

## Checks covered
- Kernel release `7.3.10-corevo`; device tree model `Milk-V Duo S`;
  stock baseline present; AIC8800 modules loaded.
- Kernel log without call trace, BUG, Oops or panic; no failed systemd units.
- Active `/boot/Image` and DTB match the stable artifacts and the canonical
  copies in `/boot/corbian/7.3.10-corevo/`.
- Stable config: `CONFIG_LOCALVERSION="-corevo"`, XTheadVector not set,
  vendor T-Head errata base preserved.
- XTheadVector disabled: DT `riscv,isa-extensions` has no `xtheadvector`,
  no `thead,vlenb`; `/proc/cpuinfo` has no `xtheadvector`; `riscv_hwprobe`
  vendor key 11 bit 0 is `MISSING/UNSUPPORTED`; `ghostwrite: Not affected`
  (XTheadVector support compiled out).
- Modules: `cv181x_tpu`, `cvitek_rtos_cmdqu`, `aic8800_fdrv`, `aic8800_bsp`
  loaded with matching vermagic; module directory root-owned 755;
  `cvitek_rtos_cmdqu.ko.zst` installed and indexed by depmod; 2375 modules.
- TPU: `/dev/cvi-tpu0` present; Cvitek-derived runtime 1.4.0 (local build
  `6f8962c3-dirty@20261210`) `model_runner` executes the BF16 GEMM cvimodel
  (single run 2.77 ms, 361.0 fps; functional check only, no performance
  claim).
- C906L mailbox: CMDQU 1000/1000 replies, 0 errors (avg 256.5 us).
- Network/storage: WLAN active with IPv4 and default route; root on eMMC
  `/dev/mmcblk1p2`, `/boot` on `/dev/mmcblk1p1`, both read-write.
- Boot time raw `systemd-analyze`: 11.854 s kernel + 3min 2.170 s userspace
  = 3min 14.024 s (board had unrelated local services running).

## Additional non-destructive probes (not PASS claims)
Recorded in `extra-probes.txt`:
- Bluetooth: no `/sys/class/bluetooth`, no `rfkill`/`hciconfig`/`bluetoothctl`,
  `bluetooth.service` inactive/not-found; AIC8800 WLAN works. Status:
  **NOT_TESTED / not available**.
- RPMsg/remoteproc: no `/dev/rpmsg*`, no `/sys/class/remoteproc` entries and
  no rpmsg bus; C906L communication uses the verified `cvitek_rtos_cmdqu`
  mailbox. Status: **NOT_TESTED / not present**.
- TPU model zoo: only `/opt/corbian/tests/model_tpu_bf16.cvimodel` is present
  on the board; no additional cvimodel found. Status: **NOT_TESTED beyond one
  model**.
- Watchdog: no `/sys/class/watchdog` attributes present; no watchdog reset
  was performed. Status: **NOT_TESTED**.

## Limits
- Stable kernel acceptance covers the checks above; `corbian-kernel-select`
  was not installed during the run and is reported as SKIP.
- Stock rollback was not exercised on the board in this run.
- Kernel/DTB reproducibility is not verified; see
  `evidence/2026-12-28-stable-kernel-build/`.
