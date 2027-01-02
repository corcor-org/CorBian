# Testplan/Anleitung fuer COM13 - 8051 Stage 1 (ARM64 + RISC-V, Round 2)

Stand 2027-01-02 (Round-2-Boardtest). Auf Milk-V Duo S sind die Schritte 0-3
inklusive 20 Start/Stop-Runden auf RISC-V SD (CorBian v0.4.0) und ARM64 SD
(CorBian v0.3.1-arm64) erfolgreich durchgefuehrt worden (Ergebnis siehe
Abschnitt 5 und `docs/BOARD-TEST-20270102.md`). Die Basisregression
(RTC/Alarm, SDIO, C906L-Mailbox) bleibt offen; Schreib-/Starttest weiterhin
nur mit ausdruecklicher Inhaberfreigabe, `allow_write=1` +
`owner_confirmed=1`. Das Debian-Paket `corbian-8051` 0.2.1 ist im
signierten Multi-Arch-APT-Repository (main, riscv64 + arm64) installierbar;
Packaging unter `8051/packaging/`.

## Paket / Hashes (stage/MANIFEST.sha256)
- aarch64/bin/corbian-8051 (statisch aarch64, 755880 B, Tool 0.2.1)
  sha256 3eabb94875149cea416c4b286944122fe79367242169ab81a2d03eb05fb94b9f
- aarch64/bin/corbian-8051.ko (vermagic `7.3.10 SMP preempt mod_unload aarch64`, ABI 2)
  sha256 5782798653613e8fa81dae823960e1480b0c04d8eb6476abc2c1f6309a356abe
- riscv64/bin/corbian-8051 (statisch riscv64, 618328 B, Tool 0.2.1)
  sha256 b2cc1f5f8bf2251e273c1cc15ca46a3d1eb289140d563ba8f6c042cc266f3324
- riscv64/bin/corbian-8051.ko (vermagic
  `7.3.10-corevo-xtheadvector-exp preempt mod_unload modversions riscv`, ABI 2)
  sha256 819a09f16a2bc3522c69374e405496df49ee2b2568a9a1a038e0763eeb0cd486
- firmware/heartbeat-v2.bin (270 B)
  sha256 9b60a340f6bae4c97d765dfd6a6e53e8ac5e8573bd63e7c4018a811b29469a83
- firmware/heartbeat-v2.hex
  sha256 949eb35daaaee7f9b696f29807a707c88f6647647ee868b9878c926928770d6d
- firmware/heartbeat-v2.a51
  sha256 0b536a37b60d454cabf7a693917b9aff2dfdb8e584766c594642254099068fb3
- firmware/heartbeat-v2.manifest.json
  sha256 51c3a5c27409eb4f475e15cadfe407e1a3dfe7c2cfd130f7ae46b149dab9b26b

## Schritt 0 - Upload/Integritaet
1. stage/ auf dem Board in ein temporaeres Verzeichnis kopieren, z.B.
   `./8051-stage` (nicht veroeffentlichen).
2. Auf dem Board: `cd ./8051-stage && sha256sum -c MANIFEST.sha256` (9 OK).
3. Architektur waehlen: `ARCH=$(uname -m)`; `chmod +x $ARCH/bin/corbian-8051`;
   `./$ARCH/bin/corbian-8051 info` -> Tool 0.2.1, ABI 2, "UNVALIDATED on board",
   pinned Hash `9b60a340...`.

## Schritt 1 - Read-only Modul-Probe (Default allow_write=0 owner_confirmed=0)
Das Modul ist DTB-unabhaengig: eigenes platform_device, RTC-Regmap per
`syscon_regmap_lookup_by_compatible("sophgo,cv1800b-rtc")`, `/dev/corbian-8051`
(0600), keine Bindung an `rtc@5025000`, kein `/dev/mem`.
```sh
sudo insmod ./$ARCH/bin/corbian-8051.ko
cat /sys/module/corbian_8051/parameters/allow_write       # N
cat /sys/module/corbian_8051/parameters/owner_confirmed   # N
./$ARCH/bin/corbian-8051 probe --sram --sram-len 64
./$ARCH/bin/corbian-8051 probe --json
```
Erwartete Live-Werte (Milk-V Duo S, RISC-V v0.4.0 SD und ARM64 v0.3.1-arm64 SD; identische Resetwerte):
- RST_CTRL 0x001ffffd: MCU-Reset gehalten (Bit1=0), ICTL/MBOX/Bruecken 1,
  AHB-SRAM-Logik 1 (`RST_CTRL[9:7]=0x380`).
