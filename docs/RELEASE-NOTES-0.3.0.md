# CorBian 0.3.0 - Release Notes (2026-12-31)

Status: published as GitHub release `v0.3.0` (2026-12-31), build
`final-20261231`. The local APT repository for 0.3.0 is rebuilt and signed;
deployment to the public APT host is pending (`CORBIAN_DEPLOY_HOST`/`DIR`
not configured).

> Package/image separation and exact artifact checksums: see
> [RELEASE-MANIFEST.md](RELEASE-MANIFEST.md).

## Highlights

- **C906L user-space stack as a versioned package** (`corbian-c906l` 0.1.2,
  architecture `riscv64`): pinned `c906l-ctrl` built from source at package
  build time (`riscv64-linux-gnu-gcc -O2 -Wall -Wextra`), socket-activated
  Python broker, `corbian-c906l.socket/.service`, tmpfiles, udev rule,
  postinst provisioning (group `corbian-c906l`, `corcor` membership, offline
  socket enable). Fresh boards and upgrades receive the C906L stack
  automatically; the manual restore path remains documented
  (`docs/C906L-PACKAGE.md`).
- **C906L shared-memory ABI v1.0** (`docs/C906L-SHM-ABI.md`,
  `tools/c906l/c906l_abi.h`): documented 0x9FEF0000 window with Heartbeat
  +0x00 / Command +0x40 / Result +0x80, heartbeat word 15 ABI version
  (0 = legacy), opcodes 1 kalman / 2 rls / 3 ticks (reserved ranges for
  future ops), status codes, argument limits and compatibility rules.
  `c906l-ctrl` reports `abi_version`/`abi_raw`/`abi_compatible` in `status`
  with legacy fallback, rejects unknown commands/opcodes before any
  `/dev/mem` access, adds `-h|--help`. Firmware was **not** reflashed; boards
  with legacy firmware report `legacy-unversioned`.
- **Manpages and package docs**: every CorBian package ships
  `/usr/share/doc/<pkg>/README.md` plus gzip-compressed manpages
  (`c906l-ctrl(8)`, `corbian-c906l(7)`, `corbian-update(1)`,
  `corbian-doctor(1)`, `corbian-snapshot-pin(1)`, `corbian-boot-config(8)`,
  `corbian-hw-detect(1)`, `corbian-kernel-select(1)`, `fip-install(8)`,
  `corbian-boot-confirm(8)`, `corbian-stock-rollback(8)`).
- **Boot-memory policy anchored**: `cma=192M` is fixed in
  `boot/corbian.env.template` and `boot/boot.cmd`, enforced by
  `rootfs-customize.sh`/`build-media.sh`, covered by `tests/test-boot-cma.sh`
  and documented in `docs/BOOT-MEMORY-POLICY.md` (no idle-stop/on-demand
  backend policy; CMA changes require measurement and coordinated reboot).

## Packages (versions in `main` unless noted)

| Package | Version |
| --- | --- |
| `corbian-keyring` | 0.1.2 |
| `corbian-repo` | 0.1.8 |
| `corbian-hw-detect` | 0.1.1 |
| `corbian-platform` | 0.1.12 |
| `corbian-firmware-aic8800` | 0.1.0 |
| `corbian-firmware-fip` | 0.1.2 |
| `corbian-c906l` | 0.1.2 |
| `corbian-linux-image-7.3.10-corevo` / `corbian-linux-dtb-7.3.10-corevo` | 1.0.0 (`experimental`) |
| `corbian-linux-image-7.3.10-corevo-xtheadvector-exp` / `...-dtb...` | 1.0.0~exp2 (`experimental`) |

## Images (`final-20261231`)

- `CorBian-DuoS-riscv64-sd.img.xz` (SD), `CorBian-DuoS-riscv64-emmc-usb.zip`
  (eMMC/USB), `CorBian-DuoS-riscv64-build-manifest.json`, `SHA256SUMS`.
- Rootfs includes `corbian-c906l` 0.1.2, `corbian-platform` 0.1.12,
  `corbian-firmware-fip` 0.1.2, `corbian-repo` 0.1.8, `cma=192M`, XTheadVector
  kernel channel packages `1.0.0~exp2`, manpages/READMEs.
- Initial access: intended is only `root` (initial password `corcor`,
  expired, change on first login); no Wi-Fi credentials or SSH keys in the
  images. **Known blocker: these artifacts lock root instead, see below.**

## Validation and open items

- **Known issue (blocker, 2026-12-31): the published 0.3.0 images ship a
  locked root account.** The rootfs was built without
  `CORBIAN_ROOT_PASSWORD_FILE`, so `etc/shadow` contains `root:*:...`. The
  documented initial login (`root` / `corcor`, expired) is rejected over SSH
  (`Permission denied`), and the console has no login either; no other
  login-capable account exists. The SD image booted from SD in the board test
  and the eMMC CIMG rootfs both show the same entry
  (`evidence/2026-12-31-sd-install/SUMMARY.md`).
  Fix: `scripts/build-rootfs.sh` now fails without
  `CORBIAN_ROOT_PASSWORD_FILE` (opt-out `CORBIAN_ALLOW_LOCKED_ROOT=1` for
  non-shipping builds only) and `scripts/rootfs-check-shadow.sh` verifies the
  `etc/shadow` root entry (real hash, expired, no empty password); regression
  test `tests/test-root-password-guard.sh`. A corrected rebuild is pending.
  Board recovery from the locked-root SD image: `docs/RECOVERY.md`.
- **No hardware validation has been run for the exact 0.3.0 images.**
- SD image (`final-20261231`) still ships SD hybrid FIP `b8f1c1bf...9941`,
  which remains **pending hardware re-validation** (issue #2).
- eMMC image (`final-20261231`) ships the board-validated eMMC FIP
  `740ee66c...8a78` and the validated C906L heartbeat/mailbox path; the exact
  0.3.0 USB package was not separately re-flashed (partial).
- Open: deploy local APT repo to the public host; re-validate SD FIP on a
  physical Duo S; re-flash exact 0.3.0 eMMC package; see
  `docs/RELEASE-MANIFEST.md` section 5 and `docs/metadata/hardware-status.json`.
