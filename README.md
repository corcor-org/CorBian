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
- Dual-core operation on Linux 7.3.10: C906 Linux and C906L RTOS run simultaneously, with CMDQU mailbox and TPU acceleration
- RISC-V 64-bit architecture
- Milk-V Duo S platform integration
- Dedicated kernel and device tree packages
- Signed APT repository
- Controlled system updates with pre-update backup (`corbian-update`) and
  restoration of the replaced stock boot files and modules
  (`corbian-stock-rollback`)
- Reproducible builds for the base packages (keyring, repository
  configuration, hardware detection)

Update scope is limited: `corbian-update` verifies the repository signature,
creates a pre-update backup and runs the package upgrade, but it does not yet
perform an automatic health check or rollback on failure. Those steps are
planned (Phase 3). `corbian-stock-rollback` restores the stock kernel image and
base device tree from a backup; it does not restore a previously installed
CorBian kernel. Bootloader/FIP, boot configuration and initramfs are not
managed by CorBian packages yet; see `docs/ROADMAP.md`.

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
  on the Milk-V Duo S (packages `1.0.0~exp2`).
- C906L RTOS and CMDQU mailbox: verified (1000/1000 round trips, 0 errors,
  avg 51.5 us on the final 2026-12-28 test-channel run).
- TPU (`cv181x_tpu`): custom-adapted mainline port with dma-buf/CMA buffers
  instead of ION, `dma_sync_sgtable_*()` cache sync and extended
  `CVITPU_GET_DMABUF_PADDR`/`CVITPU_RELEASE_DMABUF` ioctls; userspace
  `ion_shim.so` and hybrid on-board LLM components (`llama-server-hybrid`,
  `tile-int8.so`). Verified with the vendor `model_runner` on a small BF16
  GEMM cvimodel (0.482 ms/run on the final test-channel run).
- WLAN (AIC8800): verified (interface active, SSH over WLAN); Bluetooth not
  separately tested.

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
