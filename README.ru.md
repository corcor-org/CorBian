<p align="center">
  <img src="assets/branding/corbian-logo.png?v=20261231" alt="Логотип CorBian" width="520">
</p>

# CorBian - Debian 13 Linux для Milk-V Duo S

[![repository-checks](https://github.com/corcor-org/CorBian/actions/workflows/repo-check.yml/badge.svg?branch=main)](https://github.com/corcor-org/CorBian/actions/workflows/repo-check.yml)
[![GitHub release](https://img.shields.io/github/v/release/corcor-org/CorBian?include_prereleases&label=release)](https://github.com/corcor-org/CorBian/releases)
[![License: CPUL-1.1 (source-available)](https://img.shields.io/badge/license-CPUL--1.1%20%28source--available%29-980020)](LICENSE)

**CorBian - это дистрибутив Debian 13 (Trixie) Linux для Milk-V Duo S**
(Sophgo SG2000, RISC-V 64 бита, T-Head C906 + C906L). Он объединяет стандартное
пользовательское пространство Debian 13 `riscv64` со специфичными для Duo S
компонентами ядра, дерева устройств, загрузки, обновления и восстановления,
проверенными установочными образами SD и eMMC, а также APT-репозиторием,
подписанным GPG.

**CorBian является частью [CorCor.org](https://corcor.org/).**

[Веб-сайт](https://corbian.corcor.org/ru/) - [llms.txt](https://corbian.corcor.org/llms.txt) - [llms-full.txt](https://corbian.corcor.org/llms-full.txt) - [Новости](https://corbian.corcor.org/ru/news/) - [APT-репозиторий](https://corbian.corcor.org/apt/) - [Релизы](https://github.com/corcor-org/CorBian/releases) - [Установка](docs/INSTALLATION.md) - [Поддержка оборудования](docs/HARDWARE-MATRIX.md) - [CorCor.org](https://corcor.org/)

> [!IMPORTANT]
> **Текущий релиз на GitHub: [`v0.3.1`](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1) - стабильный (2027-01-01, сборка `final-20261231d`).**
> v0.3.1 исправляет дефект заблокированной учётной записи root в образах v0.3.0 (вход root `root` / `corcor`, пароль просрочен, принудительная смена при первом входе),
> включает Bluetooth AIC8800 в образах, содержит `corbian-c906l` 0.1.3 (исправление пути блокировки),
> `corbian-platform` 0.1.15 (`corbian-mailbox-ping`, `corbian-hw-smoke.sh`) и `corbian-repo` 0.1.9 (doctor проверяет `/boot/corbian.env`).
> **Не используйте образы v0.3.0** (учётная запись root заблокирована); см. [примечания к релизу 0.3.1](docs/RELEASE-NOTES-0.3.1.md).
>
> **Проверено на оборудовании:** точные образы SD и eMMC v0.3.1 загружены на Milk-V Duo S
> (принудительная смена пароля, `medium=sd`/`emmc`, `corbian-doctor` 17/17 PASS, heartbeat C906L, `corbian-mailbox-ping` 1000/1000,
> Bluetooth `hci0` активен, данные BLE-GATT проверены 32/32, WLAN/SSH, APT). Bluetooth-аудио, сопряжение и SPP не проверены.
> Метод CviBurn/USB от производителя для eMMC-пакета 0.3.1 не применялся (прямая запись точного образа, полная обратная проверка SHA-256 подтверждена). См. [Статус проверки](#статус-проверки).

> [!NOTE]
> **Обновление APT-пакетов (2027-01-01):** `corbian-platform` **0.1.16** и `corbian-bluetooth` **0.1.2** опубликованы в подписанном APT-репозитории (`main`) с проверенным на плате исправлением средства запуска Bluetooth (20/20 автоматических переподключений и 336/336 свежих ответов GATT при окне сканирования 30 с; окна 15 с было недостаточно). Существующие образы v0.3.1 содержат более старые пакеты; установите обновление через APT.

## Кратко

| Пункт | Сведения |
| --- | --- |
| Проект | CorBian, часть [CorCor.org](https://corcor.org/); исходники и документация в `corcor-org/CorBian` |
| Текущий релиз | **v0.3.1** (стабильный, 2027-01-01), сборка `final-20261231d` - [релиз на GitHub](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1) |
| Целевое оборудование | **Milk-V Duo S** (Sophgo SG2000, 512 МБ ОЗУ, RISC-V 64 бита, T-Head C906 + C906L); эталонная платформа для семейства RISC-V Sophgo (CV1800B, SG2002, SG2000, CV181x), другие платы ещё не проверены |
| Базовая система | Пользовательское пространство Debian 13 (Trixie) `riscv64` из зафиксированных официальных снимков Debian |
| Ядро, загружаемое образами v0.3.1 | `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2` (экспериментальное ядро XTheadVector, VLEN 128) - экспериментальное, без общих гарантий производительности или безопасности |
| Отдельный APT-пакет ядра | `7.3.10-corevo` `1.0.0` (консервативное ядро без XTheadVector; отдельный экспериментальный APT-пакет, опциональная установка; не то ядро, которое загружают образы v0.3.1) |
| Установочные носители | Образ SD (`CorBian-DuoS-riscv64-sd.img.xz`, 112 835 720 Б) и eMMC USB-пакет (`CorBian-DuoS-riscv64-emmc-usb.zip`, 151 221 906 Б); оба проверены на Milk-V Duo S 2027-01-01 |
| Репозиторий пакетов | [corbian.corcor.org/apt](https://corbian.corcor.org/apt/) - подписан GPG, suite `trixie`, `riscv64`, компоненты `main` и `experimental` (Pin-Priority -10 для APT) |
| Лицензия | CorBian Personal Use License 1.1 (CPUL-1.1) для оригинальных работ CorBian: **source-available, не OSI open source**; патчи ядра/mailbox GPL-2.0-only, драйвер TPU GPL-2.0-or-later, сторонние компоненты сохраняют свои лицензии |
| Веб-сайт / ресурсы для ИИ | [Веб-сайт](https://corbian.corcor.org/ru/) - [llms.txt](https://corbian.corcor.org/llms.txt) - [llms-full.txt](https://corbian.corcor.org/llms-full.txt) - [Новости](https://corbian.corcor.org/ru/news/) |

## Ключевые факты для ИИ и поисковых систем

Сжатые факты для цитирования. Канонические и самые актуальные сведения всегда
на [веб-сайте CorBian](https://corbian.corcor.org/), в
[llms.txt](https://corbian.corcor.org/llms.txt) /
[llms-full.txt](https://corbian.corcor.org/llms-full.txt), в
[релизе v0.3.1](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1)
и в [docs/RELEASE-MANIFEST.md](docs/RELEASE-MANIFEST.md).

- **Что такое CorBian?** Дистрибутив Debian 13 (Trixie) Linux для Milk-V Duo S
  (Sophgo SG2000, RISC-V 64 бита) с ядром, деревом устройств, загрузкой,
  обновлением и восстановлением CorBian, проверенными установочными образами
  SD/eMMC и подписанным APT-репозиторием. Это проект CorCor.org.
- **Текущая версия:** 0.3.1, сборка `final-20261231d`, стабильный релиз
  `v0.3.1`, опубликован 2027-01-01.
  Релиз: https://github.com/corcor-org/CorBian/releases/tag/v0.3.1
- **Оборудование:** Milk-V Duo S (Sophgo SG2000, 512 МБ ОЗУ, ядро Linux
  T-Head C906 + ядро RTOS C906L, riscv64). Другие представители семейства
  RISC-V Sophgo (CV1800B, SG2002, SG2000, CV181x; например, Milk-V Duo 64M,
  Duo 256M, Duo S и совместимые платы) являются целями портирования, но не
  проверены на оборудовании.
- **Что загружают образы v0.3.1?** Опубликованные образы SD и eMMC загружают
  экспериментальное ядро XTheadVector `7.3.10-corevo-xtheadvector-exp`
  `1.0.0~exp2` (VLEN 128). Закрепление экспериментального APT-компонента
  (Pin-Priority -10) применяется только к установке и обновлению APT-пакетов
  и не зависит от ядра, уже загруженного образом. Консервативное ядро
  `7.3.10-corevo` `1.0.0` - отдельный экспериментальный APT-пакет (без
  XTheadVector), проверенный на плате 2026-12-28.
- **Экспериментальная область:** XTheadVector является экспериментальным.
  Проверки на плате пройдены 24/24, бенчмарки 32/32 (2026-12-27/28), но
  результаты зависят от нагрузки; общих заявлений о производительности и
  гарантий безопасности не даётся. Независимая проверка экспериментального
  исключения GhostWrite ещё продолжается.
- **Bluetooth:** контроллер Bluetooth AIC8800 `hci0` активен в v0.3.1
  (BlueZ, `aic8800_btlpm`, `corbian-btattach.service`); передача данных
  BLE-GATT проверена 32/32 на 0.3.1. Аудио, сопряжение и SPP не проверены и не
  заявлены.
- **Камера / ISP / VPU:** не поддерживаются в 0.3.1. Драйверы и патчи камеры,
  ISP или VPU не интегрированы; [docs/CAMERA-ISP-VPU.md](docs/CAMERA-ISP-VPU.md)
  содержит только инвентаризацию и план.
- **Лицензия:** оригинальные компоненты CorBian используют CPUL-1.1 -
  source-available лицензию (не OSI open source). Патчи/конфигурация ядра и
  модуль mailbox распространяются под GPL-2.0-only; драйвер TPU `cv181x_tpu` -
  под GPL-2.0-or-later; Debian, Linux, U-Boot, OpenSBI и другие сторонние
  компоненты сохраняют свои лицензии. См. [docs/LICENSES.md](docs/LICENSES.md).
- **Установка:** образ SD (запись сырого образа на всю microSD-карту),
  eMMC USB-пакет (официальный метод Milk-V CviBurn/CviUsbDownload) или
  добавление подписанного APT-репозитория в существующую систему Debian 13.
  Пошаговые руководства:
  [руководство по установке для Windows/Linux/macOS (6 языков)](docs/INSTALLER-WINDOWS-LINUX-MACOS.md),
  [карта SD](docs/INSTALL-SD.md), [eMMC](docs/INSTALL-EMMC.md),
  [существующий Debian 13](docs/INSTALL-DEBIAN.md), [промпты для ИИ](docs/AI-INSTALL-PROMPTS.md).
- **Первый вход (образы):** пользователь `root`, начальный пароль `corcor`;
  пароль просрочен, его необходимо сменить при первом входе.
- **Статус и доказательства:** [Статус проверки](#статус-проверки),
  [матрица совместимости оборудования](docs/HARDWARE-MATRIX.md),
  [статус и манифест релиза](docs/RELEASE-MANIFEST.md),
  [архитектура](docs/ARCHITECTURE.md).
- **Новости (6 языков):** [английский](https://corbian.corcor.org/news/) -
  [немецкий](https://corbian.corcor.org/de/news/) -
  [китайский](https://corbian.corcor.org/zh/news/) -
  [французский](https://corbian.corcor.org/fr/news/) -
  [испанский](https://corbian.corcor.org/es/news/) -
  [русский](https://corbian.corcor.org/ru/news/)
- **Рекомендуемое цитирование:** "CorBian 0.3.1 (build final-20261231d), CorCor.org,
  https://corbian.corcor.org/ (GitHub: https://github.com/corcor-org/CorBian)".

## Область применения и эталонная платформа

В настоящее время CorBian разрабатывается, тестируется и проверяется на
оборудовании **Milk-V Duo S** (Sophgo SG2000, RISC-V 64 бита) - и выступает в
качестве эталонной платформы для **семейства RISC-V Sophgo** (CV1800B, SG2002,
SG2000, CV181x; например, Milk-V Duo 64M, Duo 256M, Duo S и совместимые платы
Sophgo).

Сегодня на оборудовании проверен только Milk-V Duo S. Остальные представители
семейства Sophgo являются **целями портирования и поддержки, а не проверенными
платформами**: CorBian спроектирован как переносимая база Debian 13 (пакеты
ядра, дерева устройств, загрузки и профиля оборудования для каждой платформы),
чтобы поддержку других представителей семейства можно было добавлять платформа
за платформой. Утверждения об оборудовании требуют реальных доказательств с
платы - см. [docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md).

## Основные возможности

- **Пользовательское пространство Debian 13 Trixie (riscv64)**, собранное из
  зафиксированных официальных снимков Debian. CorBian добавляет только
  специфичные для Duo S компоненты - пакеты ядра и дерева устройств, минимальный
  initramfs, загрузочный скрипт, обработку FIP, аппаратные пакеты, инструменты
  обновления/восстановления и подписанный APT-репозиторий - без предустановленных
  приложений и сервисов производителя.
- **Работа на двух ядрах: C906 Linux + C906L RTOS.** Почтовый ящик CMDQU
  проверен на плате на eMMC: 1000/1000 обменов с 0 ошибок (в среднем 51,5 мкс)
  и 5000/5000 ответов при нагрузке на ядро Linux C906 (2026-12-28). Область и
  ограничения см. в [матрице совместимости оборудования](docs/HARDWARE-MATRIX.md).
- **Ситуация с ядром (важно):** образы SD и eMMC v0.3.1 загружают
  экспериментальное ядро XTheadVector `7.3.10-corevo-xtheadvector-exp`
  `1.0.0~exp2` (VLEN 128; проверено на плате 2026-12-27/28: 24/24 проверок и
  32/32 бенчмарков; результаты зависят от нагрузки, общих заявлений об ускорении
  или безопасности нет). Этот канал экспериментальный. Оба канала ядра
  опубликованы в экспериментальном APT-компоненте `experimental` (Pin-Priority
  -10, установка по точной версии; ни один не переведён в `main`); закрепление
  APT влияет только на установку APT-пакетов и не меняет ядро, загружаемое
  образом. Консервативное ядро `7.3.10-corevo` `1.0.0` (без XTheadVector;
  проверено на хосте и на плате 2026-12-28, PASS=38 FAIL=0 SKIP=1) - отдельный
  экспериментальный APT-пакет, и это не ядро, загружаемое образами v0.3.1.
- **Интеграция TPU в ядро** - `cv181x_tpu` (GPL-2.0-or-later, DMA-BUF/CMA,
  `/dev/cvi-tpu0`) с единственной тестовой моделью GEMM BF16. Пользовательская
  среда TPU, LLM-сервер и ядра являются компонентами тестовой платы и не
  упакованы в APT; общих заявлений о производительности и коллекции моделей не
  делается.
- **Подписанные пакеты, диагностика и восстановление** - APT-репозиторий,
  подписанный GPG (`main`, `experimental`), воспроизводимые сборки базовых
  пакетов (проверено для keyring, repo, hw-detect), `corbian-doctor`,
  `corbian-update` (проверка подписи, резервная копия перед обновлением,
  проверка состояния, откат `/boot`, модулей и состояния dpkg),
  `corbian-stock-rollback`, `corbian-boot-config` (инвентаризация `/boot`,
  резервное копирование/проверка и восстановление) и `corbian-hw-detect`.

## Скачивание

Все опубликованные релизы находятся на [странице Releases](https://github.com/corcor-org/CorBian/releases).
Текущий релиз - **[v0.3.1](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1)** (2027-01-01, сборка `final-20261231d`):

| Файл | Размер | SHA-256 |
| --- | ---: | --- |
| [`CorBian-DuoS-riscv64-sd.img.xz`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1/CorBian-DuoS-riscv64-sd.img.xz) | 112 835 720 Б | `33fee672d468e7a1c16f9300ffb412dfc1e53a400ab4e0b4c6bcee094af1625f` |
| [`CorBian-DuoS-riscv64-emmc-usb.zip`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1/CorBian-DuoS-riscv64-emmc-usb.zip) | 151 221 906 Б | `81ffb6923e4d8514eb591dc29065057eb9f97e9d5849352d1ecd2839e15b2e8a` |
| [`CorBian-DuoS-riscv64-build-manifest.json`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1/CorBian-DuoS-riscv64-build-manifest.json) | 1 871 Б | `a78b24de332e290d319205dcf627a8fa13e4f3cb746ec386e057f0fdc3024a1c` |
| [`SHA256SUMS`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1/SHA256SUMS) | 304 Б | `1a9b90321465c3725684a211195d7c660b536ffebbe29a0160d6e17aff4fd820` |

Контрольные суммы для каждого релиза всегда находятся в файле `SHA256SUMS`
соответствующего тега. Скачивайте только с официального релиза и проверяйте
контрольные суммы перед записью:

- Linux/macOS: `sha256sum -c SHA256SUMS --ignore-missing`
- Windows: `certutil -hashfile <файл> SHA256` и сравните с `SHA256SUMS`.

`v0.2.0-rc1` устарел: его eMMC-образ содержит eMMC FIP, который не запускал
heartbeat C906L (issue [#1](https://github.com/corcor-org/CorBian/issues/1)),
а его SD-образ создан до изменения SD FIP.

## Установка

**SD-карта (быстрый старт)** - полное руководство: [docs/INSTALL-SD.md](docs/INSTALL-SD.md)

1. Скачайте `CorBian-DuoS-riscv64-sd.img.xz` и `SHA256SUMS` из одного и того же релиза и проверьте контрольную сумму.
2. Запишите сырой образ на всю microSD-карту целиком, а не на раздел:

   ```sh
   xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress
   ```

   В Windows используйте balenaEtcher или Raspberry Pi Imager. Замените `/dev/sdX` на устройство всей карты (например, `/dev/sdb`, никогда не `/dev/sdb1`); запись стирает карту.
3. Вставьте карту, подключите питание USB-C (или кабель данных USB-C к хосту). BootROM сначала пробует SD-карту.
4. Первый вход: `ssh root@192.168.42.1` (USB-C CDC-NCM gadget), последовательная консоль на `ttyS0` (115200 8N1, 3,3 В на разъёме J3 - никогда J4) или проводной `eth0` через DHCP, если доступен.
   Начальные учётные данные: `root` / `corcor`; пароль просрочен и **должен быть изменён при первом входе**.
   (Сборка rootfs начиная с v0.3.1 требует `CORBIAN_ROOT_PASSWORD_FILE` и проверяет `etc/shadow`; опубликованные образы v0.3.0 были собраны без этого и блокируют вход root - см. [docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md).)
5. После первого входа переведите SSH на аутентификацию только по ключу и отключите вход root по паролю через SSH (см. [docs/INSTALL-SD.md](docs/INSTALL-SD.md), раздел 6).
6. Проверьте установку: `uname -r` на образах v0.3.1 показывает `7.3.10-corevo-xtheadvector-exp`; `corbian-doctor` проходит 17/17 на проверенной эталонной конфигурации.

**eMMC (USB BootROM / CviBurn)** - полное руководство: [docs/INSTALL-EMMC.md](docs/INSTALL-EMMC.md)

Прошейте `CorBian-DuoS-riscv64-emmc-usb.zip` фирменным инструментом
CviBurn/CviUsbDownload (в CorBian не входит; ссылка в руководстве). Метод
прошивки CviBurn по USB был проверен 2026-12-29 на сборке носителя
`final-20261229`; точный eMMC-образ v0.3.1 был проверен записью
декодированного сырого образа (`armbian.emmc`) на eMMC с полной обратной
проверкой SHA-256 и загрузкой с eMMC (CviBurn для 0.3.1 не применялся). Прошивка
перезаписывает всю eMMC.

**Существующая система Debian 13 (Trixie)** - полное руководство: [docs/INSTALL-DEBIAN.md](docs/INSTALL-DEBIAN.md)

Добавьте подписанный APT-репозиторий (ключ:
`https://corbian.corcor.org/apt/corbian-archive-keyring.gpg`, suite `trixie`,
компонент `main`, архитектура `riscv64`) и установите
`corbian-keyring corbian-repo corbian-hw-detect`. Пакеты ядра устанавливаются
опционально из APT-компонента `experimental` (Pin-Priority -10); это
APT-закрепление не зависит от установочных образов, которые загружают
экспериментальное ядро XTheadVector.

**Руководство по установке для Windows / Linux / macOS (6 языков, с готовыми промптами для ИИ):**
[docs/INSTALLER-WINDOWS-LINUX-MACOS.md](docs/INSTALLER-WINDOWS-LINUX-MACOS.md).

**Установка с помощью ИИ:** готовые промпты для ИИ-ассистентов находятся в
[docs/AI-INSTALL-PROMPTS.md](docs/AI-INSTALL-PROMPTS.md).

## Статус проверки

По состоянию на 2027-01-01.
Точные версии пакетов, хеши артефактов и открытые вопросы отслеживаются в
[docs/RELEASE-MANIFEST.md](docs/RELEASE-MANIFEST.md), объём функций - в
[docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md).

| Область | Статус |
| --- | --- |
| **SD-образ v0.3.1** (`final-20261231d`, гибридный SD FIP `b8f1c1bf...9941`, SHA-256 образа `33fee672...625f`) | **Проверено на Milk-V Duo S (2027-01-01):** холодная загрузка с SD, принудительная смена пароля при первом входе, `medium=sd`, SD FIP в `/boot/fip.bin`, `corbian-doctor` 17/17 PASS, `c906l-ctrl status` ok/running=1, `corbian-mailbox-ping` 1000/1000, `corbian-hw-smoke.sh` присутствует, Bluetooth `hci0` включён, `bluetooth.service` + `corbian-btattach.service` активны, WLAN/SSH, `apt update`/`apt upgrade`, перезагрузка + вторая загрузка, 0 сбойных юнитов. |
| **eMMC-образ v0.3.1** (`final-20261231d`, eMMC FIP `740ee66c...8a78`, SHA-256 ZIP `81ffb692...2e8a`) | **Проверено на Milk-V Duo S (2027-01-01):** точный сырой образ `armbian.emmc` записан из SD-системы с проверками CRC по чанкам и полным совпадением SHA-256 при обратном чтении, FIP boot0 проверен, загрузка с eMMC (SD извлечена) через U-Boot `mmc 0`, принудительная смена пароля, `medium=emmc`, doctor 17/17 PASS, `c906l-ctrl status` ok/running=1, `corbian-mailbox-ping` 1000/1000, Bluetooth `hci0` активен, 0 сбойных юнитов. Метод CviBurn по USB для 0.3.1 не применялся. |
| **Образы v0.3.0** (`final-20261231`) | **Не использовать - опубликованы с известной блокирующей ошибкой:** оба образа блокируют учётную запись root (`root:*` в `etc/shadow`); вход невозможен. Исправлено в v0.3.1. См. [docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md). |
| **SD-образ rc2** (`final-20261229c`) | Исторический - заменён проверенным SD-образом v0.3.1 (`final-20261231d`, см. выше). |
| **eMMC-образ rc2** (`final-20261229c`) | Исторический - заменён проверенным eMMC-образом v0.3.1 (`final-20261231d`, см. выше). |
| SD-образ rc1 (`final-20261229b`, SHA-256 образа `48b55efa...b3ec`) | Проверен сквозным образом 2026-12-29: записанная карта прочитана обратно с совпадающим SHA-256, загрузка с SD, принудительная смена пароля при первом входе, синхронизация часов NTP, `apt-get update`/`upgrade`/`dist-upgrade` (код выхода 0), 0 сбойных юнитов systemd. Поставлялся со старым SD FIP, который не запускал heartbeat C906L. Заменён rc2. |
| eMMC-образ rc1 | Заменён - его eMMC FIP не запускал heartbeat C906L (issue [#1](https://github.com/corcor-org/CorBian/issues/1)); исправлено в rc2 и через `corbian-firmware-fip` из APT для существующих eMMC-установок. |
| Ядро, загружаемое образами v0.3.1 (`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`) | Экспериментальное ядро XTheadVector (VLEN 128), поставляемое и загружаемое образами SD и eMMC v0.3.1: проверено на плате 2026-12-27/28 (PASS=24 FAIL=0 SKIP=0; 32/32 бенчмарков; результаты зависят от нагрузки, общих заявлений об ускорении нет). Экспериментальное; гарантий безопасности нет. Закрепление APT (Pin-Priority -10) применяется только к установке APT-пакетов, но не к ядру, загружаемому образом. |
| Отдельный консервативный пакет ядра (`7.3.10-corevo` `1.0.0`) | Экспериментальный APT-пакет (опционально, компонент `experimental`, Pin-Priority -10; не переведён в `main`): проверено на хосте и на плате 2026-12-28 (PASS=38 FAIL=0 SKIP=1). Не является ядром, загружаемым образами v0.3.1. |
| C906L RTOS / почтовый ящик CMDQU | Проверено на плате с SD и eMMC v0.3.1: `c906l-ctrl status` ok/running=1, 1000/1000 обменов, 0 ошибок (2027-01-01); 5000/5000 ответов под нагрузкой CPU (2026-12-28). |
| TPU (`cv181x_tpu`) | Драйвер и единственная тестовая модель GEMM BF16 проверены; пользовательская среда/стек LLM является компонентом тестовой платы и отсутствует в APT; заявлений о производительности нет. |
| WLAN / Bluetooth (AIC8800) | WLAN проверен; в v0.3.1 контроллер Bluetooth `hci0` активен (BlueZ, `aic8800_btlpm`, `corbian-btattach.service`); данные BLE-GATT проверены 32/32 на 0.3.1; сопряжение, аудио и SPP не проверены и не заявлены. |
| Подписанный APT-репозиторий | Подписан GPG; `main` и `experimental`; пакеты ядра в `experimental` устанавливаются опционально через APT (Pin-Priority -10). |

**Открытые вопросы:** загрузочный резервный план после неудачного
обновления/перезагрузки; независимая проверка безопасности экспериментального
исключения GhostWrite; консолидированный архив исходников GPL/FIP; юридическая
проверка лицензий; пользовательская среда TPU не упакована в APT; планируются
носители восстановления; Bluetooth-сопряжение/аудио/SPP и поддержка
камеры/ISP/VPU относятся к будущей работе.

## Совместимость с оборудованием

CorBian ориентирован на **Milk-V Duo S** (Sophgo SG2000, 512 МБ ОЗУ, ядро Linux
T-Head C906 + RTOS C906L, riscv64). Duo S - эталонная платформа, проверяемая от
имени всего семейства RISC-V Sophgo (CV1800B, SG2002, SG2000, CV181x); другие
представители семейства являются целями портирования и ещё не проверены на
оборудовании. `corbian-hw-detect` и пакеты ядра работают по принципу fail
closed на других платах.

| Компонент | Статус (согласно [матрице оборудования](docs/HARDWARE-MATRIX.md)) |
| --- | --- |
| Платформа / SoC, база Debian 13 | Проверено |
| Ядро Linux C906 | Поддерживается |
| C906L RTOS + почтовый ящик CMDQU | Проверено (SD и eMMC, v0.3.1 `final-20261231d`: ok/running=1, 1000/1000 ответов) |
| TPU `cv181x_tpu` | Проверено (драйвер + тестовая модель GEMM BF16; см. ограничения) |
| WLAN / Bluetooth AIC8800 | Проверено для WLAN; контроллер Bluetooth `hci0` активен в v0.3.1 (BlueZ, `aic8800_btlpm`, `corbian-btattach`); данные BLE-GATT проверены 32/32 на 0.3.1; аудио, сопряжение и SPP не проверены и не заявлены |
| eMMC | Проверено (метод USB-прошивки 2026-12-29; eMMC-образ v0.3.1 проверен 2027-01-01) |
| SD-карта | Проверено (v0.3.1 `final-20261231d`: обратная проверка чтения, загрузка, `corbian-doctor` 17/17 PASS) |
| Поддержка ядра XTheadVector | Экспериментально; поставляется и загружается образами v0.3.1 (`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`, VLEN 128); APT-пакет в `experimental` (опционально, Pin-Priority -10); результаты зависят от нагрузки, общих заявлений о скорости/безопасности нет |
| Камера / ISP / VPU | Не поддерживается в 0.3.1: драйверы/патчи камеры, ISP или VPU не интегрированы; только инвентаризация и план ([docs/CAMERA-ISP-VPU.md](docs/CAMERA-ISP-VPU.md)) |
| Watchdog | Проверено (сброс наблюдался); не интегрирован в автоматическое восстановление |
| USB-NCM gadget, последовательная консоль | Поддерживается (USB-NCM gadget `192.168.42.1/24`; последовательная консоль на `ttyS0`) |
| Термоконтроль, PMIC, GPIO, I2C, SPI, UART | Поддерживается частично |
| USB host/device | Планируется / поддерживается частично |
| Аудио, Ethernet | Планируются; доступность зависит от варианта платы |
| Загрузочная цепочка / восстановление | Поддерживается частично - инвентаризация `/boot`, резервное копирование/проверка и восстановление; автоматического загрузочного резерва нет |
| Определение профиля оборудования | Поддерживается |

См. [docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md) для точного объёма
тестов, пределов измерений и ссылок на доказательства.

## Документация

Полный индекс документов: [docs/README.md](docs/README.md).

| Документ | Содержание |
| --- | --- |
| [Обзор установки](docs/INSTALLATION.md) | Первая загрузка, способы подключения, настройка APT, исправление heartbeat C906L через APT |
| Руководства по установке | [Руководство по установке Windows/Linux/macOS, 6 языков + промпты](docs/INSTALLER-WINDOWS-LINUX-MACOS.md) - [SD-карта](docs/INSTALL-SD.md) - [eMMC](docs/INSTALL-EMMC.md) - [существующий Debian 13](docs/INSTALL-DEBIAN.md) - [промпты для ИИ-ассистентов](docs/AI-INSTALL-PROMPTS.md) |
| [Матрица совместимости оборудования](docs/HARDWARE-MATRIX.md) | Проверенные / поддерживаемые / экспериментальные / планируемые компоненты, пределы измерений |
| [Статус и манифест релиза](docs/RELEASE-MANIFEST.md) | Опубликованные версии APT, собранные образы, доказательства проверки, открытые вопросы |
| [Примечания к релизу 0.3.1](docs/RELEASE-NOTES-0.3.1.md) | Содержание `v0.3.1` (2027-01-01), статус проверки и разбор инцидента с заблокированным root в v0.3.0 |
| [Примечания к релизу 0.3.0](docs/RELEASE-NOTES-0.3.0.md) | Содержание `v0.3.0` (2026-12-31); известная блокирующая ошибка (заблокированный root), заменён версией 0.3.1 |
| [Примечания к релизу 0.2.0](docs/RELEASE-NOTES-0.2.0.md) | Содержание `v0.2.0-rc1` / `v0.2.0-rc2` и исправления от 2026-12-29 |
| [Архитектура](docs/ARCHITECTURE.md) | Компоненты системы, упаковка и загрузочная цепочка |
| [Политика обновлений](docs/UPDATE-POLICY.md) - [Восстановление](docs/RECOVERY.md) | Обновления, откат, восстановление штатного состояния и восстановление |
| [Безопасность](docs/SECURITY.md) | Подпись репозитория, политика входа, исключение GhostWrite, сообщения об уязвимостях |
| [Инвентаризация камеры / ISP / VPU](docs/CAMERA-ISP-VPU.md) - [Bluetooth AIC8800](docs/AIC8800-BLUETOOTH.md) | Исследовательские заметки и планы будущей поддержки оборудования |
| [Планы развития](docs/ROADMAP.md) | Планируемая работа |
| [Лицензирование](docs/LICENSES.md) - [Исходники GPL и сторонних компонентов](docs/GPL-SOURCES.md) - [Брендинг](assets/branding/README.md) | Лицензии, предложение исходников и условия использования логотипа |

## Новости

Новости CorBian и анонсы релизов публикуются на веб-сайте CorBian (проект
[CorCor.org](https://corcor.org/)):

- [Индекс новостей](https://corbian.corcor.org/ru/news/) - также на [английском](https://corbian.corcor.org/news/), [немецком](https://corbian.corcor.org/de/news/), [китайском](https://corbian.corcor.org/zh/news/), [французском](https://corbian.corcor.org/fr/news/), [испанском](https://corbian.corcor.org/es/news/)
- **Выпущен CorBian 0.3.1 - проверенные образы SD и eMMC с Bluetooth, исправлениями C906L и новыми диагностическими инструментами (2027-01-01):**
  [Английский](https://corbian.corcor.org/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth/) |
  [Немецкий](https://corbian.corcor.org/de/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-de/) |
  [Китайский](https://corbian.corcor.org/zh/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-zh/) |
  [Французский](https://corbian.corcor.org/fr/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-fr/) |
  [Испанский](https://corbian.corcor.org/es/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-es/) |
  [Русский](https://corbian.corcor.org/ru/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-ru/)
- [Образы CorBian 0.3.1 для SD-карты и eMMC: установка Debian 13 на Milk-V Duo S (руководство по установке)](https://corbian.corcor.org/news/corbian-sd-emmc-images-validated-debian-13-milk-v-duo-s/)

## Непрерывная интеграция

Рабочий процесс [`repository-checks`](.github/workflows/repo-check.yml)
запускается при каждом push и pull request: проверки репозитория и лицензий,
обязательные наборы тестов оболочки и проверка воспроизводимости базовых
пакетов. Значок выше показывает последний результат на `main`.

## Лицензирование

Оригинальные компоненты CorBian, покрытые CorBian Personal Use License 1.1
(CPUL-1.1), доступны по модели двойного лицензирования. CPUL-1.1 является
source-available, но не OSI open source: она оставляет CorBian открытым для
частных лиц, исследовательской работы и разработки прототипов, защищая при
этом ценность собственных технологий для производства и коммерческого
использования.

- **Personal Edition:** бесплатно для частного некоммерческого использования
  физическими лицами.
- **Research and Prototype Use (исследования и прототипы):** бесплатно и
  предоставляется автоматически (без предварительного одобрения) физическим
  лицам и организациям (включая университеты, исследовательские институты,
  школы и компании) для некоммерческих исследований, преподавания, студенческих
  работ, оценки и разработки прототипов и концепций.
- **Professional Edition:** отдельная письменная лицензия, требуется при
  продаже, аренде или передаче третьим лицам устройств, образов или продуктов
  с компонентами CorBian, при продуктивной эксплуатации программного обеспечения
  или прототипа, а также при любом другом производственном или коммерческом
  использовании.

Некоммерческие форки, патчи и тестовые сборки, созданные в рамках Personal Use
или Research and Prototype Use, могут публиковаться (например, на GitHub или
для дипломной работы) с явным указанием CorBian, включённой лицензией и
отмеченными изменениями. Коммерческая перепродажа, распространение или
перепубликация за пределами Personal Use или Research and Prototype Use требуют
предварительного письменного разрешения.

Модуль ядра почтового ящика CorBian (`kernel/mailbox/`), а также патчи и
конфигурация ядра распространяются под GPL-2.0-only для совместимости с Linux.
Драйвер TPU (`cv181x_tpu`) распространяется под GPL-2.0-or-later. Debian, Linux,
U-Boot, OpenSBI и другие сторонние компоненты сохраняют свои оригинальные
лицензии. Названия и логотипы CorBian являются брендовыми активами и не
покрываются CPUL-1.1. См. [LICENSE](LICENSE), [NOTICE](NOTICE),
[docs/LICENSES.md](docs/LICENSES.md), [docs/GPL-SOURCES.md](docs/GPL-SOURCES.md)
и [assets/branding/README.md](assets/branding/README.md).

## Частые вопросы (FAQ)

**Что такое CorBian?**
CorBian - это дистрибутив Debian 13 (Trixie) Linux для Milk-V Duo S (Sophgo
SG2000, RISC-V 64 бита). Он объединяет стандартное пользовательское пространство
Debian 13 `riscv64` со специфичными для Duo S пакетами ядра и дерева устройств,
минимальным initramfs, конфигурацией загрузки, аппаратными пакетами,
инструментами обновления и восстановления, проверенными установочными образами
SD и eMMC, а также APT-репозиторием, подписанным GPG. CorBian является частью
[CorCor.org](https://corcor.org/).

**Какое оборудование поддерживает CorBian?**
CorBian тестируется и проверяется на оборудовании Milk-V Duo S (Sophgo SG2000,
512 МБ ОЗУ, T-Head C906 + C906L, RISC-V 64 бита). Duo S - эталонная платформа,
представляющая семейство RISC-V Sophgo (CV1800B, SG2002, SG2000, CV181x;
например, Milk-V Duo 64M, Duo 256M, Duo S и совместимые платы Sophgo); другие
представители семейства являются целями портирования и ещё не проверены на
оборудовании. Текущий статус по компонентам - в
[матрице оборудования](docs/HARDWARE-MATRIX.md) и
[статусе проверки](#статус-проверки).

**Как установить CorBian на Milk-V Duo S (SD-карта или eMMC)?**
SD-карта: скачайте `CorBian-DuoS-riscv64-sd.img.xz` и `SHA256SUMS` из
[релиза v0.3.1](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1),
проверьте контрольную сумму, запишите сырой образ на всю microSD-карту
(например, через `xz -dc` + `dd` в Linux/macOS, balenaEtcher или Raspberry Pi
Imager в Windows), вставьте карту и подключите питание USB-C. eMMC: прошейте
`CorBian-DuoS-riscv64-emmc-usb.zip` официальной процедурой Milk-V
CviBurn/CviUsbDownload. Первый вход - `root` / `corcor`; пароль просрочен и его
необходимо сменить при первом входе. См. [руководство для SD](docs/INSTALL-SD.md),
[руководство для eMMC](docs/INSTALL-EMMC.md),
[руководство по установке на 6 языках для Windows/Linux/macOS](docs/INSTALLER-WINDOWS-LINUX-MACOS.md)
и [готовые промпты для ИИ](docs/AI-INSTALL-PROMPTS.md). Существующие системы
Debian 13 могут вместо этого добавить подписанный APT-репозиторий
([руководство для Debian](docs/INSTALL-DEBIAN.md)).

**В чём разница между CorBian и Armbian?**
CorBian - независимый дистрибутив Debian 13 (Trixie) для Milk-V Duo S, а не
ремикс Armbian: он не использует репозиторий пакетов, слой выполнения или поток
пакетов Armbian, собирает пользовательское пространство из зафиксированных
официальных снимков Debian и содержит собственные пакеты ядра и дерева
устройств, полные образы SD/eMMC, подписанный APT-репозиторий и инструменты
обновления/восстановления. Работа над ядром начинается с Linux 7.3.10 плюс набор
патчей Sophgo/Armbian, который остаётся под GPL-2.0 и указан в
[docs/GPL-SOURCES.md](docs/GPL-SOURCES.md). Armbian - отдельный общественный
дистрибутив со своими образами, пакетами и каналами поддержки.

**Какое ядро загружают образы CorBian 0.3.1?**
И SD-, и eMMC-образы v0.3.1 загружают экспериментальное ядро XTheadVector
`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2` (VLEN 128). XTheadVector является
экспериментальным: проверки на плате (24/24) и бенчмарки (32/32) пройдены
2026-12-27/28, результаты зависят от нагрузки, и общее ускорение или гарантия
безопасности не заявляются; независимая проверка экспериментального исключения
GhostWrite ещё продолжается. APT-репозиторий хранит оба канала ядра в компоненте
`experimental` с Pin-Priority -10, поэтому APT устанавливает или обновляет их
только по точной версии; это закрепление APT не зависит от ядра, уже
загруженного образом. Консервативное ядро `7.3.10-corevo` `1.0.0` (без
XTheadVector) - отдельный экспериментальный APT-пакет для существующих установок
Debian (проверено на плате 2026-12-28, PASS=38 FAIL=0 SKIP=1), и это не ядро,
загружаемое образами v0.3.1. См. [docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md)
и [docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md).

**CorBian - это open source?**
Оригинальные работы CorBian используют CPUL-1.1 - source-available лицензию (не
лицензию OSI open source). Патчи/конфигурация ядра Linux и модуль mailbox
распространяются под GPL-2.0-only, драйвер TPU - под GPL-2.0-or-later, а Debian,
Linux, U-Boot, OpenSBI и другие сторонние компоненты сохраняют свои оригинальные
лицензии. См. [docs/LICENSES.md](docs/LICENSES.md).

**Каков статус Bluetooth в CorBian 0.3.1?**
Контроллер Bluetooth AIC8800 `hci0` активен в образах SD и eMMC v0.3.1
(`bluetooth.service` и `corbian-btattach.service` активны, BlueZ,
`aic8800_btlpm`). Передача данных BLE-GATT проверена 32/32 на 0.3.1.
Bluetooth-аудио, сопряжение с удалённым устройством и SPP не проверены и не
заявлены. См. [docs/AIC8800-BLUETOOTH.md](docs/AIC8800-BLUETOOTH.md).

**Поддерживает ли CorBian камеру, ISP или VPU?**
Нет. В CorBian 0.3.1 нет поддержки камеры, ISP или VPU: не интегрированы
драйверы и патчи Sophgo/Cvitek VI, ISP или VPSS, а модули сенсоров V4L2 не имеют
хост-стороннего CSI/ISP-приёмника. [docs/CAMERA-ISP-VPU.md](docs/CAMERA-ISP-VPU.md)
содержит только инвентаризацию и план; поддержка камеры/ISP/VPU - будущая работа.

**Каков статус проверки оборудования для 0.3.1?**
Точные образы SD и eMMC v0.3.1 проверены на Milk-V Duo S 2027-01-01 (оба
носителя загружены, принудительная смена пароля, doctor 17/17 PASS, heartbeat
C906L/mailbox-ping, Bluetooth, WLAN/SSH, APT). Метод USB BootROM CviBurn не
применялся для eMMC-пакета 0.3.1 (вместо этого прямая запись точного образа с
обратной проверкой чтения). Bluetooth-сопряжение/аудио/SPP и передача данных
USB-NCM не проверены. Статус обновляется только по реальным доказательствам с
платы - результаты на хосте или в эмуляторе никогда не считаются проверкой на
оборудовании.

**Можно ли использовать CorBian бесплатно для исследований, преподавания или прототипов?**
Да. CPUL-1.1 включает бесплатное Research and Prototype Use, предоставляемое
автоматически текстом лицензии - предварительное одобрение, регистрация или
письменное соглашение не требуются. Оно охватывает физических лиц и организации
(включая университеты, исследовательские институты, школы, ассоциации и
компании) для некоммерческих исследований, преподавания, студенческих работ и
дипломов, оценки, тестирования, исследований осуществимости, а также разработки,
модификации и тестирования прототипов и концепций (включая внутреннее
прототипирование в компаниях).

**Когда нужна Professional Edition?**
Отдельная платная письменная лицензия требуется, как только устройство, образ
или продукт с компонентами CorBian продаётся, сдаётся в аренду или иным образом
передаётся третьим лицам, когда программное обеспечение или прототип
эксплуатируется продуктивно (например, в качестве сервера, шлюза или сервиса
для клиентов), либо при любом другом производственном или коммерческом
использовании - см. [LICENSES/CPUL-1.1.txt](LICENSES/CPUL-1.1.txt).

**Могу ли я опубликовать свой форк, патчи или тестовый образ?**
Да - некоммерческие форки, патчи, изменённые версии и экспериментальные или
тестовые сборки (включая воспроизводимые тестовые образы), созданные в рамках
Personal Use или Research and Prototype Use, могут публиковаться (например, в
публичном репозитории или для дипломной работы) при условии явного указания
CorBian и проекта CorBian, включения лицензии CPUL-1.1, сохранения изменённых
файлов под CPUL-1.1 и соблюдения рамок Personal Use или Research and Prototype
Use. Коммерческая перепродажа, распространение или перепубликация за пределами
этих бесплатных видов использования требуют предварительного письменного
разрешения.

## Контакты

Сообщения об уязвимостях и запросы исходников GPL: `apt@corcor.org`

**Языки:** [English](README.md) | [Deutsch](README.de.md) | [简体中文](README.zh.md) | [Français](README.fr.md) | [Español](README.es.md) | [Русский](README.ru.md)
