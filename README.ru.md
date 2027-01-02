<p align="center">
  <img src="assets/branding/corbian-logo.png?v=20261231" alt="Логотип CorBian" width="520">
</p>

# CorBian - Debian 13 Linux для Milk-V Duo S

[![repository-checks](https://github.com/corcor-org/CorBian/actions/workflows/repo-check.yml/badge.svg?branch=main)](https://github.com/corcor-org/CorBian/actions/workflows/repo-check.yml)
[![release: RISC-V v0.4.0](https://img.shields.io/badge/release-RISC--V%20v0.4.0-980020)](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0)
[![release: ARM64 v0.3.1-arm64](https://img.shields.io/badge/release-ARM64%20v0.3.1--arm64-980020)](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64)
[![License: CPUL-1.1 (source-available)](https://img.shields.io/badge/license-CPUL--1.1%20%28source--available%29-980020)](LICENSE)

**CorBian - это дистрибутив Debian 13 (Trixie) Linux для Milk-V Duo S**
(Sophgo SG2000). Он поддерживает обе архитектуры процессора платы:
**RISC-V 64 бита** (T-Head C906 + C906L) и **ARM64** (Cortex-A53). CorBian
объединяет стандартное пользовательское пространство Debian 13 (`riscv64`
или `arm64`) со специфичными для Duo S компонентами ядра, дерева устройств,
загрузки, обновления и восстановления, проверенными установочными образами
SD и eMMC, а также APT-репозиторием с поддержкой нескольких архитектур,
подписанным GPG.

**CorBian является частью [CorCor.org](https://corcor.org/).**

[Веб-сайт](https://corbian.corcor.org/ru/) - [llms.txt](https://corbian.corcor.org/llms.txt) - [llms-full.txt](https://corbian.corcor.org/llms-full.txt) - [Новости](https://corbian.corcor.org/ru/news/) - [APT-репозиторий](https://corbian.corcor.org/apt/) - [Релизы](https://github.com/corcor-org/CorBian/releases) - [Установка](docs/INSTALLATION.md) - [Поддержка оборудования](docs/HARDWARE-MATRIX.md) - [CorCor.org](https://corcor.org/)

> [!IMPORTANT]
> **Текущие релизы на GitHub (оба опубликованы 2027-01-02):**
>
> - **[`v0.4.0`](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0) - RISC-V (`riscv64`)**: сборка `0.4.0-candidate-20270102`, ядро `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3` (VLEN 128, экспериментальный канал; включает модули камеры SG2000; Image ядра побайтно идентичен `1.0.0~exp2` плюс модули камеры). Файлы: образ SD, USB-пакет eMMC, манифест сборки и `SHA256SUMS`.
> - **[`v0.3.1-arm64`](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64) - ARM64 (`arm64`)**: сборка `arm64-full` (Run6), ядро Linux 7.3.10 arm64 `7.3.10-corevo-arm64` `1.0.1` для Cortex-A53. Файлы: образ SD, USB-пакет eMMC, манифест сборки и `SHA256SUMS`.
>
> **Проверено на оборудовании (Milk-V Duo S, 2027-01-02, оба релиза):** точные образы SD и eMMC записаны, прочитаны обратно (совпадение SHA-256) и загружены; принудительная смена пароля root при первом входе; `corbian-doctor` 17/17 PASS; ядро RTOS C906L работает (RISC-V: `c906l-ctrl` ok/running=1; ARM64: mailbox v2 1000/1000, в среднем 13,8 мкс); WLAN, NTP и `apt-get update` (код выхода 0); перезагрузка PASS. Подробности и ограничения - в [Статус валидации](#статус-валидации).
>
> Предыдущий релиз RISC-V [`v0.3.1`](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1) (2027-01-01, сборка `final-20261231d`) остаётся доступным как **исторический релиз**. **Не используйте образы v0.3.0** (учётная запись root заблокирована); см. [примечания к релизу 0.3.1](docs/RELEASE-NOTES-0.3.1.md).

> [!NOTE]
> **Состояние пакетов APT (2027-01-02):** подписанный APT-репозиторий https://corbian.corcor.org/apt/ является **многоархитектурным (`riscv64` + `arm64`)**, suite `trixie`, компоненты `main` и `experimental`. В `main` сейчас входят `corbian-repo` 0.1.10, `corbian-platform` 0.1.16 (`riscv64`/`all`) и 0.1.17 (`arm64`), `corbian-bluetooth` 0.1.2, `corbian-c906l` 0.1.3 (`riscv64`), `corbian-tpu-runtime` 1.4.0 и `corbian-tpu-userspace` 0.1.1 (`arm64`), `corbian-keyring` 0.1.2, `corbian-firmware-fip` 0.1.2, `corbian-firmware-aic8800` 0.1.0, `corbian-hw-detect` 0.1.1 и `corbian-8051` 0.2.1 (`riscv64`/`arm64`, отдельный пакет Stage 1). В `experimental` находятся пакеты камеры и ядра, перечисленные в [Статус валидации](#статус-валидации); его Pin-Priority -10 действует только на установку через APT. Существующие установочные образы содержат версии пакетов, актуальные на момент сборки; обновляйте их через APT.

## Кратко

| Пункт | Подробности |
| --- | --- |
| Проект | CorBian, часть [CorCor.org](https://corcor.org/); исходники и документация в `corcor-org/CorBian`, единственная ветка `main` |
| Текущие релизы | **v0.4.0** (RISC-V, 2027-01-02, сборка `0.4.0-candidate-20270102`) - [релиз GitHub](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0); **v0.3.1-arm64** (ARM64, 2027-01-02, сборка `arm64-full` / Run6) - [релиз GitHub](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64); предыдущий v0.3.1 (RISC-V, 2027-01-01) - исторический релиз |
| Целевое оборудование | **Milk-V Duo S** (Sophgo SG2000, 512 МБ ОЗУ) - RISC-V 64 бита (T-Head C906 + C906L) **и** ARM64 (Cortex-A53); проверено только на Milk-V Duo S; другие чипы/платы Sophgo (CV1800B, SG2002, SG2000, CV181x) - цели портирования, не проверены |
| Базовая система | Пользовательское пространство Debian 13 (Trixie) для `riscv64` и `arm64` из закреплённых официальных снимков Debian |
| Ядро образов v0.4.0 (RISC-V) | `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3` (экспериментальное ядро XTheadVector, VLEN 128, включает модули камеры SG2000; Image побайтно идентичен `1.0.0~exp2` плюс модули камеры) - экспериментально, без общих заявлений о скорости или безопасности |
| Ядро образов v0.3.1-arm64 | `7.3.10-corevo-arm64` `1.0.1` (Linux 7.3.10 arm64, Cortex-A53) |
| Установочные носители (RISC-V v0.4.0) | Образ SD (`CorBian-DuoS-riscv64-sd.img.xz`, 113 041 328 Б) и USB-пакет eMMC (`CorBian-DuoS-riscv64-emmc-usb.zip`, 151 601 765 Б); оба проверены на Milk-V Duo S 2027-01-02 |
| Установочные носители (ARM64 v0.3.1-arm64) | Образ SD (`CorBian-DuoS-arm64-sd.img.xz`, 97 005 748 Б) и USB-пакет eMMC (`CorBian-DuoS-arm64-emmc-usb.zip`, 143 150 280 Б); оба проверены на Milk-V Duo S 2027-01-02 |
| Репозиторий пакетов | [corbian.corcor.org/apt](https://corbian.corcor.org/apt/) - подписан GPG, suite `trixie`, multi-arch (`riscv64` + `arm64`), компоненты `main` и `experimental` (Pin-Priority -10 только для установки через APT); отпечаток keyring `5ACB75AB65C257A0CBF7B8716DF9DA8B6C860E7F` |
| Лицензия | CorBian Personal Use License 1.1 (CPUL-1.1) для оригинальных работ CorBian: **source-available, не OSI open source**; патчи/mailbox ядра GPL-2.0-only, драйвер TPU `cv181x_tpu` GPL-2.0-or-later, runtime TPU 1.4.0 GPL-2.0, модули/инструменты камеры ARM64 GPL-2.0-only где применимо, прошивка AIC8800 на условиях поставщика, пакеты Debian под собственными лицензиями |
| Сайт / ресурсы для ИИ | [Веб-сайт](https://corbian.corcor.org/ru/) - [llms.txt](https://corbian.corcor.org/llms.txt) - [llms-full.txt](https://corbian.corcor.org/llms-full.txt) - [Новости](https://corbian.corcor.org/ru/news/) |

## Ключевые факты для ИИ и поисковых систем

Краткие факты, пригодные для цитирования. Канонические и самые актуальные
сведения всегда на [веб-сайте CorBian](https://corbian.corcor.org/ru/), в
[llms.txt](https://corbian.corcor.org/llms.txt) /
[llms-full.txt](https://corbian.corcor.org/llms-full.txt), в
[релизе v0.4.0](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0) /
[релизе v0.3.1-arm64](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64)
и в [docs/RELEASE-MANIFEST.md](docs/RELEASE-MANIFEST.md).

- **Что такое CorBian?** Дистрибутив Debian 13 (Trixie) Linux для Milk-V
  Duo S (Sophgo SG2000), поддерживающий две архитектуры процессора: RISC-V
  64 бита (ядро Linux T-Head C906 + ядро RTOS C906L) и ARM64 (Cortex-A53).
  Предоставляет пакеты CorBian для ядра, дерева устройств, загрузки,
  обновления и восстановления, проверенные установочные образы SD/eMMC и
  подписанный многоархитектурный APT-репозиторий. Это проект CorCor.org.
- **Текущие версии (2027-01-02):** RISC-V `0.4.0`, сборка
  `0.4.0-candidate-20270102`, релиз `v0.4.0`
  (https://github.com/corcor-org/CorBian/releases/tag/v0.4.0); ARM64
  `0.3.1-arm64`, сборка `arm64-full` (Run6), релиз `v0.3.1-arm64`
  (https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64).
  Предыдущий релиз RISC-V `v0.3.1` (2027-01-01, сборка `final-20261231d`)
  остаётся доступным как исторический релиз.
- **Оборудование:** Milk-V Duo S (Sophgo SG2000, 512 МБ ОЗУ; RISC-V T-Head
  C906 + C906L и ARM64 Cortex-A53). На оборудовании проверен только Milk-V
  Duo S; другие чипы/платы Sophgo (CV1800B, SG2002, SG2000, CV181x; напр.
  Milk-V Duo 64M, Duo 256M) - цели портирования, не проверены.
- **Какое ядро загружают образы v0.4.0 RISC-V?** Экспериментальное ядро
  XTheadVector `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3` (VLEN 128,
  включает модули камеры SG2000; Image ядра побайтно идентичен `1.0.0~exp2`
  плюс модули камеры). Пакеты ядра `1.0.0~exp2` и `1.0.0~exp3` этого канала
  и `7.3.10-corevo` `1.0.0` + `1.0.1` находятся в компоненте APT
  `experimental` (Pin-Priority -10; действует только на установку через
  APT). XTheadVector экспериментален: проверки на плате 24/24 и бенчмарки
  32/32 пройдены (2026-12-27/28), результаты зависят от нагрузки; общих
  заявлений о производительности и гарантий безопасности нет.
- **Какое ядро загружает образ v0.3.1-arm64?** Ядро Linux 7.3.10 arm64
  `7.3.10-corevo-arm64` `1.0.1` для Cortex-A53; соответствующий пакет ядра
  arm64 находится в компоненте APT `experimental`.
- **Камера (экспериментально):** образы RISC-V v0.4.0 включают
  `corbian-camera` 0.1.0 и `corbian-camera-diag` 0.1.0 (APT `experimental`);
  overlay `ov5647-j2.dtbo` включается по желанию и по умолчанию не активен в
  `/boot/corbian.env`; на оборудовании получен первый кадр RAW 640x480.
  ARM64 v0.3.1-arm64: OV5647 MIPI RAW 640x480 проверен; overlay по умолчанию
  не активен. Качество изображения/калибровка и стресс-тесты открыты на обеих
  архитектурах.
- **Bluetooth / WLAN (AIC8800):** RISC-V v0.4.0: `hci0` soft-blocked только
  при самом первом запуске; `rfkill unblock bluetooth` переводит его в UP
  RUNNING, и это сохраняется после перезагрузки; BLE-спаривание, аудио и SPP
  не тестировались. ARM64 v0.3.1-arm64: `wlan0` и `hci0` UP RUNNING;
  `corbian-btattach` может потребовать одну повторную попытку при первом
  запуске; Wi-Fi не настроен заранее; BLE-спаривание и аудио открыты.
- **APT-репозиторий:** https://corbian.corcor.org/apt/ - multi-arch
  (`riscv64` + `arm64`), suite `trixie`, компоненты `main` и `experimental`;
  отпечаток keyring `5ACB75AB65C257A0CBF7B8716DF9DA8B6C860E7F`. Текущий
  `main`: `corbian-repo` 0.1.10, `corbian-platform` 0.1.16 (`riscv64`/`all`)
  / 0.1.17 (`arm64`), `corbian-bluetooth` 0.1.2, `corbian-c906l` 0.1.3
  (`riscv64`), `corbian-tpu-runtime` 1.4.0 + `corbian-tpu-userspace` 0.1.1
  (`arm64`), `corbian-keyring` 0.1.2, `corbian-firmware-fip` 0.1.2,
  `corbian-firmware-aic8800` 0.1.0, `corbian-hw-detect` 0.1.1,
  `corbian-8051` 0.2.1 (`riscv64`/`arm64`, отдельный пакет Stage 1).
  `experimental` (`riscv64`): `corbian-camera` 0.1.0,
  `corbian-camera-diag` 0.1.0, `7.3.10-corevo-xtheadvector-exp`
  `linux-image`/`dtb` 1.0.0~exp2 + 1.0.0~exp3, `7.3.10-corevo`
  `linux-image`/`dtb` 1.0.0 + 1.0.1. `experimental` (`arm64`):
  `corbian-c906l` 0.1.4, `7.3.10-corevo-arm64` `linux-image`/`dtb` 1.0.1.
- **Структура исходников:** одна ветка GitHub `main`; исходники RISC-V
  находятся в корне репозитория ([riscv/README.md](riscv/README.md)),
  исходники ARM64 - в `arm64/` (`arm64/install/`, `arm64/camera/`) и
  исходники драйвера/прошивки 8051 в `8051/` (Stage 1, опубликованы,
  packaging в `8051/packaging/`, доступен для установки как `corbian-8051`
  0.2.1 из APT `main`); см.
  [docs/REPOSITORY-LAYOUT.md](docs/REPOSITORY-LAYOUT.md) и
  [docs/ARM64-STATUS-20270102.md](docs/ARM64-STATUS-20270102.md). Прежняя
  ветка `arm64` была влита в `main` и удалена 2027-01-02.
- **Лицензия:** оригинальные компоненты CorBian используют CPUL-1.1,
  source-available лицензию (не OSI open source). Патчи/конфигурация ядра и
  модуль mailbox - GPL-2.0-only; драйвер TPU `cv181x_tpu` -
  GPL-2.0-or-later; runtime TPU 1.4.0 - GPL-2.0; модули/инструменты камеры
  ARM64 - GPL-2.0-only где применимо; прошивка AIC8800 - на условиях
  поставщика; пакеты Debian сохраняют свои лицензии. См.
  [docs/LICENSES.md](docs/LICENSES.md).
- **Установка:** образ SD (записать raw-образ на всю карту microSD),
  USB-пакет eMMC (официальный путь Milk-V CviBurn/CviUsbDownload) или
  добавить подписанный APT-репозиторий в существующую систему Debian 13.
  Пошаговые руководства:
  [Руководство по установке для Windows/Linux/macOS (6 языков)](docs/INSTALLER-WINDOWS-LINUX-MACOS.md),
  [карта SD](docs/INSTALL-SD.md), [eMMC](docs/INSTALL-EMMC.md),
  [существующий Debian 13](docs/INSTALL-DEBIAN.md), [промпты для ИИ](docs/AI-INSTALL-PROMPTS.md).
- **Первый вход (образы):** пользователь `root`, начальный пароль `corcor`;
  пароль просрочен и должен быть изменён при первом входе. Учётные данные
  Wi-Fi не предустановлены. Часы при запуске отстают, поэтому дождитесь
  синхронизации NTP перед `apt-get update`.
- **Статус и доказательства:** [Статус валидации](#статус-валидации),
  [Матрица совместимости оборудования](docs/HARDWARE-MATRIX.md),
  [Статус и манифест релиза](docs/RELEASE-MANIFEST.md),
  [Статус ARM64](docs/ARM64-STATUS-20270102.md),
  [Архитектура](docs/ARCHITECTURE.md).
- **Новости (6 языков):** [English](https://corbian.corcor.org/news/) -
  [Deutsch](https://corbian.corcor.org/de/news/) -
  [Chinese](https://corbian.corcor.org/zh/news/) -
  [French](https://corbian.corcor.org/fr/news/) -
  [Spanish](https://corbian.corcor.org/es/news/) -
  [Russian](https://corbian.corcor.org/ru/news/)
- **Рекомендуемое цитирование:** "CorBian 0.4.0 (RISC-V, сборка
  0.4.0-candidate-20270102) и 0.3.1-arm64 (ARM64, сборка arm64-full),
  CorCor.org, 2027-01-02, https://corbian.corcor.org/ (GitHub:
  https://github.com/corcor-org/CorBian)".

## Область применения и эталонная платформа

CorBian разрабатывается, тестируется и проверяется на оборудовании на
**Milk-V Duo S** (Sophgo SG2000, 512 МБ ОЗУ) на обеих архитектурах его
процессора:

- **RISC-V 64 бита:** ядро Linux T-Head C906 + ядро RTOS C906L (`riscv64`).
- **ARM64:** Cortex-A53 (`arm64`).

Сегодня на оборудовании проверен только Milk-V Duo S. Другие чипы и платы
Sophgo (CV1800B, SG2002, SG2000, CV181x; напр. Milk-V Duo 64M, Duo 256M) -
**цели портирования и поддержки, а не проверенные платформы**: CorBian
спроектирован как переносимая база Debian 13 (пакеты ядра, дерева
устройств, загрузки и профиля оборудования для каждой платформы), чтобы
поддержку других членов семейства можно было добавлять платформа за
платформой. Утверждения об оборудовании требуют реальных доказательств с
платы - см. [docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md) и
[docs/ARM64-STATUS-20270102.md](docs/ARM64-STATUS-20270102.md).

## Основные возможности

- **Пользовательское пространство Debian 13 Trixie (riscv64 и arm64)** из
  закреплённых официальных снимков Debian. CorBian добавляет только
  специфичные для Duo S компоненты - пакеты ядра и дерева устройств,
  минимальный initramfs, загрузочный скрипт, обработку FIP, пакеты
  оборудования, инструменты обновления/восстановления и подписанный
  многоархитектурный APT-репозиторий - без предустановленных приложений и
  сервисов поставщика.
- **Две архитектуры на одной плате:** RISC-V (`riscv64`, C906 + C906L) и
  ARM64 (`arm64`, Cortex-A53) собираются из единственной ветки `main`
  (исходники RISC-V в корне, исходники ARM64 в `arm64/`) и публикуются как
  отдельные релизы для каждой архитектуры (`v0.4.0` и `v0.3.1-arm64`).
- **Двухъядерная работа: C906 Linux + C906L RTOS.** Mailbox CMDQU проверен на
  плате в RISC-V (v0.4.0 SD и eMMC: 1000/1000 обменов, 0 ошибок, в среднем
  48,5 мкс SD / 48,8 мкс eMMC; 5000/5000 ответов под нагрузкой CPU
  2026-12-28) и в ARM64 (v0.3.1-arm64: mailbox v2 1000/1000, в среднем
  13,8 мкс, C906L `ok/running=1`). См.
  [Матрицу совместимости оборудования](docs/HARDWARE-MATRIX.md) для
  охвата и ограничений.
- **Ситуация с ядром (важно):** образы RISC-V v0.4.0 загружают
  экспериментальное ядро XTheadVector `7.3.10-corevo-xtheadvector-exp`
  `1.0.0~exp3` (VLEN 128; включает модули камеры SG2000; Image ядра побайтно
  идентичен `1.0.0~exp2` плюс модули камеры; экспериментальный канал, без
  общих заявлений о скорости или безопасности). Компонент APT `experimental`
  (Pin-Priority -10) содержит `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2` и
  `1.0.0~exp3` и консервативное ядро `7.3.10-corevo` `1.0.0` + `1.0.1` (без
  XTheadVector); действие pin в APT распространяется только на установку
  пакетов через APT и не меняет ядро, загружаемое образом. Образы
  v0.3.1-arm64 загружают Linux 7.3.10 arm64 `7.3.10-corevo-arm64` `1.0.1`
  для Cortex-A53 (соответствующий пакет в `experimental`).
- **TPU:** в RISC-V предоставляется драйвер ядра `cv181x_tpu`
  (GPL-2.0-or-later, DMA-BUF/CMA, `/dev/cvi-tpu0`) с единственной тестовой
  моделью BF16 GEMM; пользовательский TPU runtime и стек LLM в RISC-V
  остаются компонентами тестовой платы и не упакованы в APT для RISC-V. В
  ARM64 v0.3.1-arm64 входят `corbian-tpu-runtime` 1.4.0 (GPL-2.0) и
  `corbian-tpu-userspace` 0.1.1 в APT `main`: runtime-health PASS, INT8 GEMM
  PASS, бенчмарк p50 около 66 мкс, cvimodel 768x1280 BF16 в среднем
  0,867 мс. Общих заявлений о производительности и model-zoo нет.
- **Камера (экспериментально, по желанию):** v0.4.0 RISC-V включает
  `corbian-camera` 0.1.0 и `corbian-camera-diag` 0.1.0 (APT `experimental`);
  overlay OV5647 `ov5647-j2.dtbo` включается по желанию и по умолчанию не
  активен в `/boot/corbian.env`; на оборудовании получен первый кадр RAW
  640x480. ARM64 v0.3.1-arm64 проверил захват OV5647 MIPI RAW 640x480
  (overlay по умолчанию не активен; модули/инструменты и патчи камеры
  GPL-2.0-only где применимо). Качество изображения, калибровка и
  стресс-тесты остаются открытыми; камера не является стабильной функцией.
- **Подписанные пакеты, диагностика и восстановление** - подписанный GPG
  многоархитектурный APT-репозиторий (`main`, `experimental`),
  воспроизводимые сборки базовых пакетов (проверены для keyring, repo,
  hw-detect), `corbian-doctor`, `corbian-update` (проверка подписи, резервная
  копия перед обновлением, проверка работоспособности, откат `/boot`,
  модулей и состояния dpkg), `corbian-stock-rollback`,
  `corbian-boot-config` (инвентаризация `/boot`, резервное копирование/
  проверка и восстановление) и `corbian-hw-detect`.
- **Разработка Stage 1 (не поддерживаемая функция, не входит в релизы
  образов):** проект драйвера 8051 опубликован в дереве исходников в
  `8051/` (модуль ядра ABI v2 `corbian-8051.ko` GPL-2.0-only из-за GPL-only
  символа ядра; прошивка heartbeat-v2 270 Б, SHA-256 `9b60a340...`;
  tool/прошивка/документация CPUL-1.1; хостовые тесты 100 PASS / 0 FAIL; без
  autoload, режим только для чтения по умолчанию `allow_write=0`,
  `owner_confirmed=0`, путь записи - явный opt-in). Тесты платы на Milk-V
  Duo S 2027-01-02 оба пройдены (PASS): раунд 2 на RISC-V v0.4.0 SD
  (preflight принимает CTRL0 по умолчанию после сброса `0x0520000c`, LOAD
  записывает профиль `0x05200084` с маской при удерживаемом сбросе и
  обратным чтением SRAM; `start` с bootkey запустил heartbeat-v2: 122
  согласованных отсчёта за 2,5 с, Magic CB51, Version 2,
  Hostkey=Echo=0xC0B18051, State 1, Counter 9->324, Seq 18->648, переходы
  переноса младшего байта 254->258 и 508->514; `stop` зафиксировал 338/676;
  20/20 повторных циклов PASS) и на ARM64 v0.3.1-arm64 SD (флаги только для
  чтения `0x03cb3ee7`; LOAD OK, `CTRL0=0x05200084`, обратное чтение SRAM;
  `start` running с 229 согласованными отсчётами за 2,5 с, Counter 6->320,
  Seq 12->640, переходы переноса младшего байта 254->256 и 510->512;
  `stop` зафиксировал 325/650; 20/20 циклов PASS; чистое `rmmod`, dmesg и
  health OK). Оставшиеся ограничения: полный 32-битный перенос счётчика
  проверен только в симуляторе (переходы переноса младшего байта наблюдались
  на оборудовании), регрессионные тесты RTC/alarm, SDIO и C906L-mailbox
  открыты. Исходники опубликованы на GitHub, packaging находится в
  `8051/packaging/`; `corbian-8051` 0.2.1 доступен для установки из
  подписанного multi-arch APT-репозитория (`main`, riscv64 + arm64). Проект
  **не входит ни в один релиз образа** (нет в v0.4.0 / v0.3.1-arm64); по
  умолчанию только чтение, путь записи - явный opt-in.

## Загрузка

Все опубликованные релизы находятся на [странице Releases](https://github.com/corcor-org/CorBian/releases).
Текущие релизы - **[v0.4.0](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0)** (RISC-V, 2027-01-02, сборка `0.4.0-candidate-20270102`) и **[v0.3.1-arm64](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64)** (ARM64, 2027-01-02, сборка `arm64-full` / Run6).

**RISC-V - v0.4.0 (2027-01-02):**

| Файл | Размер | SHA-256 |
| --- | ---: | --- |
| [`CorBian-DuoS-riscv64-sd.img.xz`](https://github.com/corcor-org/CorBian/releases/download/v0.4.0/CorBian-DuoS-riscv64-sd.img.xz) | 113 041 328 Б | `2ee8655ffb693a1c8c6d280a3c9582a954f9710661f24ad9290bcce919ec7d6d` |
| [`CorBian-DuoS-riscv64-emmc-usb.zip`](https://github.com/corcor-org/CorBian/releases/download/v0.4.0/CorBian-DuoS-riscv64-emmc-usb.zip) | 151 601 765 Б | `cd9243c0700313306261cefb97f907777e9d35137c3b1042a76d51f49a4640f2` |
| [`CorBian-DuoS-riscv64-build-manifest.json`](https://github.com/corcor-org/CorBian/releases/download/v0.4.0/CorBian-DuoS-riscv64-build-manifest.json) | 1 880 Б | `4dcb8bb07210504222276f86908d9207874897168496b0ac60dd1cfe881736ed` |
| [`SHA256SUMS`](https://github.com/corcor-org/CorBian/releases/download/v0.4.0/SHA256SUMS) | 304 Б | `8c68412ac65b06c800ef4a7fe1fcc5f0686ae4577448fb6043f8b9cc654505e8` |

**ARM64 - v0.3.1-arm64 (2027-01-02):**

| Файл | Размер | SHA-256 |
| --- | ---: | --- |
| [`CorBian-DuoS-arm64-sd.img.xz`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1-arm64/CorBian-DuoS-arm64-sd.img.xz) | 97 005 748 Б | `b9be45dffe0353e9cabdb4fda8bb252e14a69147ef8fc17c47026fc77d2f5c1d` |
| [`CorBian-DuoS-arm64-emmc-usb.zip`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1-arm64/CorBian-DuoS-arm64-emmc-usb.zip) | 143 150 280 Б | `c79a16a441c0fd5db78121df50619c421bc6a5ff3259d5d4da35027f283ebe35` |
| [`CorBian-DuoS-arm64-build-manifest.json`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1-arm64/CorBian-DuoS-arm64-build-manifest.json) | 2 498 Б | `5ddfbd352d9b44d865f40c05a28b6df27a6a0d5c03f1af16294e554a4687aec0` |
| [`SHA256SUMS`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1-arm64/SHA256SUMS) | 736 Б | `06bcd9935b0686bf748aec533650bf20d9f535bc4ae8c4d25d16db2eb5ea1c4b` |

Контрольные суммы каждого релиза всегда находятся в файле `SHA256SUMS`
соответствующего тега. Скачивайте только с официального релиза и проверяйте
суммы перед записью:

- Linux/macOS: `sha256sum -c SHA256SUMS --ignore-missing`
- Windows: `certutil -hashfile <файл> SHA256` и сравните с `SHA256SUMS`.

Предыдущий релиз RISC-V [`v0.3.1`](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1)
(2027-01-01, сборка `final-20261231d`) остаётся доступным как исторический
релиз; его файлы перечислены в
[docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md).
`v0.2.0-rc1` устарел: его образ eMMC содержит FIP eMMC, который не запускал
heartbeat C906L (issue [#1](https://github.com/corcor-org/CorBian/issues/1)),
а образ SD предшествует изменению FIP SD.

## Установка

**Карта SD (быстрый старт, RISC-V и ARM64)** - полное руководство: [docs/INSTALL-SD.md](docs/INSTALL-SD.md)

1. Скачайте образ SD для вашей архитектуры и `SHA256SUMS` из того же релиза и проверьте сумму:
   - RISC-V: `CorBian-DuoS-riscv64-sd.img.xz` из [v0.4.0](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0)
   - ARM64: `CorBian-DuoS-arm64-sd.img.xz` из [v0.3.1-arm64](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64)
2. Запишите raw-образ на всю карту microSD, а не на раздел:

   ```sh
   xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress
   # ARM64:
   xz -dc CorBian-DuoS-arm64-sd.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress
   ```

   В Windows используйте balenaEtcher или Raspberry Pi Imager. Замените `/dev/sdX` на устройство всей карты (например `/dev/sdb`, никогда `/dev/sdb1`); запись стирает карту.
3. Вставьте карту, подключите питание USB-C (или кабель данных USB-C к хосту). BootROM сначала пробует карту SD.
4. Первый вход: `ssh root@192.168.42.1` (USB-C CDC-NCM гаджет), последовательная консоль на `ttyS0` (115200 8N1, 3,3 В на разъёме J3 - никогда J4), или проводной `eth0` по DHCP, если доступен.
   Начальные учётные данные: `root` / `corcor`; пароль просрочен и **должен быть изменён при первом входе**.
5. После первого входа переведите SSH на аутентификацию только по ключу и отключите вход root по паролю через SSH (см. [docs/INSTALL-SD.md](docs/INSTALL-SD.md), раздел 6).
6. Проверьте установку: `uname -r` показывает `7.3.10-corevo-xtheadvector-exp` на образах RISC-V v0.4.0 и `7.3.10-corevo-arm64` на образах v0.3.1-arm64; `corbian-doctor` проходит 17/17 на проверенной эталонной конфигурации. Учётные данные Wi-Fi не предустановлены; часы при запуске отстают, поэтому дождитесь синхронизации NTP перед `apt-get update`.

**eMMC (USB BootROM / CviBurn)** - полное руководство: [docs/INSTALL-EMMC.md](docs/INSTALL-EMMC.md)

Прошейте eMMC-пакет для вашей архитектуры инструментом поставщика
CviBurn/CviUsbDownload (не входит в CorBian; ссылка в руководстве):
`CorBian-DuoS-riscv64-emmc-usb.zip` из v0.4.0 или
`CorBian-DuoS-arm64-emmc-usb.zip` из v0.3.1-arm64. Оба точных образа eMMC
были записаны на eMMC, прочитаны обратно (совпадение SHA-256) и загружены на
оборудовании 2027-01-02. Прошивка перезаписывает всю eMMC.

**Существующая система Debian 13 (Trixie)** - полное руководство: [docs/INSTALL-DEBIAN.md](docs/INSTALL-DEBIAN.md)

Добавьте подписанный APT-репозиторий (ключ:
`https://corbian.corcor.org/apt/corbian-archive-keyring.gpg`, suite `trixie`,
компонент `main`, архитектура `riscv64` или `arm64`) и установите
`corbian-keyring corbian-repo corbian-hw-detect`. Пакеты ядра включаются по
желанию в компоненте APT `experimental` (Pin-Priority -10); это решение APT
не зависит от установочных образов.

**Руководство по установке для Windows / Linux / macOS (6 языков, с готовыми промптами для ИИ):**
[docs/INSTALLER-WINDOWS-LINUX-MACOS.md](docs/INSTALLER-WINDOWS-LINUX-MACOS.md).

**Установка с помощью ИИ:** готовые промпты для ИИ-ассистентов находятся в
[docs/AI-INSTALL-PROMPTS.md](docs/AI-INSTALL-PROMPTS.md).

## Статус валидации

На 2027-01-02.
Точные версии пакетов, хеши артефактов и открытые вопросы отслеживаются в
[docs/RELEASE-MANIFEST.md](docs/RELEASE-MANIFEST.md), подробности ARM64 - в
[docs/ARM64-STATUS-20270102.md](docs/ARM64-STATUS-20270102.md), охват функций -
в [docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md).

| Область | Статус |
| --- | --- |
| **Образы SD и eMMC RISC-V v0.4.0** (`0.4.0-candidate-20270102`, ядро `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3`; SHA-256 SD `2ee8655f...7d6d`, SHA-256 zip eMMC `cd9243c0...0f2`) | **Проверено на Milk-V Duo S (2027-01-02):** образы SD и eMMC записаны, прочитаны обратно (совпадение SHA-256) и загружены; принудительная смена пароля root; `corbian-doctor` 17/17 PASS; C906L `ok/running=1`; `corbian-mailbox-ping` 1000/1000 (в среднем 48,5 мкс SD / 48,8 мкс eMMC); WLAN + NTP + `apt-get update` RC=0; перезагрузка PASS. |
| **Камера v0.4.0 (экспериментально)** | Установлены `corbian-camera` 0.1.0 и `corbian-camera-diag` 0.1.0; overlay `ov5647-j2.dtbo` по желанию (по умолчанию не активен в `/boot/corbian.env`); на оборудовании получен первый кадр RAW 640x480. Качество изображения, калибровка и стресс-тесты открыты. |
| **Образы SD и eMMC v0.3.1-arm64** (сборка `arm64-full` / Run6, Linux 7.3.10 `7.3.10-corevo-arm64` `1.0.1`; SHA-256 SD `b9be45df...5c1d`, SHA-256 zip eMMC `c79a16a4...be35`) | **Проверено на Milk-V Duo S (2027-01-02):** образы SD и eMMC записаны, прочитаны обратно (совпадение SHA-256) и загружены; принудительная смена пароля root; `corbian-doctor` 17/17 PASS; 0 сбойных юнитов systemd; mailbox C906L v2 1000/1000, в среднем 13,8 мкс (FIP SD `35c0d978...`, FIP eMMC `ccef9ec9...`); OV5647 MIPI RAW 640x480 проверен (DTB камеры `7843c8ee...`; overlay по умолчанию не активен); TPU runtime 1.4.0 runtime-health PASS, INT8 GEMM PASS, бенчмарк p50 около 66 мкс, cvimodel 768x1280 BF16 в среднем 0,867 мс; AIC8800 `wlan0` + `hci0` UP RUNNING (Wi-Fi не настроен заранее, `corbian-btattach` может потребовать одну повторную попытку при первом запуске); `apt-get update` RC=0 после NTP; перезагрузка PASS. |
| **Образы RISC-V v0.3.1** (`final-20261231d`, 2027-01-01) | Исторический релиз, заменён v0.4.0: точные образы SD и eMMC проверены на Milk-V Duo S 2027-01-01 (оба носителя загружены, принудительная смена пароля, doctor 17/17 PASS, heartbeat/mailbox-ping C906L, Bluetooth, WLAN/SSH, APT). См. [docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md). |
| **Образы v0.3.0** (`final-20261231`) | **Не использовать - опубликованы с известным блокером:** оба образа блокируют учётную запись root (`root:*` в `etc/shadow`); вход невозможен. Исправлено в v0.3.1. См. [docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md). |
| **Образы v0.2.0-rc1 / rc2** | Исторические и устаревшие; FIP eMMC в rc1 не запускал heartbeat C906L (issue [#1](https://github.com/corcor-org/CorBian/issues/1)). |
| **Каналы ядра RISC-V** | Канал образов (экспериментальный): `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3` (v0.4.0; VLEN 128; Image побайтно идентичен `1.0.0~exp2` плюс модули камеры); `1.0.0~exp2` и `1.0.0~exp3` в APT `experimental` (`riscv64`). Консервативный пакет: `7.3.10-corevo` `1.0.0` + `1.0.1` в APT `experimental` (`riscv64`). Pin-Priority -10 действует только на установку через APT. Проверки платы XTheadVector 24/24 и бенчмарки 32/32 (2026-12-27/28, зависят от нагрузки; без общих заявлений о скорости или безопасности). |
| **Ядро ARM64** | `7.3.10-corevo-arm64` `1.0.1` (Linux 7.3.10 arm64, Cortex-A53), загружается v0.3.1-arm64; соответствующий пакет `linux-image`/`dtb` в APT `experimental` (`arm64`). |
| **RTOS C906L / mailbox CMDQU** | Проверено на плате: RISC-V v0.4.0 1000/1000 обменов (в среднем 48,5 мкс SD / 48,8 мкс eMMC); ARM64 v0.3.1-arm64 mailbox v2 1000/1000, в среднем 13,8 мкс, `c906l-ctrl status` ok/running=1. |
| **TPU (`cv181x_tpu`) / TPU runtime 1.4.0** | RISC-V: драйвер (GPL-2.0-or-later) и единственная тестовая модель BF16 GEMM проверены; пользовательский TPU runtime/стек LLM - компонент тестовой платы, для RISC-V в APT не упакован. ARM64: `corbian-tpu-runtime` 1.4.0 (GPL-2.0) и `corbian-tpu-userspace` 0.1.1 в APT `main`; runtime-health PASS, INT8 GEMM PASS, бенчмарк p50 около 66 мкс, cvimodel 768x1280 BF16 в среднем 0,867 мс. |
| **WLAN / Bluetooth (AIC8800)** | RISC-V v0.4.0: WLAN + NTP + APT проверены; Bluetooth `hci0` soft-blocked только при самом первом запуске - `rfkill unblock bluetooth` переводит в UP RUNNING, сохраняется после перезагрузки; BLE-спаривание/аудио/SPP не тестировались. ARM64 v0.3.1-arm64: `wlan0` + `hci0` UP RUNNING; `corbian-btattach` может потребовать одну повторную попытку при первом запуске; Wi-Fi не настроен заранее; BLE-спаривание/аудио открыты. |
| **Подписанный APT-репозиторий** | Подписан GPG, multi-arch (`riscv64` + `arm64`), suite `trixie`, `main` и `experimental`; Pin-Priority -10 для `experimental` действует только на установку через APT. |

**Известные ограничения текущих релизов:** строка ОС по-прежнему сообщает
`0.3.1` на обоих текущих наборах образов; конфигурация Wi-Fi не
предустановлена; часы при запуске отстают, поэтому перед `apt-get update`
нужна синхронизация NTP; BLE-спаривание/аудио/SPP Bluetooth (RISC-V) и
BLE-спаривание/аудио (ARM64) не тестировались или остаются открытыми;
качество изображения, калибровка и стресс-тесты камеры открыты на обеих
архитектурах, и overlay камеры по умолчанию не активен.

**Открытые вопросы:** резервный механизм загрузки после неудачного
обновления/перезагрузки; независимая проверка безопасности экспериментального
исключения GhostWrite; сводный архив исходников GPL/FIP; юридическая
проверка лицензий; планируемые носители восстановления; матрица ассоциации
Wi-Fi ARM64 и BLE-спаривание/аудио; качество/калибровка/стресс-тесты камеры;
открытые пункты драйвера 8051 - полный 32-битный перенос счётчика проверен
только в симуляторе, регрессионные тесты RTC/alarm, SDIO и C906L-mailbox
открыты (разработка Stage 1, не поддерживаемая функция и не входит в релизы
образов).

## Совместимость с оборудованием

CorBian ориентирован на **Milk-V Duo S** (Sophgo SG2000, 512 МБ ОЗУ), на
котором установлены и ядро Linux RISC-V T-Head C906 + ядро RTOS C906L, и
ARM64 Cortex-A53. На оборудовании проверен только Duo S; другие чипы/платы
Sophgo (CV1800B, SG2002, SG2000, CV181x) - цели портирования и пока не
проверены на оборудовании. `corbian-hw-detect` и пакеты ядра на других платах
завершают работу с отказом (fail-closed).

| Компонент | RISC-V (`riscv64`, C906 + C906L) | ARM64 (`arm64`, Cortex-A53) |
| --- | --- | --- |
| Платформа / SoC, база Debian 13 | Проверено (Milk-V Duo S) | Проверено (Milk-V Duo S) |
| Ядро CPU | Ядро Linux C906 поддерживается | Cortex-A53 поддерживается (v0.3.1-arm64) |
| RTOS C906L + mailbox CMDQU | Проверено (v0.4.0 SD и eMMC: `ok/running=1`, 1000/1000 ответов, в среднем 48,5/48,8 мкс) | Проверено (v0.3.1-arm64: mailbox v2 1000/1000, в среднем 13,8 мкс, `ok/running=1`; FIP SD `35c0d978...`, FIP eMMC `ccef9ec9...`) |
| Ядро | `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3` (экспериментально, VLEN 128); консервативное `7.3.10-corevo` `1.0.0` + `1.0.1` в APT `experimental` | `7.3.10-corevo-arm64` `1.0.1` (Linux 7.3.10 arm64); пакет в APT `experimental` |
| TPU | Драйвер `cv181x_tpu` + единственная тестовая модель BF16 GEMM проверены; пользовательский runtime/стек LLM для RISC-V в APT не упакован | `corbian-tpu-runtime` 1.4.0 + `corbian-tpu-userspace` 0.1.1 в APT `main`; runtime-health PASS, INT8 GEMM PASS, бенчмарк p50 около 66 мкс, cvimodel 768x1280 BF16 в среднем 0,867 мс |
| WLAN / Bluetooth (AIC8800) | WLAN проверен; `hci0` soft-blocked только при самом первом запуске (`rfkill unblock bluetooth` -> UP RUNNING, сохраняется); BLE-спаривание/аудио/SPP не тестировались | `wlan0` + `hci0` UP RUNNING; Wi-Fi не настроен заранее; `corbian-btattach` может потребовать одну повторную попытку при первом запуске; BLE-спаривание/аудио открыты |
| Карта SD / eMMC | Проверено (v0.4.0, 2027-01-02: обратное чтение совпадает, загрузка, doctor 17/17 PASS) | Проверено (v0.3.1-arm64, 2027-01-02: обратное чтение совпадает, загрузка, doctor 17/17 PASS, 0 сбойных юнитов) |
| Поддержка ядра XTheadVector | Экспериментально; загружается образами v0.4.0 (`1.0.0~exp3`); пакеты APT `1.0.0~exp2` и `1.0.0~exp3` в `experimental` (по желанию, Pin-Priority -10); результаты зависят от нагрузки, без общих заявлений о скорости/безопасности | Не применимо |
| Камера / ISP / VPU | Экспериментально: `corbian-camera` 0.1.0 + `corbian-camera-diag` 0.1.0, overlay `ov5647-j2.dtbo` по желанию (по умолчанию не активен), получен первый кадр RAW 640x480; качество/калибровка/стресс открыты | Экспериментально: OV5647 MIPI RAW 640x480 проверен (DTB камеры `7843c8ee...`); модули/инструменты камеры GPL-2.0-only где применимо; overlay по умолчанию не активен; качество/калибровка открыты |
| Watchdog | Проверено (сброс наблюдался); не интегрирован в автоматическое восстановление | Отдельно не проверялось |
| USB-NCM гаджет, последовательная консоль | Поддерживается (USB-NCM гаджет `192.168.42.1/24`; последовательная консоль на `ttyS0`) | Последовательная консоль поддерживается (bring-up); USB-NCM отдельно не заявлен |
| Термика, PMIC, GPIO, I2C, SPI, UART | Частично поддерживается | Частично поддерживается |
| USB host/device | Планируется / частично поддерживается | Отдельно не проверялось |
| Аудио, Ethernet | Планируется; доступность зависит от варианта платы | Отдельно не проверялось |
| Цепочка загрузки / восстановление | Частично поддерживается - инвентаризация `/boot`, резервное копирование/проверка и восстановление; без автоматического резервного механизма загрузки | Частично поддерживается - те же инструменты; без автоматического резервного механизма загрузки |
| Определение профиля оборудования | Поддерживается | Поддерживается |

См. [docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md) для точного охвата
тестов, ограничений измерений и ссылок на доказательства; подробности ARM64
- в [docs/ARM64-STATUS-20270102.md](docs/ARM64-STATUS-20270102.md).

## Документация

Полный индекс документов: [docs/README.md](docs/README.md).

| Документ | Содержание |
| --- | --- |
| [Обзор установки](docs/INSTALLATION.md) | Первая загрузка, способы подключения, настройка APT, исправление heartbeat C906L через APT |
| Руководства по установке | [Руководство по установке Windows/Linux/macOS, 6 языков + промпты](docs/INSTALLER-WINDOWS-LINUX-MACOS.md) - [карта SD](docs/INSTALL-SD.md) - [eMMC](docs/INSTALL-EMMC.md) - [существующий Debian 13](docs/INSTALL-DEBIAN.md) - [промпты для ИИ-ассистентов](docs/AI-INSTALL-PROMPTS.md) |
| [Структура репозитория](docs/REPOSITORY-LAYOUT.md) | Единственная ветка `main`: исходники RISC-V в корне, исходники ARM64 в `arm64/`, именование релизов/тегов, multi-arch APT |
| [Статус ARM64 2027-01-02](docs/ARM64-STATUS-20270102.md) | Релиз ARM64 `v0.3.1-arm64`, тесты платы SD/eMMC, TPU runtime, камера и открытые вопросы |
| [Исходники ARM64](arm64/README.md) | Конвейер установки ARM64, инструменты камеры и файлы релиза |
| [Исходники 8051](8051/README.md) | Драйвер, прошивка, tool, тесты, документация и packaging 8051 Stage 1 (`8051/`); тесты платы RISC-V и ARM64 PASS, доступен для установки из APT `main` (`corbian-8051` 0.2.1), не в релизах образов |
| [Матрица совместимости оборудования](docs/HARDWARE-MATRIX.md) | Проверенные / поддерживаемые / экспериментальные / планируемые компоненты, ограничения измерений |
| [Статус и манифест релиза](docs/RELEASE-MANIFEST.md) | Опубликованные версии APT, собранные образы, доказательства валидации, открытые вопросы |
| [Примечания к релизу 0.3.1](docs/RELEASE-NOTES-0.3.1.md) | Исторический релиз `v0.3.1` (2027-01-01), статус валидации и разбор блокировки root в v0.3.0 |
| [Примечания к релизу 0.3.0](docs/RELEASE-NOTES-0.3.0.md) | Устаревший релиз `v0.3.0` (2026-12-31); известный блокер (заблокирован root) |
| [Примечания к релизу 0.2.0](docs/RELEASE-NOTES-0.2.0.md) | Предыдущие кандидаты `v0.2.0-rc1` / `v0.2.0-rc2` и исправления 2026-12-29 |
| [Архитектура](docs/ARCHITECTURE.md) | Компоненты системы, упаковка и цепочка загрузки |
| [Политика обновлений](docs/UPDATE-POLICY.md) - [Восстановление](docs/RECOVERY.md) | Обновления, откат, возврат к стоку и восстановление |
| [Безопасность](docs/SECURITY.md) | Подпись репозитория, политика входа, исключение GhostWrite, сообщения об уязвимостях |
| [Инвентаризация камеры / ISP / VPU](docs/CAMERA-ISP-VPU.md) - [Bluetooth AIC8800](docs/AIC8800-BLUETOOTH.md) | Инвентаризация/план камеры и экспериментальный статус; статус Bluetooth AIC8800 и открытые вопросы |
| [Дорожная карта](docs/ROADMAP.md) | Планируемые работы |
| [Лицензирование](docs/LICENSES.md) - [Источники GPL и третьих сторон](docs/GPL-SOURCES.md) - [Брендинг](assets/branding/README.md) | Лицензии, предложение исходников и условия использования логотипа |

## Новости

Новости и анонсы релизов CorBian публикуются на веб-сайте CorBian (проект
[CorCor.org](https://corcor.org/)):

- [Индекс новостей](https://corbian.corcor.org/ru/news/) - также на [English](https://corbian.corcor.org/news/), [Deutsch](https://corbian.corcor.org/de/news/), [Chinese](https://corbian.corcor.org/zh/news/), [French](https://corbian.corcor.org/fr/news/), [Spanish](https://corbian.corcor.org/es/news/)
- **CorBian 0.3.1 выпущен - проверенные образы SD и eMMC с Bluetooth, исправлениями C906L и новыми диагностическими инструментами (2027-01-01, исторически):**
  [English](https://corbian.corcor.org/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth/) |
  [Deutsch](https://corbian.corcor.org/de/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-de/) |
  [Chinese](https://corbian.corcor.org/zh/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-zh/) |
  [French](https://corbian.corcor.org/fr/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-fr/) |
  [Spanish](https://corbian.corcor.org/es/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-es/) |
  [Russian](https://corbian.corcor.org/ru/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-ru/)
- [Образы CorBian 0.3.1 для карты SD и eMMC: установка Debian 13 на Milk-V Duo S (руководство по установке)](https://corbian.corcor.org/news/corbian-sd-emmc-images-validated-debian-13-milk-v-duo-s/)

## Непрерывная интеграция

Рабочий процесс [`repository-checks`](.github/workflows/repo-check.yml)
запускается при каждом push и pull request в `main`: проверки репозитория и
лицензий, обязательные наборы shell-тестов и проверка воспроизводимости
базовых пакетов. Значок выше показывает последний результат на `main`. `main`
- единственная ветка репозитория.

## Лицензирование

Оригинальные компоненты CorBian, покрытые CorBian Personal Use License 1.1
(CPUL-1.1), доступны по модели двойного лицензирования. CPUL-1.1 -
source-available, не OSI open source: она сохраняет CorBian открытым для
частных лиц, исследований и разработки прототипов, защищая ценность
собственных технологий для производства и коммерческого использования.

- **Personal Edition:** бесплатно для частного некоммерческого использования
  физическими лицами.
- **Research and Prototype Use:** бесплатно и предоставляется автоматически
  (без предварительного одобрения) физическим лицам и организациям (включая
  университеты, исследовательские институты, школы и компании) для
  некоммерческих исследований, преподавания, студенческих работ, оценки и
  разработки прототипов и доказательств концепции.
- **Professional Edition:** отдельная письменная лицензия, необходимая при
  продаже, аренде или передаче третьим лицам устройств, образов или
  продуктов с компонентами CorBian, при продуктивной эксплуатации ПО или
  прототипа, а также для любого другого производственного или коммерческого
  использования.

Некоммерческие форки, патчи и тестовые сборки, созданные в рамках Personal
Use или Research and Prototype Use, могут публиковаться (например, на GitHub
или для дипломной работы) с явным указанием CorBian, включением этой
лицензии и отметкой изменений. Коммерческая перепродажа, распространение или
повторная публикация за пределами Personal Use или Research and Prototype
Use требуют предварительного письменного разрешения.

Модуль ядра mailbox CorBian (`kernel/mailbox/`), а также патчи и конфигурация
ядра лицензированы под GPL-2.0-only для совместимости с ядром Linux. Драйвер
TPU (`cv181x_tpu`) - GPL-2.0-or-later. TPU runtime 1.4.0
(`corbian-tpu-runtime`, производный от исходников Sophgo/Cvitek) -
GPL-2.0 согласно решению владельца проекта; модули, инструменты и патчи
камеры ARM64 - GPL-2.0-only где применимо. Прошивка AIC8800 распространяется
на условиях поставщика, как указано в её пакете. Пакеты Debian сохраняют свои
лицензии; Debian, Linux, U-Boot, OpenSBI и другие сторонние компоненты
сохраняют свои исходные лицензии. Названия и логотипы CorBian являются
брендовыми активами и не покрываются CPUL-1.1. См. [LICENSE](LICENSE),
[NOTICE](NOTICE), [docs/LICENSES.md](docs/LICENSES.md),
[docs/GPL-SOURCES.md](docs/GPL-SOURCES.md) и
[assets/branding/README.md](assets/branding/README.md).

## Часто задаваемые вопросы (FAQ)

**Что такое CorBian?**
CorBian - дистрибутив Debian 13 (Trixie) Linux для Milk-V Duo S (Sophgo
SG2000). Он поддерживает RISC-V 64 бита (T-Head C906 + C906L) и ARM64
(Cortex-A53). Он объединяет стандартное пользовательское пространство
Debian 13 (`riscv64` или `arm64`) со специфичными для Duo S пакетами ядра и
дерева устройств, минимальным initramfs, конфигурацией загрузки, пакетами
оборудования, инструментами обновления и восстановления, проверенными
установочными образами SD и eMMC и подписанным GPG многоархитектурным
APT-репозиторием. CorBian является частью [CorCor.org](https://corcor.org/).

**Где находится текущий релиз?**
Два текущих релиза опубликованы 2027-01-02:
[`v0.4.0`](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0) для
RISC-V (сборка `0.4.0-candidate-20270102`) и
[`v0.3.1-arm64`](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64)
для ARM64 (сборка `arm64-full` / Run6). Предыдущий релиз RISC-V `v0.3.1`
(2027-01-01, сборка `final-20261231d`) остаётся доступным как исторический
релиз. Образы v0.3.0 использовать нельзя (учётная запись root заблокирована).

**Какое оборудование поддерживает CorBian?**
CorBian тестируется и проверяется на оборудовании только на Milk-V Duo S
(Sophgo SG2000, 512 МБ ОЗУ) с RISC-V T-Head C906 + C906L и ARM64
Cortex-A53. Другие члены семейства Sophgo (CV1800B, SG2002, SG2000, CV181x;
напр. Milk-V Duo 64M, Duo 256M) - цели портирования и не проверены на
оборудовании. См. [Матрицу оборудования](docs/HARDWARE-MATRIX.md) и
[Статус валидации](#статус-валидации).

**Поддерживает ли CorBian ARM64?**
Да. Поддержка ARM64 (Cortex-A53) интегрирована в единственную ветку `main`
в `arm64/` (`arm64/install/`, `arm64/camera/`) и опубликована 2027-01-02 как
релиз `v0.3.1-arm64` (образ SD, USB-пакет eMMC, манифест сборки,
`SHA256SUMS`) с Linux 7.3.10 arm64 `7.3.10-corevo-arm64` `1.0.1`. Образы SD
и eMMC проверены на Milk-V Duo S 2027-01-02; см.
[docs/ARM64-STATUS-20270102.md](docs/ARM64-STATUS-20270102.md).

**Как установить CorBian на Milk-V Duo S (карта SD или eMMC)?**
RISC-V: скачайте `CorBian-DuoS-riscv64-sd.img.xz` и `SHA256SUMS` из
[релиза v0.4.0](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0)
или `CorBian-DuoS-riscv64-emmc-usb.zip` для eMMC. ARM64: скачайте
`CorBian-DuoS-arm64-sd.img.xz` или `CorBian-DuoS-arm64-emmc-usb.zip` из
[релиза v0.3.1-arm64](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64).
Проверьте сумму, запишите raw-образ на всю карту microSD (например с
помощью `xz -dc` + `dd` в Linux/macOS, balenaEtcher или Raspberry Pi Imager в
Windows), вставьте карту и подключите питание USB-C; образы eMMC прошиваются
официальной процедурой Milk-V CviBurn/CviUsbDownload. Первый вход -
`root` / `corcor`; пароль просрочен и должен быть изменён при первом входе.
См. [руководство по SD](docs/INSTALL-SD.md),
[руководство по eMMC](docs/INSTALL-EMMC.md),
[руководство по установке для Windows/Linux/macOS на 6 языках](docs/INSTALLER-WINDOWS-LINUX-MACOS.md)
и [готовые промпты для ИИ](docs/AI-INSTALL-PROMPTS.md). Существующие системы
Debian 13 могут вместо этого добавить подписанный многоархитектурный
APT-репозиторий ([руководство для Debian](docs/INSTALL-DEBIAN.md)).

**Чем CorBian отличается от Armbian?**
CorBian - независимый дистрибутив Debian 13 (Trixie) для Milk-V Duo S, а не
ремикс Armbian: он не использует репозиторий пакетов, слой среды выполнения
или ленту пакетов Armbian, собирает пользовательское пространство из
закреплённых официальных снимков Debian и несёт собственные пакеты ядра и
дерева устройств, полные образы SD/eMMC, подписанный APT-репозиторий и
инструменты обновления/восстановления. Работа над ядром начинается с Linux
7.3.10 плюс набор патчей Sophgo/Armbian, который остаётся GPL-2.0 и указан в
[docs/GPL-SOURCES.md](docs/GPL-SOURCES.md). Armbian - отдельный
общественный дистрибутив со своими образами, пакетами и каналами поддержки.

**Какое ядро загружают текущие образы?**
Образы RISC-V v0.4.0 загружают экспериментальное ядро XTheadVector
`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3` (VLEN 128, включает модули
камеры SG2000; Image ядра побайтно идентичен `1.0.0~exp2` плюс модули
камеры). XTheadVector экспериментален: проверки платы (24/24) и бенчмарки
(32/32) пройдены 2026-12-27/28, результаты зависят от нагрузки, и никаких
общих гарантий ускорения или безопасности не даётся; независимая проверка
экспериментального исключения GhostWrite открыта. APT-репозиторий хранит
`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2` + `1.0.0~exp3` и консервативное
`7.3.10-corevo` `1.0.0` + `1.0.1` в компоненте `experimental` с
Pin-Priority -10, поэтому APT устанавливает или обновляет их только по точной
версии; это действие pin в APT не зависит от ядра, уже загруженного образом.
Образы ARM64 v0.3.1-arm64 загружают Linux 7.3.10 arm64 `7.3.10-corevo-arm64`
`1.0.1` для Cortex-A53 (соответствующий пакет в `experimental`). См.
[docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md).

**Какая версия Debian используется в CorBian?**
CorBian основан на Debian 13 (Trixie), собран из закреплённых официальных
снимков Debian, для `riscv64` и `arm64`.

**Что содержит APT-репозиторий?**
Подписанный GPG репозиторий https://corbian.corcor.org/apt/ является
multi-arch (`riscv64` + `arm64`), suite `trixie`, компоненты `main` и
`experimental` (Pin-Priority -10 действует только на установку через APT). В
`main` сейчас входят `corbian-repo` 0.1.10, `corbian-platform` 0.1.16
(`riscv64`/`all`) / 0.1.17 (`arm64`), `corbian-bluetooth` 0.1.2,
`corbian-c906l` 0.1.3 (`riscv64`), `corbian-tpu-runtime` 1.4.0 +
`corbian-tpu-userspace` 0.1.1 (`arm64`), `corbian-keyring` 0.1.2,
`corbian-firmware-fip` 0.1.2, `corbian-firmware-aic8800` 0.1.0,
`corbian-hw-detect` 0.1.1 и `corbian-8051` 0.2.1 (`riscv64`/`arm64`,
отдельный пакет Stage 1). Компонент `experimental` содержит
`corbian-camera` 0.1.0, `corbian-camera-diag` 0.1.0, пакеты ядра RISC-V
(`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2` + `1.0.0~exp3`,
`7.3.10-corevo` `1.0.0` + `1.0.1`), `corbian-c906l` 0.1.4 (`arm64`) и
`7.3.10-corevo-arm64` `1.0.1` (`arm64`). Отпечаток keyring:
`5ACB75AB65C257A0CBF7B8716DF9DA8B6C860E7F`.

**Является ли CorBian открытым исходным кодом?**
Оригинальные работы CorBian используют CPUL-1.1, source-available лицензию
(не лицензию OSI open source). Патчи/конфигурация ядра Linux и модуль
mailbox - GPL-2.0-only, драйвер TPU - GPL-2.0-or-later, TPU runtime 1.4.0 -
GPL-2.0, модули/инструменты камеры ARM64 - GPL-2.0-only где применимо,
прошивка AIC8800 - на условиях поставщика, а Debian, Linux, U-Boot, OpenSBI
и другие сторонние компоненты сохраняют свои исходные лицензии. См.
[docs/LICENSES.md](docs/LICENSES.md).

**Каков статус Bluetooth?**
RISC-V v0.4.0: контроллер AIC8800 `hci0` soft-blocked только при самом
первом запуске; после `rfkill unblock bluetooth` он в состоянии UP RUNNING,
и это сохраняется после перезагрузки. BLE-спаривание, аудио и SPP не
тестировались. ARM64 v0.3.1-arm64: `wlan0` и `hci0` UP RUNNING (Wi-Fi не
настроен заранее); `corbian-btattach` может потребовать одну повторную
попытку при первом запуске; BLE-спаривание и аудио остаются открытыми. См.
[docs/AIC8800-BLUETOOTH.md](docs/AIC8800-BLUETOOTH.md).

**Поддерживает ли CorBian камеру, ISP или VPU?**
Поддержка камеры экспериментальна и включается по желанию, это не стабильная
функция. Образы RISC-V v0.4.0 устанавливают `corbian-camera` 0.1.0 и
`corbian-camera-diag` 0.1.0 (APT `experimental`); overlay `ov5647-j2.dtbo` по
умолчанию не активен в `/boot/corbian.env`, и был получен первый кадр RAW
640x480. ARM64 v0.3.1-arm64 проверил захват OV5647 MIPI RAW 640x480 (DTB
камеры `7843c8ee...`; overlay по умолчанию не активен). Качество
изображения, калибровка и стресс-тесты открыты на обеих архитектурах.
Поддержка ISP/VPU сверх этого bring-up не заявляется;
[docs/CAMERA-ISP-VPU.md](docs/CAMERA-ISP-VPU.md) остаётся инвентаризацией и
планом.

**Каков статус проверки на оборудовании текущих релизов?**
Оба текущих релиза проверены на Milk-V Duo S 2027-01-02: v0.4.0 (RISC-V)
образы SD и eMMC прочитаны обратно (совпадение SHA-256) и загружены,
принудительная смена пароля, doctor 17/17 PASS, C906L `ok/running=1`,
mailbox-ping 1000/1000 (в среднем 48,5 мкс SD / 48,8 мкс eMMC), WLAN + NTP +
`apt-get update` RC=0, перезагрузка PASS; v0.3.1-arm64 образы SD и eMMC
прочитаны обратно и загружены, принудительная смена пароля, doctor 17/17
PASS, 0 сбойных юнитов systemd, mailbox C906L v2 1000/1000 (в среднем
13,8 мкс), OV5647 RAW 640x480 проверен, TPU runtime 1.4.0 runtime-health/
INT8 GEMM PASS, AIC8800 `wlan0` + `hci0` UP RUNNING, `apt-get update` RC=0
после NTP, перезагрузка PASS. Предыдущие образы RISC-V v0.3.1 были
проверены 2027-01-01. Статус обновляется только по реальным доказательствам
с платы - результаты на хосте или в эмуляторе никогда не считаются проверкой
на оборудовании.

**Что с драйвером 8051?**
Да, проект драйвера 8051 опубликован в этом репозитории в `8051/` (модуль
ядра ABI v2 `corbian-8051.ko` GPL-2.0-only из-за GPL-only символа ядра;
прошивка heartbeat-v2 270 Б, SHA-256
`9b60a340f6bae4c97d765dfd6a6e53e8ac5e8573bd63e7c4018a811b29469a83`; tool,
прошивка и документация CPUL-1.1; хостовые тесты 100 PASS / 0 FAIL; без
autoload, режим только для чтения по умолчанию с `allow_write=0` и
`owner_confirmed=0`, путь записи - явный opt-in). Оба теста платы на
Milk-V Duo S завершены 2027-01-02 с PASS:
- RISC-V раунд 2 (v0.4.0 SD): исправления preflight принимают CTRL0 по
  умолчанию после сброса `0x0520000c` как загружаемый и записывают итоговый
  профиль `0x05200084` с маской при удерживаемом сбросе; при
  `allow_write=1`/`owner_confirmed=1` модуль загрузил heartbeat-v2
  (состояние loaded, обратное чтение SRAM OK), `start` с bootkey запустил
  прошивку (состояние running; 122 согласованных отсчёта за 2,5 с: Magic
  CB51, Version 2, Hostkey=Echo=0xC0B18051, State 1, Counter 9->324,
  Seq 18->648; наблюдались переходы переноса младшего байта 254->258 и
  508->514), а `stop` зафиксировал counter/seq на 338/676 и удержал сброс;
  20/20 повторных циклов start/stop PASS, чистое `rmmod`, без
  Call Trace/WARNING/BUG/Oops/panic.
- ARM64 (v0.3.1-arm64 SD): флаги только для чтения `0x03cb3ee7`; LOAD OK
  (`CTRL0=0x05200084`, обратное чтение SRAM OK); `start` running (229
  согласованных отсчётов за 2,5 с: Counter 6->320, Seq 12->640; переходы
  переноса младшего байта 254->256 и 510->512 наблюдались) и `stop`
  зафиксировал counter/seq на 325/650 и удержал сброс; 20/20 повторных
  циклов PASS, чистое `rmmod`, dmesg и health OK.
Оставшиеся ограничения: полный 32-битный перенос счётчика проверен только
в симуляторе (переходы переноса младшего байта наблюдались на
оборудовании), регрессионные тесты RTC/alarm, SDIO и C906L-mailbox открыты.
Драйвер не входит ни в один релиз образа (нет в v0.4.0 и v0.3.1-arm64);
исходники опубликованы на GitHub, packaging находится в `8051/packaging/`.
`corbian-8051` 0.2.1 доступен для установки из подписанного multi-arch
APT-репозитория (`main`, riscv64 + arm64); по умолчанию только чтение,
путь записи - явный opt-in. Он остаётся компонентом разработки Stage 1, а
не поддерживаемой функцией.

**Могу ли я бесплатно использовать CorBian для исследований, преподавания или прототипов?**
Да. CPUL-1.1 включает бесплатное Research and Prototype Use, предоставляемое
автоматически текстом лицензии - предварительное одобрение, регистрация или
письменное соглашение не требуются. Оно распространяется на физических лиц и
организации (включая университеты, исследовательские институты, школы,
ассоциации и компании) для некоммерческих исследований, преподавания,
студенческих работ и дипломов, оценки, тестирования, исследований
осуществимости, а также разработки, изменения и тестирования прототипов и
доказательств концепции (включая внутреннее прототипирование в компаниях).

**Когда нужна Professional Edition?**
Отдельная платная письменная лицензия требуется, когда устройство, образ или
продукт с компонентами CorBian продаётся, сдаётся в аренду или иным образом
передаётся третьим лицам, когда ПО или прототип эксплуатируется продуктивно
(например, как сервер, шлюз или клиентский сервис), или для любого другого
производственного или коммерческого использования - см.
[LICENSES/CPUL-1.1.txt](LICENSES/CPUL-1.1.txt).

**Могу ли я опубликовать свой форк, патчи или тестовый образ?**
Да - некоммерческие форки, патчи, изменённые версии и экспериментальные или
тестовые сборки (включая воспроизводимые тестовые образы), созданные в
рамках Personal Use или Research and Prototype Use, могут публиковаться
(например, в публичном репозитории или для дипломной работы) при условии
явного указания CorBian и CorBian Project, включения лицензии CPUL-1.1,
сохранения изменённых файлов под CPUL-1.1 и того, что публикация остаётся в
рамках Personal Use или Research and Prototype Use. Коммерческая
перепродажа, распространение или повторная публикация за пределами этих
бесплатных видов использования требуют предварительного письменного
разрешения.

## Контакты

Сообщения об уязвимостях и запросы исходников GPL: `apt@corcor.org`

**Языки:** [English](README.md) | [Deutsch](README.de.md) | [简体中文](README.zh.md) | [Français](README.fr.md) | [Español](README.es.md) | [Русский](README.ru.md)
