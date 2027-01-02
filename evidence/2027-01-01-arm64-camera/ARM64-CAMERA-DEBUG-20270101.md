# ARM64 camera troubleshooting and fix (Milk-V Duo S / SG2000, kernel 7.3.10) - 2027-01-01

Working state of the camera subagent. **No board access, COM13 untouched, no board scripts started.** All changes were analyzed statically on the build server and built as cross-builds.

## 1. Summary

- **Confirmed root cause for the `poll()` timeout without a dmesg error:** In the ARM64 DTS (`arch/arm64/boot/dts/sophgo/sg2000.dtsi`) `isp@a000000` had `interrupts = <GIC_SPI 24 ...>`. That is the RISC-V PLIC number from `SOC_PERIPHERAL_IRQ(8)` (there `nr + 16 = 24`), not the ARM64 GIC-SPI number. On ARM64 `SOC_PERIPHERAL_IRQ(nr)` is directly `GIC_SPI(nr)`, i.e. **GIC_SPI 8**.
- **Proven by the known-working reference driver:** `camera-alt-src/sg200x-camera-dkms` (README: tested on Milk-V Duo S under Linux 7.2 on RISC-V **and** Cortex-A53 with OV5647 on J2) uses `SOC_PERIPHERAL_IRQ(8)` in the ARM64 overlay with `#define SOC_PERIPHERAL_IRQ(nr) GIC_SPI (nr)` -> **GIC_SPI 8**. The other ARM64 DTS nodes (e.g. UART0 with peripheral IRQ 28 -> `GIC_SPI 28`) also confirm that ARM64 does not add 16.
- **Consequence:** the ISP IRQ (`FE_DONE`/DMA/frame start) never fired. `STREAMON` went through because sensor/CSI/ISP configuration and media-link validation succeeded; afterwards no vb2 buffer completed and `poll()` hit the 5 s timeout. The absence of a dmesg error matches this exactly.
- **Additionally fixed (latent bring-up gaps in the new driver):** Compared with the `cv1800-vi`/`cv1800-csi2` driver tested on Duo S/OV5647, several hardware initializations were missing (details in section 2). These are very likely blocking as well or required for a stable first frame, and were included in the patches.
- **`cam_capture` itself was not the main cause:** the media links are created automatically by the driver as `ENABLED | IMMUTABLE`; a `media-ctl` link setup is not required. The fact that `STREAMON` and pipeline-link validation passed suggests the graph and formats (640x480, SGBRG10_1X10 -> SGBRG12P `pGCC`) were correct. The tool did provide too little diagnostics and had only a 5 s timeout; `cam_diag` was rebuilt with topology/link/subdev/control dump, optional link enable, test pattern, longer timeout, multiple frames, RAW save and frame statistics.

## 2. Findings from the code analysis

### 2.1 Confirmed IRQ bug (ARM64 DTS)
- Before: `isp@a000000 { interrupts = <GIC_SPI 24 IRQ_TYPE_LEVEL_HIGH>; }`
- RISC-V: `interrupts = <SOC_PERIPHERAL_IRQ(8) ...>` with `#define SOC_PERIPHERAL_IRQ(nr) ((nr) + 16)` -> PLIC 24.
- ARM64: `#define SOC_PERIPHERAL_IRQ(nr) GIC_SPI (nr)` -> the correct value is `GIC_SPI 8`.
- Fix in `arch/arm64/boot/dts/sophgo/sg2000.dtsi` to `GIC_SPI 8`.

### 2.2 CSI2/D-PHY gaps (from comparison with the tested `cv1800-csi2.c`/overlay)
The new `sophgo-sg2000-csi2` driver configured only MAC registers and part of the D-PHY. On the Duo S J2 path (lanes 3/4 data, lane 5 clock, 1C4D) the following was missing:
- **MIPI RX pad bias:** pads come up with pull-downs; for the lanes in use the pull-up/pull-down must be cleared in `0x03001c30` (pad bank, shared with pinctrl). DTS resource `pad` + `devm_ioremap` (without claiming the region) added.
- **CSI MAC clock:** configure `VIP_SYS_CLK_CTRL1[1c]` source `VIP_SYS_2`, divider `VIP_SYS_DIV_CSI_MAC0[38]` to 400 MHz (formula `src*(ratio+1)/32`, as in the tested driver).
- **PHY/PHY-APB resets 70/71:** added to the CSI node as resets; runtime PM assert/deassert cycles them.
- **D-PHY top configuration:** sampling on falling edge (`PHY_TOP_DESKEW_CTRL` bits 5:0), deskew codes/force bits (clock = 0x00, data on the clock port = 0x03), park unused logical data lanes on free physical lanes, set/clear PNSWAP bits of all lanes cleanly, lane enable only after PHY power-on.
- Without these points the CSI receiver cannot deliver valid HS frames despite a successful `STREAMON`.

