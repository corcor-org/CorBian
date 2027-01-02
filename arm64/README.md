# ARM64 branch content (Milk-V Duo S / SG2000)

This directory collects ARM64-specific sources that are kept separate from
the RISC-V `main` branch. See [../docs/ARM64-STATUS-20270102.md](../docs/ARM64-STATUS-20270102.md)
for status, board test results, licensing and open items.

- `install/`: full-install rootfs/media pipeline, ARM64 APT repo script,
  boot sources, keyring/SOURCE_DATE_EPOCH and image license notes.
- `camera/`: ARM64 camera tools and patches (see `camera/tools/` and
  `../kernel/patches/camera/arm64/`).

SD/eMMC installer images/ZIPs and raw media are not published in this branch.
