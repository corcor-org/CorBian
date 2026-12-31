# C906L als CorBian-Paket (`corbian-c906l` 0.1.3, riscv64)

Ziel: frische CorBian-Boards und Updates bringen den C906L-User-Space-Stack
automatisch mit - kein manueller Golden-Restore-Nachtrag mehr.

## Paketinhalt (`packaging/corbian-c906l/`)

| Pfad im Paket | Quelle in CorBian | Anmerkung |
|---|---|---|
| `/usr/sbin/c906l-ctrl` | `src/c906l-ctrl.c` + `src/c906l_abi.h`, gebaut in `debian/build` (`riscv64-linux-gnu-gcc -O2 -Wall -Wextra`) | SHA-256 **fdb0748a...c370** (reproduzierbar, = Broker-Pin; Header aendern den Binary-Hash nicht) |
| `/usr/lib/corbian/c906l_broker.py` | CorBian `packaging/corbian-c906l/files/usr/lib/corbian/...` (Quelle: oeffentliche CorBian-Kopie) | SHA `9833e9aa...` (Public-Namen + ABI v1/Help), Pin `C906L_CTRL_SHA256` = fdb0748a... |
| `/usr/lib/systemd/system/corbian-c906l.{socket,service}` | CorBian Payload | Socket `/run/corbian-c906l/broker.sock`, `SocketGroup=corbian-c906l` |
| `/etc/tmpfiles.d/corbian-c906l.conf` | CorBian Payload | `d /run/corbian-c906l 0750 root corbian-c906l -` |
| `/etc/udev/rules.d/99-corbian-c906l.rules` | CorBian Payload | `/dev/cvi-rtos-cmdqu root:corbian-c906l 0660` (99 ueberschreibt die 70-Regel der Plattform) |

`debian/postinst`: legt Gruppe `corbian-c906l` an, fuegt `corcor` hinzu (falls
vorhanden), `systemd-tmpfiles --create`, `systemctl enable corbian-c906l.socket`
(auch offline im Image), bei laufendem Systemd `daemon-reload`,
`restart socket`, `udevadm reload/trigger`.

## Auslieferung (Stand 31.12.2026)

- Gebautes Paket: `corbian-c906l_0.1.3_riscv64.deb`, **15.392 B**,
  SHA256 `73c85c6145b5fcef9503d13fe4652d7bdf10acc82f6e9ab81ee05f2658c1ce0e`
  in `apt/pool/main/c/corbian-c906l/` und im signierten lokalen Repo
  `apt/repo/` (Packages/Release/InRelease, gpgv OK, Hash OK, apt-cache
  Candidate 0.1.0, apt-get download OK).
- Inhalte: `c906l-ctrl` SHA `9ab3145b...be7b` (aus `src` gebaut), Broker SHA
  `841b3684...40bc`, Units, tmpfiles, udev 99, copyright/changelog.
- **Default in jedem CorBian-Rootfs/Image ab diesem Commit**: `build-rootfs.sh`
  nimmt das Paket fest in den Image-Build auf, `rootfs-customize.sh` bricht ab,
  wenn ctrl/Broker/tmpfiles fehlen; apt-Repo liefert es im stabilen `main`.
  Frische Boards/Updates haben den C906L-Stack damit automatisch (kei
  manueller Golden-Restore-Nachtrag mehr). Board selbst unveraendert.

## Build/Integration

- `packaging/build-packages.sh` baut `corbian-c906l_0.1.3_riscv64.deb` in
  `apt/pool/main/c/` (Hook `debian/build`).
- `scripts/build-rootfs.sh` nimmt `corbian-c906l_*_riscv64.deb` in das Image
  auf (`C906L_DEB`), `scripts/rootfs-customize.sh` prueft ctrl/Broker/tmpfiles.
- `apt/build-repo.sh` publiziert das Pool-Paket automatisch im stabilen
  `main`-Component des lokalen CorBian-Repos (Pool ist nicht versioniert).
- Tests: `tests/test-corbian-c906l.sh` (Mandatory in `tests/run-all.sh`) prueft
  Quellbuild == Pin, Broker-Hash/Pin, Unit-/tmpfiles-/udev-Inhalte, Postinst,
  Build-/Rootfs-Verdrahtung. `packaging/corbian-c906l/src/c906l-ctrl.c` muss
  byte-identisch zur CorBian-Quelle sein (Test prueft es auf dem Server).

## Pin-Update bei `c906l-ctrl`-Neubau

1. `src/c906l-ctrl.c` aktualisieren, `bash packaging/corbian-c906l/debian/build <tmp> packaging/corbian-c906l`
   und Hash notieren.
