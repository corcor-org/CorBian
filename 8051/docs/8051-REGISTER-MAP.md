# SG2000 MCU51 (8051) - Registerkarte (eigene Paraphrase)

Quelle der Fakten: Codex-8051-Recherche vom 2027-01-01, die ihrerseits
SG2000 TRM v1.02 (Sophgo, sophgo-doc, BSD-2-Clause) und die dort genannten
Linux-/SDK-Belege zitiert. Keine Tabellen oder Textpassagen des Handbuchs
uebernommen; reine Adress-/Feld-Fakten. Stand: 2027-01-02 (Round 2,
abgeglichen mit realen Milk-V-Duo-S-Registerwerten).

## Sicherheitsgrenzen
- Gesperrt: RTC-Core-SRAM 0x05026800-0x05026fff (2 KiB) und RTC_INFO0-3
  (0x0502601c/20/24/28); AHB-SRAM-Fenster 0x05200000 max. 8 KiB (0x2000),
  Bildlimit 0x1800 Byte. Bootkette/FIP/DTB/Kernel/Systemdateien bleiben
  unberuehrt; RTC-Uhr/Alarm/Power/SDIO/AP-CMDQU/C906L/TPU/eMMC bleiben
  unberuehrt; 0x03000248 wird nicht geschrieben.

## RTC_CTRL (Basis 0x05025000), nur lesen (Schreibzugriff nur wie markiert)
| Offset | Name | Felder (Bits) | v2-Regel |
|---|---|---|---|
| 0x18 | RST_CTRL | [1] MCU-Reset aktiv niedrig (Maske 0x2); [5] ICTL; [6] MBOX; [7:8] Bruecken; [9] AHB-SRAM-Logik | nur Bit1 maskiert setzen/loeschen, Ruecklesen; uebrige Bits erhalten; [9:7] muessen 0x380 sein und der ersten Baseline entsprechen; Reset gehalten (Bit1=0) ist Pflicht fuer LOAD, freigegebener Reset ohne eigenen Besitz = foreign |
| 0x1c | CLKMUX | [7:4] Fabric, [13:12] APB | nur lesen, Istzustand bewahren |
| 0x20 | MCU51_CTRL0 | [4:0] Groesse n, [5] EA_n, [6] XDATA-Taktmodus, [7] ROM-Definition, [10:8] reserviert, [31:11] ext. Instruktionsoffset | TRM-Resetwert live `0x0520000c` (n=12, rom_def=0 Mercury, EA_n=0, ext base 0x05200000); Zielprofil `0x05200084` (n=4, rom_def=1 Mars, EA_n=0, XDATA-Modus 0). Preflight akzeptiert fuer LOAD/Preload-Modus `0x0c` oder `0x84`, verlangt ext base `0x05200000` und [10:8]=0; LOAD schreibt Maske `0xff|0xfffff800` auf `0x05200084` unter gehaltenem Reset, erhaelt [10:8] und prueft Ruecklesung inkl. reservierter Bits 0. |
| 0x24 | MCU51_CTRL1 | [4:0] IROM-Offset, [5] reserviert, [9:6] Prefetch, [10] reserviert, [31:11] ext. Datenoffset | nur pruefen: ext base `0x05200000`, [4:0]=0, Bits 5/10=0, Prefetch erhalten; LOAD setzt ext-Basis maskiert auf `0x05200000` und verifiziert. XDATA = ext base + SFR[0xfd:0xfc]<<16; v2-Firmware setzt SFR 0xfc/0xfd vor erstem MOVX auf 0 (Vertrag SFR-Anteil=0). |
| 0x28 | PMU | [21] AHB-SRAM-Autoschlaf, [29] MCU-Takt-Abschaltung idle, [25:24] Loeschimpulse | nur lesen, nie zurueckschreiben. Bit21 muss 0 sein. Bit29 ist TRM-Resetwert 1 (`mcu_clkoff_by_pmu`: Takt-Gate nur wenn MCU in Idle geht) und wird akzeptiert; Firmware nutzt kein IDL. Live `0x20128c00` entspricht den Resetwerten. |
| 0x2c | STATUS | [0] lokale Sicht [0x05000000,0x06000000) vs. volle RTC->AP-Sicht | lesen/dokumentieren |
| 0x34 | CLK_EN | [3] MCU, [4] HS->RTC, [5] RTC->AP, [7] AHB-SRAM, [14] ICTL, [15] MBOX | lesen; fuer Start muessen [3,4,5,7] aktiv sein; nie abschalten |
| 0x80 | PWR_REQ | [2] MCU-Anforderung 1, [18] Bestaetigung 1, [3] Stufe 2, [19] Bestaetigung 2 | nur bestaetigte Versorgung akzeptieren ([2]&[18]); [3]&[19] muessen bestaetigt sein, [3]!=[19] und 0/0 blockieren |
| 0x84 | ISO_CTRL | [1] MCU-Isolation (1 = isoliert) | bei Isolation keine MCU-/SRAM-Zugriffe |
| 0x98 | SRAM_CTRL | jeweils Schlaf/Shutdown/Override: AHB [0,1,2], SDIO [3,4,5], MCU-IRAM [6,7,8], RTC-SRAM [9,10,11]; [28] force mcu_iram cs | nur [0,1,6,7] (Schlaf/Shutdown) blockieren; Override-Bits [2,5,8,11] sind Resetwert 1 (Registersteuerung statt PMU-FSM) und blockieren nicht, solange Sleep/Shutdown 0 sind. Live `0x10024924`: Bits 0,1,6,7=0, Overrides 2,5,8,11=1, Bit28=1 -> SRAM verfuegbar. Keine SRAM_CTRL-Writes. |
| 0x03000248 (TOP) | Busbruecke | Wert 1 mit RTC->AP-AHB-Bruecke verknuepft | nur lesen, niemals aendern; keine 8051-Taktbedeutung belegt |
| 0x03002000/2010/2134/212c | Clockgen | RTC-Gate [8], MCU-Quelle [6], Teiler [19:16], Bypass [5] | gehoert dem Linux-CCF; Modul greift nicht zu |