- CLKMUX 0x00001000; STATUS 0 (lokale Sicht).
- MCU51_CTRL0 0x0520000c: TRM-Resetdefault n=12, EA_n=0, XDATA-Modus 0,
  rom_def=0 (Mercury), ext. CODE-Basis 0x05200000. Zielprofil 0x05200084 wird
  erst durch LOAD unter gehaltenem Reset gesetzt (vorher `profile=no`,
  `preload=yes`).
- MCU51_CTRL1 0x05200000: IROM-Offset 0, Prefetch 0, ext. XDATA-Basis
  0x05200000; SFR-Ext-Anteil per v2-Firmwarevertrag 0.
- PMU 0x20128c00: Bit21 Autosleep=0, Bit29 Idle-Clock-Gate=1 (Resetdefault,
  akzeptiert, PMU wird nie geschrieben).
- CLK_EN 0xffffffff (Bits 3,4,5,7 =1); PWR_REQ 0x000f000f (req1/ack1 und
  req2/ack2 bestaetigt); ISO_CTRL 0x00030000 (Bit1=0, nicht isoliert).
- SRAM_CTRL 0x10024924: Sleep/Shutdown-Bits 0,1,6,7 =0; Override-Bits 2,5,8,11=1
  (Resetdefault, akzeptiert); SRAM verfuegbar.
- Erwartete Probe-Flags (read-only): board/regs/reset_held/clocks/power1/
  power2_confirmed/pmu_ok/sram_avail/bridge/address/preload/owner_read = yes;
  isolated/foreign = no; profile = no (exaktes Zielprofil noch nicht geladen);
  `probe --sram --sram-len 64` -> result ok (read-only SRAM-Dump erlaubt).
Abbruch: board mismatch, Registerfehler, Reset freigegeben ohne Besitz
(foreign), Isolation, fehlende Clocks/Versorgung, SRAM schlafend/shutdown,
PMU Autosleep, Bridge-Bits falsch, unerwartete Basen/Modi -> nichts schreiben.
Danach `sudo rmmod corbian_8051`; dmesg/Healthcheck.

## Schritt 2 - Negative Schreibgates (read-only Modul)
Mit `allow_write=0 owner_confirmed=0`:
- `load firmware/heartbeat-v2.bin --allow-write` -> EACCES/write-locked, RC 6
- `start --allow-write` -> EACCES/write-locked, RC 6
- `stop --allow-write` -> EACCES/write-locked, RC 6
- `load firmware/heartbeat-v2.bin` (ohne Flag) -> RC 5
Keine Register-/SRAM-Aenderung.

## Schritt 3 - Owner-freigegebener Write-/Starttest (nur mit Freigabe)
Vorbedingungen: ausdrueckliche Inhaberfreigabe, Modul mit
`insmod corbian-8051.ko allow_write=1 owner_confirmed=1`; alle Gates aus
Schritt 1 gruen. Dann:
1. `probe --json`: flags enthalten OWNER_CONFIRMED/BASES_LOADABLE/
   PROFILE_PRELOAD_OK/LOAD_ALLOWED, `profile=no` (vor LOAD), state unknown.
2. `load firmware/heartbeat-v2.bin --allow-write` -> VALID (270 B, Hash pinned),
   Treiber schreibt SRAM, nullt Statusblock, setzt CTRL0 maskiert auf
   0x05200084 (Ruecklesung inkl. reservierte Bits) und CTRL1 auf 0x05200000;
   status state=loaded(2), image_size=270, last_error=none; RST_CTRL bleibt
   gehalten, uebrige 9 Register unveraendert. Danach `probe`: profile=yes,
   preload=yes, sram_read_allowed=yes, start_ready=yes (wenn Reset gehalten).
3. `probe --sram --sram-len 64` -> erste Bytes muessen dem Firmwareanfang
   entsprechen (Resetvektor `02 00 10`), Statusblock genullt.
4. `start --allow-write` (oder `--bootkey HEX`) -> STARTING, zwei kohaerente
   Heartbeat-Proben mit Bootkey/Echo/Magic CB51/Version 2/State 1/Counter- und
   Seq-Fortschritt -> RUNNING(3), RC 0. Timeout/Tearing -> Rollback zu
   gehaltenem Reset + FAULT, kein RUNNING.
