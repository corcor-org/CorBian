# CorBian stable kernel `7.3.10-corevo` build manifest (2026-12-28)

Status: **host-validated and board-validated** (board run 2026-12-28:
PASS=38 FAIL=0 SKIP=1; see `evidence/2026-12-28-stable-board-validation/`).
The stable kernel packages are published in the `experimental` APT component
only (opt-in) and remain there; no promotion to `main` was performed.

## Source and configuration
- Base: Linux 7.3.10 + Sophgo/Armbian patch set + AIC8800 integration.
- Stable channel tree: base source without CorBian patches 0001-0003
  (experimental only), plus DTB patch 0004 (no XTheadVector advertisement).
- Configuration: `kernel/config-7.3.10-corevo`
  (SHA256 `b1085e8cb55844a18ae4458e82c302fd5680fd8a80798e1313be39a6d9aebba8`).
- Kernel release: `7.3.10-corevo` (`CONFIG_LOCALVERSION="-corevo"`,
  `CONFIG_LOCALVERSION_AUTO` not set).
- Toolchain: riscv64-linux-gnu-gcc (Debian 14.2.0-19) 14.2.0,
  GNU ld (GNU Binutils for Debian) 2.44.
- Build: incremental kernel build tree, `make ARCH=riscv
  CROSS_COMPILE=riscv64-linux-gnu- -j2 Image dtbs modules`.

### Key configuration options
- `CONFIG_RISCV_ISA_XTHEADVECTOR` not set (XTheadVector support compiled out).
- `CONFIG_ERRATA_THEAD_GHOSTWRITE` not available (depends on XTheadVector);
  `CONFIG_ERRATA_THEAD`, `_MAE`, `_CMO`, `_PMU` set.
- `CONFIG_RISCV_ISA_V` set; `CONFIG_RISCV_ISA_VENDOR_EXT_THEAD` set (no
  xtheadvector in DTB, so no T-Head vendor extension is detected or reported).
- `CONFIG_SOPHGO_CV181X_TPU=m`, `CONFIG_AIC8800_WLAN_SUPPORT=m`,
  `CONFIG_AIC8800_BTLPM_SUPPORT=m`, `CONFIG_MAILBOX` set,
  `CONFIG_MODULE_COMPRESS_ZSTD` set, `CONFIG_MODULE_SIG` not set.

## Artifacts
| File | SHA256 |
|---|---|
| Image | `9b461805863759c32af6c67eed1765795a5fa9fc1f5c842dffcd052c195a609b` |
| System.map | `fdb078118e08b9e2b9007b774d53920c8955284d9289225bf5ed90d3b1980eed` |
| config | `b1085e8cb55844a18ae4458e82c302fd5680fd8a80798e1313be39a6d9aebba8` |
| sg2000-milkv-duo-s.dtb | `17a501de4b49728a2c52cb79818c4601448a533e1764bd051f93cef20bf6aa1d` |

- Device tree: compiled from the stable tree with patch 0004 applied;
  `dtc` check shows no `xtheadvector` or `thead,vlenb` properties.
- Module tree: 2375 `.ko.zst` files (2374 in-tree + out-of-tree
  `updates/dkms/cvitek_rtos_cmdqu.ko.zst`), zstd compression.
- Mailbox module `cvitek_rtos_cmdqu` built against the stable kernel:
  vermagic `7.3.10-corevo preempt mod_unload modversions riscv`, no module
  dependencies, DT modalias `of:N*T*Ccvitek,rtos_cmdquC*`.
  - compressed SHA256 `e8b1d39936b5a4e39c91e36eb955f0315624f5a30f9b9233bb9c2fe1245335e3`
  - uncompressed SHA256 `38944ac2dffa81736dac7a3e93254e9c78b86a956a908c8691a026faf0bbba33`

## Packages
| Package | Version | Arch | SHA256 |
|---|---|---|---|
| corbian-linux-image-7.3.10-corevo | 1.0.0 | riscv64 | `bd6443388924512d91e5f07ad0fb52fc9d97685b241e9cf6402d2f1d8a83dac7` |
| corbian-linux-dtb-7.3.10-corevo | 1.0.0 | riscv64 | `274f704c52aeeafba053ba528238cc6c0d695e8ff07cedd1017cab2a43af6ed2` |

- `corbian-linux-image-7.3.10-corevo` Provides `linux-image-7.3.10-corevo`,
  Depends `kmod, corbian-repo (>= 0.1.1)`.
- `corbian-linux-dtb-7.3.10-corevo` Depends
  `corbian-linux-image-7.3.10-corevo (= 1.0.0)`.
- Both declare `Conflicts` with both experimental channel packages
  (`corbian-linux-image-7.3.10-corevo-xtheadvector-exp`,
  `corbian-linux-dtb-7.3.10-corevo-xtheadvector-exp`).
- Embedded Image/DTB hashes equal the artifact hashes above.

## APT repository
- Components: `main` (stable base packages) and `experimental`
  (both kernel channels, opt-in only).
- Stable kernel packages 1.0.0 are published in `experimental`; the
  experimental `1.0.0~exp2` packages are unchanged.
- `InRelease` SHA256 `f6f1b874ecf81e356728b28192869f9d3a2cd8a749906b23a44db0d1e81d0833`
  (Release date 2026-12-27 12:30:00 UTC).
- `main/binary-riscv64/Packages` SHA256
  `db29728d33cd2c053dbb9da9f92c40740bd8815223712869bb3add2f3ff53c28`.
- `experimental/binary-riscv64/Packages` SHA256
  `382864e5fb77d18aafe542bcc4cd71c16e5279867923a69289777fed143d6198`.
- Verification (`apt/verify-repo.sh`, live HTTPS): 16 OK checks, including
  gpgv signatures, hash checks, channel separation, pin priority -10 for all
  experimental kernel packages, no candidate without opt-in, no automatic
  upgrade, explicit opt-in by exact version (image and image+DTB), fake-root
  install/backup/rollback for both kernel channels, modified InRelease
  rejected.

## Board validation and open items
- Board validation 2026-12-28: installation from `experimental`, cold boot via
  U-Boot (kernel `7.3.10-corevo #3`, boot_id
  `78ff322e-40be-4cc0-8352-e26d29fe5aa9`), artifact hashes, XTheadVector
  disabled/hwprobe, GhostWrite state, modules, TPU, C906L mailbox, WLAN,
  eMMC and boot time passed with PASS=38 FAIL=0 SKIP=1 (SKIP:
  `corbian-kernel-select` not installed; not counted as PASS). Evidence:
  `evidence/2026-12-28-stable-board-validation/SUMMARY.md`.
- Additional board probes (Bluetooth, rpmsg/remoteproc, extra TPU models,
  watchdog) were not available/tested and remain open.
- Board rollback/recovery chain was not exercised in this run.
- The stable kernel packages remain in `experimental` as opt-in packages; no
  promotion to `main` was performed.
