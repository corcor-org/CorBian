# CorBian - Installation

CorBian is built on Debian 13 (trixie). Installation is performed on a
Milk-V Duo S running Debian Trixie (riscv64).

## Add the CorBian APT repository
1. Install the CorBian archive keyring package (`corbian-keyring`) or place
   the public key at `/usr/share/keyrings/corbian-archive-keyring.gpg`.
2. Install `corbian-repo`, which configures
   `/etc/apt/sources.list.d/corbian.sources` and APT pin preferences.
3. Keep the Debian Trixie source active; CorBian packages depend on Debian
   packages.

Repository URL: `https://corbian.corcor.org/apt/`

The repository has two components: `main` (stable base packages) and
`experimental` (opt-in kernel and device tree packages: both kernel
channels as opt-in packages).
The `corbian-repo` package pins `experimental` with Pin-Priority -10, so
`apt-get upgrade` installs and upgrades stable packages only; experimental
packages are never selected automatically, not even as dependencies.

To install an experimental package, select the exact version explicitly:

```
apt-cache madison corbian-linux-image-7.3.10-corevo-xtheadvector-exp
apt-get install corbian-linux-image-7.3.10-corevo-xtheadvector-exp=<version> \
  corbian-linux-dtb-7.3.10-corevo-xtheadvector-exp=<version>
```

Experimental packages are not upgraded by `apt-get upgrade`; a newer version
is installed explicitly in the same way.

## Update
```
apt update
corbian-update check
corbian-update upgrade
```

For read-only system diagnostics use `corbian-doctor` (human output or
`corbian-doctor --json`); it checks boot set, APT/pin/snapshot, CMDQU, TPU,
WLAN, memory/CMA, space and temperature without opening watchdog devices.

`corbian-update upgrade` creates a pre-update backup before installing CorBian
package updates, runs configurable post-upgrade health checks and automatically
restores the backup files if a check fails (exit code 3). See
`docs/UPDATE-POLICY.md`, `docs/RECOVERY.md` and `/etc/corbian/health-check.conf`.

## Kernel and device tree packages
Only CorBian kernel and device tree packages are used. The packages currently
provide the kernel image (with kernel modules, System.map and config) and the
base device tree, and keep backups of replaced stock files. Bootloader/FIP
flashing and automatic boot configuration/initramfs generation are not
managed by CorBian. `corbian-boot-config` in `corbian-repo` 0.1.7 (local
build, not yet in public APT, which currently lists 0.1.2) provides `/boot`
inventory, SHA256 backup/verify and safe restore for boot configuration,
initramfs, kernel/DTB and FIP files (board-tested 2026-12-28,
`evidence/2026-12-28-boot-chain/`); see `docs/RECOVERY.md` and
`docs/ROADMAP.md`.

The stable-channel kernel/device tree packages
(`corbian-linux-image/dtb-7.3.10-corevo`, version `1.0.0`) are built,
host-validated and board-validated (2026-12-28; `PASS=38 FAIL=0 SKIP=1`,
`evidence/2026-12-28-stable-board-validation/`). They remain available as
opt-in packages in the `experimental` component; no promotion to `main` was
performed. The experimental XTheadVector test-channel packages
(`corbian-linux-image/dtb-7.3.10-corevo-xtheadvector-exp`, version
`1.0.0~exp2`) are available in `experimental`, are verified on the target
board and remain the primary CorBian feature (`docs/HARDWARE-MATRIX.md`).

## Hardware detection and kernel channel selection
`corbian-hw-detect` performs read-only hardware profile detection. It inspects
device tree `model`/`compatible`, all CPU nodes (`compatible`,
`riscv,isa-extensions`), `/proc/cpuinfo` and an optional `riscv_hwprobe`
helper. Only a complete match for the Milk-V Duo S (Sophgo SG2000, T-Head C906
on every CPU node) yields the profile `milkv-duos-sg2000-c906`; all other or
incomplete data yields `unsupported` (fail-closed).

```
corbian-hw-detect              # human-readable output
corbian-hw-detect --json       # machine-readable output
corbian-hw-detect --format profile
```

Exit codes: `0` supported profile, `1` unsupported or incomplete data, `2`
usage error. `--root PATH` (or `CORBIAN_DETECT_ROOT`) reads data below an
alternate root for inspection or testing.

`corbian-kernel-select` chooses the kernel channel and packages:

```
corbian-kernel-select
corbian-kernel-select --json
```

- **Default (conservative):** kernel `7.3.10-corevo` with matching device tree,
  without the experimental erratum exemption. The packages are built,
  host-validated and board-validated and remain opt-in in `experimental`.
- **Experimental:** `corbian-linux-image-7.3.10-corevo-xtheadvector-exp` and
  `corbian-linux-dtb-7.3.10-corevo-xtheadvector-exp` are selected only if the
  profile `milkv-duos-sg2000-c906` is confirmed **and** the experimental
  channel is explicitly enabled via `CORBIAN_EXPERIMENTAL_KERNEL=1` or
  `experimental_kernel=1` in `/etc/corbian/kernel-select.conf`.
- Unknown, missing or unsupported hardware data always selects the
  conservative channel; the experimental device tree is never selected
  otherwise.
- Note: the conservative default selects the stable `7.3.10-corevo`
  packages. While they are in the `experimental` component (opt-in), install
  them by explicit version. The experimental XTheadVector packages are
  available and hardware-verified on the Milk-V Duo S.

## Experimental components
Components marked experimental in `docs/HARDWARE-MATRIX.md` (such as the
XTheadVector kernel channel) are opt-in and not part of the stable feature
set. Two independent opt-ins apply: `corbian-kernel-select` only selects the
experimental channel for the confirmed hardware profile with explicit opt-in,
and the APT repository keeps experimental packages in a pinned component that
is installed only by explicit version selection. XTheadVector is verified on
the Milk-V Duo S in the experimental channel; it is not a stable default.
