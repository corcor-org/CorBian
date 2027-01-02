<p align="center">
  <img src="assets/branding/corbian-logo.png?v=20261231" alt="Logo de CorBian" width="520">
</p>

# CorBian - Debian 13 Linux para el Milk-V Duo S

[![repository-checks](https://github.com/corcor-org/CorBian/actions/workflows/repo-check.yml/badge.svg?branch=main)](https://github.com/corcor-org/CorBian/actions/workflows/repo-check.yml)
[![release: RISC-V v0.4.0](https://img.shields.io/badge/release-RISC--V%20v0.4.0-980020)](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0)
[![release: ARM64 v0.3.1-arm64](https://img.shields.io/badge/release-ARM64%20v0.3.1--arm64-980020)](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64)
[![License: CPUL-1.1 (source-available)](https://img.shields.io/badge/license-CPUL--1.1%20%28source--available%29-980020)](LICENSE)

**CorBian es una distribución Linux Debian 13 (Trixie) para el Milk-V Duo S**
(Sophgo SG2000). Admite las dos arquitecturas de CPU de la placa: **RISC-V de
64 bits** (T-Head C906 + C906L) y **ARM64** (Cortex-A53). CorBian combina un
espacio de usuario Debian 13 estándar (`riscv64` o `arm64`) con componentes
específicos para el Duo S de kernel, árbol de dispositivos, arranque,
actualización y recuperación, imágenes de instalación SD y eMMC validadas, y
un repositorio APT multiarquitectura firmado con GPG.

**CorBian forma parte de [CorCor.org](https://corcor.org/).**

[Sitio web](https://corbian.corcor.org/es/) - [llms.txt](https://corbian.corcor.org/llms.txt) - [llms-full.txt](https://corbian.corcor.org/llms-full.txt) - [Noticias](https://corbian.corcor.org/es/news/) - [Repositorio APT](https://corbian.corcor.org/apt/) - [Releases](https://github.com/corcor-org/CorBian/releases) - [Instalación](docs/INSTALLATION.md) - [Soporte de hardware](docs/HARDWARE-MATRIX.md) - [CorCor.org](https://corcor.org/)

> [!IMPORTANT]
> **Releases actuales de GitHub (ambos publicados el 2027-01-02):**
>
> - **[`v0.4.0`](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0) - RISC-V (`riscv64`)**: build `0.4.0-candidate-20270102`, kernel `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3` (VLEN 128, canal experimental; incluye módulos de cámara SG2000; la Image del kernel es idéntica byte a byte a `1.0.0~exp2` más los módulos de cámara). Assets: imagen SD, paquete USB para eMMC, manifiesto de build y `SHA256SUMS`.
> - **[`v0.3.1-arm64`](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64) - ARM64 (`arm64`)**: build `arm64-full` (Run6), kernel Linux 7.3.10 arm64 `7.3.10-corevo-arm64` `1.0.1` para Cortex-A53. Assets: imagen SD, paquete USB para eMMC, manifiesto de build y `SHA256SUMS`.
>
> **Validado en hardware (Milk-V Duo S, 2027-01-02, ambos releases):** las imágenes SD y eMMC exactas se escribieron, se leyeron de vuelta (coincidencia SHA-256) y se arrancaron; cambio forzado de la contraseña de root en el primer inicio de sesión; `corbian-doctor` 17/17 PASS; núcleo RTOS C906L en ejecución (RISC-V: `c906l-ctrl` ok/running=1; ARM64: mailbox v2 1000/1000, media 13,8 µs); WLAN, NTP y `apt-get update` (salida 0); reinicio PASS. Detalles y límites en [Estado de validación](#estado-de-validación).
>
> El release anterior de RISC-V [`v0.3.1`](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1) (2027-01-01, build `final-20261231d`) sigue disponible como **release histórico**. **No usar las imágenes v0.3.0** (cuenta root bloqueada); véanse las [notas de versión 0.3.1](docs/RELEASE-NOTES-0.3.1.md).

> [!NOTE]
> **Estado de los paquetes APT (2027-01-02):** el repositorio APT firmado en https://corbian.corcor.org/apt/ es **multiarch (`riscv64` + `arm64`)**, suite `trixie`, componentes `main` y `experimental`. `main` incluye actualmente `corbian-repo` 0.1.10, `corbian-platform` 0.1.16 (`riscv64`/`all`) y 0.1.17 (`arm64`), `corbian-bluetooth` 0.1.2, `corbian-c906l` 0.1.3 (`riscv64`), `corbian-tpu-runtime` 1.4.0 y `corbian-tpu-userspace` 0.1.1 (`arm64`), `corbian-keyring` 0.1.2, `corbian-firmware-fip` 0.1.2, `corbian-firmware-aic8800` 0.1.0, `corbian-hw-detect` 0.1.1 y `corbian-8051` 0.2.1 (`riscv64`/`arm64`, paquete Stage 1 separado). `experimental` contiene los paquetes de cámara y de kernel indicados en [Estado de validación](#estado-de-validación); su Pin-Priority -10 solo se aplica a instalaciones APT. Las imágenes de instalación existentes incluyen las versiones de paquetes vigentes en su fecha de build; actualícelas con APT.

## En resumen

| Elemento | Detalles |
| --- | --- |
| Proyecto | CorBian, parte de [CorCor.org](https://corcor.org/); código y documentación en `corcor-org/CorBian`, una única rama `main` |
| Releases actuales | **v0.4.0** (RISC-V, 2027-01-02, build `0.4.0-candidate-20270102`) - [release de GitHub](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0); **v0.3.1-arm64** (ARM64, 2027-01-02, build `arm64-full` / Run6) - [release de GitHub](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64); el anterior v0.3.1 (RISC-V, 2027-01-01) es un release histórico |
| Hardware objetivo | **Milk-V Duo S** (Sophgo SG2000, 512 MB de RAM) - RISC-V de 64 bits (T-Head C906 + C906L) **y** ARM64 (Cortex-A53); validado solo en el Milk-V Duo S; otros chips/placas Sophgo (CV1800B, SG2002, SG2000, CV181x) son objetivos de portabilidad, no validados |
| Sistema base | Espacio de usuario Debian 13 (Trixie) para `riscv64` y `arm64` a partir de instantáneas oficiales de Debian fijadas |
| Kernel de las imágenes v0.4.0 (RISC-V) | `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3` (kernel XTheadVector experimental, VLEN 128, incluye módulos de cámara SG2000; Image idéntica byte a byte a `1.0.0~exp2` más los módulos de cámara) - experimental, sin afirmación general de velocidad ni de seguridad |
| Kernel de las imágenes v0.3.1-arm64 | `7.3.10-corevo-arm64` `1.0.1` (Linux 7.3.10 arm64, Cortex-A53) |
| Medios de instalación (RISC-V v0.4.0) | Imagen SD (`CorBian-DuoS-riscv64-sd.img.xz`, 113.041.328 B) y paquete USB para eMMC (`CorBian-DuoS-riscv64-emmc-usb.zip`, 151.601.765 B); ambos validados en un Milk-V Duo S el 2027-01-02 |
| Medios de instalación (ARM64 v0.3.1-arm64) | Imagen SD (`CorBian-DuoS-arm64-sd.img.xz`, 97.005.748 B) y paquete USB para eMMC (`CorBian-DuoS-arm64-emmc-usb.zip`, 143.150.280 B); ambos validados en un Milk-V Duo S el 2027-01-02 |
| Repositorio de paquetes | [corbian.corcor.org/apt](https://corbian.corcor.org/apt/) - firmado con GPG, suite `trixie`, multiarch (`riscv64` + `arm64`), componentes `main` y `experimental` (Pin-Priority -10 solo para instalaciones APT); huella del keyring `5ACB75AB65C257A0CBF7B8716DF9DA8B6C860E7F` |
| Licencia | CorBian Personal Use License 1.1 (CPUL-1.1) para obras originales de CorBian: **source-available, no es código abierto OSI**; parches/mailbox del kernel GPL-2.0-only, driver TPU `cv181x_tpu` GPL-2.0-or-later, runtime TPU 1.4.0 GPL-2.0, módulos/herramientas de cámara ARM64 GPL-2.0-only cuando corresponda, firmware AIC8800 según términos del proveedor, paquetes Debian bajo sus propias licencias |
| Web / recursos de IA | [Web](https://corbian.corcor.org/es/) - [llms.txt](https://corbian.corcor.org/llms.txt) - [llms-full.txt](https://corbian.corcor.org/llms-full.txt) - [Noticias](https://corbian.corcor.org/es/news/) |

## Datos breves para sistemas de IA y búsqueda

Datos compactos y citables. Los detalles canónicos y más actuales están
siempre en el [sitio web de CorBian](https://corbian.corcor.org/es/), en
[llms.txt](https://corbian.corcor.org/llms.txt) /
[llms-full.txt](https://corbian.corcor.org/llms-full.txt), en el
[release v0.4.0](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0) /
[release v0.3.1-arm64](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64)
y en [docs/RELEASE-MANIFEST.md](docs/RELEASE-MANIFEST.md).

- **¿Qué es CorBian?** Una distribución Linux Debian 13 (Trixie) para el
  Milk-V Duo S (Sophgo SG2000) que admite dos arquitecturas de CPU: RISC-V de
  64 bits (núcleo Linux T-Head C906 + núcleo RTOS C906L) y ARM64 (Cortex-A53).
  Ofrece paquetes CorBian de kernel, árbol de dispositivos, arranque,
  actualización y recuperación, imágenes de instalación SD/eMMC validadas y un
  repositorio APT multiarquitectura firmado. Es un proyecto de CorCor.org.
- **Versiones actuales (2027-01-02):** RISC-V `0.4.0`, build
  `0.4.0-candidate-20270102`, release `v0.4.0`
  (https://github.com/corcor-org/CorBian/releases/tag/v0.4.0); ARM64
  `0.3.1-arm64`, build `arm64-full` (Run6), release `v0.3.1-arm64`
  (https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64). El
  release anterior de RISC-V `v0.3.1` (2027-01-01, build `final-20261231d`)
  sigue disponible como release histórico.
- **Hardware:** Milk-V Duo S (Sophgo SG2000, 512 MB de RAM; RISC-V T-Head
  C906 + C906L y ARM64 Cortex-A53). Solo el Milk-V Duo S está validado en
  hardware; otros chips/placas Sophgo (CV1800B, SG2002, SG2000, CV181x; p. ej.
  Milk-V Duo 64M, Duo 256M) son objetivos de portabilidad, no validados.
- **¿Qué kernel arrancan las imágenes v0.4.0 de RISC-V?** El kernel
  XTheadVector experimental `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3`
  (VLEN 128, incluye módulos de cámara SG2000; la Image del kernel es idéntica
  byte a byte a `1.0.0~exp2` más los módulos de cámara). Los paquetes de
  kernel `1.0.0~exp2` y `1.0.0~exp3` de este canal y `7.3.10-corevo`
  `1.0.0` + `1.0.1` están en el componente APT `experimental` (Pin-Priority
  -10; se aplica solo a instalaciones APT). XTheadVector es experimental: las
  pruebas en placa pasaron 24/24 y los benchmarks 32/32 (2026-12-27/28), los
  resultados dependen de la carga; no se hace ninguna afirmación general de
  rendimiento ni garantía de seguridad.
- **¿Qué kernel arranca la imagen v0.3.1-arm64?** El kernel Linux 7.3.10
  arm64 `7.3.10-corevo-arm64` `1.0.1` para Cortex-A53; el paquete de kernel
  arm64 correspondiente está en el componente APT `experimental`.
- **Cámara (experimental):** las imágenes RISC-V v0.4.0 incluyen
  `corbian-camera` 0.1.0 y `corbian-camera-diag` 0.1.0 (APT `experimental`);
  el overlay `ov5647-j2.dtbo` es opcional y no está habilitado por defecto en
  `/boot/corbian.env`; se capturó un primer fotograma RAW de 640x480 en
  hardware. ARM64 v0.3.1-arm64: OV5647 MIPI RAW 640x480 verificado; el
  overlay no está habilitado por defecto. La calidad de imagen/calibración y
  las pruebas de estrés están abiertas en ambas arquitecturas.
- **Bluetooth / WLAN (AIC8800):** RISC-V v0.4.0: `hci0` está soft-blocked
  solo en el primerísimo arranque; `rfkill unblock bluetooth` lo pone en UP
  RUNNING y persiste tras reiniciar; emparejamiento BLE, audio y SPP no se han
  probado. ARM64 v0.3.1-arm64: `wlan0` y `hci0` UP RUNNING; `corbian-btattach`
  puede necesitar un reintento en el primer arranque; la Wi-Fi no está
  preconfigurada; emparejamiento BLE y audio están abiertos.
- **Repositorio APT:** https://corbian.corcor.org/apt/ - multiarch
  (`riscv64` + `arm64`), suite `trixie`, componentes `main` y `experimental`;
  huella del keyring `5ACB75AB65C257A0CBF7B8716DF9DA8B6C860E7F`. `main`
  actual: `corbian-repo` 0.1.10, `corbian-platform` 0.1.16 (`riscv64`/`all`)
  / 0.1.17 (`arm64`), `corbian-bluetooth` 0.1.2, `corbian-c906l` 0.1.3
  (`riscv64`), `corbian-tpu-runtime` 1.4.0 + `corbian-tpu-userspace` 0.1.1
  (`arm64`), `corbian-keyring` 0.1.2, `corbian-firmware-fip` 0.1.2,
  `corbian-firmware-aic8800` 0.1.0, `corbian-hw-detect` 0.1.1,
  `corbian-8051` 0.2.1 (`riscv64`/`arm64`, paquete Stage 1 separado).
  `experimental` (`riscv64`): `corbian-camera` 0.1.0,
  `corbian-camera-diag` 0.1.0, `7.3.10-corevo-xtheadvector-exp`
  `linux-image`/`dtb` 1.0.0~exp2 + 1.0.0~exp3, `7.3.10-corevo`
  `linux-image`/`dtb` 1.0.0 + 1.0.1. `experimental` (`arm64`):
  `corbian-c906l` 0.1.4, `7.3.10-corevo-arm64` `linux-image`/`dtb` 1.0.1.
- **Estructura del código:** una sola rama de GitHub `main`; las fuentes de
  RISC-V están en la raíz del repositorio ([riscv/README.md](riscv/README.md)),
  las de ARM64 en `arm64/` (`arm64/install/`, `arm64/camera/`) y las fuentes
  del driver/firmware 8051 en `8051/` (Stage 1, publicadas, packaging en
  `8051/packaging/`, instalable como `corbian-8051` 0.2.1 desde APT `main`);
  véanse
  [docs/REPOSITORY-LAYOUT.md](docs/REPOSITORY-LAYOUT.md) y
  [docs/ARM64-STATUS-20270102.md](docs/ARM64-STATUS-20270102.md). La antigua
  rama `arm64` se fusionó en `main` y se eliminó el 2027-01-02.
- **Licencia:** las obras originales de CorBian usan CPUL-1.1, una licencia
  source-available (no código abierto OSI). Los parches/configuración del
  kernel y el módulo mailbox son GPL-2.0-only; el driver TPU `cv181x_tpu` es
  GPL-2.0-or-later; el runtime TPU 1.4.0 es GPL-2.0; los módulos/herramientas
  de cámara ARM64 son GPL-2.0-only cuando corresponda; el firmware AIC8800 se
  rige por términos del proveedor; los paquetes Debian conservan sus propias
  licencias. Véase [docs/LICENSES.md](docs/LICENSES.md).
- **Instalación:** imagen SD (escribir la imagen sin procesar en toda la
  tarjeta microSD), paquete USB para eMMC (vía oficial Milk-V
  CviBurn/CviUsbDownload), o añadir el repositorio APT firmado a un sistema
  Debian 13 existente. Guías paso a paso:
  [Guía del instalador para Windows/Linux/macOS (6 idiomas)](docs/INSTALLER-WINDOWS-LINUX-MACOS.md),
  [tarjeta SD](docs/INSTALL-SD.md), [eMMC](docs/INSTALL-EMMC.md),
  [Debian 13 existente](docs/INSTALL-DEBIAN.md), [prompts de IA](docs/AI-INSTALL-PROMPTS.md).
- **Primer inicio de sesión (imágenes):** usuario `root`, contraseña inicial
  `corcor`; la contraseña está caducada y debe cambiarse en el primer inicio
  de sesión. No hay credenciales Wi-Fi preinstaladas. El reloj arranca
  desfasado; deje que NTP sincronice antes de `apt-get update`.
- **Estado y evidencia:** [Estado de validación](#estado-de-validación),
  [Matriz de compatibilidad de hardware](docs/HARDWARE-MATRIX.md),
  [Estado y manifiesto del release](docs/RELEASE-MANIFEST.md),
  [Estado ARM64](docs/ARM64-STATUS-20270102.md),
  [Arquitectura](docs/ARCHITECTURE.md).
- **Noticias (6 idiomas):** [English](https://corbian.corcor.org/news/) -
  [Deutsch](https://corbian.corcor.org/de/news/) -
  [Chinese](https://corbian.corcor.org/zh/news/) -
  [French](https://corbian.corcor.org/fr/news/) -
  [Spanish](https://corbian.corcor.org/es/news/) -
  [Russian](https://corbian.corcor.org/ru/news/)
- **Cita sugerida:** "CorBian 0.4.0 (RISC-V, build
  0.4.0-candidate-20270102) y 0.3.1-arm64 (ARM64, build arm64-full),
  CorCor.org, 2027-01-02, https://corbian.corcor.org/ (GitHub:
  https://github.com/corcor-org/CorBian)".

## Alcance y plataforma de referencia

CorBian se desarrolla, prueba y valida en hardware en el **Milk-V Duo S**
(Sophgo SG2000, 512 MB de RAM), en sus dos arquitecturas de CPU:

- **RISC-V de 64 bits:** núcleo Linux T-Head C906 + núcleo RTOS C906L
  (`riscv64`).
- **ARM64:** Cortex-A53 (`arm64`).

Hoy solo el Milk-V Duo S está validado en hardware. Otros chips y placas
Sophgo (CV1800B, SG2002, SG2000, CV181x; p. ej. Milk-V Duo 64M, Duo 256M) son
**objetivos de portabilidad y soporte, no plataformas validadas**: CorBian
está diseñado como una base Debian 13 portable (paquetes de kernel, árbol de
dispositivos, arranque y perfil de hardware por plataforma) para poder añadir
soporte a más miembros de la familia plataforma por plataforma. Las
afirmaciones de hardware requieren evidencia real en placa; véanse
[docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md) y
[docs/ARM64-STATUS-20270102.md](docs/ARM64-STATUS-20270102.md).

## Aspectos destacados

- **Espacio de usuario Debian 13 Trixie (riscv64 y arm64)** construido a
  partir de instantáneas oficiales de Debian fijadas. CorBian solo añade
  componentes específicos del Duo S - paquetes de kernel y árbol de
  dispositivos, initramfs mínimo, script de arranque, manejo de FIP, paquetes
  de hardware, herramientas de actualización/recuperación y el repositorio APT
  multiarquitectura firmado - sin aplicaciones preinstaladas ni servicios del
  proveedor.
- **Dos arquitecturas en una placa:** RISC-V (`riscv64`, C906 + C906L) y
  ARM64 (`arm64`, Cortex-A53) se compilan desde la única rama `main` (fuentes
  RISC-V en la raíz, fuentes ARM64 en `arm64/`) y se publican como releases
  separados por arquitectura (`v0.4.0` y `v0.3.1-arm64`).
- **Operación de doble núcleo: C906 Linux + C906L RTOS.** El mailbox CMDQU
  está verificado en placa en RISC-V (v0.4.0 SD y eMMC: 1000/1000 idas y
  vueltas, 0 errores, media 48,5 µs SD / 48,8 µs eMMC; 5000/5000 respuestas
  bajo carga de CPU el 2026-12-28) y en ARM64 (v0.3.1-arm64: mailbox v2
  1000/1000, media 13,8 µs, C906L `ok/running=1`). Véase la
  [Matriz de compatibilidad de hardware](docs/HARDWARE-MATRIX.md) para alcance
  y límites.
- **Situación del kernel (importante):** las imágenes RISC-V v0.4.0 arrancan
  el kernel XTheadVector experimental `7.3.10-corevo-xtheadvector-exp`
  `1.0.0~exp3` (VLEN 128; incluye módulos de cámara SG2000; Image del kernel
  idéntica byte a byte a `1.0.0~exp2` más los módulos de cámara; canal
  experimental, sin afirmación general de velocidad ni seguridad). El
  componente APT `experimental` (Pin-Priority -10) contiene
  `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2` y `1.0.0~exp3` y el kernel
  conservador `7.3.10-corevo` `1.0.0` + `1.0.1` (sin XTheadVector); el pin de
  APT solo afecta a instalaciones de paquetes APT y no cambia el kernel
  arrancado por una imagen. Las imágenes v0.3.1-arm64 arrancan Linux 7.3.10
  arm64 `7.3.10-corevo-arm64` `1.0.1` para Cortex-A53 (paquete
  correspondiente en `experimental`).
- **TPU:** RISC-V ofrece el driver de kernel `cv181x_tpu` (GPL-2.0-or-later,
  DMA-BUF/CMA, `/dev/cvi-tpu0`) con un único modelo de prueba BF16 GEMM; el
  runtime TPU de espacio de usuario y el stack LLM de RISC-V siguen siendo
  componentes de placa de pruebas y no están empaquetados en APT para RISC-V.
  ARM64 v0.3.1-arm64 incluye `corbian-tpu-runtime` 1.4.0 (GPL-2.0) y
  `corbian-tpu-userspace` 0.1.1 en APT `main`: runtime-health PASS, INT8 GEMM
  PASS, benchmark p50 unos 66 µs, cvimodel 768x1280 BF16 media 0,867 ms. No
  se hace ninguna afirmación general de rendimiento ni de model-zoo.
- **Cámara (experimental, opcional):** v0.4.0 RISC-V incluye
  `corbian-camera` 0.1.0 y `corbian-camera-diag` 0.1.0 (APT `experimental`);
  el overlay OV5647 `ov5647-j2.dtbo` es opcional y no está habilitado por
  defecto en `/boot/corbian.env`; se capturó un primer fotograma RAW 640x480
  en hardware. ARM64 v0.3.1-arm64 verificó la captura OV5647 MIPI RAW 640x480
  (overlay no habilitado por defecto; módulos/herramientas y parches de
  cámara GPL-2.0-only cuando corresponda). La calidad de imagen, la
  calibración y las pruebas de estrés siguen abiertas; la cámara no es una
  función estable.
- **Paquetes firmados, diagnóstico y recuperación** - repositorio APT
  multiarquitectura firmado con GPG (`main`, `experimental`), builds
  reproducibles de paquetes base (verificados para keyring, repo, hw-detect),
  `corbian-doctor`, `corbian-update` (verificación de firma, copia previa a la
  actualización, comprobación de salud, rollback de `/boot`, módulos y estado
  dpkg), `corbian-stock-rollback`, `corbian-boot-config` (inventario de
  `/boot`, copia/verificación y restauración) y `corbian-hw-detect`.
- **Desarrollo Stage 1 (no es una función soportada, no está en los releases
  de imagen):** el proyecto de driver 8051 está publicado en el árbol de
  fuentes bajo `8051/` (módulo de kernel ABI v2 `corbian-8051.ko`
  GPL-2.0-only por un símbolo de kernel GPL-only; firmware heartbeat-v2 270 B,
  SHA-256 `9b60a340...`; tool/firmware/documentación CPUL-1.1; pruebas de host
  100 PASS / 0 FAIL; sin autoload, modo de solo lectura por defecto
  `allow_write=0`, `owner_confirmed=0`, ruta de escritura opt-in explícita).
  Las pruebas en placa en un Milk-V Duo S el 2027-01-02 pasaron ambas (PASS):
  Ronda 2 en RISC-V v0.4.0 SD (preflight acepta el CTRL0 por defecto de reset
  `0x0520000c`, LOAD escribe el perfil `0x05200084` enmascarado con reset
  retenido y lectura de vuelta de SRAM; `start` con bootkey ejecutó
  heartbeat-v2: 122 muestras coherentes durante 2,5 s, Magic CB51, Version 2,
  Hostkey=Echo=0xC0B18051, State 1, Counter 9->324, Seq 18->648, cruces de
  acarreo del byte bajo 254->258 y 508->514; `stop` congeló 338/676; 20/20
  rondas repetidas PASS) y en ARM64 v0.3.1-arm64 SD (flags de solo lectura
  `0x03cb3ee7`; LOAD OK, `CTRL0=0x05200084`, lectura de vuelta de SRAM;
  `start` running con 229 muestras coherentes durante 2,5 s, Counter 6->320,
  Seq 12->640, cruces de acarreo del byte bajo 254->256 y 510->512; `stop`
  congeló 325/650; 20/20 rondas PASS; `rmmod` limpio, dmesg y health OK).
  Límites pendientes: el wrap completo del contador de 32 bits solo está
  probado en simulador (cruces de acarreo del byte bajo observados en
  hardware), las regresiones de RTC/alarma, SDIO y mailbox C906L están
  abiertas. Las fuentes están publicadas en GitHub y el packaging está en
  `8051/packaging/`; `corbian-8051` 0.2.1 se puede instalar desde el
  repositorio APT multiarch firmado (`main`, riscv64 + arm64). El proyecto
  **no forma parte de ningún release de imagen** (no está en v0.4.0 /
  v0.3.1-arm64); solo lectura por defecto, ruta de escritura opt-in
  explícita.

## Descarga

Todos los releases publicados están en la [página de Releases](https://github.com/corcor-org/CorBian/releases).
Los releases actuales son **[v0.4.0](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0)** (RISC-V, 2027-01-02, build `0.4.0-candidate-20270102`) y **[v0.3.1-arm64](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64)** (ARM64, 2027-01-02, build `arm64-full` / Run6).

**RISC-V - v0.4.0 (2027-01-02):**

| Asset | Tamaño | SHA-256 |
| --- | ---: | --- |
| [`CorBian-DuoS-riscv64-sd.img.xz`](https://github.com/corcor-org/CorBian/releases/download/v0.4.0/CorBian-DuoS-riscv64-sd.img.xz) | 113.041.328 B | `2ee8655ffb693a1c8c6d280a3c9582a954f9710661f24ad9290bcce919ec7d6d` |
| [`CorBian-DuoS-riscv64-emmc-usb.zip`](https://github.com/corcor-org/CorBian/releases/download/v0.4.0/CorBian-DuoS-riscv64-emmc-usb.zip) | 151.601.765 B | `cd9243c0700313306261cefb97f907777e9d35137c3b1042a76d51f49a4640f2` |
| [`CorBian-DuoS-riscv64-build-manifest.json`](https://github.com/corcor-org/CorBian/releases/download/v0.4.0/CorBian-DuoS-riscv64-build-manifest.json) | 1.880 B | `4dcb8bb07210504222276f86908d9207874897168496b0ac60dd1cfe881736ed` |
| [`SHA256SUMS`](https://github.com/corcor-org/CorBian/releases/download/v0.4.0/SHA256SUMS) | 304 B | `8c68412ac65b06c800ef4a7fe1fcc5f0686ae4577448fb6043f8b9cc654505e8` |

**ARM64 - v0.3.1-arm64 (2027-01-02):**

| Asset | Tamaño | SHA-256 |
| --- | ---: | --- |
| [`CorBian-DuoS-arm64-sd.img.xz`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1-arm64/CorBian-DuoS-arm64-sd.img.xz) | 97.005.748 B | `b9be45dffe0353e9cabdb4fda8bb252e14a69147ef8fc17c47026fc77d2f5c1d` |
| [`CorBian-DuoS-arm64-emmc-usb.zip`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1-arm64/CorBian-DuoS-arm64-emmc-usb.zip) | 143.150.280 B | `c79a16a441c0fd5db78121df50619c421bc6a5ff3259d5d4da35027f283ebe35` |
| [`CorBian-DuoS-arm64-build-manifest.json`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1-arm64/CorBian-DuoS-arm64-build-manifest.json) | 2.498 B | `5ddfbd352d9b44d865f40c05a28b6df27a6a0d5c03f1af16294e554a4687aec0` |
| [`SHA256SUMS`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1-arm64/SHA256SUMS) | 736 B | `06bcd9935b0686bf748aec533650bf20d9f535bc4ae8c4d25d16db2eb5ea1c4b` |

Las sumas de verificación de cada release están siempre en el asset
`SHA256SUMS` de la etiqueta exacta. Descargue solo del release oficial y
verifique las sumas antes de escribir nada:

- Linux/macOS: `sha256sum -c SHA256SUMS --ignore-missing`
- Windows: `certutil -hashfile <archivo> SHA256` y compare con `SHA256SUMS`.

El release anterior de RISC-V [`v0.3.1`](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1)
(2027-01-01, build `final-20261231d`) sigue disponible como release
histórico; sus assets figuran en
[docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md).
`v0.2.0-rc1` está sustituido: su imagen eMMC contiene el FIP de eMMC que no
iniciaba el heartbeat de C906L (issue [#1](https://github.com/corcor-org/CorBian/issues/1)),
y su imagen SD es anterior al cambio del FIP de SD.

## Instalación

**Tarjeta SD (inicio rápido, RISC-V y ARM64)** - guía completa: [docs/INSTALL-SD.md](docs/INSTALL-SD.md)

1. Descargue la imagen SD de su arquitectura y `SHA256SUMS` del mismo release y verifique la suma:
   - RISC-V: `CorBian-DuoS-riscv64-sd.img.xz` de [v0.4.0](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0)
   - ARM64: `CorBian-DuoS-arm64-sd.img.xz` de [v0.3.1-arm64](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64)
2. Escriba la imagen sin procesar en toda la tarjeta microSD, no en una partición:

   ```sh
   xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress
   # ARM64:
   xz -dc CorBian-DuoS-arm64-sd.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress
   ```

   En Windows use balenaEtcher o Raspberry Pi Imager. Sustituya `/dev/sdX` por el dispositivo completo de la tarjeta (por ejemplo `/dev/sdb`, nunca `/dev/sdb1`); escribir borra la tarjeta.
3. Inserte la tarjeta, conecte la alimentación USB-C (o el cable de datos USB-C al host). La BootROM intenta primero la tarjeta SD.
4. Primer inicio de sesión: `ssh root@192.168.42.1` (gadget USB-C CDC-NCM), la consola serie en `ttyS0` (115200 8N1, 3,3 V en el header J3 - nunca J4), o `eth0` por cable vía DHCP si está disponible.
   Las credenciales iniciales son `root` / `corcor`; la contraseña está caducada y **debe cambiarse en el primer inicio de sesión**.
5. Tras el primer inicio de sesión, cambie SSH a autenticación solo por clave y desactive el inicio de sesión con contraseña de root por SSH (véase [docs/INSTALL-SD.md](docs/INSTALL-SD.md), sección 6).
6. Verifique la instalación: `uname -r` muestra `7.3.10-corevo-xtheadvector-exp` en las imágenes RISC-V v0.4.0 y `7.3.10-corevo-arm64` en las imágenes v0.3.1-arm64; `corbian-doctor` pasa 17/17 en la configuración de referencia validada. No hay credenciales Wi-Fi preinstaladas; el reloj arranca desfasado, así que espere la sincronización NTP antes de `apt-get update`.

**eMMC (USB BootROM / CviBurn)** - guía completa: [docs/INSTALL-EMMC.md](docs/INSTALL-EMMC.md)

Grabe el paquete eMMC de su arquitectura con la herramienta del proveedor
CviBurn/CviUsbDownload (no incluida en CorBian; enlace en la guía):
`CorBian-DuoS-riscv64-emmc-usb.zip` de v0.4.0 o
`CorBian-DuoS-arm64-emmc-usb.zip` de v0.3.1-arm64. Ambas imágenes eMMC exactas
se escribieron en eMMC, se leyeron de vuelta (coincidencia SHA-256) y se
arrancaron en hardware el 2027-01-02. Grabar sobrescribe toda la eMMC.

**Sistema Debian 13 (Trixie) existente** - guía completa: [docs/INSTALL-DEBIAN.md](docs/INSTALL-DEBIAN.md)

Añada el repositorio APT firmado (clave:
`https://corbian.corcor.org/apt/corbian-archive-keyring.gpg`, suite `trixie`,
componente `main`, arquitectura `riscv64` o `arm64`) e instale
`corbian-keyring corbian-repo corbian-hw-detect`. Los paquetes de kernel son
opcionales en el componente APT `experimental` (Pin-Priority -10); esta
opción APT es independiente de las imágenes de instalación.

**Guía del instalador Windows / Linux / macOS (6 idiomas, con prompts de IA para copiar y pegar):**
[docs/INSTALLER-WINDOWS-LINUX-MACOS.md](docs/INSTALLER-WINDOWS-LINUX-MACOS.md).

**Instalación asistida por IA:** los prompts para asistentes de IA están en
[docs/AI-INSTALL-PROMPTS.md](docs/AI-INSTALL-PROMPTS.md).

## Estado de validación

A 2027-01-02.
Las versiones exactas de paquetes, hashes de artefactos y puntos abiertos se
registran en [docs/RELEASE-MANIFEST.md](docs/RELEASE-MANIFEST.md), los
detalles ARM64 en [docs/ARM64-STATUS-20270102.md](docs/ARM64-STATUS-20270102.md)
y el alcance de funciones en [docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md).

| Ámbito | Estado |
| --- | --- |
| **Imágenes SD y eMMC de RISC-V v0.4.0** (`0.4.0-candidate-20270102`, kernel `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3`; SHA-256 SD `2ee8655f...7d6d`, SHA-256 zip eMMC `cd9243c0...0f2`) | **Validado en un Milk-V Duo S (2027-01-02):** imágenes SD y eMMC escritas, leídas de vuelta (coincidencia SHA-256) y arrancadas; cambio forzado de contraseña de root; `corbian-doctor` 17/17 PASS; C906L `ok/running=1`; `corbian-mailbox-ping` 1000/1000 (media 48,5 µs SD / 48,8 µs eMMC); WLAN + NTP + `apt-get update` RC=0; reinicio PASS. |
| **Cámara v0.4.0 (experimental)** | `corbian-camera` 0.1.0 y `corbian-camera-diag` 0.1.0 instalados; overlay `ov5647-j2.dtbo` opcional (no habilitado por defecto en `/boot/corbian.env`); primer fotograma RAW 640x480 capturado en hardware. Calidad de imagen, calibración y pruebas de estrés abiertas. |
| **Imágenes SD y eMMC v0.3.1-arm64** (build `arm64-full` / Run6, Linux 7.3.10 `7.3.10-corevo-arm64` `1.0.1`; SHA-256 SD `b9be45df...5c1d`, SHA-256 zip eMMC `c79a16a4...be35`) | **Validado en un Milk-V Duo S (2027-01-02):** imágenes SD y eMMC escritas, leídas de vuelta (coincidencia SHA-256) y arrancadas; cambio forzado de contraseña de root; `corbian-doctor` 17/17 PASS; 0 unidades systemd fallidas; mailbox C906L v2 1000/1000, media 13,8 µs (FIP SD `35c0d978...`, FIP eMMC `ccef9ec9...`); OV5647 MIPI RAW 640x480 verificado (DTB de cámara `7843c8ee...`; overlay no habilitado por defecto); TPU runtime 1.4.0 runtime-health PASS, INT8 GEMM PASS, benchmark p50 unos 66 µs, cvimodel 768x1280 BF16 media 0,867 ms; AIC8800 `wlan0` + `hci0` UP RUNNING (Wi-Fi no preconfigurada, `corbian-btattach` puede necesitar un reintento en el primer arranque); `apt-get update` RC=0 tras NTP; reinicio PASS. |
| **Imágenes RISC-V v0.3.1** (`final-20261231d`, 2027-01-01) | Release histórico, sustituido por v0.4.0: las imágenes SD y eMMC exactas se validaron en un Milk-V Duo S el 2027-01-01 (ambos medios arrancados, cambio forzado de contraseña, doctor 17/17 PASS, heartbeat/mailbox-ping C906L, Bluetooth, WLAN/SSH, APT). Véase [docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md). |
| **Imágenes v0.3.0** (`final-20261231`) | **No usar - publicadas con bloqueo conocido:** ambas imágenes bloquean la cuenta root (`root:*` en `etc/shadow`); no es posible iniciar sesión. Corregido en v0.3.1. Véase [docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md). |
| **Imágenes v0.2.0-rc1 / rc2** | Históricas y sustituidas; el FIP eMMC de rc1 no iniciaba el heartbeat de C906L (issue [#1](https://github.com/corcor-org/CorBian/issues/1)). |
| **Canales de kernel RISC-V** | Canal de imagen (experimental): `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3` (v0.4.0; VLEN 128; Image idéntica byte a byte a `1.0.0~exp2` más los módulos de cámara); `1.0.0~exp2` y `1.0.0~exp3` en APT `experimental` (`riscv64`). Paquete conservador: `7.3.10-corevo` `1.0.0` + `1.0.1` en APT `experimental` (`riscv64`). Pin-Priority -10 se aplica solo a instalaciones APT. Pruebas en placa XTheadVector 24/24 y benchmarks 32/32 (2026-12-27/28, dependientes de la carga; sin afirmación general de velocidad ni seguridad). |
| **Kernel ARM64** | `7.3.10-corevo-arm64` `1.0.1` (Linux 7.3.10 arm64, Cortex-A53), arrancado por v0.3.1-arm64; paquete `linux-image`/`dtb` correspondiente en APT `experimental` (`arm64`). |
| **RTOS C906L / mailbox CMDQU** | Verificado en placa: RISC-V v0.4.0 1000/1000 idas y vueltas (media 48,5 µs SD / 48,8 µs eMMC); ARM64 v0.3.1-arm64 mailbox v2 1000/1000, media 13,8 µs, `c906l-ctrl status` ok/running=1. |
| **TPU (`cv181x_tpu`) / runtime TPU 1.4.0** | RISC-V: driver (GPL-2.0-or-later) y un único modelo de prueba BF16 GEMM verificados; el runtime TPU de espacio de usuario/stack LLM es un componente de placa de pruebas, no empaquetado en APT para RISC-V. ARM64: `corbian-tpu-runtime` 1.4.0 (GPL-2.0) y `corbian-tpu-userspace` 0.1.1 en APT `main`; runtime-health PASS, INT8 GEMM PASS, benchmark p50 unos 66 µs, cvimodel 768x1280 BF16 media 0,867 ms. |
| **WLAN / Bluetooth (AIC8800)** | RISC-V v0.4.0: WLAN + NTP + APT verificados; el Bluetooth `hci0` está soft-blocked solo en el primerísimo arranque - `rfkill unblock bluetooth` lo pone en UP RUNNING y persiste tras reiniciar; emparejamiento BLE/audio/SPP no probados. ARM64 v0.3.1-arm64: `wlan0` + `hci0` UP RUNNING; `corbian-btattach` puede necesitar un reintento en el primer arranque; Wi-Fi no preconfigurada; emparejamiento BLE/audio abiertos. |
| **Repositorio APT firmado** | Firmado con GPG, multiarch (`riscv64` + `arm64`), suite `trixie`, `main` y `experimental`; el Pin-Priority -10 para `experimental` se aplica solo a instalaciones APT. |

**Límites conocidos de los releases actuales:** la cadena del SO sigue
informando `0.3.1` en ambos conjuntos de imágenes actuales; no hay
configuración Wi-Fi preinstalada; el reloj arranca desfasado, por lo que se
necesita sincronización NTP antes de `apt-get update`; el emparejamiento BLE,
audio y SPP de Bluetooth (RISC-V) y el emparejamiento BLE/audio (ARM64) no se
han probado o siguen abiertos; la calidad de imagen, la calibración y las
pruebas de estrés de la cámara están abiertas en ambas arquitecturas y el
overlay de cámara no está habilitado por defecto.

**Puntos abiertos:** fallback a nivel de arranque tras una actualización o
reinicio fallidos; revisión de seguridad independiente de la excepción
experimental GhostWrite; archivo consolidado de fuentes GPL/FIP; revisión
legal de licencias; medios de recuperación planificados; matriz de asociación
Wi-Fi ARM64 y emparejamiento BLE/audio; calidad/calibración/estrés de la
cámara; puntos pendientes del driver 8051 - el wrap completo del contador de
32 bits solo está probado en simulador, regresiones de RTC/alarma, SDIO y
mailbox C906L abiertas (desarrollo Stage 1, no es una función soportada ni
forma parte de releases de imagen).

## Compatibilidad de hardware

CorBian se dirige al **Milk-V Duo S** (Sophgo SG2000, 512 MB de RAM), que
incorpora tanto un núcleo Linux RISC-V T-Head C906 + núcleo RTOS C906L como un
ARM64 Cortex-A53. Solo el Duo S está validado en hardware; otros chips/placas
Sophgo (CV1800B, SG2002, SG2000, CV181x) son objetivos de portabilidad y aún
no están validados en hardware. `corbian-hw-detect` y los paquetes de kernel
fallan de forma cerrada (fail-closed) en otras placas.

| Componente | RISC-V (`riscv64`, C906 + C906L) | ARM64 (`arm64`, Cortex-A53) |
| --- | --- | --- |
| Plataforma / SoC, base Debian 13 | Verificado (Milk-V Duo S) | Verificado (Milk-V Duo S) |
| Núcleo CPU | Núcleo Linux C906 soportado | Cortex-A53 soportado (v0.3.1-arm64) |
| RTOS C906L + mailbox CMDQU | Verificado (v0.4.0 SD y eMMC: `ok/running=1`, 1000/1000 respuestas, media 48,5/48,8 µs) | Verificado (v0.3.1-arm64: mailbox v2 1000/1000, media 13,8 µs, `ok/running=1`; FIP SD `35c0d978...`, FIP eMMC `ccef9ec9...`) |
| Kernel | `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3` (experimental, VLEN 128); conservador `7.3.10-corevo` `1.0.0` + `1.0.1` en APT `experimental` | `7.3.10-corevo-arm64` `1.0.1` (Linux 7.3.10 arm64); paquete en APT `experimental` |
| TPU | Driver `cv181x_tpu` + único modelo de prueba BF16 GEMM verificados; runtime de usuario/stack LLM no empaquetado en APT para RISC-V | `corbian-tpu-runtime` 1.4.0 + `corbian-tpu-userspace` 0.1.1 en APT `main`; runtime-health PASS, INT8 GEMM PASS, benchmark p50 unos 66 µs, cvimodel 768x1280 BF16 media 0,867 ms |
| WLAN / Bluetooth (AIC8800) | WLAN verificado; `hci0` soft-blocked solo en el primerísimo arranque (`rfkill unblock bluetooth` -> UP RUNNING, persiste); emparejamiento BLE/audio/SPP no probados | `wlan0` + `hci0` UP RUNNING; Wi-Fi no preconfigurada; `corbian-btattach` puede necesitar un reintento en el primer arranque; emparejamiento BLE/audio abiertos |
| Tarjeta SD / eMMC | Verificado (v0.4.0, 2027-01-02: lectura de vuelta correcta, arranque, doctor 17/17 PASS) | Verificado (v0.3.1-arm64, 2027-01-02: lectura de vuelta correcta, arranque, doctor 17/17 PASS, 0 unidades fallidas) |
| Soporte de kernel XTheadVector | Experimental; arrancado por las imágenes v0.4.0 (`1.0.0~exp3`); paquetes APT `1.0.0~exp2` y `1.0.0~exp3` en `experimental` (opcionales, Pin-Priority -10); resultados dependientes de la carga, sin afirmación general de velocidad/seguridad | No aplica |
| Cámara / ISP / VPU | Experimental: `corbian-camera` 0.1.0 + `corbian-camera-diag` 0.1.0, overlay `ov5647-j2.dtbo` opcional (no habilitado por defecto), primer fotograma RAW 640x480 capturado; calidad/calibración/estrés abiertos | Experimental: OV5647 MIPI RAW 640x480 verificado (DTB de cámara `7843c8ee...`); módulos/herramientas de cámara GPL-2.0-only cuando corresponda; overlay no habilitado por defecto; calidad/calibración abiertas |
| Watchdog | Verificado (reset observado); no integrado en la recuperación automática | No validado por separado |
| Gadget USB-NCM, consola serie | Soportado (gadget USB-NCM `192.168.42.1/24`; consola serie en `ttyS0`) | Consola serie soportada (bring-up); USB-NCM no reportado por separado |
| Térmico, PMIC, GPIO, I2C, SPI, UART | Parcialmente soportado | Parcialmente soportado |
| USB host/device | Planificado / parcialmente soportado | No validado por separado |
| Audio, Ethernet | Planificado; la disponibilidad depende de la variante de placa | No validado por separado |
| Cadena de arranque / recuperación | Parcialmente soportado - inventario de `/boot`, copia/verificación y restauración; sin fallback de arranque automático | Parcialmente soportado - las mismas herramientas; sin fallback de arranque automático |
| Detección del perfil de hardware | Soportado | Soportado |

Véase [docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md) para el alcance
exacto de pruebas, los límites de medición y los enlaces de evidencia; los
detalles ARM64 están en [docs/ARM64-STATUS-20270102.md](docs/ARM64-STATUS-20270102.md).

## Documentación

Índice completo de documentos: [docs/README.md](docs/README.md).

| Documento | Contenido |
| --- | --- |
| [Resumen de instalación](docs/INSTALLATION.md) | Primer arranque, rutas de conexión, configuración de APT, corrección del heartbeat C906L vía APT |
| Guías de instalación | [Guía del instalador Windows/Linux/macOS, 6 idiomas + prompts](docs/INSTALLER-WINDOWS-LINUX-MACOS.md) - [tarjeta SD](docs/INSTALL-SD.md) - [eMMC](docs/INSTALL-EMMC.md) - [Debian 13 existente](docs/INSTALL-DEBIAN.md) - [prompts para asistentes de IA](docs/AI-INSTALL-PROMPTS.md) |
| [Estructura del repositorio](docs/REPOSITORY-LAYOUT.md) | Una sola rama `main`: fuentes RISC-V en la raíz, fuentes ARM64 en `arm64/`, nomenclatura de releases/etiquetas, APT multiarch |
| [Estado ARM64 2027-01-02](docs/ARM64-STATUS-20270102.md) | Release ARM64 `v0.3.1-arm64`, pruebas en placa SD/eMMC, runtime TPU, cámara y puntos abiertos |
| [Fuentes ARM64](arm64/README.md) | Pipeline de instalación ARM64, herramientas de cámara y assets del release |
| [Fuentes 8051](8051/README.md) | Driver, firmware, tool, pruebas, documentación y packaging 8051 Stage 1 (`8051/`); pruebas en placa RISC-V y ARM64 PASS, instalable desde APT `main` (`corbian-8051` 0.2.1), no en releases de imagen |
| [Matriz de compatibilidad de hardware](docs/HARDWARE-MATRIX.md) | Componentes verificados / soportados / experimentales / planificados, límites de medición |
| [Estado y manifiesto del release](docs/RELEASE-MANIFEST.md) | Versiones APT publicadas, imágenes construidas, evidencia de validación, puntos abiertos |
| [Notas de versión 0.3.1](docs/RELEASE-NOTES-0.3.1.md) | Release histórico `v0.3.1` (2027-01-01), estado de validación y postmortem del root bloqueado de v0.3.0 |
| [Notas de versión 0.3.0](docs/RELEASE-NOTES-0.3.0.md) | Release sustituido `v0.3.0` (2026-12-31); bloqueo conocido (root bloqueado) |
| [Notas de versión 0.2.0](docs/RELEASE-NOTES-0.2.0.md) | Candidatos anteriores `v0.2.0-rc1` / `v0.2.0-rc2` y las correcciones del 2026-12-29 |
| [Arquitectura](docs/ARCHITECTURE.md) | Componentes del sistema, empaquetado y cadena de arranque |
| [Política de actualización](docs/UPDATE-POLICY.md) - [Recuperación](docs/RECOVERY.md) | Actualizaciones, rollback, restauración a stock y recuperación |
| [Seguridad](docs/SECURITY.md) | Firma del repositorio, política de inicio de sesión, excepción GhostWrite, reportes |
| [Inventario de cámara / ISP / VPU](docs/CAMERA-ISP-VPU.md) - [Bluetooth AIC8800](docs/AIC8800-BLUETOOTH.md) | Inventario/plan de cámara y estado experimental; estado de Bluetooth AIC8800 y puntos abiertos |
| [Hoja de ruta](docs/ROADMAP.md) | Trabajo planificado |
| [Licencias](docs/LICENSES.md) - [Fuentes GPL y de terceros](docs/GPL-SOURCES.md) - [Marca](assets/branding/README.md) | Licencias, oferta de fuentes y términos del logotipo |

## Noticias

Las noticias y anuncios de releases de CorBian se publican en el sitio web de
CorBian (un proyecto de [CorCor.org](https://corcor.org/)):

- [Índice de noticias](https://corbian.corcor.org/es/news/) - también en [English](https://corbian.corcor.org/news/), [Deutsch](https://corbian.corcor.org/de/news/), [Chinese](https://corbian.corcor.org/zh/news/), [French](https://corbian.corcor.org/fr/news/), [Russian](https://corbian.corcor.org/ru/news/)
- **CorBian 0.3.1 publicado - imágenes SD y eMMC verificadas con Bluetooth, correcciones C906L y nuevas herramientas de diagnóstico (2027-01-01, histórico):**
  [English](https://corbian.corcor.org/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth/) |
  [Deutsch](https://corbian.corcor.org/de/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-de/) |
  [Chinese](https://corbian.corcor.org/zh/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-zh/) |
  [French](https://corbian.corcor.org/fr/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-fr/) |
  [Spanish](https://corbian.corcor.org/es/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-es/) |
  [Russian](https://corbian.corcor.org/ru/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-ru/)
- [Imágenes CorBian 0.3.1 para tarjeta SD y eMMC: instalar Debian 13 en el Milk-V Duo S (guía de instalación)](https://corbian.corcor.org/news/corbian-sd-emmc-images-validated-debian-13-milk-v-duo-s/)

## Integración continua

El flujo de trabajo [`repository-checks`](.github/workflows/repo-check.yml) se
ejecuta en cada push y pull request a `main`: comprobaciones de repositorio y
licencias, suites de pruebas de shell obligatorias y la comprobación
reproducible de paquetes base. La insignia de arriba muestra el último
resultado en `main`. `main` es la única rama del repositorio.

## Licencias

Los componentes originales de CorBian cubiertos por la CorBian Personal Use
License 1.1 (CPUL-1.1) están disponibles bajo un modelo de licencia dual.
CPUL-1.1 es source-available, no código abierto OSI: mantiene CorBian abierto
para particulares, investigación y desarrollo de prototipos, a la vez que
protege el valor de la tecnología desarrollada internamente para uso
productivo y comercial.

- **Personal Edition:** gratuita para uso privado no comercial por
  particulares.
- **Research and Prototype Use:** gratuita y concedida automáticamente (sin
  aprobación previa) para personas físicas y organizaciones (incluidas
  universidades, instituciones de investigación, escuelas y empresas) para
  investigación no comercial, docencia, trabajos de estudiantes, evaluación y
  desarrollo de prototipos y pruebas de concepto.
- **Professional Edition:** licencia escrita separada, exigible cuando se
  venden, alquilan o entregan a terceros dispositivos, imágenes o productos
  con componentes CorBian, cuando el Software o un prototipo se opera de forma
  productiva, o para cualquier otro uso productivo o comercial.

Los forks, parches y builds de prueba no comerciales creados bajo Personal Use
o Research and Prototype Use pueden publicarse (p. ej. en GitHub o para una
tesis) con crédito claro a CorBian, esta licencia incluida y las modificaciones
marcadas. La reventa comercial, redistribución o republicación fuera de
Personal Use o Research and Prototype Use requiere permiso previo por escrito.

El módulo de kernel mailbox de CorBian (`kernel/mailbox/`) y los parches y la
configuración del kernel están bajo GPL-2.0-only por compatibilidad con el
kernel Linux. El driver TPU (`cv181x_tpu`) es GPL-2.0-or-later. El runtime TPU
1.4.0 (`corbian-tpu-runtime`, derivado de fuentes de Sophgo/Cvitek) es GPL-2.0
según decisión del propietario del proyecto; los módulos, herramientas y
parches de cámara ARM64 son GPL-2.0-only cuando corresponda. El firmware
AIC8800 se distribuye bajo términos del proveedor según la documentación de su
paquete. Los paquetes Debian conservan sus propias licencias; Debian, Linux,
U-Boot, OpenSBI y otros componentes de terceros conservan sus licencias
originales. Los nombres y logotipos de CorBian son activos de marca y no están
cubiertos por CPUL-1.1. Véanse [LICENSE](LICENSE), [NOTICE](NOTICE),
[docs/LICENSES.md](docs/LICENSES.md), [docs/GPL-SOURCES.md](docs/GPL-SOURCES.md)
y [assets/branding/README.md](assets/branding/README.md).

## Preguntas frecuentes (FAQ)

**¿Qué es CorBian?**
CorBian es una distribución Linux Debian 13 (Trixie) para el Milk-V Duo S
(Sophgo SG2000). Admite RISC-V de 64 bits (T-Head C906 + C906L) y ARM64
(Cortex-A53). Combina el espacio de usuario estándar de Debian 13 (`riscv64` o
`arm64`) con paquetes de kernel y árbol de dispositivos específicos del Duo S,
initramfs mínimo, configuración de arranque, paquetes de hardware,
herramientas de actualización y recuperación, imágenes de instalación SD y
eMMC validadas y un repositorio APT multiarquitectura firmado con GPG. CorBian
forma parte de [CorCor.org](https://corcor.org/).

**¿Dónde está el release actual?**
El 2027-01-02 se publicaron dos releases actuales:
[`v0.4.0`](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0) para
RISC-V (build `0.4.0-candidate-20270102`) y
[`v0.3.1-arm64`](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64)
para ARM64 (build `arm64-full` / Run6). El release anterior de RISC-V `v0.3.1`
(2027-01-01, build `final-20261231d`) sigue disponible como release histórico.
Las imágenes v0.3.0 no deben usarse (cuenta root bloqueada).

**¿Qué hardware admite CorBian?**
CorBian se prueba y valida en hardware solo en el Milk-V Duo S (Sophgo SG2000,
512 MB de RAM) con su RISC-V T-Head C906 + C906L y ARM64 Cortex-A53. Otros
miembros de la familia Sophgo (CV1800B, SG2002, SG2000, CV181x; p. ej.
Milk-V Duo 64M, Duo 256M) son objetivos de portabilidad y no están validados
en hardware. Véanse la [Matriz de hardware](docs/HARDWARE-MATRIX.md) y el
[Estado de validación](#estado-de-validación).

**¿CorBian admite ARM64?**
Sí. El soporte ARM64 (Cortex-A53) está integrado en la única rama `main` bajo
`arm64/` (`arm64/install/`, `arm64/camera/`) y se publicó el 2027-01-02 como
release `v0.3.1-arm64` (imagen SD, paquete USB eMMC, manifiesto de build,
`SHA256SUMS`) con Linux 7.3.10 arm64 `7.3.10-corevo-arm64` `1.0.1`. Las
imágenes SD y eMMC se validaron en un Milk-V Duo S el 2027-01-02; véase
[docs/ARM64-STATUS-20270102.md](docs/ARM64-STATUS-20270102.md).

**¿Cómo instalo CorBian en el Milk-V Duo S (tarjeta SD o eMMC)?**
RISC-V: descargue `CorBian-DuoS-riscv64-sd.img.xz` y `SHA256SUMS` del
[release v0.4.0](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0) o
`CorBian-DuoS-riscv64-emmc-usb.zip` para eMMC. ARM64: descargue
`CorBian-DuoS-arm64-sd.img.xz` o `CorBian-DuoS-arm64-emmc-usb.zip` del
[release v0.3.1-arm64](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64).
Verifique la suma, escriba la imagen sin procesar en toda la tarjeta microSD
(por ejemplo con `xz -dc` + `dd` en Linux/macOS, balenaEtcher o Raspberry Pi
Imager en Windows), inserte la tarjeta y conecte la alimentación USB-C; las
imágenes eMMC se graban con el procedimiento oficial Milk-V
CviBurn/CviUsbDownload. El primer inicio de sesión es `root` / `corcor`; la
contraseña está caducada y debe cambiarse en el primer inicio de sesión.
Véanse la [guía SD](docs/INSTALL-SD.md), la [guía eMMC](docs/INSTALL-EMMC.md),
la [guía del instalador para Windows/Linux/macOS en 6 idiomas](docs/INSTALLER-WINDOWS-LINUX-MACOS.md)
y los [prompts de IA para copiar y pegar](docs/AI-INSTALL-PROMPTS.md). Los
sistemas Debian 13 existentes pueden añadir en su lugar el repositorio APT
multiarch firmado ([guía Debian](docs/INSTALL-DEBIAN.md)).

**¿Cuál es la diferencia entre CorBian y Armbian?**
CorBian es una distribución Debian 13 (Trixie) independiente para el Milk-V
Duo S y no es un remix de Armbian: no usa repositorio de paquetes, capa de
runtime ni feed de paquetes de Armbian, construye su espacio de usuario a
partir de instantáneas oficiales de Debian fijadas y aporta sus propios
paquetes de kernel y árbol de dispositivos, imágenes SD/eMMC completas,
repositorio APT firmado y herramientas de actualización/recuperación. El
trabajo de kernel parte de Linux 7.3.10 más el conjunto de parches de
Sophgo/Armbian, que sigue siendo GPL-2.0 y se acredita en
[docs/GPL-SOURCES.md](docs/GPL-SOURCES.md). Armbian es una distribución
comunitaria independiente con sus propias imágenes, paquetes y canales de
soporte.

**¿Qué kernel arrancan las imágenes actuales?**
Las imágenes RISC-V v0.4.0 arrancan el kernel XTheadVector experimental
`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3` (VLEN 128, incluye módulos de
cámara SG2000; la Image del kernel es idéntica byte a byte a `1.0.0~exp2` más
los módulos de cámara). XTheadVector es experimental: las pruebas en placa
(24/24) y los benchmarks (32/32) pasaron el 2026-12-27/28, los resultados
dependen de la carga y no se afirma ninguna aceleración general ni garantía de
seguridad; una revisión independiente de la excepción experimental GhostWrite
está abierta. El repositorio APT mantiene
`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2` + `1.0.0~exp3` y el conservador
`7.3.10-corevo` `1.0.0` + `1.0.1` en el componente `experimental` con
Pin-Priority -10, por lo que APT solo los instala o actualiza por versión
exacta; este pin de APT es independiente del kernel ya arrancado por una
imagen. Las imágenes ARM64 v0.3.1-arm64 arrancan Linux 7.3.10 arm64
`7.3.10-corevo-arm64` `1.0.1` para Cortex-A53 (paquete correspondiente en
`experimental`). Véase [docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md).

**¿Qué versión de Debian usa CorBian?**
CorBian se basa en Debian 13 (Trixie), construido a partir de instantáneas
oficiales de Debian fijadas, para `riscv64` y `arm64`.

**¿Qué contiene el repositorio APT?**
El repositorio firmado con GPG en https://corbian.corcor.org/apt/ es multiarch
(`riscv64` + `arm64`), suite `trixie`, componentes `main` y `experimental`
(Pin-Priority -10 se aplica solo a instalaciones APT). `main` incluye
actualmente `corbian-repo` 0.1.10, `corbian-platform` 0.1.16
(`riscv64`/`all`) / 0.1.17 (`arm64`), `corbian-bluetooth` 0.1.2,
`corbian-c906l` 0.1.3 (`riscv64`), `corbian-tpu-runtime` 1.4.0 +
`corbian-tpu-userspace` 0.1.1 (`arm64`), `corbian-keyring` 0.1.2,
`corbian-firmware-fip` 0.1.2, `corbian-firmware-aic8800` 0.1.0,
`corbian-hw-detect` 0.1.1 y `corbian-8051` 0.2.1 (`riscv64`/`arm64`, paquete
Stage 1 separado). El componente `experimental` contiene
`corbian-camera` 0.1.0, `corbian-camera-diag` 0.1.0, los paquetes de kernel
RISC-V (`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2` + `1.0.0~exp3`,
`7.3.10-corevo` `1.0.0` + `1.0.1`), `corbian-c906l` 0.1.4 (`arm64`) y
`7.3.10-corevo-arm64` `1.0.1` (`arm64`). Huella del keyring:
`5ACB75AB65C257A0CBF7B8716DF9DA8B6C860E7F`.

**¿Es CorBian código abierto?**
Las obras originales de CorBian usan CPUL-1.1, una licencia source-available
(no una licencia de código abierto OSI). Los parches/configuración del kernel
Linux y el módulo mailbox son GPL-2.0-only, el driver TPU es GPL-2.0-or-later,
el runtime TPU 1.4.0 es GPL-2.0, los módulos/herramientas de cámara ARM64 son
GPL-2.0-only cuando corresponda, el firmware AIC8800 se rige por términos del
proveedor, y Debian, Linux, U-Boot, OpenSBI y otros componentes de terceros
conservan sus licencias originales. Véase [docs/LICENSES.md](docs/LICENSES.md).

**¿Cuál es el estado de Bluetooth?**
RISC-V v0.4.0: el controlador AIC8800 `hci0` está soft-blocked solo en el
primerísimo arranque; tras `rfkill unblock bluetooth` está UP RUNNING y
persiste tras reiniciar. Emparejamiento BLE, audio y SPP no se han probado.
ARM64 v0.3.1-arm64: `wlan0` y `hci0` están UP RUNNING (Wi-Fi no
preconfigurada); `corbian-btattach` puede necesitar un reintento en el primer
arranque; emparejamiento BLE y audio siguen abiertos. Véase
[docs/AIC8800-BLUETOOTH.md](docs/AIC8800-BLUETOOTH.md).

**¿CorBian admite cámara, ISP o VPU?**
El soporte de cámara es experimental y opcional, no una función estable. Las
imágenes RISC-V v0.4.0 instalan `corbian-camera` 0.1.0 y `corbian-camera-diag`
0.1.0 (APT `experimental`); el overlay `ov5647-j2.dtbo` no está habilitado por
defecto en `/boot/corbian.env` y se capturó un primer fotograma RAW 640x480.
ARM64 v0.3.1-arm64 verificó la captura OV5647 MIPI RAW 640x480 (DTB de cámara
`7843c8ee...`; overlay no habilitado por defecto). La calidad de imagen, la
calibración y las pruebas de estrés están abiertas en ambas arquitecturas. No
se afirma soporte de ISP/VPU más allá de este bring-up;
[docs/CAMERA-ISP-VPU.md](docs/CAMERA-ISP-VPU.md) sigue siendo un inventario y
un plan.

**¿Cuál es el estado de validación en hardware de los releases actuales?**
Ambos releases actuales se validaron en un Milk-V Duo S el 2027-01-02: v0.4.0
(RISC-V) imágenes SD y eMMC leídas de vuelta (coincidencia SHA-256) y
arrancadas, cambio forzado de contraseña, doctor 17/17 PASS, C906L
`ok/running=1`, mailbox-ping 1000/1000 (media 48,5 µs SD / 48,8 µs eMMC),
WLAN + NTP + `apt-get update` RC=0, reinicio PASS; v0.3.1-arm64 imágenes SD y
eMMC leídas de vuelta y arrancadas, cambio forzado de contraseña, doctor 17/17
PASS, 0 unidades systemd fallidas, mailbox C906L v2 1000/1000 (media 13,8 µs),
OV5647 RAW 640x480 verificado, TPU runtime 1.4.0 runtime-health/INT8 GEMM
PASS, AIC8800 `wlan0` + `hci0` UP RUNNING, `apt-get update` RC=0 tras NTP,
reinicio PASS. Las imágenes RISC-V v0.3.1 anteriores se validaron el
2027-01-01. El estado solo se actualiza con evidencia real en placa; los
resultados de host o emulador nunca cuentan como validación en hardware.

**¿Qué pasa con el driver 8051?**
Sí, el proyecto de driver 8051 está publicado en este repositorio bajo
`8051/` (módulo de kernel ABI v2 `corbian-8051.ko` GPL-2.0-only por un
símbolo de kernel GPL-only; firmware heartbeat-v2 270 B, SHA-256
`9b60a340f6bae4c97d765dfd6a6e53e8ac5e8573bd63e7c4018a811b29469a83`; tool,
firmware y documentación CPUL-1.1; pruebas de host 100 PASS / 0 FAIL; sin
autoload, modo de solo lectura por defecto con `allow_write=0` y
`owner_confirmed=0`, ruta de escritura opt-in explícita). Las dos pruebas en
placa en un Milk-V Duo S se completaron el 2027-01-02 con PASS:
- RISC-V Ronda 2 (v0.4.0 SD): los arreglos de preflight aceptan el CTRL0 por
  defecto de reset `0x0520000c` como cargable y escriben el perfil final
  `0x05200084` enmascarado con reset retenido; con
  `allow_write=1`/`owner_confirmed=1` el módulo cargó heartbeat-v2 (estado
  loaded, lectura de vuelta de SRAM OK), `start` con bootkey ejecutó el
  firmware (estado running; 122 muestras coherentes durante 2,5 s: Magic
  CB51, Version 2, Hostkey=Echo=0xC0B18051, State 1, Counter 9->324,
  Seq 18->648; cruces de acarreo del byte bajo 254->258 y 508->514
  observados) y `stop` congeló counter/seq en 338/676 y mantuvo reset; 20/20
  rondas repetidas de start/stop PASS, `rmmod` limpio, sin
  Call Trace/WARNING/BUG/Oops/panic.
- ARM64 (v0.3.1-arm64 SD): flags de solo lectura `0x03cb3ee7`; LOAD OK
  (`CTRL0=0x05200084`, lectura de vuelta de SRAM OK); `start` running (229
  muestras coherentes durante 2,5 s: Counter 6->320, Seq 12->640; cruces de
  acarreo del byte bajo 254->256 y 510->512 observados) y `stop` congeló
  counter/seq en 325/650 y mantuvo reset; 20/20 rondas repetidas PASS,
  `rmmod` limpio, dmesg y health OK.
Límites pendientes: el wrap completo del contador de 32 bits solo está
probado en simulador (cruces de acarreo del byte bajo observados en
hardware); las regresiones de RTC/alarma, SDIO y mailbox C906L están
abiertas. El driver no forma parte de ningún release de imagen (no está en
v0.4.0 ni v0.3.1-arm64); las fuentes están publicadas en GitHub y el
packaging está en `8051/packaging/`. `corbian-8051` 0.2.1 se puede instalar
desde el repositorio APT multiarch firmado (`main`, riscv64 + arm64); solo
lectura por defecto, ruta de escritura opt-in explícita. Sigue siendo un
componente de desarrollo Stage 1 y no una función soportada.

**¿Puedo usar CorBian gratis para investigación, docencia o prototipos?**
Sí. CPUL-1.1 incluye el Research and Prototype Use gratuito, concedido
automáticamente por el texto de la licencia: no se necesita aprobación previa,
registro ni acuerdo escrito. Cubre a personas físicas y organizaciones
(incluidas universidades, instituciones de investigación, escuelas,
asociaciones y empresas) para investigación no comercial, docencia, trabajos
de estudiantes y tesis, evaluación, pruebas, estudios de viabilidad, y el
desarrollo, modificación y prueba de prototipos y pruebas de concepto
(incluido el prototipado interno en empresas).

**¿Cuándo necesito la Professional Edition?**
Se requiere una licencia escrita de pago separada cuando un dispositivo,
imagen o producto con componentes CorBian se vende, alquila o entrega de
cualquier otra forma a terceros, cuando el Software o un prototipo se opera de
forma productiva (por ejemplo como servidor, pasarela o atención al cliente),
o para cualquier otro uso productivo o comercial - véase
[LICENSES/CPUL-1.1.txt](LICENSES/CPUL-1.1.txt).

**¿Puedo publicar mi fork, parches o una imagen de prueba?**
Sí - los forks, parches, versiones modificadas y builds experimentales o de
prueba (incluidas imágenes de prueba reproducibles) no comerciales creados
bajo Personal Use o Research and Prototype Use pueden publicarse (p. ej. en un
repositorio público o para una tesis) siempre que se acredite claramente a
CorBian y al CorBian Project, se incluya la licencia CPUL-1.1, los archivos
modificados sigan bajo CPUL-1.1 y la publicación se mantenga dentro de
Personal Use o Research and Prototype Use. La reventa comercial, redistribución
o republicación fuera de estos usos gratuitos requiere permiso previo por
escrito.

## Contacto

Informes de seguridad y solicitudes de fuentes GPL: `apt@corcor.org`

**Idiomas:** [English](README.md) | [Deutsch](README.de.md) | [简体中文](README.zh.md) | [Français](README.fr.md) | [Español](README.es.md) | [Русский](README.ru.md)
