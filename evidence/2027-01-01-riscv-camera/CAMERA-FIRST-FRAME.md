# CAMERA-FIRST-FRAME – erster echter Frame von Pi Camera v1.3 (OV5647)

Datum: 2027-01-01 (CET, Hostzeit); Board-Boot-ID unverändert
`628ae75a-e620-4abb-9871-99ab5d12ab5d` (kein Reboot).
Ausgeführt als Benutzer `corcor` (Gruppen `corcor`, `video`, `sudo`) über
USB-NCM `192.168.42.1`. Root-/SSH-Richtlinien und Kamerakonfiguration wurden
nicht verändert.

## Ergebnis

**Erster echter V4L2-Frame erfolgreich empfangen und gespeichert.**

- Tool: eigener riscv64-Capture-Client (`cam-capture/capture.c` im ARM64-Labor,
  auf Board `/tmp/cam_capture`), gestartet als `corcor`.
- Sensor-/Bridge-Setup vor dem Stream:
  - `/dev/v4l-subdev2` (ov5647): G_FMT `code=0x300e` (`MEDIA_BUS_FMT_SGBRG10_1X10`), `640x480`
  - `/dev/v4l-subdev1` (sg2000-csi2-0): S_FMT auf denselben Code/`640x480`
- Capture-Knoten: `/dev/video0` (`sg2000-isp`, Card `Sophgo SG2000 Capture 0`)
- Unterstützte Formate: `pBCC` (SBGGR12P), `pGCC` (SGBRG12P), `pgCC` (SGRBG12P),
  `pRCC` (SRGGB12P)
- Gewähltes Format: `pGCC` = `V4L2_PIX_FMT_SGBRG12P`, `640x480`,
  `bytesperline=960`, `sizeimage=460800`
- Puffer: 4 MMAP-Buffer, `VIDIOC_STREAMON` ok
- `VIDIOC_DQBUF`: `index=0`, `bytesused=460800`, `sequence=0`,
  `flags=0x2001` (MAPPED | TIMESTAMP_MONOTONIC; kein ERROR-Flag),
  `timestamp=1001.767390`
- Danach `VIDIOC_STREAMOFF` und Ressourcen freigegeben; kein Kernel-Oops,
  kein DQBUF-/Streaming-Fehler in der Ausgabe.

## Frame-Daten

- Rohframe (12-bit packed Bayer, SGBRG12P):
  `C:\CorKI\projects\opencode-server\CorBian-HW-Audit\camera-first-frame.raw`
- Größe: `460800` Bytes
- SHA-256: `6a55e4e3139b5c9dc259618f5521636e7991c32f3fb7655fb1a513e4ef23ec75`
- Dekodiert (640x480, 12-bit):
  - min `16`, max `2912`, Mittelwert `60.4`, Median `56`
  - 422 verschiedene Werte, 0 Sättigungswerte (4095)
- Visualisierung (Kontrastspreizung 1 %–99,9 %, Graustufen):
  `camera-first-frame.png` (und ungespreizt `camera-first-frame-gray.png`,
  16-bit PGM `camera-first-frame.pgm`)
- Inhalt: überwiegend dunkle Szene, im unteren rechten Bereich eine helle
  Reflektion/ein Objekt; vertikale Streifen/Black-Level sichtbar. Das belegt
  den vollständigen Pfad OV5647 → CSI2-0 → ISP-Capture-0 → `/dev/video0` →
  Userspace, ist aber **keine** Bildqualitäts-/Kalibrierungsaussage
  (Belichtung, Weißabgleich, Bayer-Orientierung und Dunkelbild nicht
  bewertet).

## Zusätzliche Rechte (Nutzerauftrag)

- `corcor` wurde in die Gruppen `video` und `sudo` aufgenommen:
  `uid=1000(corcor) gid=1000(corcor) groups=1000(corcor),27(sudo),44(video)`
- Verifiziert in neuer SSH-Sitzung als `corcor`:
  - `id -un` = `corcor`
  - `sudo -S -k id -un` = `root`
  - Kamera-Capture als `corcor` erfolgreich (nutzt `/dev/video0` über Gruppe
    `video`).
- Keine Änderung an `root`, `/etc/ssh/sshd_config*`, Kameratreibern/Overlay
  oder Boot-Konfiguration; kein Reboot.

## Grenzen

- Ein einzelner Frame bei 640x480; keine weiteren Auflösungen, kein
  Start/Stop-Stress, kein Timeout-Recovery-Test, keine C906L-/TPU-Parallel-
  tests, keine thermische Messung.
- Die dunkle Szene/Streifen sind mit dem aktuellen Aufbau (Kameraablage/
  Belichtung) zu erklären und müssen bei der Bildqualitätsprüfung weiter
  untersucht werden.
