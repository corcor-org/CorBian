<p align="center">
  <img src="assets/branding/corbian-logo.png?v=20261231" alt="Logo de CorBian" width="520">
</p>

> **Note (2027-01-01):** current release is `v0.3.1` (build `final-20261231d`); canonical details are in [README.md](README.md) and [docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md).

# CorBian

**Desbloquea el potencial de tu Milk-V Duo S.**

Debian 13. RISC-V de 64 bits. Funcionamiento de doble núcleo. Aceleración por hardware.

CorBian combina el ecosistema Debian 13 (Trixie) con una integración de
hardware dedicada para el Milk-V Duo S y su SoC Sophgo SG2000.

- **Espacio de usuario Debian 13 Trixie** — construido a partir de instantáneas
  oficiales de Debian fijadas; CorBian solo añade componentes específicos del
  Duo S: kernel, árbol de dispositivos, initramfs, arranque y recuperación
  (sin aplicaciones preinstaladas ni servicios del fabricante).
- **Doble núcleo en Linux 7.3.10** — C906 Linux y C906L RTOS se ejecutan
  simultáneamente; el buzón CMDQU está verificado con 1000/1000 intercambios
  (0 errores) y 5000/5000 respuestas bajo carga.
- **Aceleración por hardware** — integración del kernel TPU (`cv181x_tpu`,
  DMA-BUF/CMA) y kernel XTheadVector experimental
  (VLEN 128; 24/24 comprobaciones de placa, 32/32 benchmarks; arrancado por
  la imagen 0.3.1, sin garantía general de rendimiento ni de seguridad).
- **Paquetes firmados, diagnóstico y recuperación** — repositorio APT firmado
  con GPG, paquetes base reproducibles, `corbian-doctor`, `corbian-update` con
  copia previa a la actualización y rollback de archivos/paquetes,
  `corbian-stock-rollback` y `corbian-boot-config` para inventario,
  copia/verificación y restauración de `/boot`.

## Primeros pasos

- [Descargar imágenes de instalación y sumas de verificación (release de GitHub)](https://github.com/corcor-org/CorBian/releases)
- [Descripción general de la instalación](docs/INSTALLATION.md)
- [Guía de instalación para Windows, Linux y macOS (6 idiomas)](docs/INSTALLER-WINDOWS-LINUX-MACOS.md)
- Guías de instalación (en inglés): [tarjeta SD](docs/INSTALL-SD.md) | [eMMC](docs/INSTALL-EMMC.md) | [desde Debian 13](docs/INSTALL-DEBIAN.md)
- Prompts de instalación para asistentes de IA: [SD / eMMC / Debian](docs/AI-INSTALL-PROMPTS.md)
- [Soporte de hardware](docs/HARDWARE-MATRIX.md)
- [Notas de versión 0.3.1](docs/RELEASE-NOTES-0.3.1.md)
- [Estado y manifiesto de versión](docs/RELEASE-MANIFEST.md)
- [Sitio web](https://corbian.corcor.org/es/) | [Repositorio APT](https://corbian.corcor.org/apt/)

Instala CorBian en un Milk-V Duo S desde la imagen SD o eMMC validada
([descargas y sumas de verificación](https://github.com/corcor-org/CorBian/releases)),
o añade CorBian a un sistema Debian 13 (Trixie) `riscv64` existente.

**Versión 0.3.1 (build `final-20261231d`).** Las imágenes SD y eMMC publicadas
arrancan el kernel XTheadVector experimental
`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`. El componente APT `experimental`
(Pin-Priority -10) solo se aplica a la instalación y actualización de paquetes
APT y es independiente del kernel arrancado por la imagen; el kernel
conservador `7.3.10-corevo` `1.0.0` es un paquete APT experimental separado
(opt-in por versión exacta). El componente `main` contiene las herramientas
de la plataforma y el firmware. Consulta
[Estado y manifiesto de versión](docs/RELEASE-MANIFEST.md) para las versiones
publicadas.

El uso personal no comercial, la investigación y el desarrollo de prototipos
son gratuitos bajo CPUL-1.1 para los componentes cubiertos (incluida la
investigación académica y los prototipos en empresas, sin producción ni uso
comercial); los componentes GPL conservan sus licencias.
Source-available, no es open source OSI.

**Idiomas:** [English](README.md) | [Deutsch](README.de.md) | [简体中文](README.zh.md) | [Français](README.fr.md) | [Español](README.es.md) | [Русский](README.ru.md)

## Documentación (en inglés)

- [Arquitectura](docs/ARCHITECTURE.md)
- [Instalación](docs/INSTALLATION.md)
- [Soporte de hardware y matriz de compatibilidad](docs/HARDWARE-MATRIX.md)
- [Estado y manifiesto de versión](docs/RELEASE-MANIFEST.md)
- [Política de actualización](docs/UPDATE-POLICY.md)
- [Recuperación](docs/RECOVERY.md)
- [Seguridad](docs/SECURITY.md)
- [Hoja de ruta](docs/ROADMAP.md)
- [Licencias](docs/LICENSES.md) | [Fuentes GPL y de terceros](docs/GPL-SOURCES.md)

## Licencias

Los componentes originales de CorBian cubiertos por la licencia CorBian
Personal Use License 1.1 (CPUL-1.1) siguen un modelo de doble licencia.
CPUL-1.1 es source-available, no open source OSI: mantiene CorBian abierto
para uso privado de particulares mientras protege el valor de la tecnología
desarrollada internamente para organizaciones y uso comercial.

- **Edición personal:** gratuita para uso privado y no comercial por
  particulares.
- **Investigación y prototipos:** gratuitos para particulares y organizaciones
  (incluidas universidades, institutos de investigación y empresas) para
  investigación no comercial, docencia, evaluación/pruebas y desarrollo de
  prototipos y pruebas de concepto (sin producción ni uso comercial).
- **Edición profesional:** licencia escrita separada para uso comercial, de
  producción y organizacional más allá de la investigación y los prototipos.

El módulo de kernel del buzón CorBian (`kernel/mailbox/`), los parches y la
configuración del kernel están bajo GPL-2.0-only por compatibilidad con Linux.
El controlador TPU (`cv181x_tpu`) está bajo GPL-2.0-or-later. Debian, Linux,
U-Boot, OpenSBI y otros componentes de terceros conservan sus licencias
originales. Consulta [LICENSE](LICENSE), [NOTICE](NOTICE), [docs/LICENSES.md](docs/LICENSES.md)
y [docs/GPL-SOURCES.md](docs/GPL-SOURCES.md).

## Contacto

Informes de seguridad y solicitudes de fuentes GPL: `apt@corcor.org`