### 2.3 ISP/front-end gaps (from comparison with the tested `cv1800-vi-core.c`)
- **`VIP_SYS` preparation missing:** `RESERVE[04]` AXI-ISP-TOP clock enable, `AXI_SW[10]` routing `SC_TOP|ISP_RAW`, reset pulse `RESETS` bits 1/17 (`ISP_TOP`, `ISP_TOP_APB`), then the `ISP_TOP_SW_RST` sequence (AXI, ALL, AXI, 0). The DTS got `sophgo,vip-syscon = <&vip_sys>`; the driver uses it optionally (fallback with warning on an old DTB).
- **CSIBDG start:** bit 31 `CSI_UP_REG` was never set. The tested driver enables the bridge only with `BDG_CSI_UP_REG | BDG_CSI_ENABLE`. Now set in `sg2000_csibdg_enable()` and handled cleanly in config/stop.
- **`TOP_SW_CTRL_0/1`:** shadow/PQ update bits for FE0/FE1 are set after DMA/FE/bridge configuration and optional rearm immediately before bridge enable (bit16+id*4 and bit0+id*4 respectively), matching `CTRL_MODE_SEL0/1` and in the same order as in the tested driver.
- **FE registers:** `FE_CTRL` (Bayer type from MBus code) and `FE_FRAME_SIZE` (w-1/h-1) are now written.
- **Order:** the front end/bridge is now started **before** `v4l2_subdev_enable_streams()` (CSI2 + sensor), so the bridge is up before the sensor sends frames.
- **First short frame:** the tested driver lets one sensor frame pass before arming `FE_FRAME_VLD` by default (`skip_frames=1`), because a front end armed on the first short frame never completes. Adopted: `FE_FRAME_VLD` is only set on the first bridge `VS_INT` (`CSIBDG_INT_STATUS0` bit 1); `module_param(skip_frames, 0644)` allows debugging with 0 (`/sys/module/sophgo_sg2000_isp/parameters/skip_frames`).
- **IRQ dispatch:** `sg2000_isp_capture_irq()` now also reads the bridge status (VS_INT) on frame-start/bridge IRQs, returns `bool handled`, and the top IRQ evaluates the bridge status bits as well so the VS IRQ for arming is not lost. Frame/DMA errors continue to be logged/flagged.

### 2.4 What was not the cause / what was not changed
- **Media links/subdevs:** `ov5647` -> `sg2000-csi2-0` -> `sg2000-capture-0` are connected automatically via `v4l2_create_fwnode_links_to_pad(..., ENABLED|IMMUTABLE)`. No `media-ctl` link setup is needed. The ISP does not expose its own subdev node; the video nodes `/dev/video0/1` are attached directly as entities in the media graph.
- **Sensor/power path:** `ov5647` is detected on `2-0036`; `pwdn-gpios` (`porta 4`, ACTIVE_LOW) physically drives the module supply high (on); dummy regulators suffice for probe. The I2C streaming path (MCLK/CAM1, sensor registers) was left unchanged.
- **Format mapping:** the sensor outputs SGBRG10_1X10 by default (OV5647 driver reports GBRG/`SGBRG10`); CSI2 and video0 must carry the same code; video0 accepts `V4L2_PIX_FMT_SGBRG12P` = `0x43434770` (`pGCC`), 640x480, bpl 960, sizeimage 460800. That was correct in the old `cam_capture`.
- No changes to website, APT, eMMC images, C906L overlay, mailbox or public pushes. The existing C906L overlay merge logic was kept.

## 3. Built fixes and artifacts

Everything under `<workspace>/fix-20270101/`.

### 3.1 Patches / sources
- `patches/0001-arm64-dts-sg2000-isp-irq-and-csi2-resources.patch`
  - `arch/arm64/boot/dts/sophgo/sg2000.dtsi`: ISP IRQ `GIC_SPI 8`; ISP clock list like the tested VI driver (sys0..3, axi, cfg, top, be, raw, mac0) incl. `sophgo,vip-syscon`; CSI2 additionally `pad` resource `0x03001c30 0x30` and resets 70/71 (`phy`, `phy-apb`).
  - sha256 `7f74c6a4056ee8ea3604db8a513bce636c39c278f5c2f6896b9e212a9d7444be`
- `patches/0002-media-sophgo-sg2000-hardware-bringup-fixes.patch`
  - `drivers/media/platform/sophgo/sg2000/csi2/{sg2000-csi2.c,sg2000-csi2.h,sg2000-csi2-regs.h,sg2000-dphy.c}`
  - `drivers/media/platform/sophgo/sg2000/isp/{sg2000-isp-common.h,sg2000-isp-regs.h,sg2000-isp-dev.c,sg2000-isp-fe.c,sg2000-isp-capture.c}`
  - sha256 `a0d0f689f4107153cc453cf9974e02df8ece818f864f0bd3611d896f5ff4c6e7`
