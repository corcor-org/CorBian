# SG2000 (Milk-V Duo S) CSI-2 / ISP RAW camera patches - experimental

Status: **experimental / not part of CorBian 0.3.1 images or APT packages**.

These patches add SG2000 MIPI CSI-2 and ISP front-end RAW capture support
(OV5647 on the Duo S J2 connector) to the CorBian Linux 7.3.10 source tree.
Origin: upstream series by Shuwei Wu (2026-12-28,
https://lore.kernel.org/linux-media/20261228-sg2000-camera-v1-0-f5e7c5b5377e@mailbox.org/),
combined and adapted for local compile checks on the CorBian 7.3.10 tree.
The upstream series offers GPL-2.0-only/BSD-2-Clause (and GPL-2.0/MIT for
some overlay files); in this repository the GPL-2.0-only option is used and
the SPDX tags in the patch are normalized to GPL-2.0-only while keeping the
original copyright notices. See `docs/CAMERA-ISP-VPU.md` and
`evidence/2027-01-01-riscv-camera/` for the board test state.

Files:
- `sg2000-raw-7.3.10.patch` - base CSI-2 + ISP front-end RAW capture patch.
- `sg2000-raw-7.3.10-c1-fix.patch` - incremental C1 fix on top of the base patch.

Board test (2027-01-01): first real RAW frame captured on the Milk-V Duo S
with OV5647 via an explicit experimental overlay boot. This is not a released
feature and not yet part of the public APT kernel packages.
