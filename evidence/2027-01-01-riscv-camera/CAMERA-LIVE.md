# CAMERA-LIVE – Milk-V Duo S / Pi Camera v1.3 (OV5647), read-only live state

Reported: 2027-01-01 17:55 CET (host time; board clock is skewed and printed
`2026-12-28T04:30:56Z`). Scope: read-only inspection only. No stream/capture
was started, no board file was changed, no reboot was issued for this report.
The board is in the boot state produced by the camera overlay test described
below.

## 1. Boot / kernel

| Item | Value |
| --- | --- |
| Boot ID | `628ae75a-e620-4abb-9871-99ab5d12ab5d` |
| Uptime | ~1 min at first read |
| Kernel | `7.3.10-corevo-xtheadvector-exp` (`#2 PREEMPT Sun Dec 27 19:32:54 CET 2026`, riscv64) |
| Cmdline | `root=UUID=c0b1a002-0000-4000-8000-000000000002 rootwait rootfstype=ext4 console=ttyS0,115200 earlycon=sbi rw net.ifnames=0 cma=192M` |
| Failed systemd units | 0 loaded units listed |
| `corbian-doctor` | 17/17 PASS (boot files, modules, overlays, firmware, APT, cmdqu, TPU, wlan0, memory/Cma, space, temperature, boot confirmation) |

## 2. DTB / J2 overlay

- Base DTB `/boot/dtb/sophgo/sg2000-milkv-duo-s.dtb`:
  `bd216234d4be76493178bd0a3e5a725d0ee0637e2dfb3cb69b4ce08cf32505da`
  (camera nodes present, disabled in base; base still boots without camera).