2. Neuen Hash im Broker (`C906L_CTRL_SHA256` + Kommentar), im CorBian-Repo
   (`tools/p09-opt-v5/admin/corbian_admin.py`, Payload-Broker, `analyze_v5.py`,
   `tools/c906l/board_execution_probe.py`), in
   `tools/p09-opt-v5/admin/manifest.json` (Broker-SHA), in diesem Paket
   (`debian/changelog`, `tests/test-corbian-c906l.sh` PIN/BROKER_PIN) sowie in
   `docs/C906L-PACKAGE.md` setzen; Tests in beiden Repos laufen lassen; commit
   (getrennt von fremden Aenderungen).
3. Kein Deploy/Push ohne Freigabe; apt-Repo-Resign nur ueber die vorgesehenen
   CorBian-Repo-Skripte.

## Bis zur Auslieferung: manueller Pfad

Bestand (31.12.2026): Board manuell repariert (Broker, Pin, tmpfiles, Gruppe,
Socket) - siehe CorLlama `evidence/c906l-fix-20261231/` und CorBian
`tools/p09-opt-v5/admin/README.md` (Restore-/Deploy-Checkliste C906L).
Neue Boards mit diesem Image/Paket brauchen diese Schritte nicht mehr.

## Lizenz-/Copyright-Stand (31.12.2026)

Alle CorBian-eigenen C906L-Dateien tragen konsistent:
`SPDX-License-Identifier: LicenseRef-CPUL-1.1` und
`Copyright (c) 2026 CorBian Project <apt@corcor.org>. All rights reserved.`
(C: `//`, Python/Shell/Unit/tmpfiles/udev: `#`, Linker/S: `/* */`).
`debian/copyright` nennt CPUL-1.1 + Third-Party-Trennung; Firmware-Drittteile
(FreeRTOS/Cvitek/Armbian/Linux) werden nicht umlizenziert (CorBian-`NOTICE`).

## Version 0.1.1 - ABI v1, Hilfe, Manpages (31.12.2026)

- `c906l_abi.h` (identisch zu CorBian `tools/c906l/c906l_abi.h`) + Spezifikation
  `docs/C906L-SHM-ABI.md`; Heartbeat/Command/Result-Layout 16 Worte (0x40) bei
  +0x00/+0x40/+0x80 an 0x9FEF0000, ABI-Version in Heartbeat-Wort 15
  (0 = Legacy-Fallback, `abi_version`/`abi_raw`/`abi_compatible` in `status`).
- `c906l-ctrl -h|--help` (Exit 0, kein `/dev/mem`-Zugriff); unbekannter Befehl
  und unbekannter Opcode werden vor dem Shared-Memory-Zugriff bzw. im
  Ergebnisstatus mit klarer Meldung abgelehnt.
- Hilfe im Paket: `/usr/share/doc/corbian-c906l/README.md`,
  `c906l-ctrl(8)`, `corbian-c906l(7)` (gzip, deterministisch -n).
- Hashes 0.1.1: c906l-ctrl `fdb0748ab231232d275b5cd2031d2df300fb2fe028b623ec700e88acc4e6c370`,
  Broker `0ff30b671ed2c75f042b75bb44bbf7f53655a10f696d4597424594c08b600375`.

## Version 0.1.2 - Public package naming and neutral paths (31.12.2026)

- Units renamed to `corbian-c906l.socket` / `corbian-c906l.service`, broker at
  `/usr/lib/corbian/c906l_broker.py`, runtime `/run/corbian-c906l/broker.sock`,
  tmpfiles `corbian-c906l.conf`, udev `99-corbian-c906l.rules`, group
  `corbian-c906l` (corcor added by postinst if present).
- c906l-ctrl source reverted to the original lock path; binary SHA remains
  `fdb0748ab231232d275b5cd2031d2df300fb2fe028b623ec700e88acc4e6c370`.
- Broker copy for CorBian: SHA
  `9833e9aa83f86ec0aa964c047c33890b994106441d9e22dfe3261f53bb928df7`
  (private upstream copy keeps its internal names; behavior identical).
- Package SHA256
  `0b36f20b4ed9f8c9d3dd2461f6de51a68bfd4975887a7e07d9489f0e346727a0`.

## Version 0.1.3 - Lock path fix (31.12.2026)

- `c906l-ctrl` used the legacy lock path `/run/thermalclaw/c906l.lock` (absent on fresh images); now `/run/corbian-c906l/c906l.lock`.
- c906l-ctrl SHA256 `49cb41bb312c97151c71973d3516c1aa98e49ea5a906094ea96bec44f94a40c3`; broker SHA256 `9833e9aa83f86ec0aa964c047c33890b994106441d9e22dfe3261f53bb928df7`.
