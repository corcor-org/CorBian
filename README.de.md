<p align="center">
  <img src="assets/branding/corbian-logo.png?v=20261231" alt="CorBian Logo" width="520">
</p>

> **Note (2027-01-01):** current release is `v0.3.1` (build `final-20261231d`); canonical details are in [README.md](README.md) and [docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md).

# CorBian

**Entdecke das Potenzial deines Milk-V Duo S.**

Debian 13. RISC-V 64-Bit. Dual-Core-Betrieb. Hardwarebeschleunigung.

CorBian verbindet das Debian-13-(Trixie-)Ökosystem mit gezielter
Hardware-Integration für das Milk-V Duo S und seinen Sophgo SG2000.

- **Debian-13-Trixie-Userland** — gebaut aus gepinnten offiziellen
  Debian-Snapshots; CorBian ergänzt nur Duo-S-spezifische Kernel-, Device-Tree-,
  Initramfs-, Boot- und Recovery-Komponenten (keine vorinstallierten Apps oder
  Vendor-Dienste).
- **Dual-Core-Betrieb unter Linux 7.3.10** — C906 Linux und C906L RTOS laufen
  gleichzeitig; die CMDQU-Mailbox ist verifiziert mit 1000/1000 Roundtrips
  (0 Fehler) und 5000/5000 Antworten unter Last.
- **Hardwarebeschleunigung** — TPU-Kernel-Integration (`cv181x_tpu`,
  DMA-BUF/CMA) und der experimentelle XTheadVector-Kernel
  (VLEN 128; 24/24 Board-Prüfungen, 32/32 Benchmarks; im 0.3.1-Image
  gebootet, keine allgemeine Geschwindigkeits- oder Sicherheitszusage).
- **Signierte Pakete, Diagnose und Recovery** — GPG-signiertes
  APT-Repository, reproduzierbare Basispakete, `corbian-doctor`,
  `corbian-update` mit Backup vor dem Update und Datei-/Paket-Rollback,
  `corbian-stock-rollback` sowie `corbian-boot-config` für Inventar,
  Backup/Verifikation und Wiederherstellung von `/boot`.

## Erste Schritte

- [Installationsimages und Prüfsummen herunterladen (GitHub-Release)](https://github.com/corcor-org/CorBian/releases)
- [Installationsuebersicht](docs/INSTALLATION.md)
- [Installer-Leitfaden für Windows, Linux und macOS (6 Sprachen)](docs/INSTALLER-WINDOWS-LINUX-MACOS.md)
- Installationsanleitungen: [SD-Karte](docs/INSTALL-SD.md) | [eMMC](docs/INSTALL-EMMC.md) | [Von Debian 13](docs/INSTALL-DEBIAN.md)
- [Hardware-Unterstützung](docs/HARDWARE-MATRIX.md)
- [Release-Hinweise 0.3.1](docs/RELEASE-NOTES-0.3.1.md)
- [Release-Status und Manifest](docs/RELEASE-MANIFEST.md)
- [Website](https://corbian.corcor.org/de/) · [APT-Repository](https://corbian.corcor.org/apt/)

Installiere CorBian auf einem Milk-V Duo S über das validierte SD-Karten- oder
eMMC-Image ([Downloads und Prüfsummen](https://github.com/corcor-org/CorBian/releases))
oder füge CorBian einem bestehenden Debian-13-(Trixie-)-`riscv64`-System hinzu.

**Release 0.3.1 (Build `final-20261231d`).** Die veröffentlichten SD- und
eMMC-Images booten den experimentellen XTheadVector-Kernel
`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`. Die APT-Komponente
`experimental` (Pin-Priority -10) betrifft nur die APT-Paketinstallation und
-Aktualisierung und ist unabhängig vom gebooteten Image-Kernel; der
konservative Kernel `7.3.10-corevo` `1.0.0` ist ein separates experimentelles
APT-Paket (Opt-in per exakter Version). Die Komponente `main` enthält
Repository-, Plattform- und Firmware-Pakete. Exakte veröffentlichte
Versionen stehen in [Release-Status und Manifest](docs/RELEASE-MANIFEST.md).

Die private, nicht-kommerzielle Nutzung ist für abgedeckte Komponenten unter
CPUL-1.1 kostenlos; dasselbe gilt für Forschungsarbeiten und die Entwicklung
von Prototypen (auch durch Hochschulen, Forschungseinrichtungen und
Unternehmen, solange keine Produktion oder kommerzielle Nutzung erfolgt).
GPL-Komponenten behalten ihre Lizenzen. Source-available, kein OSI-Open-Source.

**Sprachen:** [English](README.md) · [Deutsch](README.de.md) · [简体中文](README.zh.md) · [Français](README.fr.md) · [Español](README.es.md) · [Русский](README.ru.md)

## Dokumentation

- [Architektur](docs/ARCHITECTURE.md)
- [Installation](docs/INSTALLATION.md)
- [Hardware-Unterstützung und Kompatibilitätsmatrix](docs/HARDWARE-MATRIX.md)
- [Release-Status und Manifest](docs/RELEASE-MANIFEST.md)
- [Update-Richtlinie](docs/UPDATE-POLICY.md)
- [Recovery](docs/RECOVERY.md)
- [Sicherheit](docs/SECURITY.md)
- [Roadmap](docs/ROADMAP.md)
- [Lizenzierung](docs/LICENSES.md) · [GPL- und Drittquellen](docs/GPL-SOURCES.md)

## Kontakt

Sicherheitsmeldungen und GPL-Quellenanfragen: `apt@corcor.org`
