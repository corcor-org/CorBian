# ARM64 sources (Milk-V Duo S / SG2000)

ARM64-specific sources are part of `main` in this directory. RISC-V sources
and the shared tooling live at the repository root (`docs/`, `scripts/`,
`packaging/`, `kernel/`, `boot/`, `apt/`); see
[../docs/REPOSITORY-LAYOUT.md](../docs/REPOSITORY-LAYOUT.md) for the layout
and [../riscv/README.md](../riscv/README.md) for the RISC-V entry point.
Status, board results, licensing and open items are in
[../docs/ARM64-STATUS-20270102.md](../docs/ARM64-STATUS-20270102.md).

- `install/`: full-install rootfs/media pipeline, multi-arch APT repo
  script, boot sources, keyring/SOURCE_DATE_EPOCH and image license notes.
  See [install/README.md](install/README.md).
- `camera/`: ARM64 camera tools and patches (see `camera/tools/` and
  `../kernel/patches/camera/arm64/`).

## Release

GitHub release `v0.3.1-arm64` (2027-01-02):
https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64

- `CorBian-DuoS-arm64-sd.img.xz` - SHA256
  `b9be45dffe0353e9cabdb4fda8bb252e14a69147ef8fc17c47026fc77d2f5c1d`
- `CorBian-DuoS-arm64-emmc-usb.zip` - SHA256
  `c79a16a441c0fd5db78121df50619c421bc6a5ff3259d5d4da35027f283ebe35`
- `CorBian-DuoS-arm64-build-manifest.json` - SHA256
  `5ddfbd352d9b44d865f40c05a28b6df27a6a0d5c03f1af16294e554a4687aec0`
- `SHA256SUMS` - SHA256
  `06bcd9935b0686bf748aec533650bf20d9f535bc4ae8c4d25d16db2eb5ea1c4b`

SD and eMMC images were board-tested on 2027-01-02 (cold boot, forced root
password change, `corbian-doctor` 17/17 PASS, C906L mailbox 1000/1000,
OV5647 RAW capture, TPU runtime 1.4.0, AIC8800 `wlan0`/`hci0`, APT, reboot).

## Run6 fixes in the images

- eMMC hybrid FIP with BLCP_2ND (C906L RTOS) + ca53 handoff, SHA256
  `ccef9ec90245a8573cdf26350530982b8a42b125d8263e1b064cfc5f75394b79`.
- APT source `https://corbian.corcor.org/apt` (public multi-arch APT);
  embedded offline repository copy remains at `/usr/share/corbian/apt-repo`.
- `cma_heap` and `system_heap` auto-loaded; `/etc/ld.so.conf.d/corbian-tpu.conf`
  for the TPU runtime libraries.
- `corbian-boot-confirm.service` drop-in waits up to 60 s for IPv4.
