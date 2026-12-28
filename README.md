<p align="center">
  <img src="assets/branding/corbian-logo.png" alt="CorBian logo" width="560">
</p>

# CorBian

**A dedicated Debian environment for the Milk-V Duo S.**

CorBian is a Debian 13 (Trixie) environment specifically designed for the
Milk-V Duo S and its Sophgo SG2000 RISC-V architecture.

CorBian combines the standard Debian ecosystem with dedicated hardware support,
maintained system packages and an independent, signed APT repository.

## Features
- Native Debian 13 Trixie userland
- Dual-core operation on Linux 7.3.10: C906 Linux and C906L RTOS run simultaneously, with CMDQU mailbox and TPU runtime support
- RISC-V 64-bit architecture
- Milk-V Duo S platform integration
- Dedicated kernel and device tree packages
- Signed APT repository
- Controlled system updates with pre-update backup (`corbian-update`) and
  restoration of the replaced stock boot files and modules
  (`corbian-stock-rollback`)
- Reproducible builds for the base packages (keyring, repository
  configuration, hardware detection) and deterministic install/recovery
  source bundles (`scripts/check-install-bundle-reproducible.sh`); readable
  OS diagnostics via `corbian-doctor --json` (read-only, no watchdog access)
- Reproducible kernel/DTB package builds from fixed artifacts verified with
  `scripts/check-kernel-reproducible.sh` (2026-12-28: two identical builds,
  image `8226efce...`, DTB `0cbf11ef...`)

Update scope: `corbian-update` 0.2.1 verifies the repository signature, creates
a pre-update backup with SHA256 manifest, installed package plan and downloaded
old `.deb` packages, runs the package upgrade and then a configurable
post-upgrade health check (system state, boot files, modules, systemd failed
units, CMDQU, TPU, WLAN and an optional custom command). On failure it verifies
the manifest, restores `/boot` and `/lib/modules`, reinstalls the old packages
with `dpkg`, restores dpkg/apt metadata and checks `dpkg --audit` and
`apt-get check` (exit code 3; rollback failure 4; upgrade failure 5). Missing
or corrupt backup data and version mismatches fail explicitly instead of
reporting success. This is a file/package rollback, not
a boot-level fallback. `corbian-stock-rollback` restores the stock kernel image
and base device tree from a backup; it does not restore a previously installed
CorBian kernel. Boot configuration, initramfs and FIP files present in
`/boot` can be inventoried, SHA256-backed up, verified and safely restored
with `corbian-boot-config` in `corbian-repo` 0.1.7 (local build and board
test 2026-12-28, `evidence/2026-12-28-boot-chain/`; public APT index still
lists 0.1.2). It does not flash FIP/raw devices or automatically generate
boot configuration/initramfs; full boot-chain management remains on the
roadmap (`docs/ROADMAP.md`).

Kernel and DTB package updates run a portable pre-installation check instead of
assuming a fixed UUID, eMMC product string or `mmcblk1`: the device model,
`/` and `/boot` mount sources/types, block-device parent, UUIDs, kernel command
line, optional `/etc/corbian/install-profile` and free `/boot` space must
match before package maintainer scripts mutate files. The postinst verifies the
complete boot set (target kernel, modules/depmod, exact base DTB, active
overlays, firmware, `uInitrd`, hashes) and records pending state; the
`corbian-boot-confirm` service confirms it only after a subsequent boot with a
new boot ID, the target kernel, matching active file hashes, writable root,
running systemd and a non-loopback IPv4 address. Host fixture tests and board
install/reboot confirmation pass (2026-12-28, `evidence/2026-12-28-p0-validation/`).
Read-only diagnostics are available via `corbian-doctor` (human/JSON), and a
deterministic source/install bundle can be built with
`scripts/build-install-bundle.sh` (two identical builds verified).

Two kernel channels are published in the `experimental` component for
explicit opt-in: the stable-channel kernel/device tree `7.3.10-corevo`
package set (`1.0.0`, host- and board-validated) and the XTheadVector
test-channel package set `7.3.10-corevo-xtheadvector-exp` (`1.0.0~exp2`,
board-validated). Both channels remain opt-in in `experimental`; XTheadVector
is the primary CorBian feature. See
[docs/RELEASE-NOTES-0.2.0.md](docs/RELEASE-NOTES-0.2.0.md).

Hardware functionality is rolled out in stages and tracked in
`docs/HARDWARE-MATRIX.md`:
- C906 Linux support: supported baseline; the stable `7.3.10-corevo`
  packages are built, host-validated and board-validated (2026-12-28,
  PASS=38 FAIL=0 SKIP=1; `evidence/2026-12-28-stable-board-validation/`), and
  the XTheadVector test channel is experimental, opt-in, and hardware-verified
  on the Milk-V Duo S (packages `1.0.0~exp2`). XTheadVector benchmark ratios
  are load-dependent and reported for both the 2026-12-27 and 2026-12-28 runs
  in `docs/HARDWARE-MATRIX.md`.
