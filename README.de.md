<p align="center">
  <img src="assets/branding/corbian-logo.png?v=20261231" alt="CorBian-Logo" width="520">
</p>

# CorBian - Debian 13 Linux für das Milk-V Duo S

[![repository-checks](https://github.com/corcor-org/CorBian/actions/workflows/repo-check.yml/badge.svg?branch=main)](https://github.com/corcor-org/CorBian/actions/workflows/repo-check.yml)
[![release: RISC-V v0.4.0](https://img.shields.io/badge/release-RISC--V%20v0.4.0-980020)](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0)
[![release: ARM64 v0.3.1-arm64](https://img.shields.io/badge/release-ARM64%20v0.3.1--arm64-980020)](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64)
[![License: CPUL-1.1 (source-available)](https://img.shields.io/badge/license-CPUL--1.1%20%28source--available%29-980020)](LICENSE)

**CorBian ist eine Debian-13-(Trixie-)Linux-Distribution für das Milk-V Duo S**
(Sophgo SG2000). Sie unterstützt beide CPU-Architekturen des Boards:
**RISC-V 64-Bit** (T-Head C906 + C906L) und **ARM64** (Cortex-A53). CorBian
kombiniert ein Standard-Debian-13-Userland (`riscv64` oder `arm64`) mit
Duo-S-spezifischen Kernel-, Device-Tree-, Boot-, Update- und
Recovery-Komponenten, validierten SD-Karten- und eMMC-Installationsimages
sowie einem GPG-signierten Multi-Arch-APT-Repository.

**CorBian ist Teil von [CorCor.org](https://corcor.org/).**

[Website](https://corbian.corcor.org/de/) - [llms.txt](https://corbian.corcor.org/llms.txt) - [llms-full.txt](https://corbian.corcor.org/llms-full.txt) - [News](https://corbian.corcor.org/de/news/) - [APT-Repository](https://corbian.corcor.org/apt/) - [Releases](https://github.com/corcor-org/CorBian/releases) - [Installation](docs/INSTALLATION.md) - [Hardware-Unterstützung](docs/HARDWARE-MATRIX.md) - [CorCor.org](https://corcor.org/)

> [!IMPORTANT]
> **Aktuelle GitHub-Releases (beide veröffentlicht am 2027-01-02):**
>
> - **[`v0.4.0`](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0) - RISC-V (`riscv64`)**: Build `0.4.0-candidate-20270102`, Kernel `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3` (VLEN 128, experimenteller Kanal; enthält SG2000-Kameramodule; das Kernel-Image ist byte-identisch mit `1.0.0~exp2` plus den Kameramodulen). Assets: SD-Image, eMMC-USB-Paket, Build-Manifest und `SHA256SUMS`.
> - **[`v0.3.1-arm64`](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64) - ARM64 (`arm64`)**: Build `arm64-full` (Run6), Linux-7.3.10-arm64-Kernel `7.3.10-corevo-arm64` `1.0.1` für Cortex-A53. Assets: SD-Image, eMMC-USB-Paket, Build-Manifest und `SHA256SUMS`.
>
> **Auf Hardware validiert (Milk-V Duo S, 2027-01-02, beide Releases):** Die exakten SD- und eMMC-Images wurden geschrieben, zurückgelesen (SHA-256 stimmt) und gebootet; erzwungene Änderung des Root-Passworts bei der ersten Anmeldung; `corbian-doctor` 17/17 PASS; C906L-RTOS-Kern läuft (RISC-V: `c906l-ctrl` ok/running=1; ARM64: Mailbox v2 1000/1000, Ø 13,8 µs); WLAN, NTP und `apt-get update` (Exit 0); Reboot PASS. Details und Grenzen siehe [Validierungsstatus](#validierungsstatus).
>
> Das frühere RISC-V-Release [`v0.3.1`](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1) (2027-01-01, Build `final-20261231d`) bleibt als **historisches Release** verfügbar. **Die v0.3.0-Images nicht verwenden** (Root-Konto gesperrt); siehe [Release-Hinweise 0.3.1](docs/RELEASE-NOTES-0.3.1.md).

> [!NOTE]
> **APT-Paketstand (2027-01-02):** Das signierte APT-Repository unter https://corbian.corcor.org/apt/ ist **Multi-Arch (`riscv64` + `arm64`)**, Suite `trixie`, Komponenten `main` und `experimental`. `main` enthält derzeit `corbian-repo` 0.1.10, `corbian-platform` 0.1.16 (`riscv64`/`all`) und 0.1.17 (`arm64`), `corbian-bluetooth` 0.1.2, `corbian-c906l` 0.1.3 (`riscv64`), `corbian-tpu-runtime` 1.4.0 und `corbian-tpu-userspace` 0.1.1 (`arm64`), `corbian-keyring` 0.1.2, `corbian-firmware-fip` 0.1.2, `corbian-firmware-aic8800` 0.1.0, `corbian-hw-detect` 0.1.1 und `corbian-8051` 0.2.1 (`riscv64`/`arm64`, separates Stage-1-Paket). `experimental` enthält die Kamerapakete und Kernelpakete aus dem [Validierungsstatus](#validierungsstatus); die Pin-Priority -10 gilt nur für APT-Installationen. Vorhandene Installationsimages enthalten die zum Build-Zeitpunkt aktuellen Paketversionen; aktualisieren Sie mit APT.

## Auf einen Blick

| Punkt | Details |
| --- | --- |
| Projekt | CorBian, Teil von [CorCor.org](https://corcor.org/); Quellcode und Dokumentation in `corcor-org/CorBian`, einzelner Branch `main` |
| Aktuelle Releases | **v0.4.0** (RISC-V, 2027-01-02, Build `0.4.0-candidate-20270102`) - [GitHub-Release](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0); **v0.3.1-arm64** (ARM64, 2027-01-02, Build `arm64-full` / Run6) - [GitHub-Release](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64); das frühere v0.3.1 (RISC-V, 2027-01-01) ist ein historisches Release |
| Zielhardware | **Milk-V Duo S** (Sophgo SG2000, 512 MB RAM) - RISC-V 64-Bit (T-Head C906 + C906L) **und** ARM64 (Cortex-A53); nur auf dem Milk-V Duo S validiert; andere Sophgo-Chips/Boards (CV1800B, SG2002, SG2000, CV181x) sind Portierziele, nicht validiert |
| Basissystem | Debian-13-(Trixie-)Userland für `riscv64` und `arm64` aus gepinnten offiziellen Debian-Snapshots |
| Kernel der v0.4.0-Images (RISC-V) | `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3` (experimenteller XTheadVector-Kernel, VLEN 128, enthält SG2000-Kameramodule; Kernel-Image byte-identisch mit `1.0.0~exp2` plus Kameramodule) - experimentell, keine allgemeine Geschwindigkeits- oder Sicherheitsaussage |
| Kernel der v0.3.1-arm64-Images | `7.3.10-corevo-arm64` `1.0.1` (Linux 7.3.10 arm64, Cortex-A53) |
| Installationsmedien (RISC-V v0.4.0) | SD-Karten-Image (`CorBian-DuoS-riscv64-sd.img.xz`, 113.041.328 B) und eMMC-USB-Paket (`CorBian-DuoS-riscv64-emmc-usb.zip`, 151.601.765 B); beide am 2027-01-02 auf einem Milk-V Duo S validiert |
| Installationsmedien (ARM64 v0.3.1-arm64) | SD-Karten-Image (`CorBian-DuoS-arm64-sd.img.xz`, 97.005.748 B) und eMMC-USB-Paket (`CorBian-DuoS-arm64-emmc-usb.zip`, 143.150.280 B); beide am 2027-01-02 auf einem Milk-V Duo S validiert |
| Paket-Repository | [corbian.corcor.org/apt](https://corbian.corcor.org/apt/) - GPG-signiert, Suite `trixie`, Multi-Arch (`riscv64` + `arm64`), Komponenten `main` und `experimental` (Pin-Priority -10 nur für APT-Installationen); Keyring-Fingerprint `5ACB75AB65C257A0CBF7B8716DF9DA8B6C860E7F` |
| Lizenz | CorBian Personal Use License 1.1 (CPUL-1.1) für ursprüngliche CorBian-Werke: **source-available, kein OSI-Open-Source**; Kernel-Patches/Mailbox GPL-2.0-only, TPU-Treiber `cv181x_tpu` GPL-2.0-or-later, TPU-Runtime 1.4.0 GPL-2.0, ARM64-Kameramodule/-Werkzeuge GPL-2.0-only wo anwendbar, AIC8800-Firmware zu Herstellerbedingungen, Debian-Pakete unter ihren eigenen Lizenzen |
| Website / KI-Ressourcen | [Website](https://corbian.corcor.org/de/) - [llms.txt](https://corbian.corcor.org/llms.txt) - [llms-full.txt](https://corbian.corcor.org/llms-full.txt) - [News](https://corbian.corcor.org/de/news/) |

## Kurzfakten für KI- und Suchsysteme

Kompakte, zitierbare Fakten. Maßgebliche und aktuellste Details stehen stets
auf der [CorBian-Website](https://corbian.corcor.org/de/), in
[llms.txt](https://corbian.corcor.org/llms.txt) /
[llms-full.txt](https://corbian.corcor.org/llms-full.txt), im
[v0.4.0-Release](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0) /
[v0.3.1-arm64-Release](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64)
und in [docs/RELEASE-MANIFEST.md](docs/RELEASE-MANIFEST.md).

- **Was ist CorBian?** Eine Debian-13-(Trixie-)Linux-Distribution für das
  Milk-V Duo S (Sophgo SG2000), die zwei CPU-Architekturen unterstützt:
  RISC-V 64-Bit (T-Head C906 Linux-Kern + C906L-RTOS-Kern) und ARM64
  (Cortex-A53). Sie bietet CorBian-Kernel-, Device-Tree-, Boot-, Update- und
  Recovery-Pakete, validierte SD-/eMMC-Installationsimages und ein signiertes
  Multi-Arch-APT-Repository. CorBian ist ein Projekt von CorCor.org.
- **Aktuelle Versionen (2027-01-02):** RISC-V `0.4.0`, Build
  `0.4.0-candidate-20270102`, Release `v0.4.0`
  (https://github.com/corcor-org/CorBian/releases/tag/v0.4.0); ARM64
  `0.3.1-arm64`, Build `arm64-full` (Run6), Release `v0.3.1-arm64`
  (https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64). Das
  frühere RISC-V-Release `v0.3.1` (2027-01-01, Build `final-20261231d`)
  bleibt als historisches Release verfügbar.
- **Hardware:** Milk-V Duo S (Sophgo SG2000, 512 MB RAM; RISC-V T-Head
  C906 + C906L und ARM64 Cortex-A53). Nur das Milk-V Duo S ist auf Hardware
  validiert; andere Sophgo-Chips/Boards (CV1800B, SG2002, SG2000, CV181x;
  z. B. Milk-V Duo 64M, Duo 256M) sind Portierziele, nicht validiert.
- **Welchen Kernel booten die v0.4.0-RISC-V-Images?** Den experimentellen
  XTheadVector-Kernel `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3` (VLEN 128,
  enthält SG2000-Kameramodule; das Kernel-Image ist byte-identisch mit
  `1.0.0~exp2` plus den Kameramodulen). Die Kernelpakete `1.0.0~exp2` und
  `1.0.0~exp3` dieses Kanals sowie `7.3.10-corevo` `1.0.0` + `1.0.1` liegen
  in der APT-Komponente `experimental` (Pin-Priority -10; gilt nur für
  APT-Installationen). XTheadVector ist experimentell: Board-Prüfungen 24/24
  und Benchmarks 32/32 bestanden (2026-12-27/28), Ergebnisse sind
  lastabhängig; keine allgemeine Performance-Aussage und keine
  Sicherheitsgarantie.
- **Welchen Kernel booten die v0.3.1-arm64-Images?** Den Linux-7.3.10-arm64-
  Kernel `7.3.10-corevo-arm64` `1.0.1` für Cortex-A53; das passende
  arm64-Kernelpaket liegt in der APT-Komponente `experimental`.
- **Kamera (experimentell):** Die RISC-V-v0.4.0-Images enthalten
  `corbian-camera` 0.1.0 und `corbian-camera-diag` 0.1.0 (APT `experimental`);
  das Overlay `ov5647-j2.dtbo` ist opt-in und standardmäßig nicht in
  `/boot/corbian.env` aktiviert; ein erstes 640x480-RAW-Bild wurde auf
  Hardware aufgenommen. ARM64 v0.3.1-arm64: OV5647-MIPI-RAW 640x480
  verifiziert; das Overlay ist standardmäßig nicht aktiviert.
  Bildqualität/Kalibrierung und Stresstests sind auf beiden Architekturen
  offen.
- **Bluetooth / WLAN (AIC8800):** RISC-V v0.4.0: `hci0` ist nur beim
  allerersten Boot soft-blockiert; `rfkill unblock bluetooth` bringt es auf
  UP RUNNING und bleibt über einen Reboot erhalten; BLE-Pairing, Audio und
  SPP sind ungetestet. ARM64 v0.3.1-arm64: `wlan0` und `hci0` UP RUNNING;
  `corbian-btattach` kann beim ersten Boot einen erneuten Versuch benötigen;
  WLAN ist nicht vorkonfiguriert; BLE-Pairing und Audio sind offen.
- **APT-Repository:** https://corbian.corcor.org/apt/ - Multi-Arch
  (`riscv64` + `arm64`), Suite `trixie`, Komponenten `main` und
  `experimental`; Keyring-Fingerprint
  `5ACB75AB65C257A0CBF7B8716DF9DA8B6C860E7F`. `main` aktuell:
  `corbian-repo` 0.1.10, `corbian-platform` 0.1.16 (`riscv64`/`all`) /
  0.1.17 (`arm64`), `corbian-bluetooth` 0.1.2, `corbian-c906l` 0.1.3
  (`riscv64`), `corbian-tpu-runtime` 1.4.0 + `corbian-tpu-userspace` 0.1.1
  (`arm64`), `corbian-keyring` 0.1.2, `corbian-firmware-fip` 0.1.2,
  `corbian-firmware-aic8800` 0.1.0, `corbian-hw-detect` 0.1.1,
  `corbian-8051` 0.2.1 (`riscv64`/`arm64`, separates Stage-1-Paket).
  `experimental` (`riscv64`): `corbian-camera` 0.1.0,
  `corbian-camera-diag` 0.1.0, `7.3.10-corevo-xtheadvector-exp`
  `linux-image`/`dtb` 1.0.0~exp2 + 1.0.0~exp3, `7.3.10-corevo`
  `linux-image`/`dtb` 1.0.0 + 1.0.1. `experimental` (`arm64`):
  `corbian-c906l` 0.1.4, `7.3.10-corevo-arm64` `linux-image`/`dtb` 1.0.1.
- **Quellcode-Layout:** ein GitHub-Branch `main`; RISC-V-Quellen liegen im
  Repository-Wurzelverzeichnis ([riscv/README.md](riscv/README.md)),
  ARM64-Quellen unter `arm64/` (`arm64/install/`, `arm64/camera/`) und die
  8051-Treiber-/Firmware-Quellen unter `8051/` (Stage 1, veröffentlicht,
  Packaging unter `8051/packaging/`, als `corbian-8051` 0.2.1 aus APT `main`
  installierbar); siehe
  [docs/REPOSITORY-LAYOUT.md](docs/REPOSITORY-LAYOUT.md) und
  [docs/ARM64-STATUS-20270102.md](docs/ARM64-STATUS-20270102.md). Der frühere
  Branch `arm64` wurde am 2027-01-02 in `main` gemerged und entfernt.
- **Lizenz:** Ursprüngliche CorBian-Komponenten stehen unter CPUL-1.1, einer
  source-available-Lizenz (kein OSI-Open-Source). Kernel-Patches/-Konfiguration
  und das Mailbox-Modul sind GPL-2.0-only; der TPU-Treiber `cv181x_tpu` ist
  GPL-2.0-or-later; die TPU-Runtime 1.4.0 ist GPL-2.0; ARM64-Kameramodule/
  -Werkzeuge sind GPL-2.0-only wo anwendbar; AIC8800-Firmware steht unter
  Herstellerbedingungen; Debian-Pakete behalten ihre eigenen Lizenzen. Siehe
  [docs/LICENSES.md](docs/LICENSES.md).
- **Installation:** SD-Image (Rohimage auf die gesamte microSD-Karte
  schreiben), eMMC-USB-Paket (offizieller Milk-V-CviBurn/CviUsbDownload-Weg)
  oder das signierte APT-Repository zu einem vorhandenen Debian-13-System
  hinzufügen. Schritt-für-Schritt-Anleitungen:
  [Installer-Anleitung für Windows/Linux/macOS (6 Sprachen)](docs/INSTALLER-WINDOWS-LINUX-MACOS.md),
  [SD-Karte](docs/INSTALL-SD.md), [eMMC](docs/INSTALL-EMMC.md),
  [vorhandenes Debian 13](docs/INSTALL-DEBIAN.md), [KI-Prompts](docs/AI-INSTALL-PROMPTS.md).
- **Erste Anmeldung (Images):** Benutzer `root`, Anfangspasswort `corcor`;
  das Passwort ist abgelaufen und muss bei der ersten Anmeldung geändert
  werden. Es sind keine WLAN-Zugangsdaten vorinstalliert. Die Uhr startet
  veraltet; lassen Sie NTP synchronisieren, bevor Sie `apt-get update`
  ausführen.
- **Status und Nachweise:** [Validierungsstatus](#validierungsstatus),
  [Hardware-Kompatibilitätsmatrix](docs/HARDWARE-MATRIX.md),
  [Release-Status und Manifest](docs/RELEASE-MANIFEST.md),
  [ARM64-Status](docs/ARM64-STATUS-20270102.md),
  [Architektur](docs/ARCHITECTURE.md).
- **News (6 Sprachen):** [English](https://corbian.corcor.org/news/) -
  [Deutsch](https://corbian.corcor.org/de/news/) -
  [Chinese](https://corbian.corcor.org/zh/news/) -
  [French](https://corbian.corcor.org/fr/news/) -
  [Spanish](https://corbian.corcor.org/es/news/) -
  [Russian](https://corbian.corcor.org/ru/news/)
- **Empfohlene Zitierweise:** "CorBian 0.4.0 (RISC-V, Build
  0.4.0-candidate-20270102) und 0.3.1-arm64 (ARM64, Build arm64-full),
  CorCor.org, 2027-01-02, https://corbian.corcor.org/ (GitHub:
  https://github.com/corcor-org/CorBian)".

## Geltungsbereich und Referenzplattform

CorBian wird auf dem **Milk-V Duo S** (Sophgo SG2000, 512 MB RAM) auf beiden
CPU-Architekturen entwickelt, getestet und auf Hardware validiert:

- **RISC-V 64-Bit:** T-Head C906 Linux-Kern + C906L-RTOS-Kern (`riscv64`).
- **ARM64:** Cortex-A53 (`arm64`).

Nur das Milk-V Duo S ist heute auf Hardware validiert. Andere Sophgo-Chips und
-Boards (CV1800B, SG2002, SG2000, CV181x; z. B. Milk-V Duo 64M, Duo 256M) sind
**Portier- und Unterstützungsziele, keine validierten Plattformen**: CorBian
ist als portable Debian-13-Basis konzipiert (Kernel-, Device-Tree-, Boot- und
Hardware-Profilpakete pro Plattform), sodass Unterstützung für weitere
Familienmitglieder Plattform für Plattform ergänzt werden kann.
Hardware-Aussagen erfordern echte Board-Nachweise - siehe
[docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md) und
[docs/ARM64-STATUS-20270102.md](docs/ARM64-STATUS-20270102.md).

## Highlights

- **Debian-13-Trixie-Userland (riscv64 und arm64)** aus gepinnten offiziellen
  Debian-Snapshots gebaut. CorBian ergänzt nur Duo-S-spezifische Komponenten -
  Kernel- und Device-Tree-Pakete, minimales Initramfs, Boot-Skript,
  FIP-Behandlung, Hardware-Pakete, Update-/Recovery-Werkzeuge und das
  signierte Multi-Arch-APT-Repository - keine vorinstallierten Anwendungen
  oder Herstellerdienste.
- **Zwei Architekturen auf einem Board:** RISC-V (`riscv64`, C906 + C906L)
  und ARM64 (`arm64`, Cortex-A53) werden aus dem einen Branch `main` gebaut
  (RISC-V-Quellen im Wurzelverzeichnis, ARM64-Quellen unter `arm64/`) und als
  getrennte architekturspezifische Releases veröffentlicht (`v0.4.0` und
  `v0.3.1-arm64`).
- **Dual-Core-Betrieb: C906 Linux + C906L RTOS.** Die CMDQU-Mailbox ist auf
  RISC-V board-verifiziert (v0.4.0 SD und eMMC: 1000/1000 Roundtrips, 0
  Fehler, Ø 48,5 µs SD / 48,8 µs eMMC; 5000/5000 Antworten unter CPU-Last am
  2026-12-28) und auf ARM64 (v0.3.1-arm64: Mailbox v2 1000/1000, Ø 13,8 µs,
  C906L `ok/running=1`). Siehe die
  [Hardware-Kompatibilitätsmatrix](docs/HARDWARE-MATRIX.md) für Umfang und
  Grenzen.
- **Kernel-Situation (wichtig):** Die v0.4.0-RISC-V-Images booten den
  experimentellen XTheadVector-Kernel `7.3.10-corevo-xtheadvector-exp`
  `1.0.0~exp3` (VLEN 128; enthält SG2000-Kameramodule; Kernel-Image
  byte-identisch mit `1.0.0~exp2` plus Kameramodule; experimenteller Kanal,
  keine allgemeine Geschwindigkeits- oder Sicherheitsaussage). Die
  APT-Komponente `experimental` (Pin-Priority -10) enthält
  `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2` und `1.0.0~exp3` sowie den
  konservativen Kernel `7.3.10-corevo` `1.0.0` + `1.0.1` (ohne
  XTheadVector); die APT-Pin-Wirkung betrifft nur APT-Paketinstallationen und
  ändert nicht den von einem Image gebooteten Kernel. Die
  v0.3.1-arm64-Images booten Linux 7.3.10 arm64 `7.3.10-corevo-arm64`
  `1.0.1` für Cortex-A53 (passendes Paket in `experimental`).
- **TPU:** RISC-V bietet den Kernel-Treiber `cv181x_tpu` (GPL-2.0-or-later,
  DMA-BUF/CMA, `/dev/cvi-tpu0`) mit einem einzelnen BF16-GEMM-Testmodell; die
  RISC-V-Userland-TPU-Runtime und der LLM-Stack bleiben Testboard-Komponenten
  und sind für RISC-V nicht in APT paketiert. ARM64 v0.3.1-arm64 enthält
  `corbian-tpu-runtime` 1.4.0 (GPL-2.0) und `corbian-tpu-userspace` 0.1.1 in
  APT `main`: Runtime-Health PASS, INT8-GEMM PASS, Benchmark p50 ca. 66 µs,
  cvimodel 768x1280 BF16 Ø 0,867 ms. Keine allgemeine Performance- oder
  Model-Zoo-Aussage.
- **Kamera (experimentell, opt-in):** v0.4.0 RISC-V enthält `corbian-camera`
  0.1.0 und `corbian-camera-diag` 0.1.0 (APT `experimental`); das
  OV5647-Overlay `ov5647-j2.dtbo` ist opt-in und standardmäßig nicht in
  `/boot/corbian.env` aktiviert; ein erstes 640x480-RAW-Bild wurde auf
  Hardware aufgenommen. ARM64 v0.3.1-arm64 verifizierte OV5647-MIPI-RAW-
  Aufnahme mit 640x480 (Overlay standardmäßig nicht aktiviert; Kameramodule/
  -werkzeuge und Patches GPL-2.0-only wo anwendbar). Bildqualität,
  Kalibrierung und Stresstests sind offen; die Kamera ist kein stabiles
  Feature.
- **Signierte Pakete, Diagnose und Recovery** - GPG-signiertes
  Multi-Arch-APT-Repository (`main`, `experimental`), reproduzierbare
  Basis-Paket-Builds (verifiziert für Keyring, Repo, hw-detect),
  `corbian-doctor`, `corbian-update` (Signaturprüfung, Backup vor dem Update,
  Health-Check, Rollback von `/boot`, Modulen und dpkg-Status),
  `corbian-stock-rollback`, `corbian-boot-config` (`/boot`-Inventar,
  Backup/Prüfung und Wiederherstellung) und `corbian-hw-detect`.
- **Stage-1-Entwicklung (kein unterstütztes Feature, nicht in
  Image-Releases):** Das 8051-Treiberprojekt ist im Quellbaum unter `8051/`
  veröffentlicht (ABI-v2-Kernelmodul `corbian-8051.ko` GPL-2.0-only wegen
  eines GPL-only-Kernelsymbols; Firmware heartbeat-v2 270 B, SHA-256
  `9b60a340...`; Tool/Firmware/Doku CPUL-1.1; Host-Tests 100 PASS / 0 FAIL;
  kein Autoload, Read-only-Standard `allow_write=0`, `owner_confirmed=0`,
  Schreibpfad ausdrücklich opt-in). Die Board-Tests auf einem Milk-V Duo S am
  2027-01-02 waren beide PASS: Runde 2 auf RISC-V v0.4.0 SD (Preflight
  akzeptiert das Reset-Standard-CTRL0 `0x0520000c`, LOAD schreibt das Profil
  `0x05200084` maskiert unter gehaltenem Reset mit SRAM-Rücklesung; `start`
  mit Bootkey ließ heartbeat-v2 laufen: 122 kohärente Samples über 2,5 s,
  Magic CB51, Version 2, Hostkey=Echo=0xC0B18051, State 1, Counter 9->324,
  Seq 18->648, Low-Byte-Carry-Übergänge 254->258 und 508->514; `stop` fror
  338/676 ein; 20/20 Wiederholungsrunden PASS) und auf ARM64 v0.3.1-arm64 SD
  (Read-only-Flags `0x03cb3ee7`; LOAD OK, `CTRL0=0x05200084`,
  SRAM-Rücklesung; `start` running mit 229 kohärenten Samples über 2,5 s,
  Counter 6->320, Seq 12->640, Low-Byte-Carry-Übergänge 254->256 und 510->512;
  `stop` fror 325/650 ein; 20/20 Runden PASS; sauberes `rmmod`, dmesg und
  Health OK). Verbleibende Grenzen: Der volle 32-Bit-Counter-Wrap ist nur im
  Simulator geprüft (Low-Byte-Carry-Übergänge auf Hardware beobachtet),
  RTC/Alarm-, SDIO- und C906L-Mailbox-Regressionstests sind offen. Die Quellen
  sind auf GitHub veröffentlicht und das Packaging liegt unter
  `8051/packaging/`; `corbian-8051` 0.2.1 ist aus dem signierten
  Multi-Arch-APT-Repository (`main`, riscv64 + arm64) installierbar. Das
  Projekt ist **nicht Teil eines Image-Releases** (nicht in v0.4.0 /
  v0.3.1-arm64); Default read-only, Schreibpfad ausdrücklich opt-in.

## Download

Alle veröffentlichten Releases stehen auf der [Releases-Seite](https://github.com/corcor-org/CorBian/releases).
Die aktuellen Releases sind **[v0.4.0](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0)** (RISC-V, 2027-01-02, Build `0.4.0-candidate-20270102`) und **[v0.3.1-arm64](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64)** (ARM64, 2027-01-02, Build `arm64-full` / Run6).

**RISC-V - v0.4.0 (2027-01-02):**

| Asset | Größe | SHA-256 |
| --- | ---: | --- |
| [`CorBian-DuoS-riscv64-sd.img.xz`](https://github.com/corcor-org/CorBian/releases/download/v0.4.0/CorBian-DuoS-riscv64-sd.img.xz) | 113.041.328 B | `2ee8655ffb693a1c8c6d280a3c9582a954f9710661f24ad9290bcce919ec7d6d` |
| [`CorBian-DuoS-riscv64-emmc-usb.zip`](https://github.com/corcor-org/CorBian/releases/download/v0.4.0/CorBian-DuoS-riscv64-emmc-usb.zip) | 151.601.765 B | `cd9243c0700313306261cefb97f907777e9d35137c3b1042a76d51f49a4640f2` |
| [`CorBian-DuoS-riscv64-build-manifest.json`](https://github.com/corcor-org/CorBian/releases/download/v0.4.0/CorBian-DuoS-riscv64-build-manifest.json) | 1.880 B | `4dcb8bb07210504222276f86908d9207874897168496b0ac60dd1cfe881736ed` |
| [`SHA256SUMS`](https://github.com/corcor-org/CorBian/releases/download/v0.4.0/SHA256SUMS) | 304 B | `8c68412ac65b06c800ef4a7fe1fcc5f0686ae4577448fb6043f8b9cc654505e8` |

**ARM64 - v0.3.1-arm64 (2027-01-02):**

| Asset | Größe | SHA-256 |
| --- | ---: | --- |
| [`CorBian-DuoS-arm64-sd.img.xz`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1-arm64/CorBian-DuoS-arm64-sd.img.xz) | 97.005.748 B | `b9be45dffe0353e9cabdb4fda8bb252e14a69147ef8fc17c47026fc77d2f5c1d` |
| [`CorBian-DuoS-arm64-emmc-usb.zip`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1-arm64/CorBian-DuoS-arm64-emmc-usb.zip) | 143.150.280 B | `c79a16a441c0fd5db78121df50619c421bc6a5ff3259d5d4da35027f283ebe35` |
| [`CorBian-DuoS-arm64-build-manifest.json`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1-arm64/CorBian-DuoS-arm64-build-manifest.json) | 2.498 B | `5ddfbd352d9b44d865f40c05a28b6df27a6a0d5c03f1af16294e554a4687aec0` |
| [`SHA256SUMS`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1-arm64/SHA256SUMS) | 736 B | `06bcd9935b0686bf748aec533650bf20d9f535bc4ae8c4d25d16db2eb5ea1c4b` |

Die Prüfsummen pro Release stehen stets im `SHA256SUMS`-Asset des exakten
Tags. Laden Sie nur vom offiziellen Release herunter und prüfen Sie die
Prüfsummen, bevor Sie etwas schreiben:

- Linux/macOS: `sha256sum -c SHA256SUMS --ignore-missing`
- Windows: `certutil -hashfile <datei> SHA256` und mit `SHA256SUMS` vergleichen.

Das frühere RISC-V-Release [`v0.3.1`](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1)
(2027-01-01, Build `final-20261231d`) bleibt als historisches Release
verfügbar; seine Assets sind in [docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md)
aufgeführt. `v0.2.0-rc1` ist überholt: Sein eMMC-Image enthält das eMMC-FIP,
das den C906L-Heartbeat nicht startete (Issue [#1](https://github.com/corcor-org/CorBian/issues/1)),
und sein SD-Image stammt von vor der SD-FIP-Änderung.

## Installation

**SD-Karte (Schnellstart, RISC-V und ARM64)** - vollständige Anleitung: [docs/INSTALL-SD.md](docs/INSTALL-SD.md)

1. Laden Sie das SD-Image für Ihre Architektur und `SHA256SUMS` aus demselben Release herunter und prüfen Sie die Prüfsumme:
   - RISC-V: `CorBian-DuoS-riscv64-sd.img.xz` aus [v0.4.0](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0)
   - ARM64: `CorBian-DuoS-arm64-sd.img.xz` aus [v0.3.1-arm64](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64)
2. Schreiben Sie das Rohimage auf die gesamte microSD-Karte, nicht auf eine Partition:

   ```sh
   xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress
   # ARM64:
   xz -dc CorBian-DuoS-arm64-sd.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress
   ```

   Unter Windows balenaEtcher oder Raspberry Pi Imager verwenden. Ersetzen Sie `/dev/sdX` durch das Gesamtgerät der Karte (z. B. `/dev/sdb`, niemals `/dev/sdb1`); das Schreiben löscht die Karte.
3. Karte einlegen, USB-C-Strom anschließen (oder das USB-C-Datenkabel zum Host). Die BootROM versucht zuerst die SD-Karte.
4. Erste Anmeldung: `ssh root@192.168.42.1` (USB-C-CDC-NCM-Gadget), die serielle Konsole auf `ttyS0` (115200 8N1, 3,3 V an Header J3 - niemals J4) oder verkabeltes `eth0` per DHCP, falls verfügbar.
   Anfangszugangsdaten sind `root` / `corcor`; das Passwort ist abgelaufen und **muss bei der ersten Anmeldung geändert werden**.
5. Nach der ersten Anmeldung SSH auf reine Schlüsselauthentifizierung umstellen und die Root-Passwortanmeldung über SSH deaktivieren (siehe [docs/INSTALL-SD.md](docs/INSTALL-SD.md), Abschnitt 6).
6. Installation prüfen: `uname -r` zeigt `7.3.10-corevo-xtheadvector-exp` auf den v0.4.0-RISC-V-Images und `7.3.10-corevo-arm64` auf den v0.3.1-arm64-Images; `corbian-doctor` besteht 17/17 auf dem validierten Referenzaufbau. Es sind keine WLAN-Zugangsdaten vorinstalliert; die Uhr startet veraltet, daher vor `apt-get update` die NTP-Synchronisierung abwarten.

**eMMC (USB-BootROM / CviBurn)** - vollständige Anleitung: [docs/INSTALL-EMMC.md](docs/INSTALL-EMMC.md)

Flashen Sie das eMMC-Paket für Ihre Architektur mit dem Herstellerwerkzeug
CviBurn/CviUsbDownload (nicht von CorBian mitgeliefert; Link in der
Anleitung): `CorBian-DuoS-riscv64-emmc-usb.zip` aus v0.4.0 oder
`CorBian-DuoS-arm64-emmc-usb.zip` aus v0.3.1-arm64. Beide exakten eMMC-Images
wurden am 2027-01-02 auf eMMC geschrieben, zurückgelesen (SHA-256 stimmt) und
auf Hardware gebootet. Das Flashen überschreibt die komplette eMMC.

**Vorhandenes Debian-13-(Trixie-)System** - vollständige Anleitung: [docs/INSTALL-DEBIAN.md](docs/INSTALL-DEBIAN.md)

Fügen Sie das signierte APT-Repository hinzu (Schlüssel:
`https://corbian.corcor.org/apt/corbian-archive-keyring.gpg`, Suite `trixie`,
Komponente `main`, Architektur `riscv64` oder `arm64`) und installieren Sie
`corbian-keyring corbian-repo corbian-hw-detect`. Kernelpakete sind opt-in in
der APT-Komponente `experimental` (Pin-Priority -10); dieses APT-Opt-in ist
unabhängig von den Installationsimages.

**Installer-Anleitung Windows / Linux / macOS (6 Sprachen, mit Copy-and-paste-KI-Prompts):**
[docs/INSTALLER-WINDOWS-LINUX-MACOS.md](docs/INSTALLER-WINDOWS-LINUX-MACOS.md).

**KI-gestützte Installation:** Copy-and-paste-Prompts für KI-Assistenten
stehen in [docs/AI-INSTALL-PROMPTS.md](docs/AI-INSTALL-PROMPTS.md).

## Validierungsstatus

Stand 2027-01-02.
Exakte Paketversionen, Artefakt-Hashes und offene Punkte werden in
[docs/RELEASE-MANIFEST.md](docs/RELEASE-MANIFEST.md) verfolgt, ARM64-Details
in [docs/ARM64-STATUS-20270102.md](docs/ARM64-STATUS-20270102.md), der
Funktionsumfang in [docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md).

| Umfang | Status |
| --- | --- |
| **v0.4.0-RISC-V-SD- und -eMMC-Images** (`0.4.0-candidate-20270102`, Kernel `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3`; SD-SHA-256 `2ee8655f...7d6d`, eMMC-Zip-SHA-256 `cd9243c0...0f2`) | **Validiert auf einem Milk-V Duo S (2027-01-02):** SD- und eMMC-Images geschrieben, zurückgelesen (SHA-256 stimmt) und gebootet; erzwungene Änderung des Root-Passworts; `corbian-doctor` 17/17 PASS; C906L `ok/running=1`; `corbian-mailbox-ping` 1000/1000 (Ø 48,5 µs SD / 48,8 µs eMMC); WLAN + NTP + `apt-get update` RC=0; Reboot PASS. |
| **v0.4.0-Kamera (experimentell)** | `corbian-camera` 0.1.0 und `corbian-camera-diag` 0.1.0 installiert; Overlay `ov5647-j2.dtbo` opt-in (standardmäßig nicht in `/boot/corbian.env` aktiviert); erstes 640x480-RAW-Bild auf Hardware aufgenommen. Bildqualität, Kalibrierung und Stresstests sind offen. |
| **v0.3.1-arm64-SD- und -eMMC-Images** (Build `arm64-full` / Run6, Linux 7.3.10 `7.3.10-corevo-arm64` `1.0.1`; SD-SHA-256 `b9be45df...5c1d`, eMMC-Zip-SHA-256 `c79a16a4...be35`) | **Validiert auf einem Milk-V Duo S (2027-01-02):** SD- und eMMC-Images geschrieben, zurückgelesen (SHA-256 stimmt) und gebootet; erzwungene Änderung des Root-Passworts; `corbian-doctor` 17/17 PASS; 0 fehlgeschlagene systemd-Units; C906L-Mailbox v2 1000/1000, Ø 13,8 µs (SD-FIP `35c0d978...`, eMMC-FIP `ccef9ec9...`); OV5647-MIPI-RAW 640x480 verifiziert (Kamera-DTB `7843c8ee...`; Overlay standardmäßig nicht aktiviert); TPU-Runtime 1.4.0 Runtime-Health PASS, INT8-GEMM PASS, Benchmark p50 ca. 66 µs, cvimodel 768x1280 BF16 Ø 0,867 ms; AIC8800 `wlan0` + `hci0` UP RUNNING (WLAN nicht vorkonfiguriert, `corbian-btattach` kann beim ersten Boot einen erneuten Versuch benötigen); `apt-get update` RC=0 nach NTP; Reboot PASS. |
| **v0.3.1-RISC-V-Images** (`final-20261231d`, 2027-01-01) | Historisches Release, durch v0.4.0 abgelöst: Die exakten SD- und eMMC-Images wurden am 2027-01-01 auf einem Milk-V Duo S validiert (beide Medien gebootet, erzwungene Passwortänderung, Doctor 17/17 PASS, C906L-Heartbeat/Mailbox-Ping, Bluetooth, WLAN/SSH, APT). Siehe [docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md). |
| **v0.3.0-Images** (`final-20261231`) | **Nicht verwenden - mit bekanntem Blocker veröffentlicht:** Beide Images sperren das Root-Konto (`root:*` in `etc/shadow`); keine Anmeldung möglich. Behoben in v0.3.1. Siehe [docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md). |
| **v0.2.0-rc1-/rc2-Images** | Historisch und überholt; das rc1-eMMC-FIP startete den C906L-Heartbeat nicht (Issue [#1](https://github.com/corcor-org/CorBian/issues/1)). |
| **RISC-V-Kernelkanäle** | Image-Kanal (experimentell): `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3` (v0.4.0; VLEN 128; Kernel-Image byte-identisch mit `1.0.0~exp2` plus Kameramodule); `1.0.0~exp2` und `1.0.0~exp3` in APT `experimental` (`riscv64`). Konservatives Paket: `7.3.10-corevo` `1.0.0` + `1.0.1` in APT `experimental` (`riscv64`). Pin-Priority -10 gilt nur für APT-Installationen. XTheadVector-Board-Prüfungen 24/24 und Benchmarks 32/32 (2026-12-27/28, lastabhängig; keine allgemeine Geschwindigkeits- oder Sicherheitsaussage). |
| **ARM64-Kernel** | `7.3.10-corevo-arm64` `1.0.1` (Linux 7.3.10 arm64, Cortex-A53), gebootet von v0.3.1-arm64; passendes `linux-image`/`dtb`-Paket in APT `experimental` (`arm64`). |
| **C906L-RTOS / CMDQU-Mailbox** | Board-verifiziert: RISC-V v0.4.0 1000/1000 Roundtrips (Ø 48,5 µs SD / 48,8 µs eMMC); ARM64 v0.3.1-arm64 Mailbox v2 1000/1000, Ø 13,8 µs, `c906l-ctrl status` ok/running=1. |
| **TPU (`cv181x_tpu`) / TPU-Runtime 1.4.0** | RISC-V: Treiber (GPL-2.0-or-later) und ein einzelnes BF16-GEMM-Testmodell verifiziert; Userland-TPU-Runtime/LLM-Stack ist eine Testboard-Komponente, für RISC-V nicht in APT paketiert. ARM64: `corbian-tpu-runtime` 1.4.0 (GPL-2.0) und `corbian-tpu-userspace` 0.1.1 in APT `main`; Runtime-Health PASS, INT8-GEMM PASS, Benchmark p50 ca. 66 µs, cvimodel 768x1280 BF16 Ø 0,867 ms. |
| **WLAN / Bluetooth (AIC8800)** | RISC-V v0.4.0: WLAN + NTP + APT verifiziert; Bluetooth `hci0` ist nur beim allerersten Boot soft-blockiert - `rfkill unblock bluetooth` bringt es auf UP RUNNING und bleibt über einen Reboot erhalten; BLE-Pairing/Audio/SPP ungetestet. ARM64 v0.3.1-arm64: `wlan0` + `hci0` UP RUNNING; `corbian-btattach` kann beim ersten Boot einen erneuten Versuch benötigen; WLAN nicht vorkonfiguriert; BLE-Pairing/Audio offen. |
| **Signiertes APT-Repository** | GPG-signiert, Multi-Arch (`riscv64` + `arm64`), Suite `trixie`, `main` und `experimental`; Pin-Priority -10 für `experimental` gilt nur für APT-Installationen. |

**Bekannte Grenzen der aktuellen Releases:** Die OS-Zeichenkette meldet auf
beiden aktuellen Imagesätzen weiterhin `0.3.1`; es ist keine
WLAN-Konfiguration vorinstalliert; die Uhr startet veraltet, daher ist vor
`apt-get update` eine NTP-Synchronisierung nötig; Bluetooth-BLE-Pairing/Audio/
SPP (RISC-V) und BLE-Pairing/Audio (ARM64) sind ungetestet/offen;
Bildqualität, Kalibrierung und Stresstests der Kamera sind auf beiden
Architekturen offen und das Kamera-Overlay ist standardmäßig nicht aktiviert.

**Offene Punkte:** Boot-Fallback nach fehlgeschlagenem Update/Reboot;
unabhängige Sicherheitsprüfung der experimentellen GhostWrite-Ausnahme;
konsolidiertes GPL/FIP-Quellarchiv; rechtliche Prüfung der Lizenzen;
Recovery-Medien geplant; ARM64-WLAN-Assoziationsmatrix und BLE-Pairing/Audio;
Kamera-Bildqualität/Kalibrierung/Stresstests; offene Punkte des 8051-Treibers
- voller 32-Bit-Counter-Wrap nur im Simulator, RTC/Alarm-, SDIO- und
C906L-Mailbox-Regressionstests offen (Stage-1-Entwicklung, kein unterstütztes
Feature und nicht Teil von Image-Releases).

## Hardware-Kompatibilität

CorBian zielt auf das **Milk-V Duo S** (Sophgo SG2000, 512 MB RAM), das
sowohl einen RISC-V-T-Head-C906-Linux-Kern + C906L-RTOS-Kern als auch einen
ARM64-Cortex-A53 trägt. Nur das Duo S ist auf Hardware validiert; andere
Sophgo-Chips/Boards (CV1800B, SG2002, SG2000, CV181x) sind Portierziele und
noch nicht hardware-validiert. `corbian-hw-detect` und die Kernelpakete
schlagen auf anderen Boards fail-closed fehl.

| Komponente | RISC-V (`riscv64`, C906 + C906L) | ARM64 (`arm64`, Cortex-A53) |
| --- | --- | --- |
| Plattform / SoC, Debian-13-Basis | Verifiziert (Milk-V Duo S) | Verifiziert (Milk-V Duo S) |
| CPU-Kern | C906-Linux-Kern unterstützt | Cortex-A53 unterstützt (v0.3.1-arm64) |
| C906L-RTOS + CMDQU-Mailbox | Verifiziert (v0.4.0 SD und eMMC: `ok/running=1`, 1000/1000 Antworten, Ø 48,5/48,8 µs) | Verifiziert (v0.3.1-arm64: Mailbox v2 1000/1000, Ø 13,8 µs, `ok/running=1`; SD-FIP `35c0d978...`, eMMC-FIP `ccef9ec9...`) |
| Kernel | `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3` (experimentell, VLEN 128); konservativ `7.3.10-corevo` `1.0.0` + `1.0.1` in APT `experimental` | `7.3.10-corevo-arm64` `1.0.1` (Linux 7.3.10 arm64); Paket in APT `experimental` |
| TPU | `cv181x_tpu`-Treiber + einzelnes BF16-GEMM-Testmodell verifiziert; Userland-Runtime/LLM-Stack für RISC-V nicht in APT paketiert | `corbian-tpu-runtime` 1.4.0 + `corbian-tpu-userspace` 0.1.1 in APT `main`; Runtime-Health PASS, INT8-GEMM PASS, Benchmark p50 ca. 66 µs, cvimodel 768x1280 BF16 Ø 0,867 ms |
| WLAN / Bluetooth (AIC8800) | WLAN verifiziert; `hci0` nur beim allerersten Boot soft-blockiert (`rfkill unblock bluetooth` -> UP RUNNING, bleibt erhalten); BLE-Pairing/Audio/SPP ungetestet | `wlan0` + `hci0` UP RUNNING; WLAN nicht vorkonfiguriert; `corbian-btattach` kann beim ersten Boot einen erneuten Versuch benötigen; BLE-Pairing/Audio offen |
| SD-Karte / eMMC | Verifiziert (v0.4.0, 2027-01-02: Rücklesen stimmt, Boot, Doctor 17/17 PASS) | Verifiziert (v0.3.1-arm64, 2027-01-02: Rücklesen stimmt, Boot, Doctor 17/17 PASS, 0 fehlgeschlagene Units) |
| XTheadVector-Kernelunterstützung | Experimentell; gebootet von v0.4.0-Images (`1.0.0~exp3`); APT-Pakete `1.0.0~exp2` und `1.0.0~exp3` in `experimental` (opt-in, Pin-Priority -10); Ergebnisse lastabhängig, keine allgemeine Geschwindigkeits-/Sicherheitsaussage | Nicht anwendbar |
| Kamera / ISP / VPU | Experimentell: `corbian-camera` 0.1.0 + `corbian-camera-diag` 0.1.0, Overlay `ov5647-j2.dtbo` opt-in (standardmäßig nicht aktiviert), erstes 640x480-RAW-Bild aufgenommen; Qualität/Kalibrierung/Stress offen | Experimentell: OV5647-MIPI-RAW 640x480 verifiziert (Kamera-DTB `7843c8ee...`); Kameramodule/-werkzeuge GPL-2.0-only wo anwendbar; Overlay standardmäßig nicht aktiviert; Qualität/Kalibrierung offen |
| Watchdog | Verifiziert (Reset beobachtet); nicht in automatische Recovery integriert | Nicht separat validiert |
| USB-NCM-Gadget, serielle Konsole | Unterstützt (USB-NCM-Gadget `192.168.42.1/24`; serielle Konsole auf `ttyS0`) | Serielle Konsole unterstützt (Bring-up); USB-NCM nicht separat berichtet |
| Thermal, PMIC, GPIO, I2C, SPI, UART | Teilweise unterstützt | Teilweise unterstützt |
| USB-Host/Device | Geplant / teilweise unterstützt | Nicht separat validiert |
| Audio, Ethernet | Geplant; Verfügbarkeit hängt von der Board-Variante ab | Nicht separat validiert |
| Boot-Kette / Recovery | Teilweise unterstützt - `/boot`-Inventar, Backup/Prüfung und Wiederherstellung; kein automatischer Boot-Fallback | Teilweise unterstützt - gleiche Werkzeuge; kein automatischer Boot-Fallback |
| Hardware-Profilerkennung | Unterstützt | Unterstützt |

Siehe [docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md) für genauen
Testumfang, Messgrenzen und Nachweis-Links; ARM64-Details stehen in
[docs/ARM64-STATUS-20270102.md](docs/ARM64-STATUS-20270102.md).

## Dokumentation

Vollständiger Dokumentindex: [docs/README.md](docs/README.md).

| Dokument | Inhalt |
| --- | --- |
| [Installationsübersicht](docs/INSTALLATION.md) | Erster Boot, Verbindungswege, APT-Einrichtung, C906L-Heartbeat-Fix per APT |
| Installationsanleitungen | [Installer-Anleitung Windows/Linux/macOS, 6 Sprachen + Prompts](docs/INSTALLER-WINDOWS-LINUX-MACOS.md) - [SD-Karte](docs/INSTALL-SD.md) - [eMMC](docs/INSTALL-EMMC.md) - [Vorhandenes Debian 13](docs/INSTALL-DEBIAN.md) - [KI-Assistenten-Prompts](docs/AI-INSTALL-PROMPTS.md) |
| [Repository-Layout](docs/REPOSITORY-LAYOUT.md) | Einzelner Branch `main`: RISC-V-Quellen im Wurzelverzeichnis, ARM64-Quellen unter `arm64/`, Release-/Tag-Benennung, Multi-Arch-APT |
| [ARM64-Status 2027-01-02](docs/ARM64-STATUS-20270102.md) | ARM64-Release `v0.3.1-arm64`, SD-/eMMC-Board-Tests, TPU-Runtime, Kamera und offene Punkte |
| [ARM64-Quellen](arm64/README.md) | ARM64-Installationspipeline, Kamerawerkzeuge und Release-Assets |
| [8051-Quellen](8051/README.md) | 8051-Treiber, Firmware, Tool, Tests, Doku und Packaging der Stage 1 (`8051/`); RISC-V- und ARM64-Board-Tests PASS, aus APT `main` installierbar (`corbian-8051` 0.2.1), nicht in Image-Releases |
| [Hardware-Kompatibilitätsmatrix](docs/HARDWARE-MATRIX.md) | Verifizierte / unterstützte / experimentelle / geplante Komponenten, Messgrenzen |
| [Release-Status und Manifest](docs/RELEASE-MANIFEST.md) | Veröffentlichte APT-Versionen, gebaute Images, Validierungsnachweise, offene Punkte |
| [Release-Hinweise 0.3.1](docs/RELEASE-NOTES-0.3.1.md) | Historisches Release `v0.3.1` (2027-01-01), Validierungsstatus und die v0.3.0-Locked-Root-Postmortem |
| [Release-Hinweise 0.3.0](docs/RELEASE-NOTES-0.3.0.md) | Überholtes Release `v0.3.0` (2026-12-31); bekannter Blocker (gesperrtes Root) |
| [Release-Hinweise 0.2.0](docs/RELEASE-NOTES-0.2.0.md) | Frühere Release-Kandidaten `v0.2.0-rc1` / `v0.2.0-rc2` und die Fixes vom 2026-12-29 |
| [Architektur](docs/ARCHITECTURE.md) | Systemkomponenten, Paketierung und Boot-Kette |
| [Update-Richtlinie](docs/UPDATE-POLICY.md) - [Recovery](docs/RECOVERY.md) | Updates, Rollback, Stock-Wiederherstellung und Recovery |
| [Sicherheit](docs/SECURITY.md) | Repository-Signierung, Anmeldepolitik, GhostWrite-Ausnahme, Meldungen |
| [Kamera-/ISP-/VPU-Inventar](docs/CAMERA-ISP-VPU.md) - [AIC8800-Bluetooth](docs/AIC8800-BLUETOOTH.md) | Kamera-Inventar/Plan und experimenteller Status; AIC8800-Bluetooth-Status und offene Punkte |
| [Roadmap](docs/ROADMAP.md) | Geplante Arbeiten |
| [Lizenzierung](docs/LICENSES.md) - [GPL- und Drittquellen](docs/GPL-SOURCES.md) - [Branding](assets/branding/README.md) | Lizenzen, Quellangebot und Logo-Bedingungen |

## News

CorBian-News und Release-Ankündigungen werden auf der CorBian-Website
veröffentlicht (ein Projekt von [CorCor.org](https://corcor.org/)):

- [News-Index](https://corbian.corcor.org/de/news/) - auch auf [English](https://corbian.corcor.org/news/), [Chinese](https://corbian.corcor.org/zh/news/), [French](https://corbian.corcor.org/fr/news/), [Spanish](https://corbian.corcor.org/es/news/), [Russian](https://corbian.corcor.org/ru/news/)
- **CorBian 0.3.1 veröffentlicht - verifizierte SD- und eMMC-Images mit Bluetooth, C906L-Fixes und neuen Diagnosewerkzeugen (2027-01-01, historisch):**
  [English](https://corbian.corcor.org/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth/) |
  [Deutsch](https://corbian.corcor.org/de/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-de/) |
  [Chinese](https://corbian.corcor.org/zh/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-zh/) |
  [French](https://corbian.corcor.org/fr/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-fr/) |
  [Spanish](https://corbian.corcor.org/es/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-es/) |
  [Russian](https://corbian.corcor.org/ru/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-ru/)
- [CorBian-0.3.1-Images für SD-Karte und eMMC: Debian 13 auf dem Milk-V Duo S installieren (Installationsanleitung)](https://corbian.corcor.org/news/corbian-sd-emmc-images-validated-debian-13-milk-v-duo-s/)

## Kontinuierliche Integration

Der [`repository-checks`](.github/workflows/repo-check.yml)-Workflow läuft bei
jedem Push und Pull Request auf `main`: Repository- und Lizenzprüfungen,
verpflichtende Shell-Testsuiten und die reproduzierbare
Basis-Paket-Prüfung. Das Badge oben zeigt das neueste Ergebnis auf `main`.
`main` ist der einzige Branch des Repositories.

## Lizenzierung

Ursprüngliche CorBian-Komponenten unter der CorBian Personal Use License 1.1
(CPUL-1.1) sind unter einem Dual-Licensing-Modell verfügbar. CPUL-1.1 ist
source-available und kein OSI-Open-Source: Sie hält CorBian für Privatpersonen,
Forschungsarbeit und Prototypenentwicklung offen und schützt zugleich den Wert
der selbst entwickelten Technologie für Produktion und kommerzielle Nutzung.

- **Personal Edition:** kostenlos für private, nicht-kommerzielle Nutzung durch
  Einzelpersonen.
- **Research and Prototype Use:** kostenlos und automatisch gewährt (keine
  vorherige Zustimmung nötig) für natürliche Personen und Organisationen
  (einschließlich Universitäten, Forschungseinrichtungen, Schulen und
  Unternehmen) für nicht-kommerzielle Forschung, Lehre, studentische Arbeiten,
  Evaluierung und die Entwicklung von Prototypen und Proof-of-Concepts.
- **Professional Edition:** separate schriftliche Lizenz, fällig, wenn Geräte,
  Images oder Produkte mit CorBian-Komponenten verkauft, vermietet oder an
  Dritte geliefert werden, wenn die Software oder ein Prototyp produktiv
  betrieben wird oder für jede andere Produktions- oder kommerzielle Nutzung.

Nicht-kommerzielle Forks, Patches und Test-Builds, die unter Personal Use oder
Research and Prototype Use erstellt wurden, dürfen veröffentlicht werden (z. B.
auf GitHub oder für eine Abschlussarbeit) mit klarer Nennung von CorBian,
beigefügter Lizenz und Kennzeichnung der Änderungen. Kommerzieller Weiterverkauf,
Weiterverbreitung oder erneute Veröffentlichung außerhalb von Personal Use oder
Research and Prototype Use erfordert vorherige schriftliche Genehmigung.

Das CorBian-Mailbox-Kernelmodul (`kernel/mailbox/`) sowie Kernel-Patches und
-Konfiguration stehen unter GPL-2.0-only für Linux-Kernel-Kompatibilität. Der
TPU-Treiber (`cv181x_tpu`) ist GPL-2.0-or-later. Die TPU-Runtime 1.4.0
(`corbian-tpu-runtime`, abgeleitet von Sophgo-/Cvitek-Quellen) ist GPL-2.0
gemäß Entscheidung des Projektinhabers; ARM64-Kameramodule, -Werkzeuge und
-Patches sind GPL-2.0-only wo anwendbar. Die AIC8800-Firmware wird zu
Herstellerbedingungen gemäß ihrer Paketdokumentation verbreitet. Debian-Pakete
behalten ihre eigenen Lizenzen; Debian, Linux, U-Boot, OpenSBI und andere
Drittkomponenten behalten ihre ursprünglichen Lizenzen. CorBian-Namen und
-Logos sind Markenassets und nicht von CPUL-1.1 abgedeckt. Siehe
[LICENSE](LICENSE), [NOTICE](NOTICE), [docs/LICENSES.md](docs/LICENSES.md),
[docs/GPL-SOURCES.md](docs/GPL-SOURCES.md) und
[assets/branding/README.md](assets/branding/README.md).

## FAQ

**Was ist CorBian?**
CorBian ist eine Debian-13-(Trixie-)Linux-Distribution für das Milk-V Duo S
(Sophgo SG2000). Sie unterstützt RISC-V 64-Bit (T-Head C906 + C906L) und ARM64
(Cortex-A53). Sie kombiniert das Standard-Debian-13-Userland (`riscv64` oder
`arm64`) mit Duo-S-spezifischen Kernel- und Device-Tree-Paketen, minimalem
Initramfs, Boot-Konfiguration, Hardware-Paketen, Update- und
Recovery-Werkzeugen, validierten SD-Karten- und eMMC-Installationsimages und
einem GPG-signierten Multi-Arch-APT-Repository. CorBian ist Teil von
[CorCor.org](https://corcor.org/).

**Wo ist das aktuelle Release?**
Zwei aktuelle Releases wurden am 2027-01-02 veröffentlicht:
[`v0.4.0`](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0) für
RISC-V (Build `0.4.0-candidate-20270102`) und
[`v0.3.1-arm64`](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64)
für ARM64 (Build `arm64-full` / Run6). Das frühere RISC-V-Release `v0.3.1`
(2027-01-01, Build `final-20261231d`) bleibt als historisches Release
verfügbar. Die v0.3.0-Images dürfen nicht verwendet werden (gesperrtes
Root-Konto).

**Welche Hardware unterstützt CorBian?**
CorBian wird nur auf dem Milk-V Duo S (Sophgo SG2000, 512 MB RAM) mit seinem
RISC-V T-Head C906 + C906L und ARM64 Cortex-A53 getestet und auf Hardware
validiert. Andere Familienmitglieder der Sophgo-Serie (CV1800B, SG2002,
SG2000, CV181x; z. B. Milk-V Duo 64M, Duo 256M) sind Portierziele und nicht
hardware-validiert. Siehe [Hardware-Matrix](docs/HARDWARE-MATRIX.md) und
[Validierungsstatus](#validierungsstatus).

**Unterstützt CorBian ARM64?**
Ja. ARM64-(Cortex-A53-)Unterstützung ist im einzigen Branch `main` unter
`arm64/` integriert (`arm64/install/`, `arm64/camera/`) und wurde am
2027-01-02 als Release `v0.3.1-arm64` veröffentlicht (SD-Image, eMMC-USB-Paket,
Build-Manifest, `SHA256SUMS`) mit Linux 7.3.10 arm64 `7.3.10-corevo-arm64`
`1.0.1`. SD- und eMMC-Images wurden am 2027-01-02 auf einem Milk-V Duo S
validiert; siehe [docs/ARM64-STATUS-20270102.md](docs/ARM64-STATUS-20270102.md).

**Wie installiere ich CorBian auf dem Milk-V Duo S (SD-Karte oder eMMC)?**
RISC-V: `CorBian-DuoS-riscv64-sd.img.xz` und `SHA256SUMS` aus dem
[v0.4.0-Release](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0)
bzw. `CorBian-DuoS-riscv64-emmc-usb.zip` für eMMC herunterladen. ARM64:
`CorBian-DuoS-arm64-sd.img.xz` oder `CorBian-DuoS-arm64-emmc-usb.zip` aus dem
[v0.3.1-arm64-Release](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64)
herunterladen. Prüfsumme prüfen, das Rohimage auf die gesamte microSD-Karte
schreiben (z. B. mit `xz -dc` + `dd` unter Linux/macOS, balenaEtcher oder
Raspberry Pi Imager unter Windows), Karte einlegen und USB-C-Strom anschließen;
eMMC-Images werden mit dem offiziellen Milk-V-CviBurn/CviUsbDownload-Verfahren
geflasht. Erste Anmeldung ist `root` / `corcor`; das Passwort ist abgelaufen
und muss bei der ersten Anmeldung geändert werden. Siehe
[SD-Anleitung](docs/INSTALL-SD.md), [eMMC-Anleitung](docs/INSTALL-EMMC.md),
die [Installer-Anleitung für Windows/Linux/macOS in 6 Sprachen](docs/INSTALLER-WINDOWS-LINUX-MACOS.md)
und die [Copy-and-paste-KI-Prompts](docs/AI-INSTALL-PROMPTS.md). Vorhandene
Debian-13-Systeme können stattdessen das signierte Multi-Arch-APT-Repository
hinzufügen ([Debian-Anleitung](docs/INSTALL-DEBIAN.md)).

**Was ist der Unterschied zwischen CorBian und Armbian?**
CorBian ist eine eigene Debian-13-(Trixie-)Distribution für das Milk-V Duo S
und kein Armbian-Remix: Es nutzt kein Armbian-Paket-Repository, keine
Armbian-Runtime-Schicht oder Paketquelle, baut sein Userland aus gepinnten
offiziellen Debian-Snapshots und bringt eigene Kernel- und Device-Tree-Pakete,
vollständige SD-/eMMC-Images, ein signiertes APT-Repository und
Update-/Recovery-Werkzeuge mit. Die Kernel-Arbeit beginnt bei Linux 7.3.10 plus
dem Sophgo-/Armbian-Patchset, das GPL-2.0 bleibt und in
[docs/GPL-SOURCES.md](docs/GPL-SOURCES.md) gewürdigt wird. Armbian ist eine
eigene Community-Distribution mit eigenen Images, Paketen und Support-Kanälen.

**Welchen Kernel booten die aktuellen Images?**
Die v0.4.0-RISC-V-Images booten den experimentellen XTheadVector-Kernel
`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3` (VLEN 128, enthält
SG2000-Kameramodule; das Kernel-Image ist byte-identisch mit `1.0.0~exp2` plus
den Kameramodulen). XTheadVector ist experimentell: Board-Prüfungen (24/24)
und Benchmarks (32/32) bestanden am 2026-12-27/28, Ergebnisse sind
lastabhängig, und es wird keine allgemeine Beschleunigungs- oder
Sicherheitsgarantie gegeben; eine unabhängige Prüfung der experimentellen
GhostWrite-Ausnahme ist offen. Das APT-Repository hält
`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2` + `1.0.0~exp3` und den
konservativen `7.3.10-corevo` `1.0.0` + `1.0.1` in der Komponente
`experimental` mit Pin-Priority -10, sodass APT sie nur per exakter Version
installiert oder aktualisiert; diese APT-Pin-Wirkung ist unabhängig vom bereits
von einem Image gebooteten Kernel. Die ARM64-v0.3.1-arm64-Images booten Linux
7.3.10 arm64 `7.3.10-corevo-arm64` `1.0.1` für Cortex-A53 (passendes Paket in
`experimental`). Siehe [docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md).

**Welches Debian-Release verwendet CorBian?**
CorBian basiert auf Debian 13 (Trixie), gebaut aus gepinnten offiziellen
Debian-Snapshots, für `riscv64` und `arm64`.

**Was enthält das APT-Repository?**
Das GPG-signierte Repository unter https://corbian.corcor.org/apt/ ist
Multi-Arch (`riscv64` + `arm64`), Suite `trixie`, Komponenten `main` und
`experimental` (Pin-Priority -10 gilt nur für APT-Installationen). `main`
enthält derzeit `corbian-repo` 0.1.10, `corbian-platform` 0.1.16
(`riscv64`/`all`) / 0.1.17 (`arm64`), `corbian-bluetooth` 0.1.2,
`corbian-c906l` 0.1.3 (`riscv64`), `corbian-tpu-runtime` 1.4.0 +
`corbian-tpu-userspace` 0.1.1 (`arm64`), `corbian-keyring` 0.1.2,
`corbian-firmware-fip` 0.1.2, `corbian-firmware-aic8800` 0.1.0,
`corbian-hw-detect` 0.1.1 und `corbian-8051` 0.2.1 (`riscv64`/`arm64`,
separates Stage-1-Paket). Die Komponente `experimental` enthält
`corbian-camera` 0.1.0, `corbian-camera-diag` 0.1.0, die RISC-V-Kernelpakete
(`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2` + `1.0.0~exp3`,
`7.3.10-corevo` `1.0.0` + `1.0.1`), `corbian-c906l` 0.1.4 (`arm64`) und
`7.3.10-corevo-arm64` `1.0.1` (`arm64`). Keyring-Fingerprint:
`5ACB75AB65C257A0CBF7B8716DF9DA8B6C860E7F`.

**Ist CorBian Open Source?**
Ursprüngliche CorBian-Werke nutzen CPUL-1.1, eine source-available-Lizenz
(keine OSI-Open-Source-Lizenz). Linux-Kernel-Patches/-Konfiguration und das
Mailbox-Modul sind GPL-2.0-only, der TPU-Treiber ist GPL-2.0-or-later, die
TPU-Runtime 1.4.0 ist GPL-2.0, ARM64-Kameramodule/-werkzeuge sind
GPL-2.0-only wo anwendbar, AIC8800-Firmware steht unter Herstellerbedingungen,
und Debian, Linux, U-Boot, OpenSBI und andere Drittkomponenten behalten ihre
ursprünglichen Lizenzen. Siehe [docs/LICENSES.md](docs/LICENSES.md).

**Wie ist der Bluetooth-Status?**
RISC-V v0.4.0: Der AIC8800-Controller `hci0` ist nur beim allerersten Boot
soft-blockiert; nach `rfkill unblock bluetooth` ist er UP RUNNING und dies
bleibt über einen Reboot erhalten. BLE-Pairing, Audio und SPP sind ungetestet.
ARM64 v0.3.1-arm64: `wlan0` und `hci0` sind UP RUNNING (WLAN nicht
vorkonfiguriert); `corbian-btattach` kann beim ersten Boot einen erneuten
Versuch benötigen; BLE-Pairing und Audio bleiben offen. Siehe
[docs/AIC8800-BLUETOOTH.md](docs/AIC8800-BLUETOOTH.md).

**Unterstützt CorBian Kamera, ISP oder VPU?**
Die Kameraunterstützung ist experimentell und opt-in, kein stabiles Feature.
RISC-V-v0.4.0-Images installieren `corbian-camera` 0.1.0 und
`corbian-camera-diag` 0.1.0 (APT `experimental`); das Overlay `ov5647-j2.dtbo`
ist standardmäßig nicht in `/boot/corbian.env` aktiviert und ein erstes
640x480-RAW-Bild wurde aufgenommen. ARM64 v0.3.1-arm64 verifizierte
OV5647-MIPI-RAW-Aufnahme mit 640x480 (Kamera-DTB `7843c8ee...`; Overlay
standardmäßig nicht aktiviert). Bildqualität, Kalibrierung und Stresstests
sind auf beiden Architekturen offen. ISP-/VPU-Unterstützung über dieses
Bring-up hinaus wird nicht zugesagt; [docs/CAMERA-ISP-VPU.md](docs/CAMERA-ISP-VPU.md)
bleibt ein Inventar und Plan.

**Wie ist der Hardware-Validierungsstatus der aktuellen Releases?**
Beide aktuellen Releases wurden am 2027-01-02 auf einem Milk-V Duo S validiert:
v0.4.0 (RISC-V) SD- und eMMC-Images zurückgelesen (SHA-256 stimmt) und
gebootet, erzwungene Passwortänderung, Doctor 17/17 PASS, C906L
`ok/running=1`, Mailbox-Ping 1000/1000 (Ø 48,5 µs SD / 48,8 µs eMMC), WLAN +
NTP + `apt-get update` RC=0, Reboot PASS; v0.3.1-arm64 SD- und eMMC-Images
zurückgelesen und gebootet, erzwungene Passwortänderung, Doctor 17/17 PASS,
0 fehlgeschlagene systemd-Units, C906L-Mailbox v2 1000/1000 (Ø 13,8 µs),
OV5647-RAW 640x480 verifiziert, TPU-Runtime 1.4.0 Runtime-Health/INT8-GEMM
PASS, AIC8800 `wlan0` + `hci0` UP RUNNING, `apt-get update` RC=0 nach NTP,
Reboot PASS. Die früheren v0.3.1-RISC-V-Images wurden am 2027-01-01 validiert.
Der Status wird nur aus echten Board-Nachweisen aktualisiert - Host- oder
Emulator-Ergebnisse gelten niemals als Hardware-Validierung.

**Was hat es mit dem 8051-Treiber auf sich?**
Ja, das 8051-Treiberprojekt ist in diesem Repository unter `8051/`
veröffentlicht (ABI-v2-Kernelmodul `corbian-8051.ko` GPL-2.0-only wegen
eines GPL-only-Kernelsymbols; Firmware heartbeat-v2 270 B, SHA-256
`9b60a340f6bae4c97d765dfd6a6e53e8ac5e8573bd63e7c4018a811b29469a83`; Tool,
Firmware und Doku CPUL-1.1; Host-Tests 100 PASS / 0 FAIL; kein Autoload,
Read-only-Standard mit `allow_write=0` und `owner_confirmed=0`, Schreibpfad
ausdrücklich opt-in). Beide Board-Tests auf einem Milk-V Duo S wurden am
2027-01-02 mit PASS abgeschlossen:
- RISC-V Runde 2 (v0.4.0 SD): Die Preflight-Fixes akzeptieren das
  Reset-Standard-CTRL0 `0x0520000c` als ladbar und schreiben das finale Profil
  `0x05200084` maskiert unter gehaltenem Reset; mit
  `allow_write=1`/`owner_confirmed=1` lud das Modul heartbeat-v2 (Zustand
  loaded, SRAM-Rücklesen OK), `start` mit Bootkey ließ die Firmware laufen
  (Zustand running; 122 kohärente Samples über 2,5 s: Magic CB51, Version 2,
  Hostkey=Echo=0xC0B18051, State 1, Counter 9->324, Seq 18->648; Low-Byte-
  Carry-Übergänge 254->258 und 508->514 beobachtet) und `stop` fror
  Counter/Seq bei 338/676 ein und hielt Reset; 20/20 wiederholte
  Start/Stop-Runden PASS, sauberes `rmmod`, kein
  Call Trace/WARNING/BUG/Oops/panic.
- ARM64 (v0.3.1-arm64 SD): Read-only-Flags `0x03cb3ee7`; LOAD OK
  (`CTRL0=0x05200084`, SRAM-Rücklesung OK); `start` running (229 kohärente
  Samples über 2,5 s: Counter 6->320, Seq 12->640; Low-Byte-Carry-Übergänge
  254->256 und 510->512 beobachtet) und `stop` fror Counter/Seq bei 325/650
  ein und hielt Reset; 20/20 wiederholte Runden PASS, sauberes `rmmod`,
  dmesg und Health OK.
Verbleibende Grenzen: Der volle 32-Bit-Counter-Wrap ist nur im Simulator
geprüft (Low-Byte-Carry-Übergänge auf Hardware beobachtet), RTC/Alarm-, SDIO-
und C906L-Mailbox-Regressionstests sind offen. Der Treiber ist nicht Teil
eines Image-Releases (nicht in v0.4.0 oder v0.3.1-arm64); die Quellen sind
auf GitHub veröffentlicht und das Packaging liegt unter `8051/packaging/`.
`corbian-8051` 0.2.1 ist aus dem signierten Multi-Arch-APT-Repository
(`main`, riscv64 + arm64) installierbar; Default read-only, Schreibpfad
ausdrücklich opt-in. Er bleibt ein Stage-1-Entwicklungsbestandteil und kein
unterstütztes Feature.

**Kann ich CorBian kostenlos für Forschung, Lehre oder Prototypen nutzen?**
Ja. CPUL-1.1 enthält die freie Research and Prototype Use, die automatisch
durch den Lizenztext gewährt wird - keine vorherige Genehmigung, Registrierung
oder schriftliche Vereinbarung nötig. Sie umfasst natürliche Personen und
Organisationen (einschließlich Universitäten, Forschungseinrichtungen, Schulen,
Vereinen und Unternehmen) für nicht-kommerzielle Forschung, Lehre, studentische
Arbeiten und Abschlussarbeiten, Evaluierung, Tests, Machbarkeitsstudien sowie
die Entwicklung, Änderung und Prüfung von Prototypen und Proof-of-Concepts
(einschließlich internem Prototyping in Unternehmen).

**Wann brauche ich die Professional Edition?**
Eine separate kostenpflichtige schriftliche Lizenz ist erforderlich, sobald ein
Gerät, Image oder Produkt mit CorBian-Komponenten verkauft, vermietet oder
anderweitig an Dritte geliefert wird, wenn die Software oder ein Prototyp
produktiv betrieben wird (z. B. als Server, Gateway oder Kundendienst), oder
für jede andere Produktions- oder kommerzielle Nutzung - siehe
[LICENSES/CPUL-1.1.txt](LICENSES/CPUL-1.1.txt).

**Darf ich meinen Fork, Patches oder ein Test-Image veröffentlichen?**
Ja - nicht-kommerzielle Forks, Patches, geänderte Versionen und experimentelle
oder Test-Builds (einschließlich reproduzierbarer Test-Images), die unter
Personal Use oder Research and Prototype Use erstellt wurden, dürfen
veröffentlicht werden (z. B. in einem öffentlichen Repository oder für eine
Abschlussarbeit), sofern CorBian und das CorBian Project klar genannt werden,
die CPUL-1.1-Lizenz beigefügt ist, geänderte Dateien unter CPUL-1.1 bleiben und
die Veröffentlichung im Rahmen von Personal Use oder Research and Prototype Use
bleibt. Kommerzieller Weiterverkauf, Weiterverbreitung oder erneute
Veröffentlichung außerhalb dieser freien Nutzungen erfordert vorherige
schriftliche Genehmigung.

## Kontakt

Sicherheitsmeldungen und GPL-Quellenanfragen: `apt@corcor.org`

**Sprachen:** [English](README.md) | [Deutsch](README.de.md) | [简体中文](README.zh.md) | [Français](README.fr.md) | [Español](README.es.md) | [Русский](README.ru.md)
