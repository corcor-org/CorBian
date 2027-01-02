# ARM64 build assets (not tracked in git)

The ARM64 full-install scripts expect binary build inputs under this
directory. They are intentionally not committed to the repository (binary
blobs, vendor firmware, size and license review); supply them from the
private ARM64 lab or rebuild them from the pinned sources before running the
pipeline.

Expected layout:

```text
assets/
  fip/
    fip-arm64-sd-hybrid-handoff-ca53-v2.bin     sha256 35c0d9786232bc2f46a83cab5a1b8ae6f02dddfa6821476195276f1d830903b8
    fip-arm64-emmc-hybrid-handoff-ca53-v2.bin   sha256 fcf7967721e412b0e4167f80e55f4403f69a40c96e8ac7e443f466b50f3bb237
  camera/
    sg2000-milkv-duo-s-arm64-cam-c906l.dtb      sha256 7843c8ee175dfbbfde6d29bd77166137e50eab0807bac81158ba361861dd7281
    corbian-c906l-arm64.dtbo
    corbian-camera-load.sh
    bin/cam_diag
    bin/cam_capture
    bin/corbian-camera
    mods/ (13 camera kernel modules, 7.3.10 aarch64)
  mailbox/
    corbian_cmdqu_diag.ko
    corbian_cmdqu_handoff.ko
    cvitek_rtos_cmdqu-original.ko
    cvitek_rtos_cmdqu-cpu1.ko
    apply-fip-handoff-v2.sh
  aic8800/
    mods/ (14 AIC8800 kernel modules)
    firmware/aic8800/SDIO/aic8800D80/ (15 firmware files)
```

The build scripts verify the listed hashes fail-closed. No secrets, private
keys or root-password files belong in this directory.