## AHB-SRAM
- Physisch 8 KiB: [0x05200000, 0x05202000), Bildlimit 0x1800 Byte.
- Linkervertrag heartbeat-v2 (relativ zur Basis):
  CODE [0x0000,0x1000), XDATA [0x1000,0x1600), STATUS [0x1600,0x1640),
  Rest unberuehrt.
- Adressierung: EA_n=0 extern; Mars ([7]=1): IROM-Fenster n*2048 ab Basis +
  Offset*2048. v2 nur Offset 0, Basis 0x05200000. Kein DDR-Ausweichen.

## Firmware-Handshake heartbeat-v2 (XDATA, little-endian)
| Offset | Feld | Richtung | Bedeutung |
|---|---|---|---|
| 0x1600 | FW_MAGIC | FW->Host | "CB51" (0x43 0x42 0x35 0x31) |
| 0x1604 | FW_VERSION | FW->Host | u32 0x00000002 (ABI 2) |
| 0x1608 | HOST_BOOTKEY | Host->FW | frische 32-Bit-Startkennung |
| 0x160C | FW_BOOTKEY_ECHO | FW->Host | Echo von 0x1608 |
| 0x1610 | FW_COUNTER | FW->Host | u32 Herzschlag, laeuft in Schleife |
| 0x1614 | FW_SEQ | FW->Host | u32 Seqlock (ungerade waehrend Update), Carry-sicher |
| 0x1618 | FW_STATE | FW->Host | u16 0=init, 1=running |

## Live-Snapshot Milk-V Duo S (RISC-V SD, 2027-01-02, vor jedem Write)
RST_CTRL=0x001ffffd, CLKMUX=0x00001000, CTRL0=0x0520000c, CTRL1=0x05200000,
PMU=0x20128c00, STATUS=0x00000000, CLK_EN=0xffffffff, PWR_REQ=0x000f000f,
ISO_CTRL=0x00030000, SRAM_CTRL=0x10024924. Alle Werte sind mit TRM-Resetwerten
konsistent; der fruehere Profil-Blocker entstand durch die falsche Annahme,
CTRL0 muesste schon vor LOAD `0x05200084` sein, sowie durch das Blockieren der
Reset-Default-Bits PMU[29] und SRAM_CTRL-Overrides.

## Live-Befund und Preload-Flag
- `PROFILE_OK`: exaktes Zielprofil `0x05200084` + Adressbasis + CTRL1-Flags +
  Ressource; vor LOAD mit Resetwert `0x0c` absichtlich nein.
- `PROFILE_PRELOAD_OK` (Probe-Flag Bit 25): Basen `0x05200000`, CTRL1-Flags
  sauber, CTRL0-Modus `0x0c` oder `0x84`, reservierte Bits 0, Ressource ok.
  Erlaubt read-only Probe/SRAM-Diagnose; LOAD konfiguriert und verifiziert.
- `OWNER_READ_OK`: eigener aktiver Kern oder nicht-fremder Kern mit gehaltenem
  Reset (unowned UNKNOWN/STOPPED); freigegebener Reset ohne Besitz = foreign
  und blockiert.

## Historischer Review-Fix 2027-01-02 (durch Round 2 praezisiert)
- Die Regeln "PMU-Bits 21/29 blockieren" und "SRAM_CTRL-Bits 0,1,2,6,7,8
  blockieren" aus dem ersten Review-Fix sind durch die TRM-Resetwerte und den
  Live-Snapshot korrigiert: blockierend sind PMU[21] sowie SRAM_CTRL[0,1,6,7];
  PMU[29] und SRAM_CTRL-Overrides [2,5,8,11] sind Reset-Defaults.
