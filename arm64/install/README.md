# CorBian 0.3.1 ARM64 full-install pipeline (Milk-V Duo S)

Status: **source pipeline, private ARM64 lab build; not a public installer
release**. This directory contains the ARM64-only full-install pipeline for
Milk-V Duo S (SG2000, Cortex-A53, Linux 7.3.10). It is kept on the `arm64`
branch so ARM64 work is not mixed with the RISC-V `main` branch.

SD and eMMC installer media built from these scripts (`CorBian-DuoS-arm64-*.img*`,
`*.zip`, raw media) are **not** published in this repository or in any release.
Do not upload or link those media assets without explicit owner approval.

## Layout

| Path | Purpose |
| --- | --- |
| `build-arm64-rootfs.sh` | Build a Debian 13 (trixie) arm64 rootfs with mmdebstrap (`--arch=arm64 --mode=unshare`) from snapshot `20261130T210532Z`, the signed ARM64 CorBian APT repo and ARM64 packages |
| `arm64-customize.sh` | Customize hook: kernel/DTB, camera, mailbox-v2 FIP, AIC8800, TPU runtime, branding, systemd, SSH, expired-root provisioning, fail-closed checks |
| `build-arm64-media.sh` | Build FAT16 boot + ext4 rootfs + SD/eMMC media, manifest and SHA256SUMS |
| `validate-arm64.sh` | Host-side dry-run validation: checksums, signed repo, FAT/ext4 contents, offline apt, optional QEMU boot |
| `run-rootfs-build.sh` | Convenience wrapper that prepares `TMPDIR` and runs `build-arm64-rootfs.sh` |
| `apt/build-repo.sh` | Build the signed ARM64 APT repository from `apt/pool` (`ARCH=arm64`, architecture/package checks) |
| `boot/` | `boot.cmd`, `corbian.env.template`, `initramfs-init` (source files; `boot.scr` and uInitrd are generated at build time) |
| `packaging/` | `SOURCE_DATE_EPOCH`, ARM64 image license summary, CorBian archive keyring (fingerprint `5ACB75AB65C257A0CBF7B8716DF9DA8B6C860E7F`) |
| `assets/` | Placeholder for binary build inputs; see `assets/README.md` |

## Licensing

- CorBian-original scripts and packaging here are CPUL-1.1
  (`SPDX-License-Identifier: LicenseRef-CPUL-1.1`).
- Kernel, kernel modules and the TPU runtime/tools are GPL-2.0; see the
  project `LICENSES/` directory and `packaging/arm64-image-licenses.md`.
- AIC8800 firmware and other vendor components keep their own terms.
- No secrets, passphrases or private keys are stored in this directory.

## Build (host, no board required)

Prerequisites: Debian 13 host with mmdebstrap, fakeroot, dosfstools, mtools,
e2fsprogs, gzip, xz, zip, U-Boot `mkimage`, aarch64 cross tools for optional
checks, and the signed ARM64 package pool under `apt/pool` (main: 7 packages,
experimental: 3 packages). Binary build inputs (kernel Image, camera DTB and
modules, FIP, camera binaries) must be staged under `assets/` as documented
in `assets/README.md`.

1. Build the signed ARM64 APT repository (signing key stays outside the repo):

```sh
cd arm64/install
CORBIAN_ARCH=arm64 CORBIAN_REPO_DIR=$PWD/repo bash apt/build-repo.sh
```

2. Build the rootfs. For a real board image provide an initial root-password
file (mode 600) and optional SSH key; for a dry/QEMU test only, set
`CORBIAN_ALLOW_LOCKED_ROOT=1`:

```sh
CORBIAN_ROOT_PASSWORD_FILE=/path/root-pw \
CORBIAN_SSH_AUTHORIZED_KEY_FILE=/path/id.pub \
./run-rootfs-build.sh --out out/rootfs.tar.gz
```

If the host mmdebstrap hits the apt 3.0 `/bin/sh` multi-digit fd hook issue,
point `CORBIAN_MMDEBSTRAP_BIN` to a patched mmdebstrap executable.

3. Build media (SD/eMMC outputs stay local and are not published):

```sh
./build-arm64-media.sh --rootfs out/rootfs.tar.gz --out-dir out
```

4. Optional host validation:

```sh
./validate-arm64.sh out
```

The build fails closed when the root login is not provisioned (unless the
test flag is set), a required file/package is missing, RISC-V-only packages
(`corbian-firmware-fip`, `corbian-hw-detect`) are present, or hashes of the
camera DTB, v2 FIP, C906L mailbox module or TPU artifacts differ.

## Board test status (2027-01-02)

- C906L CMDQU mailbox v2 (ca53 handoff FIP sha256
  `35c0d9786232bc2f46a83cab5a1b8ae6f02dddfa6821476195276f1d830903b8`):
  board PASS, `n=1000 ok=1000 bad=0 err=0 avg=13.4us min=12.5us max=101.0us`.
- Camera (OV5647 + SG2000 CSI2/ISP, DTB sha256
  `7843c8ee175dfbbfde6d29bd77166137e50eab0807bac81158ba361861dd7281`):
  board PASS, RAW 640x480 SGBRG12P frames captured; see camera evidence.
- AIC8800: 14 modules and firmware staged; board loads modules, detects SDIO,
  loads firmware and creates `wlan0`/`hci0`. WLAN association/DHCP and BLE
  pairing remain open.
- TPU userspace runtime (GPL-2.0): board PASS for runtime health, INT8 GEMM
  16/32/64, benchmark and cvimodel inference; see `evidence/2027-01-02-arm64-tpu/`.
- Full-install rootfs/media: pipeline and host/QEMU validation only; rootfs
  build was run privately (sha256 of the run-4 test rootfs
  `2d0bd312db12900ddd8b4992a28ff360221e218c688ce95b36c85d12605ac866`).
  A final board boot of the full-install image and public ARM64 APT publication
  remain open owner decisions.
