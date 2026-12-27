# CorBian - Hardware Compatibility Matrix

Platform: Milk-V Duo S (Sophgo SG2000, T-Head C906 / C906L, riscv64).

Status values:
- **Verified**: tested on the target hardware.
- **Supported**: provided by the platform or CorBian and regularly exercised.
- **Experimental**: available for testing only; not part of the stable feature
  set and not advertised as fully supported.
- **Planned**: intended for a future release; not yet validated.

## Summary
| Component | Status | Notes |
|---|---|---|
| Platform / SoC | Verified | Milk-V Duo S, Sophgo SG2000, riscv64 |
| Base distribution | Verified | Debian 13 Trixie userland |
| Main CPU (C906 Linux) | Supported | Linux kernel; experimental XTheadVector support is separate |
| Second core (C906L RTOS) | Supported | Platform RTOS firmware in the platform baseline (CorBian packaging follow-up) |
| Mailbox to the ARM co-processor | Planned | Inter-core mailbox to the ARM/RTOS co-processor; driver implemented, end-to-end validation pending |
| TPU (`cv181x_tpu`, `/dev/cvi-tpu0`) | Experimental | Platform driver exists; CorBian package validation pending |
| WLAN / Bluetooth (AIC8800) | Experimental | Platform driver exists; CorBian packaging validation pending |
| Storage (eMMC) | Supported | Boot partition and root filesystem managed by CorBian |
| SD card | Supported | Standard Debian/Milk-V handling |
| USB host/device | Planned / partially supported | USB device overlay in stock images |
| zram / swap | Supported | Debian standard |
| Watchdog | Experimental / to be evaluated | Behavior must be documented before use for recovery |
| Thermal / PMIC / GPIO / I2C / SPI / UART | Partially supported | Kernel and device tree basis |
| Audio / Ethernet | Planned | Availability depends on board variant |
| Boot chain / recovery | Planned / Supported | Platform boot chain provides the baseline; CorBian bootloader/FIP, boot configuration and recovery packages are part of the roadmap |
| XTheadVector kernel support | Experimental | Test channel only; selected only with confirmed `milkv-duos-sg2000-c906` profile and explicit opt-in; see `docs/ARCHITECTURE.md` and `docs/SECURITY.md` |
| Hardware profile detection | Supported | Read-only, strict whitelist (`milkv-duos-sg2000-c906`); all other/incomplete data is `unsupported` (fail-closed) |

## Hardware support notes
### Working features
- Debian Trixie userland and standard Debian packages on riscv64.
- Signed APT repository and isolated repository verification tooling.
- Package build, backup and rollback logic verified in isolated test roots.
- Hardware profile detection (`corbian-hw-detect`, strict whitelist `milkv-duos-sg2000-c906`) and fail-closed kernel channel selection (`corbian-kernel-select`).

### Experimental or unvalidated features
Experimental and planned components are not advertised as fully supported:
- CorBian kernel/DTB package installation on the board (test channel; board
  validation pending).
- XTheadVector vector extension support (experimental kernel channel; opt-in
  only, requires confirmed Duo S SG2000/C906 profile and explicit selection).
- Mailbox to the ARM co-processor (planned; driver implemented, end-to-end
  validation pending).
- CorBian-packaged TPU and WLAN/Bluetooth validation (experimental).
- Watchdog-based recovery.

Status changes must be backed by test evidence before a feature is moved to
"Verified" or "Supported".
