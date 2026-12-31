<p align="center">
  <img src="assets/branding/corbian-logo.png?v=20261229" alt="Логотип CorBian" width="560">
</p>

> **Note (2026-12-31):** current release is `v0.3.0` (build `final-20261231`); canonical details are in [README.md](README.md) and [docs/RELEASE-NOTES-0.3.0.md](docs/RELEASE-NOTES-0.3.0.md).

# CorBian

**Раскройте потенциал вашей Milk-V Duo S.**

Debian 13. RISC-V 64 бита. Работа на двух ядрах. Аппаратное ускорение.

CorBian объединяет экосистему Debian 13 (Trixie) с выделенной аппаратной
интеграцией для Milk-V Duo S и её SoC Sophgo SG2000.

- **Пользовательское пространство Debian 13 Trixie** — собрано из
  зафиксированных официальных снимков Debian; CorBian добавляет только
  компоненты для Duo S: ядро, дерево устройств, initramfs, загрузку и
  восстановление (без предустановленных приложений и сервисов производителя).
- **Два ядра под Linux 7.3.10** — C906 Linux и C906L RTOS работают
  одновременно; почтовый ящик CMDQU проверен: 1000/1000 обменов (0 ошибок) и
  5000/5000 ответов под нагрузкой.
- **Аппаратное ускорение** — интеграция TPU в ядре (`cv181x_tpu`,
  DMA-BUF/CMA) и экспериментальный опциональный канал XTheadVector
  (VLEN 128; 24/24 проверок на плате, 32/32 бенчмарка).
- **Подписанные пакеты, диагностика и восстановление** — GPG-подписанный
  APT-репозиторий, воспроизводимые базовые пакеты, `corbian-doctor`,
  `corbian-update` с резервной копией перед обновлением и откатом
  файлов/пакетов, `corbian-stock-rollback` и `corbian-boot-config` для
  инвентаризации, резервного копирования/проверки и восстановления `/boot`.

## Начало работы

- [Скачать установочные образы и контрольные суммы (релиз GitHub)](https://github.com/corcor-org/CorBian/releases)
- [Обзор установки](docs/INSTALLATION.md)
- Руководства по установке (на английском): [карта SD](docs/INSTALL-SD.md) | [eMMC](docs/INSTALL-EMMC.md) | [из Debian 13](docs/INSTALL-DEBIAN.md)
- Промпты установки для ИИ-ассистентов: [SD / eMMC / Debian](docs/AI-INSTALL-PROMPTS.md)
- [Поддержка оборудования](docs/HARDWARE-MATRIX.md)
- [Примечания к релизу](docs/RELEASE-NOTES-0.2.0.md)
- [Статус и манифест релиза](docs/RELEASE-MANIFEST.md)
- [Веб-сайт](https://corbian.corcor.org/ru/) | [APT-репозиторий](https://corbian.corcor.org/apt/)

Установите CorBian на Milk-V Duo S из проверенного образа SD или eMMC
([загрузки и контрольные суммы](https://github.com/corcor-org/CorBian/releases)),
либо добавьте CorBian в существующую систему Debian 13 (Trixie) `riscv64`.

**Release candidate (проект v0.2.0).** Оба канала ядра сейчас доступны
**опционально в APT-компоненте `experimental`** (Pin-Priority -10, установка
с точной версией): стабильное ядро/дерево устройств `7.3.10-corevo` `1.0.0`
и тестовый канал XTheadVector `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`.
Компонент `main` содержит инструменты платформы и прошивку. Опубликованные,
локально собранные и проверенные версии см. в
[Статусе и манифесте релиза](docs/RELEASE-MANIFEST.md).

Личное некоммерческое использование покрытых компонентов бесплатно по
CPUL-1.0; компоненты под GPL сохраняют свои лицензии.
Исходный код доступен, но это не OSI open source.

**Языки:** [English](README.md) | [Deutsch](README.de.md) | [简体中文](README.zh.md) | [Français](README.fr.md) | [Español](README.es.md) | [Русский](README.ru.md)

## Документация (на английском)

- [Архитектура](docs/ARCHITECTURE.md)
- [Установка](docs/INSTALLATION.md)
- [Поддержка оборудования и матрица совместимости](docs/HARDWARE-MATRIX.md)
- [Статус и манифест релиза](docs/RELEASE-MANIFEST.md)
- [Политика обновлений](docs/UPDATE-POLICY.md)
- [Восстановление](docs/RECOVERY.md)
- [Безопасность](docs/SECURITY.md)
- [Планы развития](docs/ROADMAP.md)
- [Лицензии](docs/LICENSES.md) | [Исходники GPL и сторонних компонентов](docs/GPL-SOURCES.md)

## Лицензирование

Оригинальные компоненты CorBian, покрытые CorBian Personal Use License 1.0
(CPUL-1.0), распространяются по модели двойного лицензирования. CPUL-1.0 —
source-available, но не OSI open source: лицензия оставляет CorBian открытым
для частного использования физическими лицами и защищает ценность
собственных технологий для организаций и коммерческого использования.

- **Personal Edition:** бесплатно для частного некоммерческого использования
  физическими лицами.
- **Professional Edition:** отдельная письменная лицензия для коммерческого и
  организационного использования компонентов под CPUL.

Модуль ядра почтового ящика CorBian (`kernel/mailbox/`), патчи и конфигурация
ядра распространяются под GPL-2.0-only для совместимости с Linux. Драйвер TPU
(`cv181x_tpu`) — под GPL-2.0-or-later. Debian, Linux, U-Boot, OpenSBI и другие
сторонние компоненты сохраняют свои лицензии. См. [LICENSE](LICENSE),
[NOTICE](NOTICE), [docs/LICENSES.md](docs/LICENSES.md) и
[docs/GPL-SOURCES.md](docs/GPL-SOURCES.md).

## Контакты

Сообщения об уязвимостях и запросы исходников GPL: `apt@corcor.org`
