# corbian-8051 packaging (APT 0.2.1)

Reproducible Debian packaging for the clean-room Stage 1 SG2000 MCU51
(8051) controller, version 0.2.1, for `riscv64` and `arm64`.

`corbian-8051` 0.2.1 is live in the signed multi-arch CorBian APT repository
(https://corbian.corcor.org/apt/, suite `trixie`, component `main`):

- `riscv64`: `pool/main/c/corbian-8051/corbian-8051_0.2.1_riscv64.deb`,
  309,296 B, SHA-256
  `a48ec5d69c5bed7bb54fa679fbb0adaa7d01df540ee92450b90d7099fbb016f9`
- `arm64`: `pool/main/c/corbian-8051/corbian-8051_0.2.1_arm64.deb`,
  317,132 B, SHA-256
  `acbd6faa5063092809309a074406d34e5582ad55c4b78bcbdd127a5b58509d48`

Install with `sudo apt-get update && sudo apt-get install corbian-8051`
(`Depends: kmod`; kernel image packages are only suggested because they live
in the `experimental` component).

- `build-deb.sh` builds `corbian-8051_0.2.1_riscv64.deb` and
  `corbian-8051_0.2.1_arm64.deb` into
  `$CORBIAN_POOL_DIR/main/c/corbian-8051/` (default `<repo>/apt/pool`).
- Inputs come from the repository `8051/` tree (`$CORBIAN_8051_SRC`,
  default: the parent `8051/` directory of `packaging/`):
  - `userspace/corbian-8051/build/corbian-8051` (aarch64 tool),
    `userspace/corbian-8051/build/riscv64/corbian-8051` (riscv64 tool);
  - `build/mod-arm64/corbian-8051.ko`,
    `build/mod-riscv64/corbian-8051.ko`,
    `build/mod-riscv64-stable/corbian-8051.ko`;
  - `firmware/heartbeat-v2.{bin,hex,a51,manifest.json}`;
  - `docs/*`, `LICENSES/*`, `README.md`, `NOTICE`, `PROVENANCE.md`,
    `stage/MANIFEST.sha256`.
  These built binaries/modules are build artifacts (not tracked in git); see
  `../README.md` and `../kernel/README.md` for the build commands.
- Binary and firmware SHA-256 values are pinned in `build-deb.sh`; a
  mismatch aborts the build. The pins are the board-tested Round-2 artifacts.
- Reproducibility: `SOURCE_DATE_EPOCH` (default
  `packaging/SOURCE_DATE_EPOCH`, else 1798374600), `umask 022`,
  `LC_ALL=C`, `TZ=UTC`, `dpkg-deb --root-owner-group -Zxz -z9`,
  normalized 0755/0644 modes and timestamps.
- `debian/control.{riscv64,arm64}`: `Depends: kmod`, no kernel package
  dependency (kernel images are in the experimental component and are
  only suggested); module paths match each kernel's `uname -r`.
- `debian/postinst`/`postrm`: `depmod` refresh only when
  `/lib/modules/<kver>` exists; no autoload, no modprobe/udev config.
- Safe defaults: module `allow_write=0 owner_confirmed=0`, `/dev/corbian-8051`
  mode 0600, write path locked unless explicitly enabled at module load.
- Licenses: tool/firmware/docs/packaging `LicenseRef-CPUL-1.1`; kernel module
  `GPL-2.0-only` (truthful `copyright` and full license texts shipped).
- `PACKAGING.md` is installed as `/usr/share/doc/corbian-8051/PACKAGING.md`.

Build example from the repository root:

```sh
make -C 8051/userspace/corbian-8051 arm64 riscv64
# build kernel modules into 8051/build/mod-{arm64,riscv64,riscv64-stable}
# (see 8051/README.md and 8051/kernel/README.md)
bash 8051/packaging/corbian-8051/build-deb.sh          # both architectures
bash 8051/packaging/corbian-8051/build-deb.sh riscv64  # or one architecture
```

The live 0.2.1 packages were built with `SOURCE_DATE_EPOCH=1798374600` from
the same pinned binaries, firmware and module sources and verified by
rebuilding byte-identically; isolated APT install tests passed for both
architectures.
