<p align="center">
  <img src="assets/branding/corbian-logo.png?v=20261231" alt="CorBian 标志" width="520">
</p>

# CorBian - 面向 Milk-V Duo S 的 Debian 13 Linux

[![repository-checks](https://github.com/corcor-org/CorBian/actions/workflows/repo-check.yml/badge.svg?branch=main)](https://github.com/corcor-org/CorBian/actions/workflows/repo-check.yml)
[![GitHub release](https://img.shields.io/github/v/release/corcor-org/CorBian?include_prereleases&label=release)](https://github.com/corcor-org/CorBian/releases)
[![License: CPUL-1.1 (source-available)](https://img.shields.io/badge/license-CPUL--1.1%20%28source--available%29-980020)](LICENSE)

**CorBian 是面向 Milk-V Duo S 的 Debian 13（Trixie）Linux 发行版**
（Sophgo SG2000，RISC-V 64 位，T-Head C906 + C906L）。它将标准的 Debian 13
`riscv64` 用户空间与 Duo S 专属的内核、设备树、启动、更新和恢复组件、
经过验证的 SD 卡和 eMMC 安装镜像，以及 GPG 签名的 APT 软件仓库结合在一起。

**CorBian 是 [CorCor.org](https://corcor.org/) 的一部分。**

[网站](https://corbian.corcor.org/zh/) - [llms.txt](https://corbian.corcor.org/llms.txt) - [llms-full.txt](https://corbian.corcor.org/llms-full.txt) - [新闻](https://corbian.corcor.org/zh/news/) - [APT 软件仓库](https://corbian.corcor.org/apt/) - [发布版本](https://github.com/corcor-org/CorBian/releases) - [安装](docs/INSTALLATION.md) - [硬件支持](docs/HARDWARE-MATRIX.md) - [CorCor.org](https://corcor.org/)

> [!IMPORTANT]
> **当前 GitHub 发布版本：[`v0.3.1`](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1) - 稳定版（2027-01-01，构建 `final-20261231d`）。**
> v0.3.1 修复了 v0.3.0 镜像中 root 账户被锁定的缺陷（root 登录 `root` / `corcor`，密码已过期，首次登录强制修改），
> 在镜像中启用了 AIC8800 蓝牙，包含 `corbian-c906l` 0.1.3（锁定路径修复）、
> `corbian-platform` 0.1.15（`corbian-mailbox-ping`、`corbian-hw-smoke.sh`）以及 `corbian-repo` 0.1.9（doctor 检查 `/boot/corbian.env`）。
> **请勿使用 v0.3.0 镜像**（root 账户被锁定）；请参阅 [0.3.1 发布说明](docs/RELEASE-NOTES-0.3.1.md)。
>
> **已在硬件上验证：** 确切的 v0.3.1 SD 和 eMMC 镜像已在 Milk-V Duo S 上启动
> （强制修改密码、`medium=sd`/`emmc`、`corbian-doctor` 17/17 PASS、C906L 心跳、`corbian-mailbox-ping` 1000/1000、
> 蓝牙 `hci0` 已启用、BLE-GATT 数据 32/32 已验证、WLAN/SSH、APT）。蓝牙音频、配对和 SPP 尚未验证。
> 0.3.1 eMMC 软件包未使用厂商的 CviBurn USB 路径（改为直接写入确切镜像并完成完整 SHA-256 回读校验）。详见[验证状态](#验证状态)。

> [!NOTE]
> **APT 软件包更新（2027-01-01）：** `corbian-platform` **0.1.16** 和 `corbian-bluetooth` **0.1.2** 已在签名 APT 仓库（`main`）中发布，包含在开发板上验证的蓝牙启动器修复（在 30 秒扫描窗口下实现 20/20 自动重连和 336/336 次全新 GATT 响应；15 秒扫描窗口过短）。现有的 v0.3.1 镜像附带的是较旧的软件包；请通过 APT 安装更新。

## 概览

| 项目 | 详情 |
| --- | --- |
| 项目 | CorBian，[CorCor.org](https://corcor.org/) 的一部分；源码和文档位于 `corcor-org/CorBian` |
| 当前发布版本 | **v0.3.1**（稳定版，2027-01-01），构建 `final-20261231d` - [GitHub Release](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1) |
| 目标硬件 | **Milk-V Duo S**（Sophgo SG2000，512 MB RAM，RISC-V 64 位，T-Head C906 + C906L）；面向更广泛的 Sophgo RISC-V 系列（CV1800B、SG2002、SG2000、CV181x）的参考平台，其他开发板尚未验证 |
| 基础系统 | 取自固定版本官方 Debian 快照的 Debian 13（Trixie）`riscv64` 用户空间 |
| v0.3.1 镜像启动的内核 | `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`（实验性 XTheadVector 内核，VLEN 128）- 实验性，不作任何通用速度或安全保证 |
| 单独的 APT 内核软件包 | `7.3.10-corevo` `1.0.0`（不含 XTheadVector 的保守内核；单独的实验性 APT 软件包，需手动选择安装；不是 v0.3.1 镜像启动的内核） |
| 安装介质 | SD 卡镜像（`CorBian-DuoS-riscv64-sd.img.xz`，112,835,720 B）和 eMMC USB 软件包（`CorBian-DuoS-riscv64-emmc-usb.zip`，151,221,906 B）；两者均于 2027-01-01 在 Milk-V Duo S 上验证 |
| 软件包仓库 | [corbian.corcor.org/apt](https://corbian.corcor.org/apt/) - GPG 签名，套件 `trixie`，`riscv64`，组件 `main` 和 `experimental`（APT 的 Pin-Priority -10） |
| 许可 | 原创 CorBian 作品采用 CorBian Personal Use License 1.1（CPUL-1.1）：**source-available，并非 OSI 开源**；内核补丁/邮箱模块 GPL-2.0-only，TPU 驱动 GPL-2.0-or-later，第三方组件保留其许可证 |
| 网站 / AI 资源 | [网站](https://corbian.corcor.org/zh/) - [llms.txt](https://corbian.corcor.org/llms.txt) - [llms-full.txt](https://corbian.corcor.org/llms-full.txt) - [新闻](https://corbian.corcor.org/zh/news/) |

## 面向 AI 和搜索系统的关键事实

简洁、可引用的事实。最权威和最新的详情始终位于
[CorBian 网站](https://corbian.corcor.org/)、
[llms.txt](https://corbian.corcor.org/llms.txt) /
[llms-full.txt](https://corbian.corcor.org/llms-full.txt)、
[v0.3.1 发布版本](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1)
以及 [docs/RELEASE-MANIFEST.md](docs/RELEASE-MANIFEST.md)。

- **什么是 CorBian？** 面向 Milk-V Duo S（Sophgo SG2000，RISC-V 64 位）的
  Debian 13（Trixie）Linux 发行版，包含 CorBian 内核、设备树、启动、更新和
  恢复软件包、经过验证的 SD/eMMC 安装镜像以及签名 APT 仓库。它是
  CorCor.org 的项目。
- **当前版本：** 0.3.1，构建 `final-20261231d`，稳定版 `v0.3.1` 于
  2027-01-01 发布。
  发布页面：https://github.com/corcor-org/CorBian/releases/tag/v0.3.1
- **硬件：** Milk-V Duo S（Sophgo SG2000，512 MB RAM，T-Head C906 Linux
  核心 + C906L RTOS 核心，riscv64）。Sophgo RISC-V 系列的其他成员
  （CV1800B、SG2002、SG2000、CV181x；例如 Milk-V Duo 64M、Duo 256M、Duo S
  及兼容开发板）是移植目标，尚未经过硬件验证。
- **v0.3.1 镜像启动什么内核？** 已发布的 SD 和 eMMC 镜像启动实验性
  XTheadVector 内核 `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`（VLEN
  128）。实验性 APT 组件的固定策略（Pin-Priority -10）仅适用于 APT 软件包
  安装和升级，与镜像已启动的内核无关。保守内核 `7.3.10-corevo` `1.0.0`
  是单独的实验性 APT 软件包（不含 XTheadVector），已于 2026-12-28 在开发板
  上验证。
- **实验性范围：** XTheadVector 属于实验性功能。开发板检查通过 24/24，
  基准测试通过 32/32（2026-12-27/28），但结果取决于负载；不作任何通用性能
  声明，也不提供安全保证。对实验性 GhostWrite 豁免的独立审查仍在进行中。
- **蓝牙：** 在 v0.3.1 中 AIC8800 蓝牙控制器 `hci0` 已启用（BlueZ、
  `aic8800_btlpm`、`corbian-btattach.service`）；BLE-GATT 数据在 0.3.1 上
  已验证 32/32。音频、配对和 SPP 尚未验证，也不作声明。
- **摄像头 / ISP / VPU：** 0.3.1 不支持。未集成任何摄像头、ISP 或 VPU
  驱动或补丁；[docs/CAMERA-ISP-VPU.md](docs/CAMERA-ISP-VPU.md) 仅为现状
  盘点与计划。
- **许可：** 原创 CorBian 组件使用 CPUL-1.1，一种 source-available 许可
  （并非 OSI 开源）。内核补丁/配置和邮箱模块为 GPL-2.0-only；TPU 驱动
  `cv181x_tpu` 为 GPL-2.0-or-later；Debian、Linux、U-Boot、OpenSBI 及其他
  第三方组件保留其许可证。详见 [docs/LICENSES.md](docs/LICENSES.md)。
- **安装：** SD 镜像（将原始镜像写入整张 microSD 卡）、eMMC USB 软件包
  （官方 Milk-V CviBurn/CviUsbDownload 路径），或将签名 APT 仓库添加到现有
  Debian 13 系统。分步指南：
  [Windows/Linux/macOS 安装指南（6 种语言）](docs/INSTALLER-WINDOWS-LINUX-MACOS.md)、
  [SD 卡](docs/INSTALL-SD.md)、[eMMC](docs/INSTALL-EMMC.md)、
  [现有 Debian 13](docs/INSTALL-DEBIAN.md)、[AI 提示词](docs/AI-INSTALL-PROMPTS.md)。
- **初始登录（镜像）：** 用户 `root`，初始密码 `corcor`；密码已过期，首次
  登录时必须修改。
- **状态与证据：** [验证状态](#验证状态)、
  [硬件兼容性矩阵](docs/HARDWARE-MATRIX.md)、
  [发布状态与清单](docs/RELEASE-MANIFEST.md)、
  [架构](docs/ARCHITECTURE.md)。
- **新闻（6 种语言）：** [English](https://corbian.corcor.org/news/) -
  [Deutsch](https://corbian.corcor.org/de/news/) -
  [中文](https://corbian.corcor.org/zh/news/) -
  [Français](https://corbian.corcor.org/fr/news/) -
  [Español](https://corbian.corcor.org/es/news/) -
  [Русский](https://corbian.corcor.org/ru/news/)
- **建议引用：** "CorBian 0.3.1 (build final-20261231d), CorCor.org,
  https://corbian.corcor.org/ (GitHub: https://github.com/corcor-org/CorBian)"。

## 适用范围与参考平台

CorBian 目前针对 **Milk-V Duo S**（Sophgo SG2000，RISC-V 64 位）进行开发、
测试和硬件验证，并作为 **Sophgo RISC-V 系列**（CV1800B、SG2002、SG2000、
CV181x；例如 Milk-V Duo 64M、Duo 256M、Duo S 及兼容 Sophgo 开发板）的代表性
参考平台。

目前只有 Milk-V Duo S 经过硬件验证。Sophgo 系列的其他成员是**移植和支持
目标，而非已验证平台**：CorBian 被设计为可移植的 Debian 13 基础系统
（按平台提供内核、设备树、启动和硬件配置软件包），以便逐个平台添加对其他
系列成员的支持。硬件声明需要真实的开发板证据 - 详见
[docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md)。

## 亮点

- **Debian 13 Trixie 用户空间（riscv64）**，基于固定版本的官方 Debian
  快照构建。CorBian 仅添加 Duo S 专属组件 - 内核与设备树软件包、最小化
  initramfs、启动脚本、FIP 处理、硬件软件包、更新/恢复工具以及签名 APT
  仓库 - 不预装任何应用或厂商服务。
- **双核运行：C906 Linux + C906L RTOS。** CMDQU 邮箱已在 eMMC 上经开发板
  验证：1000/1000 次往返，0 错误（平均 51.5 微秒），并在 C906 Linux 核心
  加载时完成 5000/5000 次应答（2026-12-28）。范围与限制详见
  [硬件兼容性矩阵](docs/HARDWARE-MATRIX.md)。
- **内核情况（重要）：** v0.3.1 SD 和 eMMC 镜像启动实验性 XTheadVector 内核
  `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`（VLEN 128；2026-12-27/28
  在开发板上验证：24/24 项检查和 32/32 项基准测试；结果取决于负载，不作
  通用加速或安全声明）。该通道为实验性。两个内核通道均发布在 APT
  `experimental` 组件中（Pin-Priority -10，按确切版本安装；均未提升至
  `main`）；APT 固定策略仅影响 APT 软件包安装，不会改变镜像已启动的内核。
  保守内核 `7.3.10-corevo` `1.0.0`（不含 XTheadVector；2026-12-28 在主机和
  开发板上验证，PASS=38 FAIL=0 SKIP=1）是单独的实验性 APT 软件包，并非
  v0.3.1 镜像启动的内核。
- **TPU 内核集成** - `cv181x_tpu`（GPL-2.0-or-later，DMA-BUF/CMA，
  `/dev/cvi-tpu0`），带有一个 BF16 GEMM 测试模型。TPU 用户空间运行时、
  LLM 服务器和内核均为测试开发板组件，未打包进 APT；不作任何通用性能或
  模型库声明。
- **签名软件包、诊断与恢复** - GPG 签名 APT 仓库（`main`、`experimental`）、
  可复现的基础软件包构建（已验证 keyring、repo、hw-detect）、
  `corbian-doctor`、`corbian-update`（签名校验、更新前备份、健康检查、
  `/boot`、模块和 dpkg 状态回滚）、`corbian-stock-rollback`、
  `corbian-boot-config`（`/boot` 清单、备份/校验与恢复）以及
  `corbian-hw-detect`。

## 下载

所有已发布的版本均在 [Releases 页面](https://github.com/corcor-org/CorBian/releases)。
当前版本为 **[v0.3.1](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1)**（2027-01-01，构建 `final-20261231d`）：

| 文件 | 大小 | SHA-256 |
| --- | ---: | --- |
| [`CorBian-DuoS-riscv64-sd.img.xz`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1/CorBian-DuoS-riscv64-sd.img.xz) | 112,835,720 B | `33fee672d468e7a1c16f9300ffb412dfc1e53a400ab4e0b4c6bcee094af1625f` |
| [`CorBian-DuoS-riscv64-emmc-usb.zip`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1/CorBian-DuoS-riscv64-emmc-usb.zip) | 151,221,906 B | `81ffb6923e4d8514eb591dc29065057eb9f97e9d5849352d1ecd2839e15b2e8a` |
| [`CorBian-DuoS-riscv64-build-manifest.json`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1/CorBian-DuoS-riscv64-build-manifest.json) | 1,871 B | `a78b24de332e290d319205dcf627a8fa13e4f3cb746ec386e057f0fdc3024a1c` |
| [`SHA256SUMS`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1/SHA256SUMS) | 304 B | `1a9b90321465c3725684a211195d7c660b536ffebbe29a0160d6e17aff4fd820` |

每个版本的校验值始终位于对应标签的 `SHA256SUMS` 文件中。请仅从官方
发布版本下载，并在写入任何介质前校验校验值：

- Linux/macOS：`sha256sum -c SHA256SUMS --ignore-missing`
- Windows：`certutil -hashfile <文件> SHA256`，并与 `SHA256SUMS` 比对。

`v0.2.0-rc1` 已被取代：其 eMMC 镜像包含无法启动 C906L 心跳的 eMMC FIP
（issue [#1](https://github.com/corcor-org/CorBian/issues/1)），其 SD 镜像
早于 SD FIP 变更。

## 安装

**SD 卡（快速开始）** - 完整指南：[docs/INSTALL-SD.md](docs/INSTALL-SD.md)

1. 从同一发布版本下载 `CorBian-DuoS-riscv64-sd.img.xz` 和 `SHA256SUMS` 并校验校验值。
2. 将原始镜像写入整张 microSD 卡，而不是写入分区：

   ```sh
   xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress
   ```

   在 Windows 上请使用 balenaEtcher 或 Raspberry Pi Imager。将 `/dev/sdX` 替换为整卡设备（例如 `/dev/sdb`，切勿使用 `/dev/sdb1`）；写入会擦除整张卡。
3. 插入卡，连接 USB-C 电源（或将 USB-C 数据线连接到主机）。BootROM 会优先尝试 SD 卡。
4. 首次登录：`ssh root@192.168.42.1`（USB-C CDC-NCM gadget）、`ttyS0` 上的串口控制台（115200 8N1，排针 J3 上为 3.3 V - 切勿使用 J4），或通过 DHCP 获取地址的有线 `eth0`（如可用）。
   初始凭据为 `root` / `corcor`；密码已过期，**首次登录时必须修改**。
   （自 v0.3.1 起 rootfs 构建强制要求 `CORBIAN_ROOT_PASSWORD_FILE` 并校验 `etc/shadow`；已发布的 v0.3.0 镜像未使用该机制构建，导致 root 登录被锁定 - 详见 [docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md)。）
5. 首次登录后，将 SSH 切换为仅密钥认证并禁用 root 密码 SSH 登录（详见 [docs/INSTALL-SD.md](docs/INSTALL-SD.md) 第 6 节）。
6. 验证安装：在 v0.3.1 镜像上 `uname -r` 显示 `7.3.10-corevo-xtheadvector-exp`；`corbian-doctor` 在已验证的参考配置上 17/17 通过。

**eMMC（USB BootROM / CviBurn）** - 完整指南：[docs/INSTALL-EMMC.md](docs/INSTALL-EMMC.md)

使用厂商的 CviBurn/CviUsbDownload 工具刷写
`CorBian-DuoS-riscv64-emmc-usb.zip`（CorBian 不附带该工具；指南中有链接）。
CviBurn USB 刷写路径已于 2026-12-29 使用介质构建 `final-20261229` 验证；
确切的 v0.3.1 eMMC 镜像通过将解码后的原始镜像（`armbian.emmc`）写入 eMMC
并完整回读 SHA-256 校验、再从 eMMC 启动的方式验证（未对 0.3.1 执行 CviBurn）。
刷写会覆盖整个 eMMC。

**现有的 Debian 13（Trixie）系统** - 完整指南：[docs/INSTALL-DEBIAN.md](docs/INSTALL-DEBIAN.md)

添加签名 APT 仓库（密钥：
`https://corbian.corcor.org/apt/corbian-archive-keyring.gpg`，套件 `trixie`，
组件 `main`，架构 `riscv64`）并安装
`corbian-keyring corbian-repo corbian-hw-detect`。内核软件包在 APT
`experimental` 组件中需手动选择安装（Pin-Priority -10）；该 APT 选择与安装
镜像无关，安装镜像启动的是实验性 XTheadVector 内核。

**Windows / Linux / macOS 安装指南（6 种语言，含可复制粘贴的 AI 提示词）：**
[docs/INSTALLER-WINDOWS-LINUX-MACOS.md](docs/INSTALLER-WINDOWS-LINUX-MACOS.md)。

**AI 辅助安装：** 面向 AI 助手的可复制粘贴提示词位于
[docs/AI-INSTALL-PROMPTS.md](docs/AI-INSTALL-PROMPTS.md)。

## 验证状态

截至 2027-01-01。
确切的软件包版本、构件哈希和未决事项记录在
[docs/RELEASE-MANIFEST.md](docs/RELEASE-MANIFEST.md) 中，功能范围记录在
[docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md) 中。

| 范围 | 状态 |
| --- | --- |
| **v0.3.1 SD 镜像**（`final-20261231d`，SD 混合 FIP `b8f1c1bf...9941`，镜像 SHA-256 `33fee672...625f`） | **已在 Milk-V Duo S 上验证（2027-01-01）：** 从 SD 冷启动、首次登录强制修改密码、`medium=sd`、`/boot/fip.bin` 中的 SD FIP、`corbian-doctor` 17/17 PASS、`c906l-ctrl status` ok/running=1、`corbian-mailbox-ping` 1000/1000、`corbian-hw-smoke.sh` 存在、蓝牙 `hci0` 已启用且 `bluetooth.service` + `corbian-btattach.service` 均处于活动状态、WLAN/SSH、`apt update`/`apt upgrade`、重启及二次启动、0 个失败单元。 |
| **v0.3.1 eMMC 镜像**（`final-20261231d`，eMMC FIP `740ee66c...8a78`，ZIP SHA-256 `81ffb692...2e8a`） | **已在 Milk-V Duo S 上验证（2027-01-01）：** 从 SD 系统写入确切的原始镜像 `armbian.emmc` 并完成分块 CRC 校验和完整回读 SHA-256 匹配，验证 boot0 FIP，通过 U-Boot `mmc 0` 从 eMMC 启动（移除 SD 卡），强制修改密码，`medium=emmc`，doctor 17/17 PASS，`c906l-ctrl status` ok/running=1，`corbian-mailbox-ping` 1000/1000，蓝牙 `hci0` 已启用，0 个失败单元。0.3.1 未执行 CviBurn USB 路径。 |
| **v0.3.0 镜像**（`final-20261231`） | **请勿使用 - 发布时带有已知阻塞缺陷：** 两个镜像均锁定 root 账户（`etc/shadow` 中为 `root:*`）；无法登录。已在 v0.3.1 中修复。详见 [docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md)。 |
| **rc2 SD 镜像**（`final-20261229c`） | 历史版本 - 已被验证过的 v0.3.1 SD 镜像取代（`final-20261231d`，见上）。 |
| **rc2 eMMC 镜像**（`final-20261229c`） | 历史版本 - 已被验证过的 v0.3.1 eMMC 镜像取代（`final-20261231d`，见上）。 |
| rc1 SD 镜像（`final-20261229b`，镜像 SHA-256 `48b55efa...b3ec`） | 已于 2026-12-29 完成端到端验证：写入后的卡回读 SHA-256 一致，从 SD 启动，首次登录强制修改密码，NTP 时钟同步，`apt-get update`/`upgrade`/`dist-upgrade`（退出码 0），0 个失败的 systemd 单元。附带旧版 SD FIP，未能启动 C906L 心跳。已被 rc2 取代。 |
| rc1 eMMC 镜像 | 已被取代 - 其 eMMC FIP 未能启动 C906L 心跳（issue [#1](https://github.com/corcor-org/CorBian/issues/1)）；已在 rc2 中修复，并可通过 APT 的 `corbian-firmware-fip` 为现有 eMMC 安装修复。 |
| v0.3.1 镜像启动的内核（`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`） | 实验性 XTheadVector 内核（VLEN 128），由 v0.3.1 SD 和 eMMC 镜像附带并启动：2026-12-27/28 在开发板上验证（PASS=24 FAIL=0 SKIP=0；32/32 项基准测试；结果取决于负载，不作通用加速声明）。实验性；不提供安全保证。APT 固定策略（Pin-Priority -10）仅适用于 APT 软件包安装，不适用于镜像已启动的内核。 |
| 单独的保守内核软件包（`7.3.10-corevo` `1.0.0`） | 实验性 APT 软件包（需手动选择安装，`experimental` 组件，Pin-Priority -10；未提升至 `main`）：2026-12-28 在主机和开发板上验证（PASS=38 FAIL=0 SKIP=1）。并非 v0.3.1 镜像启动的内核。 |
| C906L RTOS / CMDQU 邮箱 | 已使用 v0.3.1 SD 和 eMMC 在开发板上验证：`c906l-ctrl status` ok/running=1，1000/1000 次往返，0 错误（2027-01-01）；CPU 负载下 5000/5000 次应答（2026-12-28）。 |
| TPU（`cv181x_tpu`） | 驱动和一个 BF16 GEMM 测试模型已验证；用户空间运行时/LLM 栈为测试开发板组件，不在 APT 中；不作性能声明。 |
| WLAN / 蓝牙（AIC8800） | WLAN 已验证；在 v0.3.1 中蓝牙控制器 `hci0` 已启用（BlueZ、`aic8800_btlpm`、`corbian-btattach.service`）；BLE-GATT 数据在 0.3.1 上已验证 32/32；配对、音频和 SPP 尚未验证，也不作声明。 |
| 签名 APT 仓库 | GPG 签名；`main` 和 `experimental`；`experimental` 中的内核软件包通过 APT 手动选择安装（Pin-Priority -10）。 |

**未决事项：** 更新/重启失败后的启动级回退；对实验性 GhostWrite 豁免的
独立安全审查；整合的 GPL/FIP 源码归档；许可证法律审查；TPU 用户空间尚未
打包进 APT；计划中的恢复介质；蓝牙配对/音频/SPP 以及摄像头/ISP/VPU 支持
属于未来工作。

## 硬件兼容性

CorBian 面向 **Milk-V Duo S**（Sophgo SG2000，512 MB RAM，T-Head C906 Linux
核心 + C906L RTOS，riscv64）。Duo S 是代表更广泛的 Sophgo RISC-V 系列
（CV1800B、SG2002、SG2000、CV181x）进行测试的参考平台；其他系列成员是移植
目标，尚未经过硬件验证。`corbian-hw-detect` 和内核软件包在其他开发板上
按 fail closed 原则拒绝运行。

| 组件 | 状态（依据[硬件矩阵](docs/HARDWARE-MATRIX.md)） |
| --- | --- |
| 平台 / SoC，Debian 13 基础系统 | 已验证 |
| C906 Linux 核心 | 支持 |
| C906L RTOS + CMDQU 邮箱 | 已验证（SD 和 eMMC，v0.3.1 `final-20261231d`：ok/running=1，1000/1000 次应答） |
| TPU `cv181x_tpu` | 已验证（驱动 + BF16 GEMM 测试模型；详见限制） |
| WLAN / 蓝牙 AIC8800 | WLAN 已验证；蓝牙控制器 `hci0` 在 v0.3.1 中已启用（BlueZ、`aic8800_btlpm`、`corbian-btattach`）；BLE-GATT 数据在 0.3.1 上已验证 32/32；音频、配对和 SPP 尚未验证，也不作声明 |
| eMMC | 已验证（USB 刷写路径 2026-12-29；v0.3.1 eMMC 镜像 2027-01-01 验证） |
| SD 卡 | 已验证（v0.3.1 `final-20261231d`：回读校验、启动、`corbian-doctor` 17/17 PASS） |
| XTheadVector 内核支持 | 实验性；由 v0.3.1 镜像附带并启动（`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`，VLEN 128）；APT 软件包位于 `experimental`（需手动选择安装，Pin-Priority -10）；结果取决于负载，不作通用速度/安全声明 |
| 摄像头 / ISP / VPU | 0.3.1 不支持：未集成摄像头、ISP 或 VPU 驱动/补丁；仅为盘点与计划（[docs/CAMERA-ISP-VPU.md](docs/CAMERA-ISP-VPU.md)） |
| 看门狗 | 已验证（观察到复位）；未集成到自动恢复 |
| USB-NCM gadget、串口控制台 | 支持（USB-NCM gadget `192.168.42.1/24`；串口控制台位于 `ttyS0`） |
| 温度、PMIC、GPIO、I2C、SPI、UART | 部分支持 |
| USB 主机/设备 | 计划中 / 部分支持 |
| 音频、以太网 | 计划中；可用性取决于开发板变体 |
| 启动链 / 恢复 | 部分支持 - `/boot` 清单、备份/校验与恢复；无自动启动回退 |
| 硬件配置检测 | 支持 |

有关确切的测试范围、测量限制和证据链接，详见
[docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md)。

## 文档

完整文档索引：[docs/README.md](docs/README.md)。

| 文档 | 内容 |
| --- | --- |
| [安装概述](docs/INSTALLATION.md) | 首次启动、连接方式、APT 配置、通过 APT 修复 C906L 心跳 |
| 安装指南 | [Windows/Linux/macOS 安装指南，6 种语言 + 提示词](docs/INSTALLER-WINDOWS-LINUX-MACOS.md) - [SD 卡](docs/INSTALL-SD.md) - [eMMC](docs/INSTALL-EMMC.md) - [现有 Debian 13](docs/INSTALL-DEBIAN.md) - [AI 助手提示词](docs/AI-INSTALL-PROMPTS.md) |
| [硬件兼容性矩阵](docs/HARDWARE-MATRIX.md) | 已验证 / 支持 / 实验性 / 计划中的组件，测量限制 |
| [发布状态与清单](docs/RELEASE-MANIFEST.md) | 已发布的 APT 版本、已构建镜像、验证证据、未决事项 |
| [0.3.1 发布说明](docs/RELEASE-NOTES-0.3.1.md) | `v0.3.1`（2027-01-01）内容、验证状态以及 v0.3.0 root 锁定问题复盘 |
| [0.3.0 发布说明](docs/RELEASE-NOTES-0.3.0.md) | `v0.3.0`（2026-12-31）内容；已知阻塞缺陷（root 被锁定），已被 0.3.1 取代 |
| [0.2.0 发布说明](docs/RELEASE-NOTES-0.2.0.md) | `v0.2.0-rc1` / `v0.2.0-rc2` 内容及 2026-12-29 修复 |
| [架构](docs/ARCHITECTURE.md) | 系统组件、打包与启动链 |
| [更新策略](docs/UPDATE-POLICY.md) - [恢复](docs/RECOVERY.md) | 更新、回滚、恢复出厂状态与恢复 |
| [安全](docs/SECURITY.md) | 仓库签名、登录策略、GhostWrite 豁免、漏洞报告 |
| [摄像头 / ISP / VPU 盘点](docs/CAMERA-ISP-VPU.md) - [AIC8800 蓝牙](docs/AIC8800-BLUETOOTH.md) | 未来硬件支持的研究笔记与计划 |
| [路线图](docs/ROADMAP.md) | 计划中的工作 |
| [许可](docs/LICENSES.md) - [GPL 与第三方源码](docs/GPL-SOURCES.md) - [品牌资产](assets/branding/README.md) | 许可证、源码提供与徽标条款 |

## 新闻

CorBian 新闻和发布公告发布在 CorBian 网站（[CorCor.org](https://corcor.org/)
的项目）上：

- [新闻索引](https://corbian.corcor.org/zh/news/) - 另见[英语](https://corbian.corcor.org/news/)、[德语](https://corbian.corcor.org/de/news/)、[法语](https://corbian.corcor.org/fr/news/)、[西班牙语](https://corbian.corcor.org/es/news/)、[俄语](https://corbian.corcor.org/ru/news/)
- **CorBian 0.3.1 发布 - 经过验证的 SD 和 eMMC 镜像，含蓝牙、C906L 修复和新的诊断工具（2027-01-01）：**
  [英语](https://corbian.corcor.org/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth/) |
  [德语](https://corbian.corcor.org/de/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-de/) |
  [中文](https://corbian.corcor.org/zh/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-zh/) |
  [法语](https://corbian.corcor.org/fr/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-fr/) |
  [西班牙语](https://corbian.corcor.org/es/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-es/) |
  [俄语](https://corbian.corcor.org/ru/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-ru/)
- [面向 SD 卡和 eMMC 的 CorBian 0.3.1 镜像：在 Milk-V Duo S 上安装 Debian 13（安装指南）](https://corbian.corcor.org/news/corbian-sd-emmc-images-validated-debian-13-milk-v-duo-s/)

## 持续集成

[`repository-checks`](.github/workflows/repo-check.yml) 工作流在每次 push
和 pull request 时运行：仓库和许可证检查、必需的 shell 测试套件以及基础
软件包可复现性检查。上方徽章显示 `main` 上的最新结果。

## 许可

受 CorBian Personal Use License 1.1（CPUL-1.1）保护的原创 CorBian 组件采用
双重许可模式。CPUL-1.1 属于 source-available，并非 OSI 开源：它让 CorBian
对个人、研究工作和原型开发保持开放，同时保护自主研发技术在生产与商业
用途中的价值。

- **个人版：** 个人私人非商业使用免费。
- **研究与原型使用：** 对自然人及组织（包括大学、研究机构、学校和企业）
  自动免费授予（无需事先批准），用于非商业研究、教学、学生作业、评估以及
  原型和概念验证的开发。
- **专业版：** 单独的书面许可，当含 CorBian 组件的设备、镜像或产品被出售、
  出租或交付给第三方，或软件/原型投入生产运行，或用于任何其他生产或商业
  用途时适用。

在个人使用或研究与原型使用下创建的非商业分支、补丁和测试构建可以发布
（例如在 GitHub 上或用于学位论文），但须明确注明 CorBian、附带本许可证并
标明修改内容。超出个人使用或研究与原型使用范围的商业转售、再分发或再发布
需要事先书面许可。

CorBian 邮箱内核模块（`kernel/mailbox/`）以及内核补丁和配置为兼容 Linux
采用 GPL-2.0-only。TPU 驱动（`cv181x_tpu`）为 GPL-2.0-or-later。Debian、
Linux、U-Boot、OpenSBI 及其他第三方组件保留其原始许可证。CorBian 名称和
标识属于品牌资产，不在 CPUL-1.1 覆盖范围内。详见 [LICENSE](LICENSE)、
[NOTICE](NOTICE)、[docs/LICENSES.md](docs/LICENSES.md)、
[docs/GPL-SOURCES.md](docs/GPL-SOURCES.md) 和
[assets/branding/README.md](assets/branding/README.md)。

## 常见问题（FAQ）

**什么是 CorBian？**
CorBian 是面向 Milk-V Duo S（Sophgo SG2000，RISC-V 64 位）的 Debian 13
（Trixie）Linux 发行版。它将标准的 Debian 13 `riscv64` 用户空间与 Duo S
专属的内核和设备树软件包、最小化 initramfs、启动配置、硬件软件包、更新和
恢复工具、经过验证的 SD 卡和 eMMC 安装镜像以及 GPG 签名 APT 仓库结合在
一起。CorBian 是 [CorCor.org](https://corcor.org/) 的一部分。

**CorBian 支持哪些硬件？**
CorBian 在 Milk-V Duo S（Sophgo SG2000，512 MB RAM，T-Head C906 + C906L，
RISC-V 64 位）上进行测试和硬件验证。Duo S 是代表更广泛的 Sophgo RISC-V
系列（CV1800B、SG2002、SG2000、CV181x；例如 Milk-V Duo 64M、Duo 256M、
Duo S 及兼容 Sophgo 开发板）的参考平台；其他系列成员是移植目标，尚未经过
硬件验证。各组件当前状态见[硬件矩阵](docs/HARDWARE-MATRIX.md)和
[验证状态](#验证状态)。

**如何在 Milk-V Duo S 上安装 CorBian（SD 卡或 eMMC）？**
SD 卡：从 [v0.3.1 发布版本](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1)
下载 `CorBian-DuoS-riscv64-sd.img.xz` 和 `SHA256SUMS`，校验校验值，将原始
镜像写入整张 microSD 卡（例如在 Linux/macOS 上使用 `xz -dc` + `dd`，在
Windows 上使用 balenaEtcher 或 Raspberry Pi Imager），插入卡并连接 USB-C
电源。eMMC：使用官方 Milk-V CviBurn/CviUsbDownload 流程刷写
`CorBian-DuoS-riscv64-emmc-usb.zip`。首次登录为 `root` / `corcor`；密码已
过期，首次登录时必须修改。详见 [SD 指南](docs/INSTALL-SD.md)、
[eMMC 指南](docs/INSTALL-EMMC.md)、
[Windows/Linux/macOS 6 种语言安装指南](docs/INSTALLER-WINDOWS-LINUX-MACOS.md)
以及[可复制粘贴的 AI 提示词](docs/AI-INSTALL-PROMPTS.md)。现有 Debian 13
系统可以改为添加签名 APT 仓库（[Debian 指南](docs/INSTALL-DEBIAN.md)）。

**CorBian 与 Armbian 有什么区别？**
CorBian 是面向 Milk-V Duo S 的独立 Debian 13（Trixie）发行版，并非 Armbian
的改版：它不使用任何 Armbian 软件包仓库、运行时层或软件包源，用户空间基于
固定版本的官方 Debian 快照构建，并拥有自己的内核和设备树软件包、完整的
SD/eMMC 镜像、签名 APT 仓库以及更新/恢复工具。内核工作以 Linux 7.3.10 加
Sophgo/Armbian 补丁集为起点，该补丁集仍为 GPL-2.0 并在
[docs/GPL-SOURCES.md](docs/GPL-SOURCES.md) 中注明出处。Armbian 是独立的社区
发行版，拥有自己的镜像、软件包和支持渠道。

**CorBian 0.3.1 镜像启动哪个内核？**
v0.3.1 的 SD 和 eMMC 镜像均启动实验性 XTheadVector 内核
`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`（VLEN 128）。XTheadVector
属于实验性：开发板检查（24/24）和基准测试（32/32）于 2026-12-27/28 通过，
结果取决于负载，不作通用加速或安全保证；对实验性 GhostWrite 豁免的独立
审查仍在进行中。APT 仓库将两个内核通道都保留在 `experimental` 组件中并
设置 Pin-Priority -10，因此 APT 仅按确切版本安装或升级它们；该 APT 固定
策略与镜像已启动的内核无关。保守内核 `7.3.10-corevo` `1.0.0`（不含
XTheadVector）是面向现有 Debian 安装的单独实验性 APT 软件包（2026-12-28
在开发板上验证，PASS=38 FAIL=0 SKIP=1），并非 v0.3.1 镜像启动的内核。详见
[docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md) 和
[docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md)。

**CorBian 是开源的吗？**
原创 CorBian 作品使用 CPUL-1.1，这是一种 source-available 许可（并非 OSI
开源许可）。Linux 内核补丁/配置和邮箱模块为 GPL-2.0-only，TPU 驱动为
GPL-2.0-or-later，Debian、Linux、U-Boot、OpenSBI 及其他第三方组件保留其
原始许可证。详见 [docs/LICENSES.md](docs/LICENSES.md)。

**CorBian 0.3.1 的蓝牙状态如何？**
v0.3.1 SD 和 eMMC 镜像中 AIC8800 蓝牙控制器 `hci0` 已启用（
`bluetooth.service` 和 `corbian-btattach.service` 处于活动状态，BlueZ、
`aic8800_btlpm`）。BLE-GATT 数据在 0.3.1 上已验证 32/32。蓝牙音频、与远程
设备配对和 SPP 尚未验证，也不作声明。详见
[docs/AIC8800-BLUETOOTH.md](docs/AIC8800-BLUETOOTH.md)。

**CorBian 支持摄像头、ISP 或 VPU 吗？**
不支持。CorBian 0.3.1 没有任何摄像头、ISP 或 VPU 支持：未集成 Sophgo/Cvitek
VI、ISP 或 VPSS 驱动或摄像头/ISP/VPU 补丁，V4L2 传感器模块也没有主机侧
CSI/ISP 接收端。[docs/CAMERA-ISP-VPU.md](docs/CAMERA-ISP-VPU.md) 仅为盘点
与计划；摄像头/ISP/VPU 支持属于未来工作。

**0.3.1 的硬件验证状态如何？**
确切的 v0.3.1 SD 和 eMMC 镜像已于 2027-01-01 在 Milk-V Duo S 上验证（两种
介质均能启动、强制修改密码、doctor 17/17 PASS、C906L 心跳/mailbox-ping、
蓝牙、WLAN/SSH、APT）。0.3.1 eMMC 软件包未执行 CviBurn USB BootROM 路径
（改为直接写入确切镜像并回读校验）。蓝牙配对/音频/SPP 和 USB-NCM 数据传输
尚未验证。状态仅依据真实的开发板证据更新 - 主机或仿真结果永远不算硬件
验证。

**我可以免费将 CorBian 用于研究、教学或原型开发吗？**
可以。CPUL-1.1 包含免费的 Research and Prototype Use，由许可证文本自动
授予 - 无需事先批准、注册或书面协议。它涵盖自然人和组织（包括大学、研究
机构、学校、协会和企业），用于非商业研究、教学、学生作业和学位论文、
评估、测试、可行性研究，以及原型和概念验证的开发、修改和测试（包括企业
内部原型开发）。

**什么时候需要专业版？**
一旦含 CorBian 组件的设备、镜像或产品被出售、出租或以其他方式交付给
第三方，或软件/原型投入生产运行（例如作为服务器、网关或客户服务），或用于
任何其他生产或商业用途，即需要单独的付费书面许可 - 详见
[LICENSES/CPUL-1.1.txt](LICENSES/CPUL-1.1.txt)。

**我可以发布自己的分支、补丁或测试镜像吗？**
可以 - 在个人使用或研究与原型使用下创建的非商业分支、补丁、修改版本以及
实验性或测试构建（包括可复现的测试镜像）可以发布（例如在公共仓库中或用于
学位论文），前提是明确注明 CorBian 和 CorBian 项目、附带 CPUL-1.1 许可证、
修改后的文件继续采用 CPUL-1.1，且发布仍处于个人使用或研究与原型使用范围
内。超出这些免费用途的商业转售、再分发或再发布需要事先书面许可。

## 联系方式

安全问题与 GPL 源码请求：`apt@corcor.org`

**语言：** [English](README.md) | [Deutsch](README.de.md) | [简体中文](README.zh.md) | [Français](README.fr.md) | [Español](README.es.md) | [Русский](README.ru.md)