- Unchanged original copies of the reference files: `orig/`; patched copies: `patched/`.
- Build commands: `build/build-commands.sh` (sha256 `bfe2477993c23d4493a87538ea86260a94f27627455676c75b1aee70139b12f8`).

### 3.2 Build results
- Modules:
  - `stage/mods/sophgo-sg2000-csi2.ko` (26456 B) sha256 `6a68e0c9dea9df1778b393bfe1a9dcd8f5391d384f5bedea021c0a367fc93138`
  - `stage/mods/sophgo-sg2000-isp.ko` (36872 B) sha256 `64df97cc31b2c61bc871905ec92f0c8604878e83d90ecc2c835ab2d545173d2a`
  - both vermagic `7.3.10 SMP preempt mod_unload aarch64`, with debug strip; unstripped in `stage/mods-unstripped/`.
- New base DTB: `<workspace>/kbuild/arch/arm64/boot/dts/sophgo/sg2000-milkv-duo-s.dtb` (25558 B) sha256 `216eec184f380ac7315ccd0c910838f20be8200374c00c96e5c34b9118f0c145`.
- Final camera+C906L DTB (base + existing `stage/corbian-c906l-arm64.dtbo` via `fdtoverlay`): `stage/sg2000-milkv-duo-s-arm64-cam-c906l.dtb` (25766 B) sha256 `7843c8ee175dfbbfde6d29bd77166137e50eab0807bac81158ba361861dd7281`.
  - Still contains `rtos_cmdqu`/mailbox, `region@9fe00000`, `c906l-rproc`; ISP `interrupts=<0x00 0x08 0x04>`; CSI `reg-names="mac0","mac1","dphy","pad"`; resets `6, 99, 70, 71`.
- `cam_diag` (static AArch64, stripped 692416 B): `stage/bin/cam_diag` sha256 `ea006564b9d450c803529eb9607bbefea7292f0fdc7e730fbf3df83b9eda3b5b`; source `tools/cam_diag.c`.
  - Functions: media topology (entities/pads/links, optional `--fix-links`), scan/dump of all `/dev/video*` and `/dev/v4l-subdev*` (formats, MBus codes, controls), sensor/CSI format setup, `--pattern N` (V4L2_CID_TEST_PATTERN), capture with `--timeout`, `--frames`, RAW save, frame statistics (min/max/mean/nonzero/zero/ff/distinct/first16).
- Build logs: `build/build-modules.log`, `build/build-dtbs.log`, `build/build-cam_diag.log` (RC 0, no warnings).
- Test packages:
  - Full: `stage/cam-fix-arm64-20270101.tgz` (817299 B) sha256 `05ff62ccc659cc5b9dd246aba3189fd8217c7c2009ea208436a0474bf4781582` (13 modules, `cam_diag`, `cam_capture`, final DTB, dtbo, scripts, `cam-manifest.sha256`)
  - Lean (only the 2 changed modules + `cam_diag` + scripts; unchanged modules from `/opt/cam-test/cam/mods`): `stage/cam-fix-arm64-lean-20270101.tgz` (316474 B) sha256 `1d4213861a5dda49fc3faa298c3accf9b5528d4a28361c57f87fb6b8f2a6bb64`

## 4. Board test sequence for the main agent (after the mailbox test)

> Note: The subagent touched neither COM13 nor the board. `cam-fix-arm64-20270101.tgz` must be fetched from the build server to the host workstation and uploaded with the existing COM13 upload helper. Because `/tmp` is tmpfs, keep the package persistent before the reboot (e.g. `/opt/cam-test/fix`) or upload it again after the reboot. The DTB update is a replacement of the boot DTB as with the previous camera DTB, not a flash.

### 4.1 Upload and DTB installation
1. Place the package on the host workstation and verify: sha256 must be `05ff62ccc659cc5b9dd246aba3189fd8217c7c2009ea208436a0474bf4781582`.
2. Upload with the existing helper, e.g.:
   `python <tools>/arm64_uart_upload_verified.py <local_path>/cam-fix-arm64-20270101.tgz /tmp/cam-fix-arm64-20270101.tgz`
   Expectation: `FINAL_SHA_OK`.
