# ARM64 minimal kernel + Debian 13 rootfs in QEMU - 2026-12-31 (pretest_not_board)

Host-only pretest, no board evidence.

- Kernel: Linux 7.3.10 built for arm64 from the local 7.3.10 tarball +
  stable overlay with a minimal config (allnoconfig + PRINTK, TTY,
  SERIAL_AMBA_PL011(_CONSOLE), BINFMT_ELF/SCRIPT, BLOCK, VIRTIO/VIRTIO_MMIO/
  VIRTIO_BLK, EXT4_FS, DEVTMPFS(_MOUNT), BLK_DEV_INITRD, RD_GZIP, ARM_GIC,
  ARM_PSCI_FW, OF) using aarch64-linux-gnu-gcc 14.2.0, Image 5,900,296 B.
- Initramfs: the Debian 13.8 arm64 rootfs from mmdebstrap (snapshot
  20261130T210532Z) packed as initramfs with an `/init` smoke script; a
  512 MiB ext4 rootfs image was attached as virtio-blk for a mount check.
- QEMU 10.0.13: `-M virt -cpu cortex-a53 -smp 1 -m 1024 -nographic -net none
  -kernel Image -initrd rootfs-arm64-initrd.cpio.gz -drive ... virtio-blk
  -append "console=ttyAMA0 rdinit=/init"`.
- Result (`qemu-min-image-smoke.log`): PSCI v1.1 detected, initramfs
  unpacked, `/init` ran, uname `7.3.10 ... aarch64`, Debian 13.8, ext4 rootfs
  image mounted read-only (`SH_OK=yes`), markers ARM64_TAG_START/ARM64_TAG_OK.
- Not covered: SG2000 Duo S DTB/boot chain (FIP, BL31, U-Boot), TPU, mailbox,
  AIC8800, real hardware.