- Active overlay `/boot/overlay-user/ov5647-j2.dtbo`:
  `ae05bc2bad9c9100b8f9a0a2141ea15b61bf12afb19ee16d6b7ec353b2b241e3`
  (the `i2c2-cfg` power-source was corrected from `1800` to `3300` to match
  the board's `VDDIO_RTC` domain already claimed by `uart4-cfg` at 3300).
- `/boot/corbian.env`:
  `overlays=corbian-c906l usb-device ov5647-j2`
  (all three overlays applied; dt status of `/soc/csi@a0c2000` and
  `/soc/isp@a000000` is `okay`).
- Original board DTB/env backups are under
  `/boot/corbian-camera-backup-20270101/` (DTB
  `fc6e97b7e482563ed45219a5e9562a1e3a75374a25454dc7480f2e808595e507`,
  env `8c897e70d3eb243f50b51b0bc891f3fdbc07ce8acfa0895cbf1ce7178372f905`).
- No camera modules/overlay are enabled in the default stock image; this is
  an explicit experimental overlay boot only.

## 3. Loaded modules (vermagic all `7.3.10-corevo-xtheadvector-exp preempt mod_unload modversions riscv`)

```
sophgo_sg2000_isp      20480  0
sophgo_sg2000_csi2     20480  2
ov5647                 24576  1
videobuf2_dma_contig    16384  1 sophgo_sg2000_isp
videobuf2_memops       12288  1 videobuf2_dma_contig
videobuf2_v4l2         24576  1 sophgo_sg2000_isp
videobuf2_common       61440  4 ...
v4l2_fwnode            20480  2 sophgo_sg2000_csi2,ov5647
v4l2_cci               12288  1 ov5647
v4l2_async             20480  4 ...
videodev              286720  6 ...
mc                     40960  7 ...
```

- `ov5647`, `sophgo_sg2000_csi2`, `sophgo_sg2000_isp` were all auto-loaded
  by the DT/device matches on this boot; vermagic matches the board kernel
  for all three.

## 4. OV5647 probe / I2C / runtime PM

- I2C bus: `i2c-2` present (`/sys/bus/i2c/devices/i2c-2`), sensor child
  `2-0036` present.
- Driver symlink:
  `/sys/bus/i2c/devices/2-0036/driver` -> `/sys/bus/i2c/drivers/ov5647`.
- `name`: `ov5647`.
- dmesg at probe (44.2 s):
  - `ov5647 2-0036: supply avdd not found, using dummy regulator`
  - `ov5647 2-0036: supply dovdd not found, using dummy regulator`
  - `ov5647 2-0036: supply dvdd not found, using dummy regulator`
  - No probe error, no I2C transfer error, no Oops/panic.
- Runtime PM values (two reads 2 s apart, read-only):

| Attribute | Read 1 (2026-12-28T04:30:56Z board clock) | Read 2 (+2 s, 04:30:58Z) |
| --- | --- | --- |
| `power/runtime_status` | `suspended` | `suspended` |
| `power/control` | `auto` | `auto` |
| `power/runtime_active_time` | `23` | `23` |
| `power/runtime_suspended_time` | `134246` | `136884` |

Interpretation: the OV5647 subdev is bound and runtime-suspended in
autosuspend; active time is only 23 ms (probe), suspended time advances by
2638 ms over the 2 s wall interval. No streaming power-up, consistent with
the camera LED being off.

## 5. Media topology / video nodes

`media-ctl` and `v4l2-ctl` are not installed on the board. Read-only
`MEDIA_IOC_ENUM_ENTITIES` / `MEDIA_IOC_ENUM_LINKS` ioctls on `/dev/media0`
and sysfs confirm the topology:

Entities:
- `entity 19`: `ov5647 2-0036` (type `0x20001`, 1 pad, 1 link)
- `entity 14`: `sg2000-csi2-0 a0c2000.csi` (type `0x20000`, 2 pads, 1 link)
- `entity 9`: `sg2000-csi2-1 a0c2000.csi` (type `0x20000`, 2 pads, 1 link)
- `entity 1`: `sg2000-capture-0` (type `0x10001`, 1 pad, 0 links)
- `entity 5`: `sg2000-capture-1` (type `0x10001`, 1 pad, 0 links)

Enabled/immutable links:
- `ov5647 2-0036:0 -> sg2000-csi2-0 a0c2000.csi:0` (`flags=0x3`: ENABLED | IMMUTABLE)
- `sg2000-csi2-0 a0c2000.csi:1 -> sg2000-capture-0:0` (`flags=0x3`)
- `sg2000-csi2-1 a0c2000.csi:1 -> sg2000-capture-1:0` (`flags=0x3`)

Video / subdev nodes:
- `/dev/video0` (`81:0`), name `sg2000-capture-0` (ISP capture channel 0)
- `/dev/video1` (`81:1`), name `sg2000-capture-1` (ISP capture channel 1)
- `/dev/v4l-subdev0` (`81:2`), name `sg2000-csi2-1 a0c2000.csi`
- `/dev/v4l-subdev1` (`81:3`), name `sg2000-csi2-0 a0c2000.csi`
- `/dev/v4l-subdev2` (`81:4`), name `ov5647 2-0036`
- `/dev/media0` (`243:0`)

Expected topology for a test: Pi Camera v1.3 (OV5647) -> CSI2 MAC0 -> ISP
capture channel 0 -> `/dev/video0`; CSI2 MAC1/capture channel 1 currently has
no sensor on its input.

## 6. Frames / capture status

- **No frames received or captured.** `/dev/video0` and `/dev/video1` were
  not streamed; no QBUF/STREAMON/DQBUF was issued; no capture tool was run.
- `media0`, subdevs and capture nodes exist, sensor bound and runtime
  suspended (see PM values above).
- No `media-ctl -p` output exists because `media-ctl` is not installed on the
  board; the ioctl topology above is the read-only equivalent.
- Earlier boot issue (fixed before this report): with `i2c2-cfg` declaring
  `power-source = <1800>` while `uart4-cfg` already claimed the same
  `VDDIO_RTC` domain at 3300, the pinctrl map for `i2c2` was refused silently
  and `i2c-2` never appeared. Changing `i2c2-cfg` to `3300` made `i2c-2`
  probe, `ov5647` bind at 0x36, and the graph above appear.

## 7. Errors / anomalies

- Camera-specific dmesg: only the four boot-time `Fixed dependency cycle(s)`
  devlink notices for csi/camera/isp and the three `dummy regulator` lines;
  no camera probe error, no I2C error, no kmemleak/WARN/Oops.
- General pre-existing boot messages (not camera): RTC `unable to read the
  hardware clock`, i2s `clk_set_rate failed 300000000`, systemd
  `bpf-restrict-fs: Failed to load BPF object`, Wi-Fi permissive regulatory
  notice.
- `corbian-doctor`: 17/17 PASS; no failed units.

## 8. Open points (not tested here)

- No streaming, no format enumeration, no first frame, no stride/Bayer test,
  no stop/start stress, no C906L/TPU coexistence, no thermal run.
- OV5647 regulator supplies are dummy regulators (board/overlay has no
  regulator nodes for avdd/dovdd/dvdd); real rail behavior/LED control and J2
  pin mapping still need hardware validation.
- `media-ctl`/`v4l2-ctl` are not installed; they would be needed for the
  planned P1-2 streaming/format tests.

## 9. Read-only recheck handoff

For Codex read-only verification in the same boot: see
`CAMERA-READONLY-lock.md` (window and rules) and the temporary
`codex_ssh.py`, `CODEX-known_hosts`, `codex-board-cred.dpapi` in this folder.
No further board changes, reboot, or capture are planned by OpenCode during
this window; ARM64 work proceeds only on the build server.
