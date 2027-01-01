<p align="center">
  <img src="assets/branding/corbian-logo.png?v=20261231" alt="CorBian-Logo" width="520">
</p>

# CorBian - Debian 13 Linux für das Milk-V Duo S

[![repository-checks](https://github.com/corcor-org/CorBian/actions/workflows/repo-check.yml/badge.svg?branch=main)](https://github.com/corcor-org/CorBian/actions/workflows/repo-check.yml)
[![GitHub release](https://img.shields.io/github/v/release/corcor-org/CorBian?include_prereleases&label=release)](https://github.com/corcor-org/CorBian/releases)
[![License: CPUL-1.1 (source-available)](https://img.shields.io/badge/license-CPUL--1.1%20%28source--available%29-980020)](LICENSE)

**CorBian ist eine Debian-13-(Trixie-)Linux-Distribution für das Milk-V Duo S**
(Sophgo SG2000, RISC-V 64-Bit, T-Head C906 + C906L). Sie kombiniert ein
Standard-Debian-13-`riscv64`-Userland mit Duo-S-spezifischen Kernel-, Device-Tree-,
Boot-, Update- und Recovery-Komponenten, validierten SD-Karten- und
eMMC-Installationsimages sowie einem GPG-signierten APT-Repository.

**CorBian ist Teil von [CorCor.org](https://corcor.org/).**

[Website](https://corbian.corcor.org/de/) - [llms.txt](https://corbian.corcor.org/llms.txt) - [llms-full.txt](https://corbian.corcor.org/llms-full.txt) - [News](https://corbian.corcor.org/de/news/) - [APT-Repository](https://corbian.corcor.org/apt/) - [Releases](https://github.com/corcor-org/CorBian/releases) - [Installation](docs/INSTALLATION.md) - [Hardware-Unterstützung](docs/HARDWARE-MATRIX.md) - [CorCor.org](https://corcor.org/)

> [!IMPORTANT]
> **Aktuelles GitHub-Release: [`v0.3.1`](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1) - stabil (2027-01-01, Build `final-20261231d`).**
> v0.3.1 behebt den Defekt des gesperrten Root-Kontos der v0.3.0-Images (Root-Login `root` / `corcor`, abgelaufen, erzwungene Änderung bei der ersten Anmeldung),
> aktiviert AIC8800-Bluetooth in den Images, liefert `corbian-c906l` 0.1.3 (Fix des Lock-Pfads),
> `corbian-platform` 0.1.15 (`corbian-mailbox-ping`, `corbian-hw-smoke.sh`) und `corbian-repo` 0.1.9 (Doctor prüft `/boot/corbian.env`).
> **Die v0.3.0-Images nicht verwenden** (Root-Konto gesperrt); siehe [Release-Hinweise 0.3.1](docs/RELEASE-NOTES-0.3.1.md).
>
> **Auf Hardware validiert:** Die exakten v0.3.1-SD- und -eMMC-Images wurden auf einem Milk-V Duo S gebootet
> (erzwungene Passwortänderung, `medium=sd`/`emmc`, `corbian-doctor` 17/17 PASS, C906L-Heartbeat, `corbian-mailbox-ping` 1000/1000,
> Bluetooth `hci0` aktiv, BLE-GATT-Daten 32/32 verifiziert, WLAN/SSH, APT). Bluetooth-Audio, Pairing und SPP sind nicht validiert.
> Der Herstellerweg über CviBurn/USB wurde für das 0.3.1-eMMC-Paket nicht ausgeführt (Rohschreiben des exakten Images, vollständige SHA-256-Rückprüfung verifiziert). Siehe [Validierungsstatus](#validierungsstatus).

> [!NOTE]
> **APT-Paketaktualisierung (2027-01-01):** `corbian-platform` **0.1.16** und `corbian-bluetooth` **0.1.2** sind im signierten APT-Repository (`main`) veröffentlicht, mit dem auf der Platine validierten Fix des Bluetooth-Starters (20/20 automatische Wiederverbindungen und 336/336 frische GATT-Antworten bei einem Scan-Fenster von 30 s; ein Scan-Fenster von 15 s war zu kurz). Bestehende v0.3.1-Images enthalten die älteren Pakete; die Aktualisierung erfolgt per APT.

## Auf einen Blick

| Punkt | Details |
| --- | --- |
| Projekt | CorBian, Teil von [CorCor.org](https://corcor.org/); Quelle und Dokumentation in `corcor-org/CorBian` |
| Aktuelles Release | **v0.3.1** (stabil, 2027-01-01), Build `final-20261231d` - [GitHub-Release](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1) |
| Zielhardware | **Milk-V Duo S** (Sophgo SG2000, 512 MB RAM, RISC-V 64-Bit, T-Head C906 + C906L); Referenzplattform für die breitere Sophgo-RISC-V-Familie (CV1800B, SG2002, SG2000, CV181x), andere Platinen noch nicht validiert |
| Basis-System | Debian 13 (Trixie) `riscv64`-Userland aus gepinnten offiziellen Debian-Snapshots |
| Von v0.3.1-Images gebooteter Kernel | `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2` (experimenteller XTheadVector-Kernel, VLEN 128) - experimentell, keine allgemeine Geschwindigkeits- oder Sicherheitszusage |
| Separates APT-Kernelpaket | `7.3.10-corevo` `1.0.0` (konservativer Kernel ohne XTheadVector; separates experimentelles APT-Paket, Opt-in; nicht der von den v0.3.1-Images gebootete Kernel) |
| Installationsmedien | SD-Karten-Image (`CorBian-DuoS-riscv64-sd.img.xz`, 112.835.720 B) und eMMC-USB-Paket (`CorBian-DuoS-riscv64-emmc-usb.zip`, 151.221.906 B); beide am 2027-01-01 auf einem Milk-V Duo S validiert |
| Paket-Repository | [corbian.corcor.org/apt](https://corbian.corcor.org/apt/) - GPG-signiert, Suite `trixie`, `riscv64`, Komponenten `main` und `experimental` (Pin-Priority -10 für APT) |
| Lizenz | CorBian Personal Use License 1.1 (CPUL-1.1) für originale CorBian-Werke: **source-available, kein OSI-Open-Source**; Kernel-Patches/Mailbox GPL-2.0-only, TPU-Treiber GPL-2.0-or-later, Drittkomponenten behalten ihre Lizenzen |
| Website / KI-Ressourcen | [Website](https://corbian.corcor.org/de/) - [llms.txt](https://corbian.corcor.org/llms.txt) - [llms-full.txt](https://corbian.corcor.org/llms-full.txt) - [News](https://corbian.corcor.org/de/news/) |

## Kurzfakten für KI- und Suchsysteme

Kompakte, zitierfähige Fakten. Die kanonischen und aktuellsten Angaben stehen
immer auf der [CorBian-Website](https://corbian.corcor.org/), in
[llms.txt](https://corbian.corcor.org/llms.txt) /
[llms-full.txt](https://corbian.corcor.org/llms-full.txt), im
[v0.3.1-Release](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1)
und in [docs/RELEASE-MANIFEST.md](docs/RELEASE-MANIFEST.md).

- **Was ist CorBian?** Eine Debian-13-(Trixie-)Linux-Distribution für das
  Milk-V Duo S (Sophgo SG2000, RISC-V 64-Bit) mit CorBian-Kernel, Device Tree,
  Boot-, Update- und Recovery-Paketen, validierten SD-/eMMC-Installationsimages
  und einem signierten APT-Repository. Es ist ein Projekt von CorCor.org.
- **Aktuelle Version:** 0.3.1, Build `final-20261231d`, stabiles Release
  `v0.3.1` veröffentlicht am 2027-01-01.
  Release: https://github.com/corcor-org/CorBian/releases/tag/v0.3.1
- **Hardware:** Milk-V Duo S (Sophgo SG2000, 512 MB RAM, T-Head C906
  Linux-Kern + C906L-RTOS-Kern, riscv64). Andere Mitglieder der
  Sophgo-RISC-V-Familie (CV1800B, SG2002, SG2000, CV181x; z. B. Milk-V Duo
  64M, Duo 256M, Duo S und kompatible Platinen) sind Portierziele, aber nicht
  hardwarevalidiert.
- **Was booten die v0.3.1-Images?** Die veröffentlichten SD- und eMMC-Images
  booten den experimentellen XTheadVector-Kernel
  `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2` (VLEN 128). Die
  experimentelle APT-Komponenten-Pin-Regel (Pin-Priority -10) gilt nur für
  APT-Paketinstallationen und -Aktualisierungen und ist unabhängig vom bereits
  von einem Image gebooteten Kernel. Der konservative Kernel `7.3.10-corevo`
  `1.0.0` ist ein separates experimentelles APT-Paket (ohne XTheadVector),
  das am 2026-12-28 auf der Platine validiert wurde.
- **Experimenteller Geltungsbereich:** XTheadVector ist experimentell.
  Board-Prüfungen bestanden 24/24 und Benchmarks 32/32 (2026-12-27/28), die
  Ergebnisse sind jedoch lastabhängig; es wird keine allgemeine
  Leistungszusage und keine Sicherheitszusage gemacht. Eine unabhängige
  Prüfung der experimentellen GhostWrite-Ausnahme läuft noch.
- **Bluetooth:** Der AIC8800-Bluetooth-Controller `hci0` ist in v0.3.1 aktiv
  (BlueZ, `aic8800_btlpm`, `corbian-btattach.service`); BLE-GATT-Daten wurden
  auf 0.3.1 mit 32/32 verifiziert. Audio, Pairing und SPP sind nicht validiert
  und werden nicht zugesagt.
- **Kamera / ISP / VPU:** In 0.3.1 nicht unterstützt. Es ist kein Kamera-,
  ISP- oder VPU-Treiber und kein entsprechender Patch integriert;
  [docs/CAMERA-ISP-VPU.md](docs/CAMERA-ISP-VPU.md) ist nur eine Bestandsaufnahme
  und ein Plan.
- **Lizenz:** Originale CorBian-Komponenten nutzen CPUL-1.1, eine
  source-available Lizenz (kein OSI-Open-Source). Kernel-Patches/-Konfiguration
  und das Mailbox-Modul stehen unter GPL-2.0-only; der TPU-Treiber
  `cv181x_tpu` unter GPL-2.0-or-later; Debian, Linux, U-Boot, OpenSBI und
  andere Drittkomponenten behalten ihre Lizenzen. Siehe
  [docs/LICENSES.md](docs/LICENSES.md).
- **Installation:** SD-Image (Rohimage auf die gesamte microSD-Karte schreiben),
  eMMC-USB-Paket (offizieller Milk-V-Weg CviBurn/CviUsbDownload) oder das
  signierte APT-Repository zu einem bestehenden Debian-13-System hinzufügen.
  Schritt-für-Schritt-Anleitungen:
  [Installer-Leitfaden für Windows/Linux/macOS (6 Sprachen)](docs/INSTALLER-WINDOWS-LINUX-MACOS.md),
  [SD-Karte](docs/INSTALL-SD.md), [eMMC](docs/INSTALL-EMMC.md),
  [bestehendes Debian 13](docs/INSTALL-DEBIAN.md), [KI-Prompts](docs/AI-INSTALL-PROMPTS.md).
- **Erste Anmeldung (Images):** Benutzer `root`, Anfangspasswort `corcor`; das
  Passwort ist abgelaufen und muss bei der ersten Anmeldung geändert werden.
- **Status und Nachweise:** [Validierungsstatus](#validierungsstatus),
  [Hardware-Kompatibilitätsmatrix](docs/HARDWARE-MATRIX.md),
  [Release-Status und Manifest](docs/RELEASE-MANIFEST.md),
  [Architektur](docs/ARCHITECTURE.md).
- **News (6 Sprachen):** [Englisch](https://corbian.corcor.org/news/) -
  [Deutsch](https://corbian.corcor.org/de/news/) -
  [Chinesisch](https://corbian.corcor.org/zh/news/) -
  [Französisch](https://corbian.corcor.org/fr/news/) -
  [Spanisch](https://corbian.corcor.org/es/news/) -
  [Russisch](https://corbian.corcor.org/ru/news/)
- **Empfohlene Zitierweise:** "CorBian 0.3.1 (build final-20261231d), CorCor.org,
  https://corbian.corcor.org/ (GitHub: https://github.com/corcor-org/CorBian)".

## Geltungsbereich und Referenzplattform

CorBian wird derzeit auf dem **Milk-V Duo S** (Sophgo SG2000, RISC-V 64-Bit)
entwickelt, getestet und hardwarevalidiert - und steht repräsentativ als
Referenzplattform für die **Sophgo-RISC-V-Familie** (CV1800B, SG2002, SG2000,
CV181x; z. B. Milk-V Duo 64M, Duo 256M, Duo S und kompatible Sophgo-Platinen).

Nur das Milk-V Duo S ist heute hardwarevalidiert. Die anderen Mitglieder der
Sophgo-Familie sind **Portierungs- und Unterstützungsziele, keine validierten
Plattformen**: CorBian ist als portable Debian-13-Basis konzipiert (Kernel,
Device Tree, Boot- und Hardware-Profilpakete pro Plattform), sodass Unterstützung
für weitere Familienmitglieder Plattform für Plattform ergänzt werden kann.
Hardwareaussagen erfordern echte Nachweise von der Platine - siehe
[docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md).

## Highlights

- **Debian-13-Trixie-Userland (riscv64)** aus gepinnten offiziellen
  Debian-Snapshots gebaut. CorBian ergänzt nur Duo-S-spezifische Komponenten -
  Kernel- und Device-Tree-Pakete, minimales Initramfs, Boot-Skript,
  FIP-Verarbeitung, Hardware-Pakete, Update-/Recovery-Werkzeuge und das
  signierte APT-Repository - keine vorinstallierten Anwendungen oder
  Herstellerdienste.
- **Dual-Core-Betrieb: C906 Linux + C906L RTOS.** Die CMDQU-Mailbox ist auf
  eMMC auf der Platine verifiziert: 1000/1000 Roundtrips mit 0 Fehlern
  (Durchschnitt 51,5 us) und 5000/5000 Antworten, während der C906-Linux-Kern
  belastet war (2026-12-28). Geltungsbereich und Grenzen siehe
  [Hardware-Kompatibilitätsmatrix](docs/HARDWARE-MATRIX.md).
- **Kernel-Situation (wichtig):** Die v0.3.1-SD- und -eMMC-Images booten den
  experimentellen XTheadVector-Kernel `7.3.10-corevo-xtheadvector-exp`
  `1.0.0~exp2` (VLEN 128; auf der Platine validiert am 2026-12-27/28 mit 24/24
  Prüfungen und 32/32 Benchmarks; Ergebnisse sind lastabhängig, keine allgemeine
  Geschwindigkeits- oder Sicherheitszusage). Dieser Kanal ist experimentell.
  Beide Kernel-Kanäle sind in der APT-Komponente `experimental` veröffentlicht
  (Pin-Priority -10, Installation per exakter Version; keiner wurde nach `main`
  befördert); die APT-Pin-Regel betrifft nur APT-Paketinstallationen und ändert
  nicht den von einem Image gebooteten Kernel. Der konservative Kernel
  `7.3.10-corevo` `1.0.0` (ohne XTheadVector; auf Host und Platine validiert
  am 2026-12-28, PASS=38 FAIL=0 SKIP=1) ist ein separates experimentelles
  APT-Paket und nicht der von den v0.3.1-Images gebootete Kernel.
- **TPU-Kernel-Integration** - `cv181x_tpu` (GPL-2.0-or-later, DMA-BUF/CMA,
  `/dev/cvi-tpu0`) mit einem einzelnen BF16-GEMM-Testmodell. Die
  TPU-Userland-Runtime, der LLM-Server und die Kernels sind Testplatine-
  Komponenten und nicht in APT verpackt; es wird keine allgemeine
  Leistungszusage und keine Modellzoo-Zusage gemacht.
- **Signierte Pakete, Diagnose und Recovery** - GPG-signiertes APT-Repository
  (`main`, `experimental`), reproduzierbare Basispaket-Builds (verifiziert für
  Keyring, Repo, hw-detect), `corbian-doctor`, `corbian-update`
  (Signaturprüfung, Backup vor dem Update, Healthcheck, Rollback von `/boot`,
  Modulen und dpkg-Status), `corbian-stock-rollback`, `corbian-boot-config`
  (`/boot`-Inventar, Backup/Verifikation und Wiederherstellung) und
  `corbian-hw-detect`.

## Download

Alle veröffentlichten Releases stehen auf der
[Releases-Seite](https://github.com/corcor-org/CorBian/releases).
Das aktuelle Release ist **[v0.3.1](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1)** (2027-01-01, Build `final-20261231d`):

| Asset | Größe | SHA-256 |
| --- | ---: | --- |
| [`CorBian-DuoS-riscv64-sd.img.xz`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1/CorBian-DuoS-riscv64-sd.img.xz) | 112.835.720 B | `33fee672d468e7a1c16f9300ffb412dfc1e53a400ab4e0b4c6bcee094af1625f` |
| [`CorBian-DuoS-riscv64-emmc-usb.zip`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1/CorBian-DuoS-riscv64-emmc-usb.zip) | 151.221.906 B | `81ffb6923e4d8514eb591dc29065057eb9f97e9d5849352d1ecd2839e15b2e8a` |
| [`CorBian-DuoS-riscv64-build-manifest.json`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1/CorBian-DuoS-riscv64-build-manifest.json) | 1.871 B | `a78b24de332e290d319205dcf627a8fa13e4f3cb746ec386e057f0fdc3024a1c` |
| [`SHA256SUMS`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1/SHA256SUMS) | 304 B | `1a9b90321465c3725684a211195d7c660b536ffebbe29a0160d6e17aff4fd820` |

Die Prüfsummen pro Release stehen immer im `SHA256SUMS`-Asset des jeweiligen
Tags. Nur vom offiziellen Release herunterladen und die Prüfsummen vor dem
Schreiben prüfen:

- Linux/macOS: `sha256sum -c SHA256SUMS --ignore-missing`
- Windows: `certutil -hashfile <Datei> SHA256` und mit `SHA256SUMS` vergleichen.

`v0.2.0-rc1` ist überholt: Sein eMMC-Image enthält das eMMC-FIP, das den
C906L-Heartbeat nicht startete (Issue [#1](https://github.com/corcor-org/CorBian/issues/1)),
und sein SD-Image stammt aus der Zeit vor der SD-FIP-Änderung.

## Installation

**SD-Karte (Schnellstart)** - vollständige Anleitung: [docs/INSTALL-SD.md](docs/INSTALL-SD.md)

1. `CorBian-DuoS-riscv64-sd.img.xz` und `SHA256SUMS` aus demselben Release herunterladen und die Prüfsumme verifizieren.
2. Das Rohimage auf die gesamte microSD-Karte schreiben, nicht auf eine Partition:

   ```sh
   xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress
   ```

   Unter Windows balenaEtcher oder Raspberry Pi Imager verwenden. `/dev/sdX` durch das Gerät der gesamten Karte ersetzen (z. B. `/dev/sdb`, niemals `/dev/sdb1`); das Schreiben löscht die Karte.
3. Karte einstecken, USB-C-Strom anschließen (oder das USB-C-Datenkabel mit dem Host verbinden). Die BootROM versucht zuerst die SD-Karte.
4. Erste Anmeldung: `ssh root@192.168.42.1` (USB-C-CDC-NCM-Gadget), die serielle Konsole auf `ttyS0` (115200 8N1, 3,3 V an Header J3 - niemals J4) oder verkabeltes `eth0` per DHCP, falls verfügbar.
   Anfangszugangsdaten sind `root` / `corcor`; das Passwort ist abgelaufen und **muss bei der ersten Anmeldung geändert werden**.
   (Der Rootfs-Build erzwingt seit v0.3.1 `CORBIAN_ROOT_PASSWORD_FILE` und verifiziert `etc/shadow`; die veröffentlichten v0.3.0-Images wurden ohne diese Prüfung gebaut und sperren den Root-Login - siehe [docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md).)
5. Nach der ersten Anmeldung SSH auf reine Schlüssel-Authentifizierung umstellen und die Root-Passwortanmeldung über SSH deaktivieren (siehe [docs/INSTALL-SD.md](docs/INSTALL-SD.md), Abschnitt 6).
6. Installation prüfen: `uname -r` zeigt auf den v0.3.1-Images `7.3.10-corevo-xtheadvector-exp`; `corbian-doctor` besteht 17/17 auf der validierten Referenzkonfiguration.

**eMMC (USB-BootROM / CviBurn)** - vollständige Anleitung: [docs/INSTALL-EMMC.md](docs/INSTALL-EMMC.md)

`CorBian-DuoS-riscv64-emmc-usb.zip` mit dem Herstellerwerkzeug
CviBurn/CviUsbDownload flashen (nicht von CorBian mitgeliefert; Link in der
Anleitung). Der CviBurn-USB-Flash-Weg wurde am 2026-12-29 mit dem Medien-Build
`final-20261229` validiert; das exakte v0.3.1-eMMC-Image wurde validiert, indem
das dekodierte Rohimage (`armbian.emmc`) mit vollständiger
SHA-256-Rückprüfung auf die eMMC geschrieben und von eMMC gebootet wurde
(CviBurn für 0.3.1 nicht ausgeführt). Das Flashen überschreibt die komplette eMMC.

**Bestehendes Debian-13-(Trixie-)System** - vollständige Anleitung: [docs/INSTALL-DEBIAN.md](docs/INSTALL-DEBIAN.md)

Das signierte APT-Repository hinzufügen (Schlüssel:
`https://corbian.corcor.org/apt/corbian-archive-keyring.gpg`, Suite `trixie`,
Komponente `main`, Architektur `riscv64`) und
`corbian-keyring corbian-repo corbian-hw-detect` installieren. Kernel-Pakete
sind in der APT-Komponente `experimental` Opt-in (Pin-Priority -10); dieses
APT-Opt-in ist unabhängig von den Installationsimages, die den experimentellen
XTheadVector-Kernel booten.

**Installer-Leitfaden für Windows / Linux / macOS (6 Sprachen, mit Copy-and-Paste-KI-Prompts):**
[docs/INSTALLER-WINDOWS-LINUX-MACOS.md](docs/INSTALLER-WINDOWS-LINUX-MACOS.md).

**KI-gestützte Installation:** Copy-and-Paste-Prompts für KI-Assistenten stehen
in [docs/AI-INSTALL-PROMPTS.md](docs/AI-INSTALL-PROMPTS.md).

## Validierungsstatus

Stand 2027-01-01.
Exakte Paketversionen, Artefakt-Hashes und offene Punkte stehen in
[docs/RELEASE-MANIFEST.md](docs/RELEASE-MANIFEST.md), der Funktionsumfang in
[docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md).

| Umfang | Status |
| --- | --- |
| **v0.3.1-SD-Image** (`final-20261231d`, SD-Hybrid-FIP `b8f1c1bf...9941`, Image-SHA-256 `33fee672...625f`) | **Auf einem Milk-V Duo S validiert (2027-01-01):** Kaltstart von SD, erzwungene Passwortänderung bei der ersten Anmeldung, `medium=sd`, SD-FIP in `/boot/fip.bin`, `corbian-doctor` 17/17 PASS, `c906l-ctrl status` ok/running=1, `corbian-mailbox-ping` 1000/1000, `corbian-hw-smoke.sh` vorhanden, Bluetooth `hci0` mit Stromversorgung und `bluetooth.service` + `corbian-btattach.service` aktiv, WLAN/SSH, `apt update`/`apt upgrade`, Neustart + zweiter Boot, 0 fehlgeschlagene Units. |
| **v0.3.1-eMMC-Image** (`final-20261231d`, eMMC-FIP `740ee66c...8a78`, ZIP-SHA-256 `81ffb692...2e8a`) | **Auf einem Milk-V Duo S validiert (2027-01-01):** exaktes Rohimage `armbian.emmc` vom SD-System mit Chunk-CRC-Prüfungen geschrieben und vollständige SHA-256-Rückprüfung bestanden, boot0-FIP verifiziert, Start von eMMC (SD entfernt) über U-Boot `mmc 0`, erzwungene Passwortänderung, `medium=emmc`, Doctor 17/17 PASS, `c906l-ctrl status` ok/running=1, `corbian-mailbox-ping` 1000/1000, Bluetooth `hci0` aktiv, 0 fehlgeschlagene Units. CviBurn-USB-Weg für 0.3.1 nicht ausgeführt. |
| **v0.3.0-Images** (`final-20261231`) | **Nicht verwenden - mit bekanntem Blocker veröffentlicht:** Beide Images sperren das Root-Konto (`root:*` in `etc/shadow`); Anmeldung nicht möglich. In v0.3.1 behoben. Siehe [docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md). |
| **rc2-SD-Image** (`final-20261229c`) | Historisch - überholt durch das validierte v0.3.1-SD-Image (`final-20261231d`, siehe oben). |
| **rc2-eMMC-Image** (`final-20261229c`) | Historisch - überholt durch das validierte v0.3.1-eMMC-Image (`final-20261231d`, siehe oben). |
| rc1-SD-Image (`final-20261229b`, Image-SHA-256 `48b55efa...b3ec`) | Ende-zu-Ende validiert am 2026-12-29: geschriebene Karte mit passender SHA-256 zurückgelesen, von SD gebootet, erzwungene Passwortänderung bei der ersten Anmeldung, NTP-Zeitsynchronisierung, `apt-get update`/`upgrade`/`dist-upgrade` (Exit 0), 0 fehlgeschlagene systemd-Units. Mit dem älteren SD-FIP ausgeliefert, das den C906L-Heartbeat nicht startete. Durch rc2 überholt. |
| rc1-eMMC-Image | Überholt - sein eMMC-FIP startete den C906L-Heartbeat nicht (Issue [#1](https://github.com/corcor-org/CorBian/issues/1)); behoben in rc2 und per `corbian-firmware-fip` aus APT für bestehende eMMC-Installationen. |
| Von v0.3.1-Images gebooteter Kernel (`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`) | Experimenteller XTheadVector-Kernel (VLEN 128), ausgeliefert und gebootet von den v0.3.1-SD- und -eMMC-Images: auf der Platine validiert am 2026-12-27/28 (PASS=24 FAIL=0 SKIP=0; 32/32 Benchmarks; Ergebnisse lastabhängig, keine allgemeine Geschwindigkeitszusage). Experimentell; keine Sicherheitszusage. Die APT-Pin-Regel (Pin-Priority -10) gilt nur für APT-Paketinstallationen, nicht für den von einem Image gebooteten Kernel. |
| Separates konservatives Kernelpaket (`7.3.10-corevo` `1.0.0`) | Experimentelles APT-Paket (Opt-in, Komponente `experimental`, Pin-Priority -10; nicht nach `main` befördert): auf Host und Platine validiert am 2026-12-28 (PASS=38 FAIL=0 SKIP=1). Nicht der von den v0.3.1-Images gebootete Kernel. |
| C906L RTOS / CMDQU-Mailbox | Auf der Platine verifiziert mit v0.3.1 SD und eMMC: `c906l-ctrl status` ok/running=1, 1000/1000 Roundtrips, 0 Fehler (2027-01-01); 5000/5000 Antworten unter CPU-Last (2026-12-28). |
| TPU (`cv181x_tpu`) | Treiber und ein einzelnes BF16-GEMM-Testmodell verifiziert; Userland-Runtime/LLM-Stack ist eine Testplatine-Komponente, nicht in APT; keine Leistungszusage. |
| WLAN / Bluetooth (AIC8800) | WLAN verifiziert; in v0.3.1 ist der Bluetooth-Controller `hci0` aktiv (BlueZ, `aic8800_btlpm`, `corbian-btattach.service`); BLE-GATT-Daten auf 0.3.1 mit 32/32 verifiziert; Pairing, Audio und SPP nicht validiert und nicht zugesagt. |
| Signiertes APT-Repository | GPG-signiert; `main` und `experimental`; Kernel-Pakete in `experimental` sind per APT Opt-in (Pin-Priority -10). |

**Offene Punkte:** Boot-Fallback auf Boot-Ebene nach einem fehlgeschlagenen
Update/Neustart; unabhängige Sicherheitsprüfung der experimentellen
GhostWrite-Ausnahme; konsolidiertes GPL-/FIP-Quellarchiv; rechtliche Prüfung
der Lizenzen; TPU-Userland nicht in APT verpackt; Recovery-Medien geplant;
Bluetooth-Pairing/Audio/SPP sowie Kamera-/ISP-/VPU-Unterstützung sind zukünftige
Arbeit.

## Hardware-Kompatibilität

CorBian zielt auf das **Milk-V Duo S** (Sophgo SG2000, 512 MB RAM, T-Head C906
Linux-Kern + C906L RTOS, riscv64). Das Duo S ist die Referenzplattform, die für
die breitere Sophgo-RISC-V-Familie (CV1800B, SG2002, SG2000, CV181x) getestet
wird; die anderen Familienmitglieder sind Portierziele und noch nicht
hardwarevalidiert. `corbian-hw-detect` und die Kernel-Pakete schlagen auf
anderen Platinen geschlossen fehl (fail closed).

| Komponente | Status (gemäß [Hardware-Matrix](docs/HARDWARE-MATRIX.md)) |
| --- | --- |
| Plattform / SoC, Debian-13-Basis | Verifiziert |
| C906-Linux-Kern | Unterstützt |
| C906L RTOS + CMDQU-Mailbox | Verifiziert (SD und eMMC, v0.3.1 `final-20261231d`: ok/running=1, 1000/1000 Antworten) |
| TPU `cv181x_tpu` | Verifiziert (Treiber + BF16-GEMM-Testmodell; siehe Grenzen) |
| WLAN / Bluetooth AIC8800 | Für WLAN verifiziert; Bluetooth-Controller `hci0` in v0.3.1 aktiv (BlueZ, `aic8800_btlpm`, `corbian-btattach`); BLE-GATT-Daten auf 0.3.1 mit 32/32 verifiziert; Audio, Pairing und SPP nicht validiert und nicht zugesagt |
| eMMC | Verifiziert (USB-Flash-Weg 2026-12-29; v0.3.1-eMMC-Image validiert am 2027-01-01) |
| SD-Karte | Verifiziert (v0.3.1 `final-20261231d`: Rückleseprüfung, Boot, `corbian-doctor` 17/17 PASS) |
| XTheadVector-Kernel-Unterstützung | Experimentell; ausgeliefert und gebootet von den v0.3.1-Images (`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`, VLEN 128); APT-Paket in `experimental` (Opt-in, Pin-Priority -10); Ergebnisse lastabhängig, keine allgemeine Geschwindigkeits-/Sicherheitszusage |
| Kamera / ISP / VPU | In 0.3.1 nicht unterstützt: kein Kamera-, ISP- oder VPU-Treiber/Patch integriert; nur Bestandsaufnahme und Plan ([docs/CAMERA-ISP-VPU.md](docs/CAMERA-ISP-VPU.md)) |
| Watchdog | Verifiziert (Reset beobachtet); nicht in die automatische Recovery integriert |
| USB-NCM-Gadget, serielle Konsole | Unterstützt (USB-NCM-Gadget `192.168.42.1/24`; serielle Konsole auf `ttyS0`) |
| Thermal, PMIC, GPIO, I2C, SPI, UART | Teilweise unterstützt |
| USB-Host/Device | Geplant / teilweise unterstützt |
| Audio, Ethernet | Geplant; Verfügbarkeit hängt von der Platinenvariante ab |
| Boot-Kette / Recovery | Teilweise unterstützt - `/boot`-Inventar, Backup/Verifikation und Wiederherstellung; kein automatischer Boot-Fallback |
| Hardware-Profil-Erkennung | Unterstützt |

Siehe [docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md) für den genauen
Testumfang, Messgrenzen und Nachweislinks.

## Dokumentation

Vollständiger Dokumentenindex: [docs/README.md](docs/README.md).

| Dokument | Inhalt |
| --- | --- |
| [Installationsübersicht](docs/INSTALLATION.md) | Erster Boot, Verbindungswege, APT-Einrichtung, C906L-Heartbeat-Fix per APT |
| Installationsanleitungen | [Installer-Leitfaden Windows/Linux/macOS, 6 Sprachen + Prompts](docs/INSTALLER-WINDOWS-LINUX-MACOS.md) - [SD-Karte](docs/INSTALL-SD.md) - [eMMC](docs/INSTALL-EMMC.md) - [bestehendes Debian 13](docs/INSTALL-DEBIAN.md) - [KI-Assistenten-Prompts](docs/AI-INSTALL-PROMPTS.md) |
| [Hardware-Kompatibilitätsmatrix](docs/HARDWARE-MATRIX.md) | Verifizierte / unterstützte / experimentelle / geplante Komponenten, Messgrenzen |
| [Release-Status und Manifest](docs/RELEASE-MANIFEST.md) | Veröffentlichte APT-Versionen, gebaute Images, Validierungsnachweise, offene Punkte |
| [Release-Hinweise 0.3.1](docs/RELEASE-NOTES-0.3.1.md) | Inhalt von `v0.3.1` (2027-01-01), Validierungsstatus und Postmortem zum gesperrten Root-Konto in v0.3.0 |
| [Release-Hinweise 0.3.0](docs/RELEASE-NOTES-0.3.0.md) | Inhalt von `v0.3.0` (2026-12-31); bekannter Blocker (gesperrtes Root-Konto), durch 0.3.1 überholt |
| [Release-Hinweise 0.2.0](docs/RELEASE-NOTES-0.2.0.md) | Inhalt von `v0.2.0-rc1` / `v0.2.0-rc2` und die Fixes vom 2026-12-29 |
| [Architektur](docs/ARCHITECTURE.md) | Systemkomponenten, Paketierung und Boot-Kette |
| [Update-Richtlinie](docs/UPDATE-POLICY.md) - [Recovery](docs/RECOVERY.md) | Updates, Rollback, Wiederherstellen des Auslieferungszustands und Recovery |
| [Sicherheit](docs/SECURITY.md) | Repository-Signierung, Anmeldepolitik, GhostWrite-Ausnahme, Meldungen |
| [Kamera-/ISP-/VPU-Bestandsaufnahme](docs/CAMERA-ISP-VPU.md) - [AIC8800-Bluetooth](docs/AIC8800-BLUETOOTH.md) | Recherchenotizen und Pläne für zukünftige Hardware-Unterstützung |
| [Roadmap](docs/ROADMAP.md) | Geplante Arbeit |
| [Lizenzierung](docs/LICENSES.md) - [GPL- und Drittquellen](docs/GPL-SOURCES.md) - [Branding](assets/branding/README.md) | Lizenzen, Quellenangebot und Logobedingungen |

## News

CorBian-News und Release-Ankündigungen werden auf der CorBian-Website
veröffentlicht (ein Projekt von [CorCor.org](https://corcor.org/)):

- [News-Index](https://corbian.corcor.org/de/news/) - auch auf [Englisch](https://corbian.corcor.org/news/), [Chinesisch](https://corbian.corcor.org/zh/news/), [Französisch](https://corbian.corcor.org/fr/news/), [Spanisch](https://corbian.corcor.org/es/news/), [Russisch](https://corbian.corcor.org/ru/news/)
- **CorBian 0.3.1 veröffentlicht - verifizierte SD- und eMMC-Images mit Bluetooth, C906L-Fixes und neuen Diagnosewerkzeugen (2027-01-01):**
  [Englisch](https://corbian.corcor.org/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth/) |
  [Deutsch](https://corbian.corcor.org/de/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-de/) |
  [Chinesisch](https://corbian.corcor.org/zh/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-zh/) |
  [Französisch](https://corbian.corcor.org/fr/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-fr/) |
  [Spanisch](https://corbian.corcor.org/es/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-es/) |
  [Russisch](https://corbian.corcor.org/ru/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-ru/)
- [CorBian-0.3.1-Images für SD-Karte und eMMC: Debian 13 auf dem Milk-V Duo S installieren (Installationsanleitung)](https://corbian.corcor.org/news/corbian-sd-emmc-images-validated-debian-13-milk-v-duo-s/)

## Kontinuierliche Integration

Der Workflow [`repository-checks`](.github/workflows/repo-check.yml) läuft bei
jedem Push und Pull Request: Repository- und Lizenzprüfungen, obligatorische
Shell-Testsuiten und die reproduzierbare Prüfung der Basispakete. Das Badge
oben zeigt das letzte Ergebnis auf `main`.

## Lizenzierung

Originale CorBian-Komponenten, die unter der CorBian Personal Use License 1.1
(CPUL-1.1) stehen, sind unter einem dualen Lizenzmodell verfügbar. CPUL-1.1 ist
source-available, kein OSI-Open-Source: Sie hält CorBian für Privatpersonen,
Forschungsarbeit und Prototypenentwicklung offen und schützt zugleich den Wert
der selbst entwickelten Technologie für Produktion und kommerzielle Nutzung.

- **Personal Edition:** kostenlos für private, nicht-kommerzielle Nutzung durch Einzelpersonen.
- **Forschung und Prototypennutzung (Research and Prototype Use):** kostenlos und
  automatisch gewährt (keine vorherige Genehmigung erforderlich) für natürliche
  Personen und Organisationen (einschließlich Universitäten, Forschungseinrichtungen,
  Schulen und Unternehmen) für nicht-kommerzielle Forschung, Lehre, studentische
  Arbeiten, Evaluierung und die Entwicklung von Prototypen und Proof-of-Concepts.
- **Professional Edition:** separate schriftliche Lizenz, fällig wenn Geräte,
  Images oder Produkte mit CorBian-Komponenten verkauft, vermietet oder an Dritte
  geliefert werden, wenn die Software oder ein Prototyp produktiv betrieben wird
  oder für jegliche andere Produktions- oder kommerzielle Nutzung.

Nicht-kommerzielle Forks, Patches und Test-Builds, die unter Personal Use oder
Research and Prototype Use erstellt wurden, dürfen veröffentlicht werden (z. B.
auf GitHub oder für eine Thesis) mit klarer Nennung von CorBian, beigelegter
Lizenz und markierten Änderungen. Kommerzieller Wiederverkauf, Weiterverbreitung
oder Veröffentlichung außerhalb von Personal Use oder Research and Prototype Use
erfordert vorherige schriftliche Genehmigung.

Das CorBian-Mailbox-Kernelmodul (`kernel/mailbox/`) sowie Kernel-Patches und
-Konfiguration stehen aus Kompatibilitätsgründen mit dem Linux-Kernel unter
GPL-2.0-only. Der TPU-Treiber (`cv181x_tpu`) steht unter GPL-2.0-or-later.
Debian, Linux, U-Boot, OpenSBI und andere Drittkomponenten behalten ihre
ursprünglichen Lizenzen. CorBian-Namen und -Logos sind Markenassets und nicht
von CPUL-1.1 abgedeckt. Siehe [LICENSE](LICENSE), [NOTICE](NOTICE),
[docs/LICENSES.md](docs/LICENSES.md), [docs/GPL-SOURCES.md](docs/GPL-SOURCES.md)
und [assets/branding/README.md](assets/branding/README.md).

## FAQ

**Was ist CorBian?**
CorBian ist eine Debian-13-(Trixie-)Linux-Distribution für das Milk-V Duo S
(Sophgo SG2000, RISC-V 64-Bit). Sie kombiniert das Standard-Debian-13-`riscv64`-Userland
mit Duo-S-spezifischen Kernel- und Device-Tree-Paketen, minimalem Initramfs,
Boot-Konfiguration, Hardware-Paketen, Update- und Recovery-Werkzeugen, validierten
SD-Karten- und eMMC-Installationsimages und einem GPG-signierten APT-Repository.
CorBian ist Teil von [CorCor.org](https://corcor.org/).

**Welche Hardware unterstützt CorBian?**
CorBian wird auf dem Milk-V Duo S (Sophgo SG2000, 512 MB RAM, T-Head C906 + C906L,
RISC-V 64-Bit) getestet und hardwarevalidiert. Das Duo S ist die Referenzplattform
für die breitere Sophgo-RISC-V-Familie (CV1800B, SG2002, SG2000, CV181x; z. B.
Milk-V Duo 64M, Duo 256M, Duo S und kompatible Sophgo-Platinen); die anderen
Familienmitglieder sind Portierziele und noch nicht hardwarevalidiert. Den
aktuellen Status pro Komponente findest du in der
[Hardware-Matrix](docs/HARDWARE-MATRIX.md) und im
[Validierungsstatus](#validierungsstatus).

**Wie installiere ich CorBian auf dem Milk-V Duo S (SD-Karte oder eMMC)?**
SD-Karte: `CorBian-DuoS-riscv64-sd.img.xz` und `SHA256SUMS` aus dem
[v0.3.1-Release](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1)
herunterladen, die Prüfsumme verifizieren, das Rohimage auf die gesamte microSD-Karte
schreiben (z. B. mit `xz -dc` + `dd` unter Linux/macOS, balenaEtcher oder Raspberry Pi
Imager unter Windows), die Karte einstecken und USB-C-Strom anschließen. eMMC:
`CorBian-DuoS-riscv64-emmc-usb.zip` mit dem offiziellen Milk-V-Verfahren
CviBurn/CviUsbDownload flashen. Die erste Anmeldung ist `root` / `corcor`; das
Passwort ist abgelaufen und muss bei der ersten Anmeldung geändert werden. Siehe
[SD-Anleitung](docs/INSTALL-SD.md), [eMMC-Anleitung](docs/INSTALL-EMMC.md), den
[6-sprachigen Installer-Leitfaden für Windows/Linux/macOS](docs/INSTALLER-WINDOWS-LINUX-MACOS.md)
und die [Copy-and-Paste-KI-Prompts](docs/AI-INSTALL-PROMPTS.md). Bestehende
Debian-13-Systeme können stattdessen das signierte APT-Repository hinzufügen
([Debian-Anleitung](docs/INSTALL-DEBIAN.md)).

**Was ist der Unterschied zwischen CorBian und Armbian?**
CorBian ist eine eigenständige Debian-13-(Trixie-)Distribution für das Milk-V Duo S
und kein Armbian-Remix: Es nutzt kein Armbian-Paket-Repository, keine Runtime-Schicht
und keinen Paket-Feed von Armbian, baut sein Userland aus gepinnten offiziellen
Debian-Snapshots und bringt eigene Kernel- und Device-Tree-Pakete, vollständige
SD-/eMMC-Images, ein signiertes APT-Repository sowie Update-/Recovery-Werkzeuge mit.
Die Kernel-Arbeit beginnt bei Linux 7.3.10 plus dem Sophgo/Armbian-Patchset, das
weiterhin GPL-2.0 ist und in [docs/GPL-SOURCES.md](docs/GPL-SOURCES.md) genannt wird.
Armbian ist eine separate Community-Distribution mit eigenen Images, Paketen und
Support-Kanälen.

**Welchen Kernel booten die CorBian-0.3.1-Images?**
Sowohl die v0.3.1-SD- als auch die eMMC-Images booten den experimentellen
XTheadVector-Kernel `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2` (VLEN 128).
XTheadVector ist experimentell: Board-Prüfungen (24/24) und Benchmarks (32/32)
bestanden am 2026-12-27/28, die Ergebnisse sind lastabhängig und es wird keine
allgemeine Geschwindigkeits- oder Sicherheitszusage gemacht; eine unabhängige
Prüfung der experimentellen GhostWrite-Ausnahme läuft noch. Das APT-Repository
hält beide Kernel-Kanäle in der Komponente `experimental` mit Pin-Priority -10,
sodass APT sie nur per exakter Version installiert oder aktualisiert; diese APT-Pin-Regel
ist unabhängig vom bereits von einem Image gebooteten Kernel. Der konservative
Kernel `7.3.10-corevo` `1.0.0` (ohne XTheadVector) ist ein separates experimentelles
APT-Paket für bestehende Debian-Installationen (auf der Platine validiert am
2026-12-28, PASS=38 FAIL=0 SKIP=1) und nicht der von den v0.3.1-Images gebootete
Kernel. Siehe [docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md) und
[docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md).

**Ist CorBian Open Source?**
Originale CorBian-Werke nutzen CPUL-1.1, eine source-available Lizenz (keine
OSI-Open-Source-Lizenz). Linux-Kernel-Patches/-Konfiguration und das Mailbox-Modul
stehen unter GPL-2.0-only, der TPU-Treiber unter GPL-2.0-or-later, und Debian,
Linux, U-Boot, OpenSBI und andere Drittkomponenten behalten ihre ursprünglichen
Lizenzen. Siehe [docs/LICENSES.md](docs/LICENSES.md).

**Wie ist der Bluetooth-Status in CorBian 0.3.1?**
Der AIC8800-Bluetooth-Controller `hci0` ist in den v0.3.1-SD- und -eMMC-Images aktiv
(`bluetooth.service` und `corbian-btattach.service` aktiv, BlueZ, `aic8800_btlpm`).
BLE-GATT-Daten wurden auf 0.3.1 mit 32/32 verifiziert. Bluetooth-Audio, Pairing mit
einem entfernten Gerät und SPP sind nicht validiert und werden nicht zugesagt. Siehe
[docs/AIC8800-BLUETOOTH.md](docs/AIC8800-BLUETOOTH.md).

**Unterstützt CorBian Kamera, ISP oder VPU?**
Nein. CorBian 0.3.1 hat keine Kamera-, ISP- oder VPU-Unterstützung: Es ist kein
Sophgo-/Cvitek-VI-, ISP- oder VPSS-Treiber und kein Kamera-/ISP-/VPU-Patch integriert,
und die V4L2-Sensormodule haben keinen hostseitigen CSI-/ISP-Empfänger.
[docs/CAMERA-ISP-VPU.md](docs/CAMERA-ISP-VPU.md) ist nur eine Bestandsaufnahme und
ein Plan; Kamera-/ISP-/VPU-Unterstützung ist zukünftige Arbeit.

**Wie ist der Hardware-Validierungsstatus von 0.3.1?**
Die exakten v0.3.1-SD- und -eMMC-Images wurden am 2027-01-01 auf einem Milk-V Duo S
validiert (beide Medien gebootet, erzwungene Passwortänderung, Doctor 17/17 PASS,
C906L-Heartbeat/Mailbox-Ping, Bluetooth, WLAN/SSH, APT). Der CviBurn-USB-BootROM-Weg
wurde für das 0.3.1-eMMC-Paket nicht ausgeführt (stattdessen Rohschreiben des exakten
Images mit Rückleseverifikation). Bluetooth-Pairing/Audio/SPP und USB-NCM-Datenübertragung
sind nicht validiert. Der Status wird nur anhand echter Nachweise von der Platine
aktualisiert - Host- oder Emulatorergebnisse zählen niemals als Hardwarevalidierung.

**Kann ich CorBian kostenlos für Forschung, Lehre oder Prototypen nutzen?**
Ja. CPUL-1.1 enthält die freie Research and Prototype Use, die automatisch durch den
Lizenztext gewährt wird - keine vorherige Genehmigung, Registrierung oder schriftliche
Vereinbarung erforderlich. Sie umfasst natürliche Personen und Organisationen
(einschließlich Universitäten, Forschungseinrichtungen, Schulen, Vereinen und
Unternehmen) für nicht-kommerzielle Forschung, Lehre, studentische Arbeiten und
Abschlussarbeiten, Evaluierung, Tests, Machbarkeitsstudien sowie Entwicklung,
Modifikation und Test von Prototypen und Proof-of-Concepts (einschließlich internem
Prototyping in Unternehmen).

**Wann brauche ich die Professional Edition?**
Eine separate kostenpflichtige schriftliche Lizenz ist erforderlich, sobald ein Gerät,
Image oder Produkt mit CorBian-Komponenten verkauft, vermietet oder anderweitig an
Dritte geliefert wird, die Software oder ein Prototyp produktiv betrieben wird (z. B.
als Server, Gateway oder Kundendienst) oder für jede andere Produktions- oder
kommerzielle Nutzung - siehe [LICENSES/CPUL-1.1.txt](LICENSES/CPUL-1.1.txt).

**Darf ich meinen Fork, meine Patches oder ein Test-Image veröffentlichen?**
Ja - nicht-kommerzielle Forks, Patches, modifizierte Versionen sowie experimentelle
oder Test-Builds (einschließlich reproduzierbarer Test-Images), die unter Personal
Use oder Research and Prototype Use erstellt wurden, dürfen veröffentlicht werden
(z. B. in einem öffentlichen Repository oder für eine Abschlussarbeit), sofern
CorBian und das CorBian-Projekt klar genannt, die CPUL-1.1-Lizenz beigelegt, geänderte
Dateien unter CPUL-1.1 belassen und die Veröffentlichung innerhalb von Personal Use
oder Research and Prototype Use bleibt. Kommerzieller Wiederverkauf, Weiterverbreitung
oder Veröffentlichung außerhalb dieser freien Nutzungen erfordert vorherige schriftliche
Genehmigung.

## Kontakt

Sicherheitsmeldungen und GPL-Quellenanfragen: `apt@corcor.org`

**Sprachen:** [English](README.md) | [Deutsch](README.de.md) | [简体中文](README.zh.md) | [Français](README.fr.md) | [Español](README.es.md) | [Русский](README.ru.md)
