# corbian-platform

<!-- SPDX-License-Identifier: LicenseRef-CPUL-1.1 -->
<!-- Copyright (c) 2026 CorBian Project <apt@corcor.org>. All rights reserved. -->

Debian-native platform defaults for the Milk-V Duo S (SG2000):
systemd-networkd defaults (eth/usb0/wlan0), wpa_supplicant template, module
and modprobe configuration for AIC8800 and C906L CMDQU, device permission
rules (`corbian-c906l` and `corbian-tpu` groups), first-boot machine identity
and SSH host-key provisioning (`corbian-first-boot.service`), USB-NCM gadget
service, AIC8800 Bluetooth attach service (`corbian-btattach.service`,
disabled by default, offline draft for ROADMAP-2027 P1-1), SSH hardening
snippet, approved login MOTD and release marker.

Configuration lives in `/etc/corbian-release`, `/etc/systemd/network/`,
`/etc/modules-load.d/corbian.conf`, `/etc/modprobe.d/corbian-aic8800.conf`,
`/etc/udev/rules.d/70-corbian-devices.rules` and
`/usr/lib/systemd/system/corbian-*.service`. The package preinst/postinst
preserve a site WiFi configuration across upgrades and create the groups
`corbian-c906l` / `corbian-tpu`.

For the C906L user-space stack see the separate `corbian-c906l` package
(`c906l-ctrl(8)`, `corbian-c906l(7)`).