3. On the board (shell/`arm64_shell_cmd.py` or COM13):
   ```sh
   rm -rf /opt/cam-test/fix && mkdir -p /opt/cam-test/fix
   tar -xzf /tmp/cam-fix-arm64-20270101.tgz -C /opt/cam-test/fix
   (cd /opt/cam-test/fix && sha256sum -c cam-manifest.sha256)   # all OK
   mountpoint -q /boot || mount /dev/mmcblk0p1 /boot
   cp -p /boot/dtb/sophgo/sg2000-milkv-duo-s.dtb /boot/dtb/sophgo/sg2000-milkv-duo-s.dtb.pre-fix-20270101
   cp /opt/cam-test/fix/cam/sg2000-milkv-duo-s-arm64-cam-c906l.dtb /boot/dtb/sophgo/sg2000-milkv-duo-s.dtb
   sync
   sha256sum /boot/dtb/sophgo/sg2000-milkv-duo-s.dtb   # must be 7843c8ee175dfbbfde6d29bd77166137e50eab0807bac81158ba361861dd7281
   reboot
   ```
4. After reboot (all camera modules are not autostart, so load them fresh):
   ```sh
   /opt/cam-test/fix/cam/run-cam-fix.sh
   ```
   Expectation: 13x `modload` without `LOAD_FAIL`; `/dev/media0`, `/dev/video0/1`, `/dev/v4l-subdev*`; `cam_diag --diag` shows the media topology with `ov5647` -> `sg2000-csi2-0` -> `sg2000-capture-0` and both links `ENABLED IMMUTABLE`; sensor/CSI format `SGBRG10_1X10 640x480`; video0 `G_FMT pGCC 640x480 bpl=960 size=460800`.

### 4.2 Isolation capture with sensor test pattern
```sh
/opt/cam-test/fix/cam/bin/cam_diag --pattern 1 --timeout 15000 --frames 2 /tmp/cam_pattern.raw
```
Expectation:
- `STREAMON ok`
- at least one `DQBUF[..] index=.. bytesused=460800 sequence=..` (the first buffer may be `flags=0x...`/ERROR because of the skipped short start frame; what matters is a DQBUF with 460800 bytes)
- `STATS bytes=460800 ... nonzero > 0 ...`
- `FRAME_WRITTEN /tmp/cam_pattern.raw 460800 bytes`
- `STREAMOFF ok`

### 4.3 Live image capture
```sh
/opt/cam-test/fix/cam/bin/cam_diag --pattern 0 --timeout 15000 --frames 2 /tmp/cam_frame_fix.raw
sha256sum /tmp/cam_frame_fix.raw
```
(or `/opt/cam-test/fix/cam/run-cam-capture.sh /tmp/cam_frame_fix.raw`)
Expectation: DQBUF + statistics with variance > 0 + `FRAME_WRITTEN ... 460800 bytes`.

### 4.4 Cross-check / failure case
- `dmesg | tail -120` after the run: **no** `ISP_TOP DMA error`, no `bridge still busy`, no `DMA termination not proven`.
- `/proc/interrupts | grep -i 'a000000\\|isp'` should show an incremented IRQ line for `a000000.isp` after the stream (compare before/after; on ARM64 GIC SPI 8 = INTID 56).
- If timeouts persist:
  1. Save the complete `cam_diag --diag` output and `dmesg` (in particular the IRQ line, module probe messages, `missing sophgo,vip-syscon`).
  2. Repeat the test-pattern run with `--pattern 1`; note the output of `DQBUF`/`POLL timeout` and `/proc/interrupts`.
  3. Optionally test `skip_frames` the other way: `echo 0 > /sys/module/sophgo_sg2000_isp/parameters/skip_frames` before another capture (the module parameter takes effect at stream start). If a previous run quarantined the channel due to `DMA termination not proven`: unload the modules in reverse order (`rmmod sophgo-sg2000-isp sophgo-sg2000-csi2 ov5647 ...`) and reload; do not skip a board reboot if unloading hangs.
  4. If module probe fails due to the missing `sophgo,vip-syscon`: was the new DTB really booted? `od -An -tx1 /proc/device-tree/soc/isp@a000000/interrupts` must show `00 00 00 00 00 00 00 08 00 00 00 04` (GIC_SPI 8, LEVEL_HIGH); `/proc/device-tree/soc/csi@a0c2000/reg` must contain the fourth reg resource `03001c30 00000030`.

## 5. Open points / limits
- No board test by the subagent; all statements about hardware behavior are derived statically from the tested reference driver (`camera-alt-src/sg200x-camera-dkms`, Duo S Linux 7.2 RISC-V+ARM64, OV5647 J2). The first real proof is only the DQBUF/RAW frame on the board.
- `cam_diag` was built statically for AArch64 (build RC 0, no warnings) and tested only at host level with missing devices on CLI/error paths.
- The real sensor/optic path (Bayer order, exposure, image content) remains to be checked after the first frame; the test pattern bypasses the optics but not the sensor-MIPI/CSI/ISP path.
- No public pushes, no website/APT/eMMC image changes, no secrets in the artifacts/logs.
