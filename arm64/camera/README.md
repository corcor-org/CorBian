# ARM64 camera tools (Milk-V Duo S / SG2000)

Tools and kernel patches for the OV5647 + SG2000 CSI2/ISP bring-up on ARM64
Linux 7.3.10. Tools under `tools/` are GPL-2.0-only (see SPDX headers);
kernel patches are in `../../kernel/patches/camera/arm64/`.

Evidence, hashes and board test results are in
`../../evidence/2027-01-01-arm64-camera/`; summary in
`../../docs/ARM64-STATUS-20270102.md`.

Board paths such as `/opt/cam-test` are optional runtime locations on the
board; compiled binaries are not stored in this branch.
