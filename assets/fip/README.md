# FIP template assets

The files in this directory are pinned binary inputs for the CorBian FIP build.
They are combined by `scripts/corbian-fip.py` into media-specific boot FIPs; the
result contains the C906L heartbeat BLCP as `BLCP_2ND` and is verified for
structure, checksums and media variant.

| File | Origin | License / notice |
| --- | --- | --- |
| `sd-template.bin` | Armbian 26.11.3 Milk-V Duo S SD FIP (sources: sophgo/u-boot-2021.10, sophgo/fsbl, sophgo/opensbi with Armbian patches) | GPL-2.0 / BSD-2-Clause upstream components; source available from Armbian build framework and Sophgo repositories |
| `emmc-template.bin` | Armbian 26.11.3 Milk-V Duo S eMMC FIP (same upstream components, eMMC storage variant) | GPL-2.0 / BSD-2-Clause upstream components; source available from Armbian build framework and Sophgo repositories |
| `cvirtos-heartbeat.bin` | CorBian C906L FreeRTOS heartbeat task (heartbeat at 0x9FEF0000, CMDQU/Kalman/RLS task) | FreeRTOS MIT + vendor headers; task source `hb_task.c` is CorBian-owned (CPUL-1.1) |
| `fip-duos-sd-hybrid.bin` | SD hybrid FIP: vendor FSBL + Armbian SD U-Boot/OpenSBI + CorBian heartbeat BLCP_2ND (issue #2; hardware validation pending) | GPL-2.0-or-later / BSD-2-Clause upstream components + CPUL-1.1 heartbeat task |
| `packaging/corbian-firmware-fip/files/fip-duos-emmc.bin` | Validated eMMC hybrid FIP (vendor FSBL + Armbian U-Boot/OpenSBI + heartbeat BLCP_2ND), shipped by `corbian-firmware-fip` 0.1.0 (fix for issue #1) | GPL-2.0-or-later / BSD-2-Clause upstream components + CPUL-1.1 heartbeat task |

Known SHA256:

```
393d704572ac46d044afb0913e2485b1b44c1b5a52ec860ec70d0dc04cd7299a  sd-template.bin
7f8d0b7a98b4a7b76c65adaf26cf6686069030fc03521d15c7c94b76cfed67e2  emmc-template.bin
e10ead95ae271c8e75ecd244f1d7e5d68f35aef82d56a9e45e9c8ac8671b9b2f  cvirtos-heartbeat.bin
740ee66ce188cd6ba9bb10e9d3633f9e4fdad067aa8d94dfd5ed279de92e8a78  packaging/corbian-firmware-fip/files/fip-duos-emmc.bin
b8f1c1bfe479b3d88b625d73b37dd361fcd58b892df404b348f5052854e09941  fip-duos-sd-hybrid.bin
```

The templates were copied without modification from the verified build inputs.
`scripts/corbian-fip.py` is a clean-room implementation of the documented FIP
container layout (CVBL01/CVLD02 headers, image CRC, 512-byte alignment).
