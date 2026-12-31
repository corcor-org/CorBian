# CorBian 0.2.0 - Release Notes (Release Candidate, 2026-12-29)

Status: release candidate. These notes describe the 2026-12-29 release of the
signed APT repository, the SD-card and eMMC images (see validation status in
RELEASE-MANIFEST.md: SD end-to-end validation applies to rc1 `final-20261229b`;
rc2 SD FIP is assumed working, hardware re-validation pending), and the
board-validated kernel channels.

> Current separation of published APT versions, validated images, locally
> built packages and open items (as of 2026-12-29): see
> [RELEASE-MANIFEST.md](RELEASE-MANIFEST.md).

## Post-release fix (2026-12-29 evening): C906L heartbeat FIP via APT

- Issue #1: the eMMC FIP generated for the 2026-12-29 images from the Armbian
  FSBL template did not start the C906L heartbeat `BLCP_2ND` (mailbox EIO,
  CMDQU IRQ 0), although the heartbeat payload was present in the FIP.
- Published `corbian-firmware-fip` 0.1.1 in `main` (0.1.0 superseded): it ships the validated
  eMMC hybrid FIP and the SD hybrid FIP (vendor FSBL + Armbian U-Boot/OpenSBI + CorBian heartbeat)
  and writes it to `/boot/fip.bin` and both eMMC boot0 copies (sectors 0 and
  2048) with SHA-256 readback verification.
- Published `corbian-platform` 0.1.10 which depends on `corbian-firmware-fip`
  (`>= 0.1.0`; current package 0.1.1), so existing eMMC installations receive the fix automatically
  with `sudo apt update && sudo apt upgrade && sudo reboot`. 0.1.9 also
  preserves an existing `/etc/wpa_supplicant/wpa_supplicant-wlan0.conf` across
  package upgrades (preinst backup + postinst restore).
- Verified on the Milk-V Duo S: apt install updated `/boot/fip.bin` and kept
  both boot0 copies at SHA-256 `740ee66c...8a78`; heartbeat magic
  `0x54434C48`, `corbian-mailbox-ping 10` -> `ok=10 bad=0 err=0`, CMDQU IRQ
  increased from 0 to 10.