5. Handshake beobachten: `probe --sram-status --json` mehrfach; Bootkey=Echo,
   counter und 32-Bit-seq fortschreitend, seq stets gerade (Seqlock-Carry),
   bei ausreichender Rate Low-Byte-Uebertrag (0xfe->0x00) beobachten und
   dokumentieren; regulaerer 32-Bit-Wrap nur im Simulator nachweisbar.
6. `stop --allow-write` -> Reset gehalten (RST_CTRL neu lesen), Zaehlerstand
   nach 20 ms unveraendert, state stopped(0), owned=false, RC 0.
7. Wiederholte Start/Stop-Runden (Ziel 20): je Runde load -> start ->
   Heartbeat/Status pruefen -> stop; alle Runden gruen, keine neuen
   Kernelwarnungen/Call Traces, Healthcheck (Kernel, RTC-Zeit, systemd failed=0).
8. `rmmod corbian_8051` -> RC 0, kein Modul/Dev-Node; dmesg sauber.
Abbruch bei jedem Fehler/unsicheren Wert: Reset gehalten lassen (falls eigener
Kern), fremden Kern nie anfassen, exakte Fehlercodes/Register dokumentieren.
Keine RTC-Alarm-/SDIO-/Mailbox-destruktiven Tests in dieser Stufe.

## Schritt 4 - Regression (spaeter, getrennt freizugeben)
RTC/Alarm, SDIO/WLAN, C906L-Mailbox (1000 Roundtrips) laut Forschungsdokument
Stufe D/E; keine Aenderung an Bootkette/FIP/DTB/Kernel/Systemdateien.

## 5. Round-2-Board-Ergebnisse (RISC-V SD und ARM64 SD, 2027-01-02)
- Tarball `corbian-8051-stage-20270102-r2.tgz` (706564 B, sha256
  `d09de7dc3f494a991136b519eb051c404a700bcf4938756278ed4baa1ee950f2`,
  Teststand 726ad498...; finales Archiv mit gleichen Binary-/Firmware-Hashes,
  Testplan-Doku aktualisiert).
- RISC-V SD (CorBian v0.4.0, Kernel 7.3.10-corevo-xtheadvector-exp):
  - Read-only Modul: Probe-Flags `0x03cb3ee7` (board/regs/reset_held/clocks/
    power1/power2/sram_avail/pmu/bridge/address/preload/owner_read=yes,
    profile=no erwartet), SRAM-Dump `result: ok`, negative Schreibgates RC 6/5.
  - Write-enabled: LOAD `heartbeat-v2` -> state loaded(2), `CTRL0=0x05200084`,
    `CTRL1=0x05200000`, `RST_CTRL=0x001ffffd`; SRAM-First64 = Firmwareanfang.
  - START Bootkey `0xC0B18051` -> RUNNING(3): Magic `CB51`, Version 2, Echo=
    Bootkey, Counter 9->324 in 2.5 s, Seq 18->648 (Seq=2*Counter, stets
    gerade); Low-Byte-Carry 254->258 und 508->514 beobachtet. STOP -> Counter
    338/Seq 676 eingefroren, Reset gehalten. 20/20 Wiederholungsrunden PASS
    (Bootkeys 0xC0B10001..0xC0B10014). rmmod sauber, dmesg ohne Call Trace/
    WARNING/BUG, RTC lesbar, systemd failed=0.
- ARM64 SD (CorBian v0.3.1-arm64, Kernel 7.3.10 #2 aarch64):
  - Read-only Modul: Probe-Flags `0x03cb3ee7`, identischer
    Live-Registersnapshot, SRAM-Dump `result: ok`, negative Schreibgates
    RC 6/5.
  - Write-enabled: LOAD `heartbeat-v2` -> state loaded(2),
    `CTRL0=0x05200084` mit SRAM-Ruecklesung, `CTRL1=0x05200000`,
    `RST_CTRL=0x001ffffd`.
  - START Bootkey `0xC0B18051` -> RUNNING(3): 229 kohaerente Samples in
    2.5 s, Counter 6->320, Seq 12->640; Low-Byte-Carry 254->256 und 510->512
    beobachtet. STOP -> Counter 325/Seq 650 eingefroren, Reset gehalten.
    20/20 Wiederholungsrunden PASS, rmmod/dmesg/Health sauber.
- Basisregression (RTC/Alarm, SDIO, C906L-Mailbox) offen.
