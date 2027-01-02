# corbian-8051 0.2.1 - APT package notes (riscv64 / arm64)

Debian package `corbian-8051` version `0.2.1` (component `main`, suite
`trixie`, signed multi-arch APT repository https://corbian.corcor.org/apt/)
of the clean-room Stage 1 SG2000 MCU51 (8051) controller for the Milk-V Duo S.
Separate architecture builds are published and live: `riscv64` and `arm64`.
Sources, firmware, module sources, docs and reproducible packaging metadata
live in this repository under `8051/` (`packaging/corbian-8051/`). The
package is a separate Stage 1 component and is not part of the OS image
releases `v0.4.0` or `v0.3.1-arm64`.

## Published package and installation

The package is live in APT `main` for both architectures; the repository is
signed with keyring fingerprint
`5ACB75AB65C257A0CBF7B8716DF9DA8B6C860E7F`.

| Architecture | File | Size (bytes) | SHA-256 |
|---|---|---:|---|
| riscv64 | `pool/main/c/corbian-8051/corbian-8051_0.2.1_riscv64.deb` | 309,296 | `a48ec5d69c5bed7bb54fa679fbb0adaa7d01df540ee92450b90d7099fbb016f9` |
| arm64 | `pool/main/c/corbian-8051/corbian-8051_0.2.1_arm64.deb` | 317,132 | `acbd6faa5063092809309a074406d34e5582ad55c4b78bcbdd127a5b58509d48` |

```sh
sudo apt-get update
sudo apt-get install corbian-8051
```

`Depends: kmod`; kernel image packages are only `Suggests` (they live in the
experimental APT component and are not pulled automatically). The live
package was verified on 2027-01-02: both architectures present in the `main`
package indexes, pool files downloadable, signed `InRelease` verified, and
isolated APT install tests passed for both `riscv64` and `arm64` (existing
packages preserved).

## Installed files

Common to both architectures:

- `/usr/bin/corbian-8051` - static userspace tool 0.2.1 (ABI 2).
- `/usr/share/corbian/8051/heartbeat-v2.bin` - test firmware (270 bytes,
  SHA-256 `9b60a340f6bae4c97d765dfd6a6e53e8ac5e8573bd63e7c4018a811b29469a83`),
  plus `heartbeat-v2.hex`, `heartbeat-v2.a51` (source listing) and
  `heartbeat-v2.manifest.json`.
- `/usr/share/doc/corbian-8051/` - `README.md`, this file, `NOTICE`,
  `PROVENANCE.md`, `8051-SPEC.md`, `8051-REGISTER-MAP.md`,
  `8051-TESTPLAN-COM13.md`, `CPUL-1.1.txt`, `GPL-2.0.txt`, `copyright`,
  `changelog.Debian.gz`, upstream `MANIFEST.sha256` and package
  `SHA256SUMS`.

Kernel modules (the module directory must match the kernel's `uname -r`):

| Architecture | Module path | vermagic |
|---|---|---|
| riscv64 | `/lib/modules/7.3.10-corevo-xtheadvector-exp/extra/corbian-8051.ko` | `7.3.10-corevo-xtheadvector-exp preempt mod_unload modversions riscv` |
| riscv64 | `/lib/modules/7.3.10-corevo/extra/corbian-8051.ko` | `7.3.10-corevo preempt mod_unload modversions riscv` |
| arm64 | `/lib/modules/7.3.10/extra/corbian-8051.ko` | `7.3.10 SMP preempt mod_unload aarch64` |

The ARM64 kernel image package ships its modules (and `modules.dep`) under
`/lib/modules/7.3.10/`, because the running ARM64 kernel reports
`uname -r` = `7.3.10`; the module is therefore installed there.

`postinst`/`postrm` only run `depmod -a <kver>` when the matching
`/lib/modules/<kver>` directory exists (with `depmod -b "$DPKG_ROOT"` when
`DPKG_ROOT` is set). Nothing is loaded automatically.

## Safety defaults and usage

The kernel module is **not autoloaded**: the package ships no
`modules-load.d`, `modprobe.d` or udev rule, and the module only provides
its own platform device alias. The module parameters are load-time only and
default to the safe read-only state:

- `allow_write=0`, `owner_confirmed=0` (sysfs attributes mode 0400).
- `/dev/corbian-8051` is created with mode `0600`, owner `root:root`.
- Read-only commands use driver ioctls only (no `/dev/mem`):
  `corbian-8051 info`, `probe`, `plan`, `inspect <file>`.
- `load`, `start`, `stop` require `--allow-write` and a module loaded with
  `allow_write=1 owner_confirmed=1`; this write path is an **unvalidated
  development feature** and stays locked by default.

Read-only load (after installing a matching kernel image package):

```sh
modprobe corbian-8051            # or: insmod /lib/modules/<kver>/extra/corbian-8051.ko
corbian-8051 info
corbian-8051 probe
```

Explicit development write path (only on a test board, with full
understanding of the risk; the RTC/MCU51 block is shared with the RTC):

```sh
modprobe corbian-8051 allow_write=1 owner_confirmed=1
corbian-8051 inspect /usr/share/corbian/8051/heartbeat-v2.bin
corbian-8051 load /usr/share/corbian/8051/heartbeat-v2.bin --allow-write
corbian-8051 start --allow-write --bootkey 0xC0B18051
corbian-8051 stop --allow-write
rmmod corbian_8051
```

Only the pinned `heartbeat-v2` hash is accepted by the driver whitelist.
The module refuses foreign owners, excludes RTC_CORE/RTC_INFO, CMDQU,
`0x03000248`, DDR and undocumented clock/power fields, and unloads safely.

## Validation status (2027-01-02)

- Host tests: 100 PASS / 0 FAIL (tool, firmware simulator incl. 32-bit
  carry/wrap states, module ELF/vermagic/license for both architectures).
- RISC-V board (Milk-V Duo S, v0.4.0 SD image,
  `7.3.10-corevo-xtheadvector-exp`): read-only probe PASS, write path
  PASS, 20/20 repeated load/start/stop rounds PASS with `heartbeat-v2`.
- ARM64 board (Milk-V Duo S, v0.3.1-arm64 SD image, kernel `7.3.10`):
  read-only probe PASS, write path PASS, 20/20 repeated load/start/stop
  rounds PASS with `heartbeat-v2`.
- APT publication (2027-01-02): `corbian-8051` 0.2.1 live in signed
  multi-arch `main` (`trixie`) for `riscv64` and `arm64`; isolated APT
  install tests passed for both architectures, existing packages preserved.
- Remaining limits: the full 32-bit counter wrap is covered by the host
  firmware simulator only; RTC alarm, SDIO and C906L mailbox regressions
  after 8051 use are still open; only the `heartbeat-v2` test firmware
  exists; 8051 support remains a separate development component and not a
  production feature.

The ARM64 package ships the board-tested aarch64 module and tool. The
RISC-V package ships the board-tested `7.3.10-corevo-xtheadvector-exp`
module/tool plus the separately built `7.3.10-corevo` module variant
(same source, stable-channel vermagic; host-tested ELF/vermagic, not
board-tested on the stable kernel).

## Reproducible build from repository source

`build-deb.sh` reads the repository `8051/` tree (`CORBIAN_8051_SRC`,
default: the parent directory of `packaging/`) and requires the built
tool/module artifacts in the standard build paths plus the tracked firmware,
docs and license files. All binary and firmware inputs are pinned by SHA-256
(risk of drift aborts the build). With `SOURCE_DATE_EPOCH=1798374600`
(`packaging/SOURCE_DATE_EPOCH`), `umask 022`, `LC_ALL=C`, `TZ=UTC`,
`dpkg-deb --root-owner-group -Zxz -z9` and normalized modes/timestamps the
build is deterministic; the live 0.2.1 debs were verified by a second build
producing byte-identical packages. Rebuilding from the current repository
tree after later documentation clarifications keeps binaries, modules,
firmware and package structure identical, while the embedded documentation
text is taken from the current tree.

## Licenses

- Userspace tool, firmware (including the `.a51` source), documentation,
  tests and packaging: `LicenseRef-CPUL-1.1` (CorBian Personal Use License
  1.1, source-available; full text in `CPUL-1.1.txt` / upstream
  `LICENSES/CPUL-1.1.txt`). This is not an open-source license.
- Kernel module (`corbian-8051.ko`, built from `kernel/corbian-8051.c`,
  `kernel/pinned_fw.h`, `kernel/Makefile`): `GPL-2.0-only` (SPDX; module
  `license=GPL`), required because it uses the GPL-only exported kernel
  symbol `syscon_regmap_lookup_by_compatible()`. Full text in
  `GPL-2.0.txt` / upstream `LICENSES/GPL-2.0.txt`.

See `NOTICE`, `PROVENANCE.md` and `copyright` for the clean-room statement
and the complete file-to-license mapping.

## Verifying installed payload checksums

`SHA256SUMS` lists the runtime payload files with paths relative to `/`:

```sh
cd / && sha256sum -c /usr/share/doc/corbian-8051/SHA256SUMS
```