- The next CorBian image release includes the package and both fixed FIPs
  automatically; the SD-image FIP variant is included and assumed working
  (hardware re-validation scheduled later, tracked in issue #2).
- Update instructions: [INSTALLATION.md](INSTALLATION.md).

## Updated Release Candidate v0.2.0-rc2 (build `final-20261229c`, 2026-12-29)

- `CorBian-DuoS-riscv64-sd.img.xz` (SHA-256
  `80a40488669444c51268706ffa259b3124a18a4743f04b586e1d08e43264021f`)
- `CorBian-DuoS-riscv64-emmc-usb.zip` (SHA-256
  `9c60729c346bb220f01c3c182227507f4c1b640c18b35d09f879c8d34bb9e22c`)
- `CorBian-DuoS-riscv64-build-manifest.json` (SHA-256
  `025e8ff01f4b6bf3f1e7f71e1286e32870ec8e9f4a5c1f56f0ff13f45460e3ba`)
- Rootfs tar SHA-256: `0a915f492ad14d96aa1d62395a94d0e3a3f832ab1a90a0771974dacc77442c8c`.
- Contains `corbian-platform` 0.1.10, `corbian-firmware-fip` 0.1.0 and the
  validated eMMC FIP `740ee66c...8a78` (C906L heartbeat working). The SD
  image uses the vendor-FSBL SD hybrid FIP `b8f1c1bf...9941` (issue #2);
  SD hardware validation of that FIP is still pending, while the eMMC fix
  is board-validated and available via APT for older installations.
- Existing installations: `sudo apt update && sudo apt dist-upgrade && sudo reboot`.

## Final SD-card and eMMC images (2026-12-29)

- `CorBian-DuoS-riscv64-sd.img.xz` (SHA-256
  `48b55efaa69cec30a2f73f5ad3973ccf8559b69f1bce89aa2de4719d18a2b3ec`):
  written to a microSD card, SHA-256 read-back matched the manifest, booted
  from SD, first login forced a password change, NTP clock synchronized via
  `systemd-timesyncd`, and `apt-get update`, `apt-get upgrade` and
  `apt-get dist-upgrade` passed (exit code 0).
- `CorBian-DuoS-riscv64-emmc-usb.zip` (SHA-256
  `249b8ea7a8b9bf8cb37ce082febc799c4d2da02877eac68ddc18c8d40cc9181f`): the
  CviBurn USB BootROM flash path was validated on the Milk-V Duo S on
  2026-12-29 with the `final-20261229` media build (`USB download complete`,
  boot from eMMC). The final `final-20261229b` eMMC package is rebuilt from
  the same pipeline with the SD-validated rootfs and was not separately
  re-flashed.
- The images contain only the `root` login account (initial password
  `corcor`, expired and forced to change), no `corbian` user, no test Wi-Fi
  or SSH credentials, `systemd-timesyncd` enabled and the approved login MOTD.
- Downloads, `SHA256SUMS` and the build manifest are published in the
  [GitHub release](https://github.com/corcor-org/CorBian/releases).
  Install guides: [SD card](INSTALL-SD.md), [eMMC](INSTALL-EMMC.md),
  [existing Debian 13](INSTALL-DEBIAN.md), [AI prompts](AI-INSTALL-PROMPTS.md).

## Overview
0.2.0 bundles the CorBian package set (keyring, signed repository, updater,
hardware detection) with two kernel channels for the Milk-V Duo S: a
conservative stable kernel (`7.3.10-corevo`, 1.0.0) and an opt-in
experimental RISC-V kernel with XTheadVector support
(`7.3.10-corevo-xtheadvector-exp`, 1.0.0~exp2). The experimental vector
kernel is board-validated; the stable kernel is built, host-validated and
board-validated (2026-12-28, PASS=38 FAIL=0 SKIP=1) and remains opt-in in
`experimental`.

## Packages and versions
| Package | Version |
| --- | --- |
| `corbian-keyring` | 0.1.1 |
| `corbian-repo` (Components `main` + `experimental`, `experimental` Pin-Priority -10; repository setup, snapshot pin, `corbian-doctor` and `corbian-boot-config`) | 0.1.7 |
| `corbian-platform` (network defaults, USB-NCM gadget, first-boot helpers, approved login MOTD, no default non-root user) | 0.1.6 |
| `corbian-hw-detect` | 0.1.0 |
| `corbian-firmware-aic8800` | 0.1.0 |
| `corbian-doctor` (read-only OS diagnostics, in `corbian-repo` 0.1.7) | 0.1.0 |
| `corbian-update` (source package; local build and tests; not in the public APT pool) | 0.2.1 |
| `corbian-linux-image-7.3.10-corevo` | 1.0.0 |
| `corbian-linux-dtb-7.3.10-corevo` | 1.0.0 |
| `corbian-linux-image-7.3.10-corevo-xtheadvector-exp` | 1.0.0~exp2 |
| `corbian-linux-dtb-7.3.10-corevo-xtheadvector-exp` | 1.0.0~exp2 |

## Validated hardware (2026-12-28 final run)
Board: Milk-V Duo S, kernel `7.3.10-corevo-xtheadvector-exp` #2, packages
`1.0.0~exp2`; evidence in `evidence/2026-12-28-exp2-board-validation/`.
- Verification suite: PASS=24 FAIL=0 SKIP=0.
- XTheadVector (VLEN 128): vector regression 8/8 applicable cases (3 known
  test artifacts), context switching 4/4, vector benchmarks 32/32. Benchmark
  ratios are load-dependent and each set is from the same run: 2026-12-27
  dequantize i8 6.0x, dot INT8 5.5x, SGEMM 4.7x, int8_vector_add 30.07x,
  1 MiB memcpy 0.91x; 2026-12-28 re-run 5.14x, 5.37x, 4.51x, 14.18x, 0.94x.
  No general performance claim is derived from these ratios.
- Dual-core operation: C906 Linux and C906L RTOS run simultaneously on
  Linux 7.3.10. Dual-core measurements 2026-12-28
  (`evidence/2026-12-28-dualcore-bench/`, two runs): C906 Linux scalar bench
  ran at 66.8-67.2 million iterations/s alone and 23.8-23.9 million during a
  100000-call C906L mailbox flood (single Linux-visible core is shared);
  C906L answered 5000/5000 round trips while the C906 core was busy, with
  idle p50 65.6-67.7 us / p95 71.6-74.0 us and loaded p50 80.2-81.4 us /
  p95 511.9-534.2 us, 0 errors. CPU frequency is not exposed; the round-trip
  includes Linux driver/IRQ time and RTOS-internal latency is not claimed.
- C906L coprocessor via CMDQU mailbox: 1000/1000 replies, average 51.5 us
  (min 33.0 us, max 125.3 us); no separate rpmsg/remoteproc nodes.
- TPU: `cv181x_tpu` is an inherited mainline port of the Cvitek vendor driver
  (author Wellken Chen, GPL-2.0-or-later, base patch 0064 in the
  Sophgo/Armbian patch set), integrated/configured by CorBian for 7.3.10 with
  dma-buf/CMA instead of ION, `dma_sync_sgtable_*()` cache sync and
  `CVITPU_GET_DMABUF_PADDR`/`CVITPU_RELEASE_DMABUF` ioctls. Userspace on the
  test board uses Cvitek-derived runtime 1.4.0 (local build
  `6f8962c3-dirty@20261210`, not packaged in CorBian APT); `ion_shim.so`,
  `llama-server-hybrid` and `tile-int8.so` are non-packaged test-board
  components. A small BF16 GEMM cvimodel ran in `model_runner`: the
  2026-12-28 measurement suite (`evidence/2026-12-28-tpu-measurements/`)
  recorded single runs 0.759-1.521 ms without shim, 100-run averages
  0.382-0.631 ms (median 0.384 ms) without shim and 0.388-0.405 ms with shim;
  earlier runs were 0.482 ms single on 2026-12-28 and 1.232 ms on 2026-12-27.
  Single values fluctuate widely; this is a functional micro-measurement
  only, not a performance or speedup claim, and only one CorBian test
  cvimodel is present (no model zoo). The deployed test-board
  `llama-server-hybrid` local endpoint measured 10.12-10.59 generated
  tokens/s (fixed prompt, 16 tokens, 5 runs).
- WLAN AIC8800 active (`wlan0`, SSH over WLAN).
- Earlier 2026-12-27 run (same kernel/package generation): mailbox average
  106 us, TPU 1.232 ms; archived in `evidence/2026-12-27-board-validation/`.
  Boot time was 80 % faster on the test board after disabling unrelated
  services.

## Stable kernel channel (7.3.10-corevo)
- Packages 1.0.0 are built from the common Linux 7.3.10 base without CorBian
  patches 0001-0003; XTheadVector is compiled out and the stable DTB does not
  advertise `xtheadvector`/`thead,vlenb`.
- Host validation: build, module ABI/vermagic, package metadata, channel
  conflicts, dual-channel tests, signed repository and APT pinning passed.
- Board validation (2026-12-28): cold boot, artifact hashes, XTheadVector
  absent, hwprobe/GhostWrite state, modules, TPU, C906L mailbox, WLAN, eMMC
  and logs: PASS=38 FAIL=0 SKIP=1 (SKIP `corbian-kernel-select` not
  installed); see `evidence/2026-12-28-stable-board-validation/`.
- Published as opt-in packages in the `experimental` component; no promotion
  to `main` was performed.

## XTheadVector (opt-in, experimental)
- Provided by the `-xtheadvector-exp` kernel and DTB packages in the
  `experimental` repository component with Pin-Priority -10; not installed or
  upgraded automatically.
- `corbian-kernel-select` defaults to `7.3.10-corevo`; the experimental
  channel requires the confirmed hardware profile and an explicit opt-in.

## Known limitations and open items
- Stable kernel board validation completed 2026-12-28 (PASS=38 FAIL=0
  SKIP=1); promotion from `experimental` to `main` was not performed and
  remains a separate release decision. XTheadVector remains the primary
  verified opt-in channel.
- `corbian-update` 0.2.1 verifies signatures, runs `apt update`, installs
  the upgrade with a pre-update backup containing a mandatory manifest,
  package plan and old `.deb` packages, runs configurable post-upgrade health
  checks and on failure verifies the manifest, restores boot/modules,
  reinstalls old packages with `dpkg`, restores dpkg/apt metadata and checks
  `dpkg --audit` and `apt-get check` (exit codes 0/3/4/5). Tests:
  `tests/test-corbian-update.sh`, real-dpkg `tests/test-package-rollback.sh`;
  older board health test in `evidence/2026-12-28-update-health-rollback/`.
- Kernel/DTB package hardening: portable pre-install identity/mount/UUID/space
  validation (no fixed UUID, eMMC name or `mmcblk1`), `/etc/corbian/install-profile`,
  complete boot-set verification on postinst and post-reboot confirmation via
  `corbian-boot-confirm` (new boot ID, target kernel, hashes, writable root,
  systemd, IPv4). Host fixture and board tests pass (2026-12-28).
- P1 readiness: deterministic install/recovery source bundle
  (`scripts/build-install-bundle.sh`, two identical builds verified) and
  reproducible kernel/DTB package builds from fixed artifacts
  (`scripts/check-kernel-reproducible.sh`); `corbian-doctor` read-only OS
  diagnostics (JSON/human, 0 failures/0 warnings on the board 2026-12-28).
- Board validation 2026-12-28: real `dpkg`/`apt-get` isolated-root rollback
  test on the board passed; updated kernel/DTB packages installed, confirmed
  after a regular reboot with changed boot ID and active
  `corbian-boot-confirm.service` (`evidence/2026-12-28-p0-validation/`).
  Second physical device remains untested.
- Boot chain: `corbian-boot-config` in `corbian-repo` 0.1.7 provides read-only
  `/boot` inventory, SHA256 manifest backup/verify and guarded restore for
  boot configuration, initramfs, kernel/DTB and FIP files (board-tested
  2026-12-28 with live backup and temp-root restore;
  `evidence/2026-12-28-boot-chain/`). It does not flash FIP/raw devices and
  does not automatically generate boot configuration/initramfs; those remain
  roadmap. `corbian-repo` 0.1.7 (including `corbian-boot-config`) is
  published in `main` since 2026-12-29.
- The package upgrade of the experimental kernel/DTB packages from
  `1.0.0~exp1` to `1.0.0~exp2` succeeded on the board. Stock rollback was
  validated on hardware: stock kernel `7.3.10-edge-sophgo-sg200x-riscv64`
  booted after `corbian-stock-rollback`, then the board was returned to
  XTheadVector exp2 (see `evidence/2026-12-28-stock-rollback-hardware/`).
- Bluetooth is not available in the current AIC8800 stack (no hci device,
  Bluetooth service/tools or AIC8800 BT firmware; probe 2026-12-28,
  NOT_TESTED/blocked). Watchdog reset behavior was observed on the board
  (2026-12-28) and RPMSG/remoteproc is inactive (CMDQU is the C906L transport).
- Legal review is still open (CPUL-1.0 terms, GPL compatibility of the mailbox
  module, vendor firmware and driver licenses).
- Recovery media / recovery image is planned, not delivered.

## Verification and evidence
- Board validation 2026-12-27 (experimental XTheadVector channel):
  `evidence/2026-12-27-board-validation/SUMMARY.md`
- Board validation 2026-12-28 (final experimental XTheadVector channel):
  `evidence/2026-12-28-exp2-board-validation/SUMMARY.md`
- Stable kernel build and host validation 2026-12-28:
  `evidence/2026-12-28-stable-kernel-build/BUILD-MANIFEST.md`
- Stable kernel board validation 2026-12-28:
  `evidence/2026-12-28-stable-board-validation/SUMMARY.md`
- Recovery and rollback scope: `docs/RECOVERY.md`
- Update policy: `docs/UPDATE-POLICY.md`
- Licensing: `docs/LICENSES.md`

## Licensing
- CorBian original works are licensed under the CorBian Personal Use License 1.0
  (CPUL-1.0), `SPDX-License-Identifier: LicenseRef-CPUL-1.0`.
- Kernel code, the mailbox kernel module and third-party components remain under
  their original licenses, GPL-2.0-only for the kernel and mailbox module
  (GPL-2.0-or-later for third-party drivers/firmware), unchanged.
- Details and full text: `docs/LICENSES.md` and `LICENSES/CPUL-1.0.txt`.
