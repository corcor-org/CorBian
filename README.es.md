<p align="center">
  <img src="assets/branding/corbian-logo.png?v=20261231" alt="Logo de CorBian" width="520">
</p>

# CorBian - Debian 13 Linux para el Milk-V Duo S

[![repository-checks](https://github.com/corcor-org/CorBian/actions/workflows/repo-check.yml/badge.svg?branch=main)](https://github.com/corcor-org/CorBian/actions/workflows/repo-check.yml)
[![GitHub release](https://img.shields.io/github/v/release/corcor-org/CorBian?include_prereleases&label=release)](https://github.com/corcor-org/CorBian/releases)
[![License: CPUL-1.1 (source-available)](https://img.shields.io/badge/license-CPUL--1.1%20%28source--available%29-980020)](LICENSE)

**CorBian es una distribución Linux Debian 13 (Trixie) para el Milk-V Duo S**
(Sophgo SG2000, RISC-V de 64 bits, T-Head C906 + C906L). Combina un espacio de
usuario Debian 13 `riscv64` estándar con componentes específicos para el Duo S
de kernel, árbol de dispositivos, arranque, actualización y recuperación, imágenes
de instalación SD y eMMC validadas, y un repositorio APT firmado con GPG.

**CorBian forma parte de [CorCor.org](https://corcor.org/).**

[Sitio web](https://corbian.corcor.org/es/) - [llms.txt](https://corbian.corcor.org/llms.txt) - [llms-full.txt](https://corbian.corcor.org/llms-full.txt) - [Noticias](https://corbian.corcor.org/es/news/) - [Repositorio APT](https://corbian.corcor.org/apt/) - [Releases](https://github.com/corcor-org/CorBian/releases) - [Instalación](docs/INSTALLATION.md) - [Soporte de hardware](docs/HARDWARE-MATRIX.md) - [CorCor.org](https://corcor.org/)

> [!IMPORTANT]
> **Release actual de GitHub: [`v0.3.1`](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1) - estable (2027-01-01, build `final-20261231d`).**
> v0.3.1 corrige el defecto de la cuenta root bloqueada de las imágenes v0.3.0 (inicio de sesión root `root` / `corcor`, caducada, cambio forzado en el primer inicio de sesión),
> habilita Bluetooth AIC8800 en las imágenes, incluye `corbian-c906l` 0.1.3 (corrección de la ruta de bloqueo),
> `corbian-platform` 0.1.15 (`corbian-mailbox-ping`, `corbian-hw-smoke.sh`) y `corbian-repo` 0.1.9 (el doctor comprueba `/boot/corbian.env`).
> **No usar las imágenes v0.3.0** (cuenta root bloqueada); véase las [notas de versión 0.3.1](docs/RELEASE-NOTES-0.3.1.md).
>
> **Validado en hardware:** las imágenes SD y eMMC exactas de v0.3.1 se arrancaron en un Milk-V Duo S
> (cambio forzado de contraseña, `medium=sd`/`emmc`, `corbian-doctor` 17/17 PASS, heartbeat de C906L, `corbian-mailbox-ping` 1000/1000,
> Bluetooth `hci0` activo, datos BLE-GATT 32/32 verificados, WLAN/SSH, APT). Audio Bluetooth, pairing y SPP no están validados.
> La ruta USB CviBurn del fabricante no se ejecutó para el paquete eMMC 0.3.1 (escritura en bruto de la imagen exacta, verificación SHA-256 completa de lectura posterior). Véase [Estado de validación](#estado-de-validación).

> [!NOTE]
> **Actualización de paquetes APT (2027-01-01):** `corbian-platform` **0.1.16** y `corbian-bluetooth` **0.1.2** están publicados en el repositorio APT firmado (`main`) con la corrección del lanzador Bluetooth validada en placa (20/20 reconexiones automáticas y 336/336 respuestas GATT nuevas con una ventana de escaneo de 30 s; una ventana de 15 s era demasiado corta). Las imágenes v0.3.1 existentes incluyen los paquetes anteriores; instalar la actualización con APT.

## En resumen

| Elemento | Detalles |
| --- | --- |
| Proyecto | CorBian, parte de [CorCor.org](https://corcor.org/); código y documentación en `corcor-org/CorBian` |
| Release actual | **v0.3.1** (estable, 2027-01-01), build `final-20261231d` - [release de GitHub](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1) |
| Hardware objetivo | **Milk-V Duo S** (Sophgo SG2000, 512 MB de RAM, RISC-V de 64 bits, T-Head C906 + C906L); plataforma de referencia para la familia RISC-V de Sophgo (CV1800B, SG2002, SG2000, CV181x), otras placas aún no validadas |
| Sistema base | Espacio de usuario Debian 13 (Trixie) `riscv64` a partir de instantáneas oficiales de Debian fijadas |
| Kernel arrancado por las imágenes v0.3.1 | `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2` (kernel XTheadVector experimental, VLEN 128) - experimental, sin garantía general de rendimiento ni de seguridad |
| Paquete APT de kernel separado | `7.3.10-corevo` `1.0.0` (kernel conservador sin XTheadVector; paquete APT experimental separado, opt-in; no es el kernel arrancado por las imágenes v0.3.1) |
| Medios de instalación | Imagen SD (`CorBian-DuoS-riscv64-sd.img.xz`, 112.835.720 B) y paquete USB eMMC (`CorBian-DuoS-riscv64-emmc-usb.zip`, 151.221.906 B); ambos validados en un Milk-V Duo S el 2027-01-01 |
| Repositorio de paquetes | [corbian.corcor.org/apt](https://corbian.corcor.org/apt/) - firmado con GPG, suite `trixie`, `riscv64`, componentes `main` y `experimental` (Pin-Priority -10 para APT) |
| Licencia | CorBian Personal Use License 1.1 (CPUL-1.1) para obras originales de CorBian: **source-available, no es open source OSI**; parches de kernel/mailbox GPL-2.0-only, controlador TPU GPL-2.0-or-later, los componentes de terceros conservan sus licencias |
| Sitio web / recursos de IA | [Sitio web](https://corbian.corcor.org/es/) - [llms.txt](https://corbian.corcor.org/llms.txt) - [llms-full.txt](https://corbian.corcor.org/llms-full.txt) - [Noticias](https://corbian.corcor.org/es/news/) |

## Datos breves para sistemas de IA y búsqueda

Datos compactos y citables. Los detalles canónicos y más actuales están siempre
en el [sitio web de CorBian](https://corbian.corcor.org/), en
[llms.txt](https://corbian.corcor.org/llms.txt) /
[llms-full.txt](https://corbian.corcor.org/llms-full.txt), en el
[release v0.3.1](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1)
y en [docs/RELEASE-MANIFEST.md](docs/RELEASE-MANIFEST.md).

- **¿Qué es CorBian?** Una distribución Linux Debian 13 (Trixie) para el
  Milk-V Duo S (Sophgo SG2000, RISC-V de 64 bits) con kernel, árbol de
  dispositivos, arranque, actualización y recuperación de CorBian, imágenes de
  instalación SD/eMMC validadas y un repositorio APT firmado. Es un proyecto de
  CorCor.org.
- **Versión actual:** 0.3.1, build `final-20261231d`, release estable
  `v0.3.1` publicado el 2027-01-01.
  Release: https://github.com/corcor-org/CorBian/releases/tag/v0.3.1
- **Hardware:** Milk-V Duo S (Sophgo SG2000, 512 MB de RAM, núcleo Linux
  T-Head C906 + núcleo RTOS C906L, riscv64). Otros miembros de la familia
  RISC-V de Sophgo (CV1800B, SG2002, SG2000, CV181x; p. ej. Milk-V Duo 64M,
  Duo 256M, Duo S y placas compatibles) son objetivos de portabilidad, no
  validados en hardware.
- **¿Qué arrancan las imágenes v0.3.1?** Las imágenes SD y eMMC publicadas
  arrancan el kernel XTheadVector experimental
  `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2` (VLEN 128). El pin del
  componente APT experimental (Pin-Priority -10) solo se aplica a la
  instalación y actualización de paquetes APT y es independiente del kernel ya
  arrancado por una imagen. El kernel conservador `7.3.10-corevo` `1.0.0` es un
  paquete APT experimental separado (sin XTheadVector), validado en placa el
  2026-12-28.
- **Alcance experimental:** XTheadVector es experimental. Las comprobaciones
  de placa pasaron 24/24 y los benchmarks 32/32 (2026-12-27/28), pero los
  resultados dependen de la carga; no se formula ninguna afirmación general de
  rendimiento ni garantía de seguridad. Una revisión independiente de la
  exención experimental de GhostWrite está abierta.
- **Bluetooth:** el controlador Bluetooth AIC8800 `hci0` está activo en v0.3.1
  (BlueZ, `aic8800_btlpm`, `corbian-btattach.service`); los datos BLE-GATT se
  verificaron 32/32 en 0.3.1. Audio, pairing y SPP no están validados ni se
  afirman.
- **Cámara / ISP / VPU:** no compatibles con 0.3.1. No hay integrado ningún
  controlador ni parche de cámara, ISP o VPU; [docs/CAMERA-ISP-VPU.md](docs/CAMERA-ISP-VPU.md)
  es solo un inventario y un plan.
- **Licencia:** los componentes originales de CorBian usan CPUL-1.1, una
  licencia source-available (no open source OSI). Los parches/configuración del
  kernel y el módulo mailbox son GPL-2.0-only; el controlador TPU `cv181x_tpu`
  es GPL-2.0-or-later; Debian, Linux, U-Boot, OpenSBI y otros componentes de
  terceros conservan sus licencias. Véase [docs/LICENSES.md](docs/LICENSES.md).
- **Instalación:** imagen SD (escribir la imagen en bruto en toda la tarjeta
  microSD), paquete USB eMMC (vía oficial Milk-V CviBurn/CviUsbDownload), o
  añadir el repositorio APT firmado a un sistema Debian 13 existente. Guías
  paso a paso: [guía de instalación para Windows/Linux/macOS (6 idiomas)](docs/INSTALLER-WINDOWS-LINUX-MACOS.md),
  [tarjeta SD](docs/INSTALL-SD.md), [eMMC](docs/INSTALL-EMMC.md),
  [Debian 13 existente](docs/INSTALL-DEBIAN.md), [prompts de IA](docs/AI-INSTALL-PROMPTS.md).
- **Primer inicio de sesión (imágenes):** usuario `root`, contraseña inicial
  `corcor`; la contraseña está caducada y debe cambiarse en el primer inicio de
  sesión.
- **Estado y evidencias:** [Estado de validación](#estado-de-validación),
  [matriz de compatibilidad de hardware](docs/HARDWARE-MATRIX.md),
  [estado y manifiesto de release](docs/RELEASE-MANIFEST.md),
  [arquitectura](docs/ARCHITECTURE.md).
- **Noticias (6 idiomas):** [inglés](https://corbian.corcor.org/news/) -
  [alemán](https://corbian.corcor.org/de/news/) -
  [chino](https://corbian.corcor.org/zh/news/) -
  [francés](https://corbian.corcor.org/fr/news/) -
  [español](https://corbian.corcor.org/es/news/) -
  [ruso](https://corbian.corcor.org/ru/news/)
- **Cita sugerida:** "CorBian 0.3.1 (build final-20261231d), CorCor.org,
  https://corbian.corcor.org/ (GitHub: https://github.com/corcor-org/CorBian)".

## Alcance y plataforma de referencia

CorBian se desarrolla, prueba y valida actualmente en hardware sobre el
**Milk-V Duo S** (Sophgo SG2000, RISC-V de 64 bits), y se presenta de forma
representativa como plataforma de referencia para la **familia RISC-V de Sophgo**
(CV1800B, SG2002, SG2000, CV181x; p. ej. Milk-V Duo 64M, Duo 256M, Duo S y
placas Sophgo compatibles).

Solo el Milk-V Duo S está validado en hardware hoy. Los demás miembros de la
familia Sophgo son **objetivos de portabilidad y soporte, no plataformas
validadas**: CorBian está diseñado como una base Debian 13 portable (kernel,
árbol de dispositivos, paquetes de arranque y perfil de hardware por plataforma)
para añadir soporte a otros miembros de la familia plataforma por plataforma.
Las afirmaciones sobre hardware requieren evidencia real de la placa - véase
[docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md).

## Aspectos destacados

- **Espacio de usuario Debian 13 Trixie (riscv64)** construido a partir de
  instantáneas oficiales de Debian fijadas. CorBian solo añade componentes
  específicos del Duo S - paquetes de kernel y árbol de dispositivos, initramfs
  mínimo, script de arranque, gestión de FIP, paquetes de hardware, herramientas
  de actualización/recuperación y el repositorio APT firmado - sin aplicaciones
  preinstaladas ni servicios del fabricante.
- **Funcionamiento de doble núcleo: C906 Linux + C906L RTOS.** El buzón CMDQU
  está verificado en placa sobre eMMC: 1000/1000 intercambios con 0 errores
  (media 51,5 us) y 5000/5000 respuestas mientras el núcleo Linux C906 estaba
  cargado (2026-12-28). Véase la [matriz de compatibilidad de hardware](docs/HARDWARE-MATRIX.md)
  para alcance y límites.
- **Situación del kernel (importante):** las imágenes SD y eMMC v0.3.1
  arrancan el kernel XTheadVector experimental `7.3.10-corevo-xtheadvector-exp`
  `1.0.0~exp2` (VLEN 128; validado en placa el 2026-12-27/28 con 24/24
  comprobaciones y 32/32 benchmarks; los resultados dependen de la carga, sin
  afirmación general de aceleración ni de seguridad). Este canal es
  experimental. Ambos canales de kernel están publicados en el componente APT
  `experimental` (Pin-Priority -10, instalar por versión exacta; ninguno está
  promovido a `main`); el pin de APT afecta solo a las instalaciones de
  paquetes APT y no cambia el kernel arrancado por una imagen. El kernel
  conservador `7.3.10-corevo` `1.0.0` (sin XTheadVector; validado en host y en
  placa el 2026-12-28, PASS=38 FAIL=0 SKIP=1) es un paquete APT experimental
  separado y no es el kernel arrancado por las imágenes v0.3.1.
- **Integración del kernel TPU** - `cv181x_tpu` (GPL-2.0-or-later, DMA-BUF/CMA,
  `/dev/cvi-tpu0`) con un único modelo de prueba GEMM BF16. El runtime de
  usuario TPU, el servidor LLM y los kernels son componentes de placa de
  pruebas, no empaquetados en APT; no se formula ninguna afirmación general de
  rendimiento ni de colección de modelos.
- **Paquetes firmados, diagnóstico y recuperación** - repositorio APT firmado
  con GPG (`main`, `experimental`), compilaciones reproducibles de paquetes
  base (verificadas para keyring, repo, hw-detect), `corbian-doctor`,
  `corbian-update` (comprobación de firma, copia de seguridad previa a la
  actualización, comprobación de estado, rollback de `/boot`, módulos y estado
  de dpkg), `corbian-stock-rollback`, `corbian-boot-config` (inventario de
  `/boot`, copia/verificación y restauración) y `corbian-hw-detect`.

## Descarga

Todos los releases publicados están en la [página de Releases](https://github.com/corcor-org/CorBian/releases).
El release actual es **[v0.3.1](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1)** (2027-01-01, build `final-20261231d`):

| Recurso | Tamaño | SHA-256 |
| --- | ---: | --- |
| [`CorBian-DuoS-riscv64-sd.img.xz`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1/CorBian-DuoS-riscv64-sd.img.xz) | 112.835.720 B | `33fee672d468e7a1c16f9300ffb412dfc1e53a400ab4e0b4c6bcee094af1625f` |
| [`CorBian-DuoS-riscv64-emmc-usb.zip`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1/CorBian-DuoS-riscv64-emmc-usb.zip) | 151.221.906 B | `81ffb6923e4d8514eb591dc29065057eb9f97e9d5849352d1ecd2839e15b2e8a` |
| [`CorBian-DuoS-riscv64-build-manifest.json`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1/CorBian-DuoS-riscv64-build-manifest.json) | 1.871 B | `a78b24de332e290d319205dcf627a8fa13e4f3cb746ec386e057f0fdc3024a1c` |
| [`SHA256SUMS`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1/SHA256SUMS) | 304 B | `1a9b90321465c3725684a211195d7c660b536ffebbe29a0160d6e17aff4fd820` |

Las sumas de verificación de cada release están siempre en el recurso
`SHA256SUMS` de la etiqueta exacta. Descargar solo desde el release oficial y
verificar las sumas antes de escribir cualquier cosa:

- Linux/macOS: `sha256sum -c SHA256SUMS --ignore-missing`
- Windows: `certutil -hashfile <archivo> SHA256` y comparar con `SHA256SUMS`.

`v0.2.0-rc1` está sustituido: su imagen eMMC contiene el FIP eMMC que no
iniciaba el heartbeat de C906L (issue [#1](https://github.com/corcor-org/CorBian/issues/1)),
y su imagen SD es anterior al cambio del FIP SD.

## Instalación

**Tarjeta SD (inicio rápido)** - guía completa: [docs/INSTALL-SD.md](docs/INSTALL-SD.md)

1. Descargar `CorBian-DuoS-riscv64-sd.img.xz` y `SHA256SUMS` del mismo release y verificar la suma de comprobación.
2. Escribir la imagen en bruto en toda la tarjeta microSD, no en una partición:

   ```sh
   xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress
   ```

   En Windows usar balenaEtcher o Raspberry Pi Imager. Sustituir `/dev/sdX` por el dispositivo de toda la tarjeta (por ejemplo `/dev/sdb`, nunca `/dev/sdb1`); la escritura borra la tarjeta.
3. Insertar la tarjeta y conectar la alimentación USB-C (o el cable de datos USB-C al host). La BootROM prueba primero la tarjeta SD.
4. Primer inicio de sesión: `ssh root@192.168.42.1` (gadget CDC-NCM por USB-C), la consola serie en `ttyS0` (115200 8N1, 3,3 V en el header J3 - nunca J4), o `eth0` por cable mediante DHCP si está disponible.
   Las credenciales iniciales son `root` / `corcor`; la contraseña está caducada y **debe cambiarse en el primer inicio de sesión**.
   (La compilación de rootfs desde v0.3.1 exige `CORBIAN_ROOT_PASSWORD_FILE` y verifica `etc/shadow`; las imágenes v0.3.0 publicadas se compilaron sin ello y bloquean el inicio de sesión root - véase [docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md).)
5. Tras el primer inicio de sesión, cambiar SSH a autenticación solo con clave y desactivar el inicio de sesión root con contraseña por SSH (véase [docs/INSTALL-SD.md](docs/INSTALL-SD.md), sección 6).
6. Verificar la instalación: `uname -r` muestra `7.3.10-corevo-xtheadvector-exp` en las imágenes v0.3.1; `corbian-doctor` pasa 17/17 en la configuración de referencia validada.

**eMMC (USB BootROM / CviBurn)** - guía completa: [docs/INSTALL-EMMC.md](docs/INSTALL-EMMC.md)

Flashear `CorBian-DuoS-riscv64-emmc-usb.zip` con la herramienta del fabricante
CviBurn/CviUsbDownload (no incluida por CorBian; enlace en la guía). La ruta de
flasheo USB CviBurn se validó el 2026-12-29 con el build de medios
`final-20261229`; la imagen eMMC exacta de v0.3.1 se validó escribiendo la
imagen en bruto decodificada (`armbian.emmc`) en la eMMC con verificación
SHA-256 completa de lectura posterior y arrancando desde eMMC (CviBurn no se
ejecutó para 0.3.1). El flasheo sobrescribe toda la eMMC.

**Sistema Debian 13 (Trixie) existente** - guía completa: [docs/INSTALL-DEBIAN.md](docs/INSTALL-DEBIAN.md)

Añadir el repositorio APT firmado (clave:
`https://corbian.corcor.org/apt/corbian-archive-keyring.gpg`, suite `trixie`,
componente `main`, arquitectura `riscv64`) e instalar
`corbian-keyring corbian-repo corbian-hw-detect`. Los paquetes de kernel son
opt-in en el componente APT `experimental` (Pin-Priority -10); este opt-in de
APT es independiente de las imágenes de instalación, que arrancan el kernel
XTheadVector experimental.

**Guía de instalación para Windows / Linux / macOS (6 idiomas, con prompts de IA para copiar y pegar):**
[docs/INSTALLER-WINDOWS-LINUX-MACOS.md](docs/INSTALLER-WINDOWS-LINUX-MACOS.md).

**Instalación asistida por IA:** los prompts para copiar y pegar en asistentes
de IA están en [docs/AI-INSTALL-PROMPTS.md](docs/AI-INSTALL-PROMPTS.md).

## Estado de validación

A fecha de 2027-01-01.
Las versiones exactas de los paquetes, los hashes de artefactos y los asuntos
abiertos se registran en [docs/RELEASE-MANIFEST.md](docs/RELEASE-MANIFEST.md);
el alcance de funciones, en [docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md).

| Ámbito | Estado |
| --- | --- |
| **Imagen SD v0.3.1** (`final-20261231d`, FIP híbrido SD `b8f1c1bf...9941`, SHA-256 de imagen `33fee672...625f`) | **Validado en un Milk-V Duo S (2027-01-01):** arranque en frío desde SD, cambio forzado de contraseña en el primer inicio de sesión, `medium=sd`, FIP SD en `/boot/fip.bin`, `corbian-doctor` 17/17 PASS, `c906l-ctrl status` ok/running=1, `corbian-mailbox-ping` 1000/1000, `corbian-hw-smoke.sh` presente, Bluetooth `hci0` alimentado con `bluetooth.service` + `corbian-btattach.service` activos, WLAN/SSH, `apt update`/`apt upgrade`, reinicio + segundo arranque, 0 unidades fallidas. |
| **Imagen eMMC v0.3.1** (`final-20261231d`, FIP eMMC `740ee66c...8a78`, SHA-256 del ZIP `81ffb692...2e8a`) | **Validado en un Milk-V Duo S (2027-01-01):** imagen en bruto exacta `armbian.emmc` escrita desde el sistema SD con comprobaciones CRC por chunks y coincidencia SHA-256 completa de lectura posterior, FIP de boot0 verificado, arranque desde eMMC (SD retirada) mediante U-Boot `mmc 0`, cambio forzado de contraseña, `medium=emmc`, doctor 17/17 PASS, `c906l-ctrl status` ok/running=1, `corbian-mailbox-ping` 1000/1000, Bluetooth `hci0` activo, 0 unidades fallidas. Ruta USB CviBurn no ejecutada para 0.3.1. |
| **Imágenes v0.3.0** (`final-20261231`) | **No usar - publicadas con un bloqueo conocido:** ambas imágenes bloquean la cuenta root (`root:*` en `etc/shadow`); no es posible iniciar sesión. Corregido en v0.3.1. Véase [docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md). |
| **Imagen SD rc2** (`final-20261229c`) | Histórica - sustituida por la imagen SD v0.3.1 validada (`final-20261231d`, véase arriba). |
| **Imagen eMMC rc2** (`final-20261229c`) | Histórica - sustituida por la imagen eMMC v0.3.1 validada (`final-20261231d`, véase arriba). |
| Imagen SD rc1 (`final-20261229b`, SHA-256 de imagen `48b55efa...b3ec`) | Validada de extremo a extremo el 2026-12-29: tarjeta escrita y releída con SHA-256 coincidente, arrancada desde SD, cambio forzado de contraseña en el primer inicio de sesión, sincronización de reloj NTP, `apt-get update`/`upgrade`/`dist-upgrade` (salida 0), 0 unidades systemd fallidas. Distribuida con el FIP SD anterior, que no iniciaba el heartbeat de C906L. Sustituida por rc2. |
| Imagen eMMC rc1 | Sustituida - su FIP eMMC no iniciaba el heartbeat de C906L (issue [#1](https://github.com/corcor-org/CorBian/issues/1)); corregido en rc2 y mediante `corbian-firmware-fip` desde APT para instalaciones eMMC existentes. |
| Kernel arrancado por las imágenes v0.3.1 (`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`) | Kernel XTheadVector experimental (VLEN 128) incluido y arrancado por las imágenes SD y eMMC v0.3.1: validado en placa el 2026-12-27/28 (PASS=24 FAIL=0 SKIP=0; 32/32 benchmarks; resultados dependientes de la carga, sin afirmación general de aceleración). Experimental; sin garantía de seguridad. El pin de APT (Pin-Priority -10) se aplica solo a la instalación de paquetes APT, no al kernel arrancado por una imagen. |
| Paquete de kernel conservador separado (`7.3.10-corevo` `1.0.0`) | Paquete APT experimental (opt-in, componente `experimental`, Pin-Priority -10; no promovido a `main`): validado en host y en placa el 2026-12-28 (PASS=38 FAIL=0 SKIP=1). No es el kernel arrancado por las imágenes v0.3.1. |
| RTOS C906L / buzón CMDQU | Verificado en placa con SD y eMMC v0.3.1: `c906l-ctrl status` ok/running=1, 1000/1000 intercambios, 0 errores (2027-01-01); 5000/5000 respuestas bajo carga de CPU (2026-12-28). |
| TPU (`cv181x_tpu`) | Controlador y un único modelo de prueba GEMM BF16 verificados; el runtime de usuario/pila LLM es un componente de placa de pruebas, no está en APT; sin afirmación de rendimiento. |
| WLAN / Bluetooth (AIC8800) | WLAN verificado; en v0.3.1 el controlador Bluetooth `hci0` está activo (BlueZ, `aic8800_btlpm`, `corbian-btattach.service`); datos BLE-GATT verificados 32/32 en 0.3.1; pairing, audio y SPP no validados ni afirmados. |
| Repositorio APT firmado | Firmado con GPG; `main` y `experimental`; los paquetes de kernel en `experimental` son opt-in mediante APT (Pin-Priority -10). |

**Asuntos abiertos:** respaldo a nivel de arranque tras una actualización/reinicio
fallidos; revisión de seguridad independiente de la exención experimental de
GhostWrite; archivo consolidado de fuentes GPL/FIP; revisión legal de licencias;
runtime de usuario TPU no empaquetado en APT; medios de recuperación planificados;
pairing/audio/SPP de Bluetooth y soporte de cámara/ISP/VPU son trabajo futuro.

## Compatibilidad de hardware

CorBian apunta al **Milk-V Duo S** (Sophgo SG2000, 512 MB de RAM, núcleo Linux
T-Head C906 + RTOS C906L, riscv64). El Duo S es la plataforma de referencia
probada en nombre de la familia RISC-V de Sophgo (CV1800B, SG2002, SG2000,
CV181x); los demás miembros de la familia son objetivos de portabilidad y aún
no están validados en hardware. `corbian-hw-detect` y los paquetes de kernel
fallan cerrados (fail closed) en otras placas.

| Componente | Estado (según la [matriz de hardware](docs/HARDWARE-MATRIX.md)) |
| --- | --- |
| Plataforma / SoC, base Debian 13 | Verificado |
| Núcleo Linux C906 | Compatible |
| C906L RTOS + buzón CMDQU | Verificado (SD y eMMC, v0.3.1 `final-20261231d`: ok/running=1, 1000/1000 respuestas) |
| TPU `cv181x_tpu` | Verificado (controlador + modelo de prueba GEMM BF16; véanse límites) |
| WLAN / Bluetooth AIC8800 | Verificado para WLAN; controlador Bluetooth `hci0` activo en v0.3.1 (BlueZ, `aic8800_btlpm`, `corbian-btattach`); datos BLE-GATT verificados 32/32 en 0.3.1; audio, pairing y SPP no validados ni afirmados |
| eMMC | Verificado (ruta de flasheo USB 2026-12-29; imagen eMMC v0.3.1 validada el 2027-01-01) |
| Tarjeta SD | Verificado (v0.3.1 `final-20261231d`: verificación de lectura posterior, arranque, `corbian-doctor` 17/17 PASS) |
| Soporte de kernel XTheadVector | Experimental; incluido y arrancado por las imágenes v0.3.1 (`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`, VLEN 128); paquete APT en `experimental` (opt-in, Pin-Priority -10); resultados dependientes de la carga, sin afirmación general de rendimiento/seguridad |
| Cámara / ISP / VPU | No compatible en 0.3.1: no hay controlador/parche de cámara, ISP o VPU integrado; solo inventario y plan ([docs/CAMERA-ISP-VPU.md](docs/CAMERA-ISP-VPU.md)) |
| Watchdog | Verificado (reinicio observado); no integrado en la recuperación automática |
| Gadget USB-NCM, consola serie | Compatible (gadget USB-NCM `192.168.42.1/24`; consola serie en `ttyS0`) |
| Térmico, PMIC, GPIO, I2C, SPI, UART | Parcialmente compatible |
| USB host/device | Planificado / parcialmente compatible |
| Audio, Ethernet | Planificados; la disponibilidad depende de la variante de placa |
| Cadena de arranque / recuperación | Parcialmente compatible - inventario de `/boot`, copia/verificación y restauración; sin respaldo automático de arranque |
| Detección de perfil de hardware | Compatible |

Véase [docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md) para el alcance exacto
de las pruebas, los límites de medición y los enlaces a las evidencias.

## Documentación

Índice completo de documentos: [docs/README.md](docs/README.md).

| Documento | Contenido |
| --- | --- |
| [Resumen de instalación](docs/INSTALLATION.md) | Primer arranque, vías de conexión, configuración de APT, corrección del heartbeat de C906L mediante APT |
| Guías de instalación | [Guía de instalación Windows/Linux/macOS, 6 idiomas + prompts](docs/INSTALLER-WINDOWS-LINUX-MACOS.md) - [tarjeta SD](docs/INSTALL-SD.md) - [eMMC](docs/INSTALL-EMMC.md) - [Debian 13 existente](docs/INSTALL-DEBIAN.md) - [prompts para asistentes de IA](docs/AI-INSTALL-PROMPTS.md) |
| [Matriz de compatibilidad de hardware](docs/HARDWARE-MATRIX.md) | Componentes verificados / compatibles / experimentales / planificados, límites de medición |
| [Estado y manifiesto de release](docs/RELEASE-MANIFEST.md) | Versiones APT publicadas, imágenes compiladas, evidencias de validación, asuntos abiertos |
| [Notas de versión 0.3.1](docs/RELEASE-NOTES-0.3.1.md) | Contenido de `v0.3.1` (2027-01-01), estado de validación y postmortem del root bloqueado de v0.3.0 |
| [Notas de versión 0.3.0](docs/RELEASE-NOTES-0.3.0.md) | Contenido de `v0.3.0` (2026-12-31); bloqueo conocido (root bloqueado), sustituido por 0.3.1 |
| [Notas de versión 0.2.0](docs/RELEASE-NOTES-0.2.0.md) | Contenido de `v0.2.0-rc1` / `v0.2.0-rc2` y las correcciones del 2026-12-29 |
| [Arquitectura](docs/ARCHITECTURE.md) | Componentes del sistema, empaquetado y cadena de arranque |
| [Política de actualizaciones](docs/UPDATE-POLICY.md) - [Recuperación](docs/RECOVERY.md) | Actualizaciones, rollback, restauración de fábrica y recuperación |
| [Seguridad](docs/SECURITY.md) | Firmado del repositorio, política de inicio de sesión, exención de GhostWrite, notificación |
| [Inventario de cámara / ISP / VPU](docs/CAMERA-ISP-VPU.md) - [Bluetooth AIC8800](docs/AIC8800-BLUETOOTH.md) | Notas de investigación y planes para futuro soporte de hardware |
| [Hoja de ruta](docs/ROADMAP.md) | Trabajo planificado |
| [Licencias](docs/LICENSES.md) - [Fuentes GPL y de terceros](docs/GPL-SOURCES.md) - [Marca](assets/branding/README.md) | Licencias, oferta de fuentes y términos del logotipo |

## Noticias

Las noticias y anuncios de release de CorBian se publican en el sitio web de
CorBian (un proyecto de [CorCor.org](https://corcor.org/)):

- [Índice de noticias](https://corbian.corcor.org/es/news/) - también en [inglés](https://corbian.corcor.org/news/), [alemán](https://corbian.corcor.org/de/news/), [chino](https://corbian.corcor.org/zh/news/), [francés](https://corbian.corcor.org/fr/news/), [ruso](https://corbian.corcor.org/ru/news/)
- **CorBian 0.3.1 publicado - imágenes SD y eMMC verificadas con Bluetooth, correcciones de C906L y nuevas herramientas de diagnóstico (2027-01-01):**
  [Inglés](https://corbian.corcor.org/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth/) |
  [Alemán](https://corbian.corcor.org/de/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-de/) |
  [Chino](https://corbian.corcor.org/zh/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-zh/) |
  [Francés](https://corbian.corcor.org/fr/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-fr/) |
  [Español](https://corbian.corcor.org/es/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-es/) |
  [Ruso](https://corbian.corcor.org/ru/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-ru/)
- [Imágenes CorBian 0.3.1 para tarjeta SD y eMMC: instalar Debian 13 en el Milk-V Duo S (guía de instalación)](https://corbian.corcor.org/news/corbian-sd-emmc-images-validated-debian-13-milk-v-duo-s/)

## Integración continua

El flujo de trabajo [`repository-checks`](.github/workflows/repo-check.yml) se
ejecuta en cada push y pull request: comprobaciones de repositorio y licencias,
suites de pruebas de shell obligatorias y la comprobación reproducible de los
paquetes base. La insignia de arriba muestra el último resultado en `main`.

## Licencias

Los componentes originales de CorBian cubiertos por la CorBian Personal Use
License 1.1 (CPUL-1.1) están disponibles bajo un modelo de licencia dual.
CPUL-1.1 es source-available, no open source OSI: mantiene CorBian abierto para
particulares, trabajo de investigación y desarrollo de prototipos, mientras
protege el valor de la tecnología desarrollada internamente para producción y
uso comercial.

- **Edición personal:** gratuita para uso privado y no comercial por particulares.
- **Uso de investigación y prototipos:** gratuito y concedido automáticamente
  (sin aprobación previa) para personas físicas y organizaciones (incluidas
  universidades, instituciones de investigación, escuelas y empresas) para
  investigación no comercial, docencia, trabajos de estudiantes, evaluación y
  desarrollo de prototipos y pruebas de concepto.
- **Edición profesional:** licencia escrita separada, aplicable cuando se
  venden, alquilan o entregan a terceros dispositivos, imágenes o productos con
  componentes de CorBian, cuando el Software o un prototipo se opera
  productivamente, o para cualquier otro uso de producción o comercial.

Los forks, parches y builds de prueba no comerciales creados bajo el uso
personal o el uso de investigación y prototipos pueden publicarse (p. ej. en
GitHub o para una tesis) con reconocimiento claro de CorBian, inclusión de esta
licencia y modificaciones marcadas. La reventa comercial, redistribución o
republicación fuera del uso personal o de investigación y prototipos requiere
permiso previo por escrito.

El módulo de kernel mailbox de CorBian (`kernel/mailbox/`), los parches y la
configuración del kernel están bajo GPL-2.0-only por compatibilidad con Linux.
El controlador TPU (`cv181x_tpu`) está bajo GPL-2.0-or-later. Debian, Linux,
U-Boot, OpenSBI y otros componentes de terceros conservan sus licencias
originales. Los nombres y logotipos de CorBian son activos de marca y no están
cubiertos por CPUL-1.1. Véase [LICENSE](LICENSE), [NOTICE](NOTICE),
[docs/LICENSES.md](docs/LICENSES.md), [docs/GPL-SOURCES.md](docs/GPL-SOURCES.md)
y [assets/branding/README.md](assets/branding/README.md).

## Preguntas frecuentes (FAQ)

**¿Qué es CorBian?**
CorBian es una distribución Linux Debian 13 (Trixie) para el Milk-V Duo S
(Sophgo SG2000, RISC-V de 64 bits). Combina el espacio de usuario estándar
Debian 13 `riscv64` con paquetes específicos para el Duo S de kernel y árbol de
dispositivos, initramfs mínimo, configuración de arranque, paquetes de hardware,
herramientas de actualización y recuperación, imágenes de instalación SD y eMMC
validadas, y un repositorio APT firmado con GPG. CorBian forma parte de
[CorCor.org](https://corcor.org/).

**¿Qué hardware admite CorBian?**
CorBian se prueba y valida en hardware en el Milk-V Duo S (Sophgo SG2000,
512 MB de RAM, T-Head C906 + C906L, RISC-V de 64 bits). El Duo S es la
plataforma de referencia que representa a la familia RISC-V de Sophgo (CV1800B,
SG2002, SG2000, CV181x; p. ej. Milk-V Duo 64M, Duo 256M, Duo S y placas Sophgo
compatibles); los demás miembros de la familia son objetivos de portabilidad y
aún no están validados en hardware. El estado actual por componente está en la
[matriz de hardware](docs/HARDWARE-MATRIX.md) y en el
[estado de validación](#estado-de-validación).

**¿Cómo instalo CorBian en el Milk-V Duo S (tarjeta SD o eMMC)?**
Tarjeta SD: descargar `CorBian-DuoS-riscv64-sd.img.xz` y `SHA256SUMS` del
[release v0.3.1](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1),
verificar la suma, escribir la imagen en bruto en toda la tarjeta microSD (por
ejemplo con `xz -dc` + `dd` en Linux/macOS, balenaEtcher o Raspberry Pi Imager
en Windows), insertar la tarjeta y conectar la alimentación USB-C. eMMC:
flashear `CorBian-DuoS-riscv64-emmc-usb.zip` con el procedimiento oficial de
Milk-V CviBurn/CviUsbDownload. El primer inicio de sesión es `root` / `corcor`;
la contraseña está caducada y debe cambiarse en el primer inicio de sesión.
Véase la [guía SD](docs/INSTALL-SD.md), la [guía eMMC](docs/INSTALL-EMMC.md),
la [guía de instalación en 6 idiomas para Windows/Linux/macOS](docs/INSTALLER-WINDOWS-LINUX-MACOS.md)
y los [prompts de IA para copiar y pegar](docs/AI-INSTALL-PROMPTS.md). Los
sistemas Debian 13 existentes pueden añadir en su lugar el repositorio APT
firmado ([guía Debian](docs/INSTALL-DEBIAN.md)).

**¿Cuál es la diferencia entre CorBian y Armbian?**
CorBian es una distribución Debian 13 (Trixie) independiente para el Milk-V Duo
S y no es un remix de Armbian: no usa ningún repositorio de paquetes, capa de
runtime ni feed de paquetes de Armbian, construye su espacio de usuario a partir
de instantáneas oficiales de Debian fijadas y aporta sus propios paquetes de
kernel y árbol de dispositivos, imágenes SD/eMMC completas, repositorio APT
firmado y herramientas de actualización/recuperación. El trabajo del kernel
parte de Linux 7.3.10 más el conjunto de parches de Sophgo/Armbian, que sigue
siendo GPL-2.0 y está acreditado en [docs/GPL-SOURCES.md](docs/GPL-SOURCES.md).
Armbian es una distribución comunitaria separada con sus propias imágenes,
paquetes y canales de soporte.

**¿Qué kernel arrancan las imágenes CorBian 0.3.1?**
Tanto la imagen SD como la eMMC de v0.3.1 arrancan el kernel XTheadVector
experimental `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2` (VLEN 128).
XTheadVector es experimental: las comprobaciones de placa (24/24) y los
benchmarks (32/32) pasaron el 2026-12-27/28, los resultados dependen de la carga
y no se afirma ninguna aceleración general ni garantía de seguridad; una
revisión independiente de la exención experimental de GhostWrite está abierta.
El repositorio APT mantiene ambos canales de kernel en el componente
`experimental` con Pin-Priority -10, de modo que APT solo los instala o
actualiza por versión exacta; este pin de APT es independiente del kernel ya
arrancado por una imagen. El kernel conservador `7.3.10-corevo` `1.0.0` (sin
XTheadVector) es un paquete APT experimental separado para instalaciones Debian
existentes (validado en placa el 2026-12-28, PASS=38 FAIL=0 SKIP=1) y no es el
kernel arrancado por las imágenes v0.3.1. Véase
[docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md) y
[docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md).

**¿Es CorBian open source?**
Las obras originales de CorBian usan CPUL-1.1, una licencia source-available (no
es una licencia open source OSI). Los parches/configuración del kernel de Linux
y el módulo mailbox son GPL-2.0-only, el controlador TPU es GPL-2.0-or-later, y
Debian, Linux, U-Boot, OpenSBI y otros componentes de terceros conservan sus
licencias originales. Véase [docs/LICENSES.md](docs/LICENSES.md).

**¿Cuál es el estado de Bluetooth en CorBian 0.3.1?**
El controlador Bluetooth AIC8800 `hci0` está activo en las imágenes SD y eMMC
v0.3.1 (`bluetooth.service` y `corbian-btattach.service` activos, BlueZ,
`aic8800_btlpm`). Los datos BLE-GATT se verificaron 32/32 en 0.3.1. El audio
Bluetooth, el pairing con un dispositivo remoto y SPP no están validados ni se
afirman. Véase [docs/AIC8800-BLUETOOTH.md](docs/AIC8800-BLUETOOTH.md).

**¿CorBian admite cámara, ISP o VPU?**
No. CorBian 0.3.1 no tiene soporte de cámara, ISP ni VPU: no hay integrado
ningún controlador o parche Sophgo/Cvitek VI, ISP o VPSS, y los módulos de
sensor V4L2 no tienen receptor CSI/ISP del lado host.
[docs/CAMERA-ISP-VPU.md](docs/CAMERA-ISP-VPU.md) es solo un inventario y un
plan; el soporte de cámara/ISP/VPU es trabajo futuro.

**¿Cuál es el estado de validación en hardware de 0.3.1?**
Las imágenes SD y eMMC exactas de v0.3.1 se validaron en un Milk-V Duo S el
2027-01-01 (ambos medios arrancados, cambio forzado de contraseña, doctor 17/17
PASS, heartbeat de C906L/mailbox-ping, Bluetooth, WLAN/SSH, APT). La ruta USB
BootROM de CviBurn no se ejecutó para el paquete eMMC 0.3.1 (en su lugar,
escritura en bruto de la imagen exacta con verificación de lectura posterior).
El pairing/audio/SPP de Bluetooth y la transferencia de datos USB-NCM no están
validados. El estado solo se actualiza con evidencia real de la placa - los
resultados de host o emulados nunca cuentan como validación en hardware.

**¿Puedo usar CorBian gratis para investigación, docencia o prototipos?**
Sí. CPUL-1.1 incluye el uso gratuito de investigación y prototipos, concedido
automáticamente por el texto de la licencia - no se necesita aprobación previa,
registro ni acuerdo escrito. Cubre a personas físicas y organizaciones
(incluidas universidades, instituciones de investigación, escuelas, asociaciones
y empresas) para investigación no comercial, docencia, trabajos de estudiantes
y tesis, evaluación, testing, estudios de viabilidad y el desarrollo,
modificación y prueba de prototipos y pruebas de concepto (incluido el
prototipado interno en empresas).

**¿Cuándo necesito la Edición profesional?**
Se requiere una licencia escrita de pago separada en cuanto un dispositivo,
imagen o producto con componentes de CorBian se vende, alquila o se entrega de
cualquier otro modo a terceros, cuando el Software o un prototipo se opera
productivamente (por ejemplo como servidor, pasarela o servicio de atención al
cliente), o para cualquier otro uso de producción o comercial - véase
[LICENSES/CPUL-1.1.txt](LICENSES/CPUL-1.1.txt).

**¿Puedo publicar mi fork, mis parches o una imagen de prueba?**
Sí - los forks, parches, versiones modificadas y builds experimentales o de
prueba (incluidas imágenes de prueba reproducibles) no comerciales creados bajo
el uso personal o el uso de investigación y prototipos pueden publicarse (p. ej.
en un repositorio público o para una tesis) siempre que se reconozca claramente
a CorBian y al Proyecto CorBian, se incluya la licencia CPUL-1.1, los archivos
modificados permanezcan bajo CPUL-1.1 y la publicación se mantenga dentro del
uso personal o del uso de investigación y prototipos. La reventa comercial la
redistribución o la republicación fuera de estos usos gratuitos requiere
permiso previo por escrito.

## Contacto

Informes de seguridad y solicitudes de fuentes GPL: `apt@corcor.org`

**Idiomas:** [English](README.md) | [Deutsch](README.de.md) | [简体中文](README.zh.md) | [Français](README.fr.md) | [Español](README.es.md) | [Русский](README.ru.md)
