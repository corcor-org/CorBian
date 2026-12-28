# Stock rollback hardware validation (2026-12-28)

## Procedure
- Before rollback, the current XTheadVector exp2 boot files, module tree,
  active markers, boot configuration and dpkg status were backed up to a
  compressed archive under `/var/backups/corbian/pre-stock-20261228T054706Z/`
  (`pre-stock-exp2.tar.gz`, SHA256
  `89388aa43ec65b50b5a707fc6e0239647dd081e4f52463e390eb1f179ac305cc`;
  see `backup.log`).
- `corbian-stock-rollback` was executed as root on the board. It restored
  `/boot/Image` to SHA256
  `557bcbf91dde6a7d54fa1f01205b672cacfe50bfe25435511062243f1bf1652f` and
  `/boot/dtb/sophgo/sg2000-milkv-duo-s.dtb` to SHA256
  `17a501de4b49728a2c52cb79818c4601448a533e1764bd051f93cef20bf6aa1d`
  (`rollback.log`).
- The board was rebooted and reached SSH over WLAN on the stock kernel
  `7.3.10-edge-sophgo-sg200x-riscv64`, boot_id
  `a6a36bc9-ccf1-4c38-bf8f-bb962fd789df` (see `stock-boot.txt`). SSH and the
  WLAN interface came back; no failed systemd units; CMDQU and TPU device
  nodes were present.
- The board was then returned to the XTheadVector test channel by reinstalling
  `corbian-linux-image-7.3.10-corevo-xtheadvector-exp=1.0.0~exp2` and
  `corbian-linux-dtb-7.3.10-corevo-xtheadvector-exp=1.0.0~exp2` from the
  CorBian APT repository (`restore-exp2.log`, `restore-check.txt`). The stock
  baseline backup was not overwritten (`backup already present`).
- After a second reboot the board ran `7.3.10-corevo-xtheadvector-exp`, boot_id
  `df170fc7-68e3-460b-9b64-0351fab4fb0e`, with exp2 image/DTB hashes, active
  SSH, WLAN up, CMDQU/TPU present, health check OK (9 checks), snapshot pin
  active and local LLM loopback HTTP 200 (`exp2-final.txt`).

## Limits
- This validates file-level stock rollback plus manual reboot, not automatic
  boot fallback or package downgrade. `corbian-stock-rollback` only restores
  the stock Image/base DTB and does not restore a previous CorBian kernel.
- The archive backup remains on the board for recovery; no data was deleted.
