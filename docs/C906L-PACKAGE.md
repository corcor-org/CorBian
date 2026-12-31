# C906L als CorBian-Paket (`corbian-c906l` 0.1.1, riscv64)

Ziel: frische CorBian-Boards und Updates bringen den C906L-User-Space-Stack
automatisch mit — kein manueller Golden-Restore-Nachtrag mehr.

## Paketinhalt (`packaging/corbian-c906l/`)

| Pfad im Paket | Quelle in CorBian | Anmerkung |
|---|---|---|
| `/usr/sbin/c906l-ctrl` | `src/c906l-ctrl.c` + `src/c906l_abi.h`, gebaut in `debian/build` (`riscv64-linux-gnu-gcc -O2 -Wall -Wextra`) | SHA-256 **fdb0748a…c370** (reproduzierbar, = Broker-Pin; Header aendern den Binary-Hash nicht) |
| `/usr/local/lib/ecoevo-admin/c906l_broker.py` | EcoEVO `tools/p09-opt-v5/admin/payload/...` | SHA `0ff30b67…0375` (ABI-v1/Help-Nachtrag 31.12.2026), Pin `C906L_CTRL_SHA256` |
| `/usr/lib/systemd/system/ecoevo-c906l.{socket,service}` | EcoEVO Payload | Socket `/run/ecoevo-c906l/broker.sock`, `SocketGroup=ecoevo-c906l` |
| `/etc/tmpfiles.d/ecoevo-c906l.conf` | EcoEVO Payload | `d /run/ecoevo-c906l 0750 root ecoevo-c906l -` |
| `/etc/udev/rules.d/99-ecoevo-c906l.rules` | EcoEVO Payload | `/dev/cvi-rtos-cmdqu root:ecoevo-c906l 0660` (99 überschreibt die 70-Regel der Plattform) |

`debian/postinst`: legt Gruppe `ecoevo-c906l` an, fügt `corcor` hinzu (falls
vorhanden), `systemd-tmpfiles --create`, `systemctl enable ecoevo-c906l.socket`
(auch offline im Image), bei laufendem Systemd `daemon-reload`,
`restart socket`, `udevadm reload/trigger`.

## Auslieferung (Stand 31.12.2026)

- Gebautes Paket: `corbian-c906l_0.1.1_riscv64.deb`, **10.620 B**,
  SHA256 `73c85c6145b5fcef9503d13fe4652d7bdf10acc82f6e9ab81ee05f2658c1ce0e`
  in `apt/pool/main/c/corbian-c906l/` und im signierten lokalen Repo
  `apt/repo/` (Packages/Release/InRelease, gpgv OK, Hash OK, apt-cache
  Candidate 0.1.0, apt-get download OK).
- Inhalte: `c906l-ctrl` SHA `9ab3145b…be7b` (aus `src` gebaut), Broker SHA
  `841b3684…40bc`, Units, tmpfiles, udev 99, copyright/changelog.
- **Default in jedem CorBian-Rootfs/Image ab diesem Commit**: `build-rootfs.sh`
  nimmt das Paket fest in den Image-Build auf, `rootfs-customize.sh` bricht ab,
  wenn ctrl/Broker/tmpfiles fehlen; apt-Repo liefert es im stabilen `main`.
  Frische Boards/Updates haben den C906L-Stack damit automatisch (kei
  manueller Golden-Restore-Nachtrag mehr). Board selbst unveraendert.

## Build/Integration

- `packaging/build-packages.sh` baut `corbian-c906l_0.1.1_riscv64.deb` in
  `apt/pool/main/c/` (Hook `debian/build`).
- `scripts/build-rootfs.sh` nimmt `corbian-c906l_*_riscv64.deb` in das Image
  auf (`C906L_DEB`), `scripts/rootfs-customize.sh` prüft ctrl/Broker/tmpfiles.
- `apt/build-repo.sh` publiziert das Pool-Paket automatisch im stabilen
  `main`-Component des lokalen CorBian-Repos (Pool ist nicht versioniert).
- Tests: `tests/test-corbian-c906l.sh` (Mandatory in `tests/run-all.sh`) prüft
  Quellbuild == Pin, Broker-Hash/Pin, Unit-/tmpfiles-/udev-Inhalte, Postinst,
  Build-/Rootfs-Verdrahtung. `packaging/corbian-c906l/src/c906l-ctrl.c` muss
  byte-identisch zur EcoEVO-Quelle sein (Test prüft es auf dem Server).

## Pin-Update bei `c906l-ctrl`-Neubau

1. `src/c906l-ctrl.c` aktualisieren, `bash packaging/corbian-c906l/debian/build <tmp> packaging/corbian-c906l`
   und Hash notieren.
2. Neuen Hash im Broker (`C906L_CTRL_SHA256` + Kommentar), im EcoEVO-Repo
   (`tools/p09-opt-v5/admin/ecoevo_admin.py`, Payload-Broker, `analyze_v5.py`,
   `tools/c906l/board_execution_probe.py`), in
   `tools/p09-opt-v5/admin/manifest.json` (Broker-SHA), in diesem Paket
   (`debian/changelog`, `tests/test-corbian-c906l.sh` PIN/BROKER_PIN) sowie in
   `docs/C906L-PACKAGE.md` setzen; Tests in beiden Repos laufen lassen; commit
   (getrennt von fremden Änderungen).
3. Kein Deploy/Push ohne Freigabe; apt-Repo-Resign nur über die vorgesehenen
   CorBian-Repo-Skripte.

## Bis zur Auslieferung: manueller Pfad

Bestand (31.12.2026): Board manuell repariert (Broker, Pin, tmpfiles, Gruppe,
Socket) — siehe CorLlama `evidence/c906l-fix-20261231/` und EcoEVO
`tools/p09-opt-v5/admin/README.md` (Restore-/Deploy-Checkliste C906L).
Neue Boards mit diesem Image/Paket brauchen diese Schritte nicht mehr.

## Lizenz-/Copyright-Stand (31.12.2026)

Alle CorBian-eigenen C906L-Dateien tragen konsistent:
`SPDX-License-Identifier: LicenseRef-CPUL-1.0` und
`Copyright (c) 2026 CorBian Project <apt@corcor.org>. All rights reserved.`
(C: `//`, Python/Shell/Unit/tmpfiles/udev: `#`, Linker/S: `/* */`).
`debian/copyright` nennt CPUL-1.0 + Third-Party-Trennung; Firmware-Drittteile
(FreeRTOS/Cvitek/Armbian/Linux) werden nicht umlizenziert (EcoEVO-`NOTICE`).

## Version 0.1.1 — ABI v1, Hilfe, Manpages (31.12.2026)

- `c906l_abi.h` (identisch zu EcoEVO `tools/c906l/c906l_abi.h`) + Spezifikation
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
