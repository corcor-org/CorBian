# Watchdog and RPMSG/remoteproc - 2026-12-28

- Watchdog device is present: `/dev/watchdog0` (major 248), driver `dw_wdt`,
  watchdog identity `Synopsys DesignWare Watchdog [version 0]`, timeout 42 s,
  `MAGICCLOSE` flag 0, `KEEPALIVEPING` flag 1.
- A board reset was observed during watchdog access (opening legacy
  `/dev/watchdog` without feeding): the board rebooted and returned on kernel
  `7.3.10-corevo-xtheadvector-exp`, boot_id changed from `df170fc7-...` to
  `c9269f32-0c79-40d5-b67f-eee1ddd279f6`; SSH, WLAN, CMDQU, TPU and the local
  LLM loopback service were available afterwards. Bootloader reset-cause
  readback was not available in this test.
- RPMSG/remoteproc is not active: no `/dev/rpmsg*`, no `/sys/bus/rpmsg`,
  empty `/sys/class/remoteproc`; the `c906l-rproc` DT node has
  `status = disabled`. CMDQU (`/dev/cvi-rtos-cmdqu`) remains the verified
  C906L transport.
- Evidence: `watchdog-rpmsg.txt`.
