# C906L Shared-Memory ABI - Spezifikation v1.0

SPDX-License-Identifier: LicenseRef-CPUL-1.1
Copyright (c) 2026 CorBian Project <apt@corcor.org>. All rights reserved.

Header (Source of Truth der Konstanten): `tools/c906l/c906l_abi.h`
(kopiert auch nach `KnowledgeBase/05_Bootloader/vendor-vs-armbian/patches/c906l-heartbeat/c906l_abi.h`
und in das CorBian-Paket `packaging/corbian-c906l/src/c906l_abi.h`).

## 1. Fenster und Bloecke (unveraendert kompatibel)

- Basis `0x9FEF0000`, Groesse `0x1000` (eine 4-KiB-Seite; nur `+0x00..+0xBF` sind ABI).
- Bloecke im Abstand `0x40` Bytes = **16 x uint32** (little endian):
  - Heartbeat `+0x00`
  - Command `+0x40`
  - Result `+0x80`
- Floats werden als IEEE-754-binary32-Bitmuster uebertragen (`f2u`/`u2f`), nie als
  Host-Struct-Overlay. Reservierte Worte: Schreiber schreiben 0, Leser ignorieren.
- Historische Kommentare nannten ?32 x uint32"; der tatsaechliche ABI-Abstand ist
  0x40 (16 Worte). Ein Zugriff ueber `+0xBF` hinaus ist nicht Teil dieses ABI.

## 2. Heartbeat-Block (+0x00)

| Wort | Offset | Feld | Bedeutung |
|---:|---:|---|---|
| 0 | 0x00 | magic | `TCLH` = 0x54434C48 |
| 1 | 0x04 | seq | fortlaufende Heartbeat-Sequenz |
| 2 | 0x08 | ticks | Firmware-Ticks |
| 3 | 0x0C | running | 1 = Task laeuft |
| 4 | 0x10 | kalman_x (f32) | letzter Kalman-Zustand |
| 5 | 0x14 | rls_theta0 (f32) | letzter RLS-Parameter 0 |
| 6 | 0x18 | rls_theta1 (f32) | letzter RLS-Parameter 1 |
| 7 | 0x1C | last_cmd | zuletzt verarbeitete Command-Seq |
| 8 | 0x20 | kalman_p (f32) | letzte Kalman-Kovarianz |
| 9..14 | 0x24..0x38 | reserved | 0 |
| 15 | 0x3C | abi_version | `(MAJOR<<16)|MINOR`, aktuell 0x00010000; 0 = Legacy-Firmware |

## 3. Command-Block (+0x40)

| Wort | Feld | Bedeutung |
|---:|---|---|
| 0 | magic | `CMD!` = 0x434D4421 |
| 1 | seq | != 0, ungleich `last_cmd` |
| 2 | opcode | siehe ?5 |
| 3 | arg0 (f32-Bits) | z / p0 / - |
| 4 | arg1 (f32-Bits) | q / p1 / - |
| 5 | arg2 (f32-Bits) | r / y / - |
| 6..15 | reserved | Client schreibt 0; `c906l-ctrl` zeroed sie |

## 4. Result-Block (+0x80)

| Wort | Feld | Bedeutung |
|---:|---|---|
| 0 | magic | `RES!` = 0x52455321 |
| 1 | seq | Echo von Command-Seq |
| 2 | status | `C906L_STATUS_*` |
| 3..6 | out0..out3 (f32-Bits) | Ergebniswerte |
| 7 | ticks | Firmware-Ticks bei Antwort |
| 8..15 | reserved | 0 |

## 5. Opcodes

| Opcode | Name | Argumente | Ergebnis | Status |
|---:|---|---|---|---|
| 0 | RESERVED | - | - | nie auf der Leitung |
| 1 | KALMAN | z, q, r (r > 0) | out0=x, out1=p | 0 ok, 1 unbekannt, 2 ungueltig |
| 2 | RLS | p0, p1, y | out0=theta0, out1=theta1 | 0, 1, 2 |
| 3 | TICKS | - | out0=ticks, ticks-Feld | 0, 1 |
| 4..15 | reserviert (numerisch) | - | - | 1 |
| 16..255 | reserviert (System) | - | - | 1 |
| ?256 | reserviert (Zukunft/Vendor) | - | - | 1 |

Regel: Unbekannte Opcodes haben **keine Seiteneffekte**; Firmware antwortet mit
`status=1` (UNSUPPORTED_OP) und Echo der Sequenz. Aktuelle Firmware (`hb_task.c`)
macht das bereits fuer jeden Opcode ausser 1/2/3.

## 6. Statuscodes

| Wert | Name | Bedeutung |
|---:|---|---|
| 0 | OK | Erfolg |
| 1 | UNSUPPORTED_OP | Opcode nicht unterstuetzt, keine Wirkung |
| 2 | INVALID_ARGUMENT | Argument ausserhalb Grenzen |
| 3 | BUSY | belegt/kein Platz |
| 4 | INTERNAL | interner Fehler |
| ?16 | reserviert | Leser ignorieren/melden |

## 7. Grenzen und Validierung

- Alle Floats endlich (kein NaN/Inf), `|arg| <= 1e6` (`C906L_ARG_MAX_ABS`).
- KALMAN: `r > 0` (Client prueft vor dem Schreiben; Broker ebenso).
- Argumente werden als Dezimalstrings mit max. 32 Zeichen und ohne Allokation
  an `c906l-ctrl` uebergeben.
- Empfohlener Host-Timeout 500 ms (Firmware-Periode 100 ms).
- `c906l-ctrl` prueft `status` jeder Antwort und bricht mit klarer Meldung ab
  (`firmware rejected op N (status=S name)`); unbekannte CLI-Befehle werden
  **vor** dem Oeffnen von `/dev/mem` mit `unknown command` abgelehnt.
- Broker erlaubt nur `status`, `heartbeat`, `ticks`, `kalman`, `rls`; alles
  andere -> `unsupported command (supported: ...; ABI v1)`.

## 8. Versionierung und Kompatibilitaet

- Aktuell: MAJOR 1, MINOR 0 (`C906L_ABI_VERSION_WORD = 0x00010000`).
- MAJOR-Wechsel = inkompatible Layout-/Semantikaenderung. MINOR = additiv
  innerhalb reservierter Woerter/Opcodes/Statuscodes.
- Firmware schreibt die Version in Heartbeat-Wort 15 (`hb_task.c`); aeltere
  Firmware schreibt dort nichts (0). `c906l-ctrl status` gibt aus:
  `"abi_version":"1.0"` bzw. `"legacy-unversioned"` (Feld 0) bzw.
  `"unknown-0x..."`; `abi_raw` = Rohwert, `abi_compatible` = true fuer Legacy
  oder MAJOR 1, sonst false. **Lesepfade brechen nicht** bei 0/unbekannt.
- Clients duerfen Funktionen nur nutzen, wenn Opcode/Status/Version belegt sind.

## 9. Tests

`tools/c906l/test_c906l_abi.py` prueft: Header-Konstanten (kompiliert mit Host-
gcc), Identitaet der Header-Kopien (KB/CorBian), `c906l-ctrl`-Hostbuild: unbekannter
Befehl -> `unknown command` ohne `/dev/mem`; Broker: bekannte 5 Befehle ok,
unbekannter Befehl -> ValueError mit klarer Meldung; `hb_task.c` nutzt
`c906l_abi.h` und schreibt die ABI-Version; `build-cvirtos.sh` kopiert den Header.
