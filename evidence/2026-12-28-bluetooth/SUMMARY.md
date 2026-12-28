# Bluetooth (AIC8800) probe - 2026-12-28

Status: **NOT_TESTED / blocked** (not Verified).

The board's AIC8800 software stack currently loads only the WLAN driver
(`aic8800_bsp`, `aic8800_fdrv`, `cfg80211`). No Bluetooth hci device exists,
no Bluetooth service or userspace tools are installed, no Bluetooth rfkill
device is present, and the AIC8800 firmware directory contains WLAN firmware
only (no `*bt*` firmware files). The kernel has Bluetooth core/HCI UART modules
available, but no transport/firmware is bound and dmesg shows no Bluetooth
events.

Therefore no `hci0`, `bluetoothctl`/`btmgmt` scan or pairing test was possible.
Evidence: `bluetooth-probe.txt`.