- C906L RTOS and CMDQU mailbox: verified (1000/1000 round trips, 0 errors,
  avg 51.5 us on the final 2026-12-28 test-channel run). Dual-core
  measurement 2026-12-28 (two runs, `evidence/2026-12-28-dualcore-bench/`):
  idle 5000/5000 round trips, p50 65.6-67.7 us, p95 71.6-74.0 us, p99
  115.1-701.7 us; with the C906 Linux core busy, 5000/5000 replies, p50
  80.2-81.4 us, p95 511.9-534.2 us, p99 577.1-831.5 us, 0 errors. The
  C906L keeps answering while the Linux core is loaded; the round-trip
  includes Linux driver/IRQ time, and RTOS-internal latency is not claimed.
- TPU (`cv181x_tpu`): inherited mainline port of the Cvitek vendor driver
  (author Wellken Chen, GPL-2.0-or-later), supplied as base patch 0064 in the
  Sophgo/Armbian patch set and integrated/configured by CorBian for Linux
  7.3.10 (dma-buf/CMA instead of ION, `dma_sync_sgtable_*()` cache sync,
  `CVITPU_GET_DMABUF_PADDR`/`CVITPU_RELEASE_DMABUF` ioctls). Userspace on the
  test board uses Cvitek-derived runtime 1.4.0 (local build
  `6f8962c3-dirty@20261210`, not packaged in CorBian APT) with `ion_shim.so`,
  `llama-server-hybrid` and `tile-int8.so` as non-packaged test-board
  components. A small BF16 GEMM cvimodel ran in the Cvitek-derived
  `model_runner`; measurements fluctuate (2026-12-28 measurement suite:
  single runs 0.759-1.521 ms without shim, 100-run averages 0.382-0.631 ms
  median 0.384 ms without shim and 0.388-0.405 ms with shim; earlier single
  runs 0.482 ms on 2026-12-28 and 1.232 ms on 2026-12-27). This is a
  functional micro-measurement only, not a performance or speedup claim;
  only one CorBian test cvimodel is present (no model zoo). The deployed
  test-board `llama-server-hybrid` endpoint measured 10.12-10.59 generated
  tokens/s (fixed prompt, 16 tokens, five runs); see
  `evidence/2026-12-28-tpu-measurements/`.
- WLAN (AIC8800): verified (interface active, SSH over WLAN); Bluetooth is
  not available in the current stack (no hci device, service/tools or AIC8800
  BT firmware; probe 2026-12-28, `evidence/2026-12-28-bluetooth/`).

Only components marked Verified or Supported in the matrix are part of the
stable feature set; XTheadVector remains opt-in experimental.

## Philosophy
CorBian follows a Debian-first approach.

Standard software is provided by Debian, while CorBian maintains the
hardware-specific components required for the Milk-V Duo S.

CorBian is designed as a lightweight, independent system foundation without
preinstalled end-user applications or application-specific services.

## Supported hardware
| Component | Specification |
|---|---|
| Platform | Milk-V Duo S |
| SoC | Sophgo SG2000 |
| CPU | T-Head C906H / C906L |
| Architecture | RISC-V 64-bit |
| Base distribution | Debian 13 Trixie |

## Package repository
`https://corbian.corcor.org/apt/`

## Project website
`https://corbian.corcor.org/` - project overview, hardware status and news.

## Documentation
- [Architecture](docs/ARCHITECTURE.md)
- [Installation](docs/INSTALLATION.md)
- [Hardware support](docs/HARDWARE-MATRIX.md)
- [Update policy](docs/UPDATE-POLICY.md)
- [Recovery](docs/RECOVERY.md)
- [Security](docs/SECURITY.md)
- [Roadmap](docs/ROADMAP.md)
- [Licensing](docs/LICENSES.md)

## Licensing
Original CorBian components covered by the CorBian Personal Use License 1.0
(CPUL-1.0) are available under a dual licensing model. CPUL-1.0 is
source-available, not OSI open source: it keeps CorBian open for private use
by individuals while protecting the value of the self-developed technology
for organizations and commercial use.

- **Personal Edition:** Free for private, non-commercial use by individuals.
- **Professional Edition:** Separate licensing required for commercial and
  organizational use of CPUL-covered components.

The original CorBian mailbox kernel module (`kernel/mailbox/`) and the kernel
patches and configuration are licensed under GPL-2.0-only for Linux kernel
compatibility. Debian, Linux and other third-party components retain their
respective original licenses. For detailed licensing information, see
[LICENSE](LICENSE), [NOTICE](NOTICE) and [docs/LICENSES.md](docs/LICENSES.md).
