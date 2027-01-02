<p align="center">
  <img src="assets/branding/corbian-logo.png?v=20261231" alt="CorBian 标志" width="520">
</p>

# CorBian - 面向 Milk-V Duo S 的 Debian 13 Linux

[![repository-checks](https://github.com/corcor-org/CorBian/actions/workflows/repo-check.yml/badge.svg?branch=main)](https://github.com/corcor-org/CorBian/actions/workflows/repo-check.yml)
[![release: RISC-V v0.4.0](https://img.shields.io/badge/release-RISC--V%20v0.4.0-980020)](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0)
[![release: ARM64 v0.3.1-arm64](https://img.shields.io/badge/release-ARM64%20v0.3.1--arm64-980020)](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64)
[![License: CPUL-1.1 (source-available)](https://img.shields.io/badge/license-CPUL--1.1%20%28source--available%29-980020)](LICENSE)

**CorBian 是面向 Milk-V Duo S 的 Debian 13（Trixie）Linux 发行版**
（Sophgo SG2000）。它支持该板的两种 CPU 架构：**RISC-V 64 位**
（T-Head C906 + C906L）和 **ARM64**（Cortex-A53）。CorBian 将标准的
Debian 13 用户空间（`riscv64` 或 `arm64`）与 Duo S 专属的内核、设备树、
启动、更新和恢复组件、经过验证的 SD 卡和 eMMC 安装镜像，以及 GPG 签名的
多架构 APT 软件仓库结合在一起。

**CorBian 是 [CorCor.org](https://corcor.org/) 的一部分。**

[网站](https://corbian.corcor.org/zh/) - [llms.txt](https://corbian.corcor.org/llms.txt) - [llms-full.txt](https://corbian.corcor.org/llms-full.txt) - [新闻](https://corbian.corcor.org/zh/news/) - [APT 软件仓库](https://corbian.corcor.org/apt/) - [发布版本](https://github.com/corcor-org/CorBian/releases) - [安装](docs/INSTALLATION.md) - [硬件支持](docs/HARDWARE-MATRIX.md) - [CorCor.org](https://corcor.org/)

> [!IMPORTANT]
> **当前 GitHub 发布版本（均于 2027-01-02 发布）：**
>
> - **[`v0.4.0`](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0) - RISC-V（`riscv64`）**：构建 `0.4.0-candidate-20270102`，内核 `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3`（VLEN 128，实验性通道；包含 SG2000 摄像头模块；内核 Image 与 `1.0.0~exp2` 相比仅增加摄像头模块，其余逐字节相同）。资源：SD 镜像、eMMC USB 包、构建清单和 `SHA256SUMS`。
> - **[`v0.3.1-arm64`](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64) - ARM64（`arm64`）**：构建 `arm64-full`（Run6），Linux 7.3.10 arm64 内核 `7.3.10-corevo-arm64` `1.0.1`，适用于 Cortex-A53。资源：SD 镜像、eMMC USB 包、构建清单和 `SHA256SUMS`。
>
> **已在硬件上验证（Milk-V Duo S，2027-01-02，两个版本）：** 确切的 SD 和 eMMC 镜像均已写入、回读（SHA-256 一致）并启动；首次登录强制修改 root 密码；`corbian-doctor` 17/17 PASS；C906L RTOS 核心运行（RISC-V：`c906l-ctrl` ok/running=1；ARM64：mailbox v2 1000/1000，平均 13.8 微秒）；WLAN、NTP 和 `apt-get update`（退出码 0）；重启 PASS。详情与限制见[验证状态](#验证状态)。
>
> 较早的 RISC-V 版本 [`v0.3.1`](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1)（2027-01-01，构建 `final-20261231d`）作为**历史版本**继续提供。**请勿使用 v0.3.0 镜像**（root 账户被锁定）；请参阅 [0.3.1 发布说明](docs/RELEASE-NOTES-0.3.1.md)。

> [!NOTE]
> **APT 软件包状态（2027-01-02）：** https://corbian.corcor.org/apt/ 处的签名 APT 仓库为**多架构（`riscv64` + `arm64`）**，suite `trixie`，组件 `main` 和 `experimental`。`main` 当前包含 `corbian-repo` 0.1.10、`corbian-platform` 0.1.16（`riscv64`/`all`）和 0.1.17（`arm64`）、`corbian-bluetooth` 0.1.2、`corbian-c906l` 0.1.3（`riscv64`）、`corbian-tpu-runtime` 1.4.0 和 `corbian-tpu-userspace` 0.1.1（`arm64`）、`corbian-keyring` 0.1.2、`corbian-firmware-fip` 0.1.2、`corbian-firmware-aic8800` 0.1.0、`corbian-hw-detect` 0.1.1 以及 `corbian-8051` 0.2.1（`riscv64`/`arm64`，独立 Stage 1 软件包）。`experimental` 包含[验证状态](#验证状态)中列出的摄像头和内核软件包；其 Pin-Priority -10 仅适用于通过 APT 安装。现有安装镜像包含构建时最新的软件包版本；请通过 APT 更新。

## 概览

| 项目 | 详情 |
| --- | --- |
| 项目 | CorBian，[CorCor.org](https://corcor.org/) 的一部分；源码和文档位于 `corcor-org/CorBian`，单一分支 `main` |
| 当前版本 | **v0.4.0**（RISC-V，2027-01-02，构建 `0.4.0-candidate-20270102`）- [GitHub 发布](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0)；**v0.3.1-arm64**（ARM64，2027-01-02，构建 `arm64-full` / Run6）- [GitHub 发布](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64)；较早的 v0.3.1（RISC-V，2027-01-01）为历史版本 |
| 目标硬件 | **Milk-V Duo S**（Sophgo SG2000，512 MB 内存）- RISC-V 64 位（T-Head C906 + C906L）**和** ARM64（Cortex-A53）；仅在 Milk-V Duo S 上验证；其他 Sophgo 芯片/板卡（CV1800B、SG2002、SG2000、CV181x）为可移植性目标，尚未验证 |
| 基础系统 | 基于固定官方 Debian 快照的 Debian 13（Trixie）`riscv64` 和 `arm64` 用户空间 |
| v0.4.0（RISC-V）镜像启动的内核 | `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3`（实验性 XTheadVector 内核，VLEN 128，包含 SG2000 摄像头模块；内核 Image 与 `1.0.0~exp2` 相比仅增加摄像头模块，其余逐字节相同）- 实验性，不作一般速度或安全性声明 |
| v0.3.1-arm64 镜像启动的内核 | `7.3.10-corevo-arm64` `1.0.1`（Linux 7.3.10 arm64，Cortex-A53） |
| 安装介质（RISC-V v0.4.0） | SD 卡镜像（`CorBian-DuoS-riscv64-sd.img.xz`，113,041,328 B）和 eMMC USB 包（`CorBian-DuoS-riscv64-emmc-usb.zip`，151,601,765 B）；两者均于 2027-01-02 在 Milk-V Duo S 上验证 |
| 安装介质（ARM64 v0.3.1-arm64） | SD 卡镜像（`CorBian-DuoS-arm64-sd.img.xz`，97,005,748 B）和 eMMC USB 包（`CorBian-DuoS-arm64-emmc-usb.zip`，143,150,280 B）；两者均于 2027-01-02 在 Milk-V Duo S 上验证 |
| 软件仓库 | [corbian.corcor.org/apt](https://corbian.corcor.org/apt/) - GPG 签名，suite `trixie`，多架构（`riscv64` + `arm64`），组件 `main` 和 `experimental`（Pin-Priority -10 仅适用于 APT 安装）；keyring 指纹 `5ACB75AB65C257A0CBF7B8716DF9DA8B6C860E7F` |
| 许可证 | 原始 CorBian 作品采用 CorBian Personal Use License 1.1（CPUL-1.1）：**source-available，非 OSI 开源**；内核补丁/mailbox 为 GPL-2.0-only，TPU 驱动 `cv181x_tpu` 为 GPL-2.0-or-later，TPU runtime 1.4.0 为 GPL-2.0，ARM64 摄像头模块/工具在适用处为 GPL-2.0-only，AIC8800 固件按供应商条款，Debian 软件包遵循各自许可证 |
| 网站 / AI 资源 | [网站](https://corbian.corcor.org/zh/) - [llms.txt](https://corbian.corcor.org/llms.txt) - [llms-full.txt](https://corbian.corcor.org/llms-full.txt) - [新闻](https://corbian.corcor.org/zh/news/) |

## 面向 AI 与搜索系统的关键事实

简明、可引用的事实。权威且最新的信息始终位于
[CorBian 网站](https://corbian.corcor.org/zh/)、
[llms.txt](https://corbian.corcor.org/llms.txt) /
[llms-full.txt](https://corbian.corcor.org/llms-full.txt)、
[v0.4.0 发布](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0) /
[v0.3.1-arm64 发布](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64)
以及 [docs/RELEASE-MANIFEST.md](docs/RELEASE-MANIFEST.md)。

- **CorBian 是什么？** 面向 Milk-V Duo S（Sophgo SG2000）的 Debian 13（Trixie）
  Linux 发行版，支持两种 CPU 架构：RISC-V 64 位（T-Head C906 Linux 核心 + C906L
  RTOS 核心）和 ARM64（Cortex-A53）。它提供 CorBian 内核、设备树、启动、更新和
  恢复软件包、经过验证的 SD/eMMC 安装镜像以及签名的多架构 APT 软件仓库。它是
  CorCor.org 的一个项目。
- **当前版本（2027-01-02）：** RISC-V `0.4.0`，构建
  `0.4.0-candidate-20270102`，发布 `v0.4.0`
  （https://github.com/corcor-org/CorBian/releases/tag/v0.4.0）；ARM64
  `0.3.1-arm64`，构建 `arm64-full`（Run6），发布 `v0.3.1-arm64`
  （https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64）。较早的
  RISC-V 版本 `v0.3.1`（2027-01-01，构建 `final-20261231d`）作为历史版本继续
  提供。
- **硬件：** Milk-V Duo S（Sophgo SG2000，512 MB 内存；RISC-V T-Head C906 +
  C906L 和 ARM64 Cortex-A53）。仅 Milk-V Duo S 经过硬件验证；其他 Sophgo
  芯片/板卡（CV1800B、SG2002、SG2000、CV181x；例如 Milk-V Duo 64M、Duo 256M）
  为可移植性目标，尚未验证。
- **v0.4.0 RISC-V 镜像启动什么内核？** 实验性 XTheadVector 内核
  `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3`（VLEN 128，包含 SG2000 摄像头
  模块；内核 Image 与 `1.0.0~exp2` 相比仅增加摄像头模块，其余逐字节相同）。该
  通道的 `1.0.0~exp2` 和 `1.0.0~exp3` 以及 `7.3.10-corevo` `1.0.0` + `1.0.1`
  内核软件包位于 APT `experimental` 组件（Pin-Priority -10；仅适用于 APT
  安装）。XTheadVector 为实验性：板级检查 24/24 与基准测试 32/32 通过
  （2026-12-27/28），结果依赖负载；不作一般性能声明，也不提供安全保证。
- **v0.3.1-arm64 镜像启动什么内核？** Linux 7.3.10 arm64 内核
  `7.3.10-corevo-arm64` `1.0.1`（适用于 Cortex-A53）；对应的 arm64 内核软件包
  位于 APT `experimental` 组件。
- **摄像头（实验性）：** RISC-V v0.4.0 镜像包含 `corbian-camera` 0.1.0 和
  `corbian-camera-diag` 0.1.0（APT `experimental`）；overlay `ov5647-j2.dtbo`
  为可选启用，默认未在 `/boot/corbian.env` 中启用；已在硬件上捕获首个
  640x480 RAW 帧。ARM64 v0.3.1-arm64：OV5647 MIPI RAW 640x480 已验证；overlay
  默认未启用。两种架构上的图像质量/校准和压力测试仍待完成。
- **蓝牙 / WLAN（AIC8800）：** RISC-V v0.4.0：`hci0` 仅在初次启动时被
  soft-block；执行 `rfkill unblock bluetooth` 后进入 UP RUNNING，并在重启后
  保持；BLE 配对、音频和 SPP 尚未测试。ARM64 v0.3.1-arm64：`wlan0` 和 `hci0`
  为 UP RUNNING；`corbian-btattach` 在首次启动时可能需要重试一次；Wi-Fi 未预
  配置；BLE 配对和音频仍待完成。
- **APT 仓库：** https://corbian.corcor.org/apt/ - 多架构（`riscv64` +
  `arm64`），suite `trixie`，组件 `main` 和 `experimental`；keyring 指纹
  `5ACB75AB65C257A0CBF7B8716DF9DA8B6C860E7F`。`main` 当前：`corbian-repo`
  0.1.10、`corbian-platform` 0.1.16（`riscv64`/`all`）/ 0.1.17（`arm64`）、
  `corbian-bluetooth` 0.1.2、`corbian-c906l` 0.1.3（`riscv64`）、
  `corbian-tpu-runtime` 1.4.0 + `corbian-tpu-userspace` 0.1.1（`arm64`）、
  `corbian-keyring` 0.1.2、`corbian-firmware-fip` 0.1.2、
  `corbian-firmware-aic8800` 0.1.0、`corbian-hw-detect` 0.1.1、
  `corbian-8051` 0.2.1（`riscv64`/`arm64`，独立 Stage 1 软件包）。
  `experimental`（`riscv64`）：`corbian-camera` 0.1.0、`corbian-camera-diag`
  0.1.0、`7.3.10-corevo-xtheadvector-exp` `linux-image`/`dtb` 1.0.0~exp2 +
  1.0.0~exp3、`7.3.10-corevo` `linux-image`/`dtb` 1.0.0 + 1.0.1。
  `experimental`（`arm64`）：`corbian-c906l` 0.1.4、`7.3.10-corevo-arm64`
  `linux-image`/`dtb` 1.0.1。
- **源码布局：** 单一 GitHub 分支 `main`；RISC-V 源码位于仓库根目录
  （[riscv/README.md](riscv/README.md)），ARM64 源码位于 `arm64/`
  （`arm64/install/`、`arm64/camera/`），8051 驱动/固件源码位于 `8051/`
  （Stage 1，已发布，packaging 位于 `8051/packaging/`，可通过 APT `main`
  安装 `corbian-8051` 0.2.1）；参见
  [docs/REPOSITORY-LAYOUT.md](docs/REPOSITORY-LAYOUT.md) 和
  [docs/ARM64-STATUS-20270102.md](docs/ARM64-STATUS-20270102.md)。原 `arm64`
  分支已于 2027-01-02 合并到 `main` 并删除。
- **许可证：** 原始 CorBian 组件采用 CPUL-1.1，一种 source-available 许可证
  （非 OSI 开源）。内核补丁/配置和 mailbox 模块为 GPL-2.0-only；TPU 驱动
  `cv181x_tpu` 为 GPL-2.0-or-later；TPU runtime 1.4.0 为 GPL-2.0；ARM64 摄像头
  模块/工具在适用处为 GPL-2.0-only；AIC8800 固件按供应商条款；Debian 软件包保留
  各自许可证。参见 [docs/LICENSES.md](docs/LICENSES.md)。
- **安装：** SD 镜像（将原始镜像写入整张 microSD 卡）、eMMC USB 包（官方
  Milk-V CviBurn/CviUsbDownload 路径），或将签名 APT 仓库添加到现有 Debian 13
  系统。分步指南：
  [Windows/Linux/macOS 安装指南（6 种语言）](docs/INSTALLER-WINDOWS-LINUX-MACOS.md)、
  [SD 卡](docs/INSTALL-SD.md)、[eMMC](docs/INSTALL-EMMC.md)、
  [现有 Debian 13](docs/INSTALL-DEBIAN.md)、[AI 提示词](docs/AI-INSTALL-PROMPTS.md)。
- **首次登录（镜像）：** 用户 `root`，初始密码 `corcor`；密码已过期，首次登录时
  必须修改。未预装 Wi-Fi 凭据。启动时时钟滞后，请在 `apt-get update` 前等待 NTP
  同步。
- **状态与证据：** [验证状态](#验证状态)、
  [硬件兼容性矩阵](docs/HARDWARE-MATRIX.md)、
  [发布状态与清单](docs/RELEASE-MANIFEST.md)、
  [ARM64 状态](docs/ARM64-STATUS-20270102.md)、
  [架构](docs/ARCHITECTURE.md)。
- **新闻（6 种语言）：** [English](https://corbian.corcor.org/news/) -
  [Deutsch](https://corbian.corcor.org/de/news/) -
  [Chinese](https://corbian.corcor.org/zh/news/) -
  [French](https://corbian.corcor.org/fr/news/) -
  [Spanish](https://corbian.corcor.org/es/news/) -
  [Russian](https://corbian.corcor.org/ru/news/)
- **建议引用：** “CorBian 0.4.0（RISC-V，构建 0.4.0-candidate-20270102）和
  0.3.1-arm64（ARM64，构建 arm64-full），CorCor.org，2027-01-02，
  https://corbian.corcor.org/（GitHub：https://github.com/corcor-org/CorBian）”。

## 适用范围与参考平台

CorBian 在 **Milk-V Duo S**（Sophgo SG2000，512 MB 内存）上针对其两种 CPU
架构进行开发、测试和硬件验证：

- **RISC-V 64 位：** T-Head C906 Linux 核心 + C906L RTOS 核心（`riscv64`）。
- **ARM64：** Cortex-A53（`arm64`）。

目前只有 Milk-V Duo S 经过硬件验证。其他 Sophgo 芯片和板卡（CV1800B、SG2002、
SG2000、CV181x；例如 Milk-V Duo 64M、Duo 256M）是**可移植性和支持目标，而非
已验证平台**：CorBian 设计为可移植的 Debian 13 基础（按平台提供内核、设备树、
启动和硬件配置文件软件包），以便逐个平台添加对更多家族成员的支持。硬件声明
需要真实的板级证据——参见 [docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md)
和 [docs/ARM64-STATUS-20270102.md](docs/ARM64-STATUS-20270102.md)。

## 主要特性

- **Debian 13 Trixie 用户空间（riscv64 和 arm64）**，基于固定的官方 Debian
  快照构建。CorBian 仅添加 Duo S 专属组件——内核与设备树软件包、最小
  initramfs、启动脚本、FIP 处理、硬件软件包、更新/恢复工具以及签名的多架构
  APT 仓库——不预装应用程序或供应商服务。
- **一块板上的两种架构：** RISC-V（`riscv64`，C906 + C906L）和 ARM64
  （`arm64`，Cortex-A53）均从单一分支 `main` 构建（RISC-V 源码在根目录，
  ARM64 源码在 `arm64/`），并作为按架构区分的版本发布（`v0.4.0` 和
  `v0.3.1-arm64`）。
- **双核运行：C906 Linux + C906L RTOS。** CMDQU mailbox 在 RISC-V 上已通过
  板级验证（v0.4.0 SD 和 eMMC：1000/1000 次往返，0 错误，平均 48.5 微秒 SD /
  48.8 微秒 eMMC；2026-12-28 在 CPU 负载下 5000/5000 次回复），在 ARM64 上
  也已验证（v0.3.1-arm64：mailbox v2 1000/1000，平均 13.8 微秒，C906L
  `ok/running=1`）。范围与限制参见
  [硬件兼容性矩阵](docs/HARDWARE-MATRIX.md)。
- **内核情况（重要）：** v0.4.0 RISC-V 镜像启动实验性 XTheadVector 内核
  `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3`（VLEN 128；包含 SG2000 摄像头
  模块；内核 Image 与 `1.0.0~exp2` 相比仅增加摄像头模块，其余逐字节相同；
  实验性通道，不作一般速度或安全性声明）。APT `experimental` 组件
  （Pin-Priority -10）包含 `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2` 和
  `1.0.0~exp3` 以及保守内核 `7.3.10-corevo` `1.0.0` + `1.0.1`（不含
  XTheadVector）；APT pin 仅影响 APT 软件包安装，不会改变镜像已启动的内核。
  v0.3.1-arm64 镜像启动 Linux 7.3.10 arm64 `7.3.10-corevo-arm64` `1.0.1`
  （适用于 Cortex-A53；对应软件包位于 `experimental`）。
- **TPU：** RISC-V 提供内核驱动 `cv181x_tpu`（GPL-2.0-or-later，DMA-BUF/CMA，
  `/dev/cvi-tpu0`）及单个 BF16 GEMM 测试模型；RISC-V 用户态 TPU runtime 和
  LLM 栈仍为测试板组件，未为 RISC-V 打包进 APT。ARM64 v0.3.1-arm64 在 APT
  `main` 中提供 `corbian-tpu-runtime` 1.4.0（GPL-2.0）和
  `corbian-tpu-userspace` 0.1.1：runtime-health PASS、INT8 GEMM PASS、基准
  p50 约 66 微秒、cvimodel 768x1280 BF16 平均 0.867 毫秒。不作一般性能或
  模型库声明。
- **摄像头（实验性，可选启用）：** v0.4.0 RISC-V 包含 `corbian-camera` 0.1.0
  和 `corbian-camera-diag` 0.1.0（APT `experimental`）；OV5647 overlay
  `ov5647-j2.dtbo` 为可选启用，默认未在 `/boot/corbian.env` 中启用；已在硬件上
  捕获首个 640x480 RAW 帧。ARM64 v0.3.1-arm64 已验证 OV5647 MIPI RAW 640x480
  捕获（overlay 默认未启用；摄像头模块/工具和补丁在适用处为 GPL-2.0-only）。
  图像质量、校准和压力测试仍待完成；摄像头不是稳定功能。
- **签名软件包、诊断与恢复** - GPG 签名的多架构 APT 仓库（`main`、
  `experimental`）、可重现的基础软件包构建（keyring、repo、hw-detect 已验证）、
  `corbian-doctor`、`corbian-update`（签名校验、更新前备份、健康检查、回滚
  `/boot`、模块和 dpkg 状态）、`corbian-stock-rollback`、`corbian-boot-config`
  （`/boot` 清单、备份/校验与恢复）以及 `corbian-hw-detect`。
- **Stage 1 开发中（非受支持功能，不包含在镜像发布版本中）：** 8051 驱动项目
  已发布在源码树的 `8051/` 目录（ABI v2 内核模块 `corbian-8051.ko` 因使用
  GPL-only 内核符号而为 GPL-2.0-only；固件 heartbeat-v2 270 B，SHA-256
  `9b60a340...`；工具/固件/文档为 CPUL-1.1；主机测试 100 PASS / 0 FAIL；无
  autoload，默认只读 `allow_write=0`、`owner_confirmed=0`，写路径需显式
  opt-in）。2027-01-02 在 Milk-V Duo S 上的两项板级测试均 PASS：RISC-V
  v0.4.0 SD 第二轮（preflight 接受复位默认 CTRL0 `0x0520000c`，LOAD 在保持
  复位状态下按掩码写入最终配置 `0x05200084` 并回读 SRAM；使用 bootkey 的
  `start` 运行 heartbeat-v2：2.5 秒内 122 个一致采样，Magic CB51、Version 2、
  Hostkey=Echo=0xC0B18051、State 1、Counter 9->324、Seq 18->648，观察到低字节
  进位跨越 254->258 和 508->514；`stop` 冻结 338/676；20/20 次重复测试 PASS）
  以及 ARM64 v0.3.1-arm64 SD（只读标志 `0x03cb3ee7`；LOAD OK，
  `CTRL0=0x05200084`，SRAM 回读；`start` running，2.5 秒内 229 个一致采样，
  Counter 6->320、Seq 12->640，低字节进位跨越 254->256 和 510->512；`stop`
  冻结 325/650；20/20 次测试 PASS；`rmmod` 干净，dmesg 与健康检查 OK）。
  剩余限制：完整的 32 位计数器回绕仅在模拟器中验证（硬件上观察到低字节进位
  跨越），RTC/闹钟、SDIO 和 C906L-mailbox 回归测试待完成。源码已在 GitHub
  发布，packaging 位于 `8051/packaging/`；`corbian-8051` 0.2.1 可从签名的
  多架构 APT 仓库（`main`，riscv64 + arm64）安装。该项目**不属于任何镜像
  发布版本**（不在 v0.4.0 / v0.3.1-arm64 中）；默认只读，写路径需显式
  opt-in。

## 下载

所有已发布版本均位于 [Releases 页面](https://github.com/corcor-org/CorBian/releases)。
当前版本为 **[v0.4.0](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0)**（RISC-V，2027-01-02，构建 `0.4.0-candidate-20270102`）和 **[v0.3.1-arm64](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64)**（ARM64，2027-01-02，构建 `arm64-full` / Run6）。

**RISC-V - v0.4.0（2027-01-02）：**

| 资源 | 大小 | SHA-256 |
| --- | ---: | --- |
| [`CorBian-DuoS-riscv64-sd.img.xz`](https://github.com/corcor-org/CorBian/releases/download/v0.4.0/CorBian-DuoS-riscv64-sd.img.xz) | 113,041,328 B | `2ee8655ffb693a1c8c6d280a3c9582a954f9710661f24ad9290bcce919ec7d6d` |
| [`CorBian-DuoS-riscv64-emmc-usb.zip`](https://github.com/corcor-org/CorBian/releases/download/v0.4.0/CorBian-DuoS-riscv64-emmc-usb.zip) | 151,601,765 B | `cd9243c0700313306261cefb97f907777e9d35137c3b1042a76d51f49a4640f2` |
| [`CorBian-DuoS-riscv64-build-manifest.json`](https://github.com/corcor-org/CorBian/releases/download/v0.4.0/CorBian-DuoS-riscv64-build-manifest.json) | 1,880 B | `4dcb8bb07210504222276f86908d9207874897168496b0ac60dd1cfe881736ed` |
| [`SHA256SUMS`](https://github.com/corcor-org/CorBian/releases/download/v0.4.0/SHA256SUMS) | 304 B | `8c68412ac65b06c800ef4a7fe1fcc5f0686ae4577448fb6043f8b9cc654505e8` |

**ARM64 - v0.3.1-arm64（2027-01-02）：**

| 资源 | 大小 | SHA-256 |
| --- | ---: | --- |
| [`CorBian-DuoS-arm64-sd.img.xz`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1-arm64/CorBian-DuoS-arm64-sd.img.xz) | 97,005,748 B | `b9be45dffe0353e9cabdb4fda8bb252e14a69147ef8fc17c47026fc77d2f5c1d` |
| [`CorBian-DuoS-arm64-emmc-usb.zip`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1-arm64/CorBian-DuoS-arm64-emmc-usb.zip) | 143,150,280 B | `c79a16a441c0fd5db78121df50619c421bc6a5ff3259d5d4da35027f283ebe35` |
| [`CorBian-DuoS-arm64-build-manifest.json`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1-arm64/CorBian-DuoS-arm64-build-manifest.json) | 2,498 B | `5ddfbd352d9b44d865f40c05a28b6df27a6a0d5c03f1af16294e554a4687aec0` |
| [`SHA256SUMS`](https://github.com/corcor-org/CorBian/releases/download/v0.3.1-arm64/SHA256SUMS) | 736 B | `06bcd9935b0686bf748aec533650bf20d9f535bc4ae8c4d25d16db2eb5ea1c4b` |

各版本的校验值始终位于对应 tag 的 `SHA256SUMS` 资源中。请仅从官方版本下载，
并在写入前校验：

- Linux/macOS：`sha256sum -c SHA256SUMS --ignore-missing`
- Windows：`certutil -hashfile <文件> SHA256` 并与 `SHA256SUMS` 比对。

较早的 RISC-V 版本 [`v0.3.1`](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1)
（2027-01-01，构建 `final-20261231d`）作为历史版本继续提供；其资源列于
[docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md)。
`v0.2.0-rc1` 已被取代：其 eMMC 镜像包含无法启动 C906L 心跳的 eMMC FIP
（issue [#1](https://github.com/corcor-org/CorBian/issues/1)），其 SD 镜像早于
SD FIP 变更。

## 安装

**SD 卡（快速开始，RISC-V 和 ARM64）** - 完整指南：[docs/INSTALL-SD.md](docs/INSTALL-SD.md)

1. 从同一版本下载适合您架构的 SD 镜像和 `SHA256SUMS`，并校验：
   - RISC-V：来自 [v0.4.0](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0) 的 `CorBian-DuoS-riscv64-sd.img.xz`
   - ARM64：来自 [v0.3.1-arm64](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64) 的 `CorBian-DuoS-arm64-sd.img.xz`
2. 将原始镜像写入整张 microSD 卡，而不是分区：

   ```sh
   xz -dc CorBian-DuoS-riscv64-sd.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress
   # ARM64:
   xz -dc CorBian-DuoS-arm64-sd.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress
   ```

   在 Windows 上使用 balenaEtcher 或 Raspberry Pi Imager。将 `/dev/sdX` 替换为整卡设备（例如 `/dev/sdb`，绝不能是 `/dev/sdb1`）；写入会擦除整张卡。
3. 插入卡，连接 USB-C 供电（或将 USB-C 数据线连接到主机）。BootROM 会优先尝试 SD 卡。
4. 首次登录：`ssh root@192.168.42.1`（USB-C CDC-NCM 网卡）、`ttyS0` 串行控制台（115200 8N1，J3 排针 3.3 V——切勿使用 J4），或通过 DHCP 使用有线 `eth0`（如果可用）。
   初始凭据为 `root` / `corcor`；密码已过期，**首次登录时必须修改**。
5. 首次登录后，将 SSH 切换为仅密钥认证并禁用 root 密码 SSH 登录（参见 [docs/INSTALL-SD.md](docs/INSTALL-SD.md) 第 6 节）。
6. 验证安装：在 v0.4.0 RISC-V 镜像上 `uname -r` 显示 `7.3.10-corevo-xtheadvector-exp`，在 v0.3.1-arm64 镜像上显示 `7.3.10-corevo-arm64`；在已验证的参考配置上 `corbian-doctor` 17/17 通过。未预装 Wi-Fi 凭据；启动时时钟滞后，请在 `apt-get update` 前等待 NTP 同步。

**eMMC（USB BootROM / CviBurn）** - 完整指南：[docs/INSTALL-EMMC.md](docs/INSTALL-EMMC.md)

使用供应商 CviBurn/CviUsbDownload 工具（CorBian 不附带；指南中有链接）烧写
适合您架构的 eMMC 包：来自 v0.4.0 的 `CorBian-DuoS-riscv64-emmc-usb.zip` 或
来自 v0.3.1-arm64 的 `CorBian-DuoS-arm64-emmc-usb.zip`。两个确切的 eMMC 镜像
均已于 2027-01-02 写入 eMMC、回读（SHA-256 一致）并在硬件上启动。烧写会覆盖
整个 eMMC。

**现有 Debian 13（Trixie）系统** - 完整指南：[docs/INSTALL-DEBIAN.md](docs/INSTALL-DEBIAN.md)

添加签名 APT 仓库（密钥：
`https://corbian.corcor.org/apt/corbian-archive-keyring.gpg`，suite `trixie`，
组件 `main`，架构 `riscv64` 或 `arm64`），并安装
`corbian-keyring corbian-repo corbian-hw-detect`。内核软件包在 APT
`experimental` 组件中为可选启用（Pin-Priority -10）；此 APT 选项独立于安装
镜像。

**Windows / Linux / macOS 安装指南（6 种语言，含可复制粘贴的 AI 提示词）：**
[docs/INSTALLER-WINDOWS-LINUX-MACOS.md](docs/INSTALLER-WINDOWS-LINUX-MACOS.md)。

**AI 辅助安装：** 适用于 AI 助手的可复制粘贴提示词见
[docs/AI-INSTALL-PROMPTS.md](docs/AI-INSTALL-PROMPTS.md)。

## 验证状态

截至 2027-01-02。
确切的软件包版本、产物哈希和待办事项记录在
[docs/RELEASE-MANIFEST.md](docs/RELEASE-MANIFEST.md)，ARM64 详情见
[docs/ARM64-STATUS-20270102.md](docs/ARM64-STATUS-20270102.md)，功能范围见
[docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md)。

| 范围 | 状态 |
| --- | --- |
| **v0.4.0 RISC-V SD 和 eMMC 镜像**（`0.4.0-candidate-20270102`，内核 `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3`；SD SHA-256 `2ee8655f...7d6d`，eMMC zip SHA-256 `cd9243c0...0f2`） | **已在 Milk-V Duo S 上验证（2027-01-02）：** SD 和 eMMC 镜像写入并回读（SHA-256 一致）并启动；首次登录强制修改 root 密码；`corbian-doctor` 17/17 PASS；C906L `ok/running=1`；`corbian-mailbox-ping` 1000/1000（平均 48.5 微秒 SD / 48.8 微秒 eMMC）；WLAN + NTP + `apt-get update` RC=0；重启 PASS。 |
| **v0.4.0 摄像头（实验性）** | 已安装 `corbian-camera` 0.1.0 和 `corbian-camera-diag` 0.1.0；overlay `ov5647-j2.dtbo` 可选（默认未在 `/boot/corbian.env` 中启用）；已在硬件上捕获首个 640x480 RAW 帧。图像质量、校准和压力测试待完成。 |
| **v0.3.1-arm64 SD 和 eMMC 镜像**（构建 `arm64-full` / Run6，Linux 7.3.10 `7.3.10-corevo-arm64` `1.0.1`；SD SHA-256 `b9be45df...5c1d`，eMMC zip SHA-256 `c79a16a4...be35`） | **已在 Milk-V Duo S 上验证（2027-01-02）：** SD 和 eMMC 镜像写入并回读（SHA-256 一致）并启动；首次登录强制修改 root 密码；`corbian-doctor` 17/17 PASS；0 个失败的 systemd 单元；C906L mailbox v2 1000/1000，平均 13.8 微秒（SD FIP `35c0d978...`，eMMC FIP `ccef9ec9...`）；OV5647 MIPI RAW 640x480 已验证（摄像头 DTB `7843c8ee...`；overlay 默认未启用）；TPU runtime 1.4.0 runtime-health PASS、INT8 GEMM PASS、基准 p50 约 66 微秒、cvimodel 768x1280 BF16 平均 0.867 毫秒；AIC8800 `wlan0` + `hci0` UP RUNNING（Wi-Fi 未预配置，`corbian-btattach` 在首次启动时可能需要重试一次）；NTP 后 `apt-get update` RC=0；重启 PASS。 |
| **v0.3.1 RISC-V 镜像**（`final-20261231d`，2027-01-01） | 历史版本，已由 v0.4.0 取代：确切的 SD 和 eMMC 镜像于 2027-01-01 在 Milk-V Duo S 上验证（两种介质均启动、强制修改密码、doctor 17/17 PASS、C906L 心跳/mailbox-ping、蓝牙、WLAN/SSH、APT）。参见 [docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md)。 |
| **v0.3.0 镜像**（`final-20261231`） | **请勿使用——发布时带有已知阻塞问题：** 两个镜像均锁定 root 账户（`etc/shadow` 中为 `root:*`）；无法登录。已在 v0.3.1 修复。参见 [docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md)。 |
| **v0.2.0-rc1 / rc2 镜像** | 历史且已被取代；rc1 的 eMMC FIP 无法启动 C906L 心跳（issue [#1](https://github.com/corcor-org/CorBian/issues/1)）。 |
| **RISC-V 内核通道** | 镜像通道（实验性）：`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3`（v0.4.0；VLEN 128；内核 Image 与 `1.0.0~exp2` 相比仅增加摄像头模块，其余逐字节相同）；`1.0.0~exp2` 和 `1.0.0~exp3` 位于 APT `experimental`（`riscv64`）。保守软件包：`7.3.10-corevo` `1.0.0` + `1.0.1` 位于 APT `experimental`（`riscv64`）。Pin-Priority -10 仅适用于 APT 安装。XTheadVector 板级检查 24/24 和基准 32/32（2026-12-27/28，依赖负载；不作一般速度或安全性声明）。 |
| **ARM64 内核** | `7.3.10-corevo-arm64` `1.0.1`（Linux 7.3.10 arm64，Cortex-A53），由 v0.3.1-arm64 启动；对应的 `linux-image`/`dtb` 软件包位于 APT `experimental`（`arm64`）。 |
| **C906L RTOS / CMDQU mailbox** | 已通过板级验证：RISC-V v0.4.0 1000/1000 次往返（平均 48.5 微秒 SD / 48.8 微秒 eMMC）；ARM64 v0.3.1-arm64 mailbox v2 1000/1000，平均 13.8 微秒，`c906l-ctrl status` ok/running=1。 |
| **TPU（`cv181x_tpu`）/ TPU runtime 1.4.0** | RISC-V：驱动（GPL-2.0-or-later）和单个 BF16 GEMM 测试模型已验证；用户态 TPU runtime/LLM 栈为测试板组件，未为 RISC-V 打包进 APT。ARM64：`corbian-tpu-runtime` 1.4.0（GPL-2.0）和 `corbian-tpu-userspace` 0.1.1 位于 APT `main`；runtime-health PASS、INT8 GEMM PASS、基准 p50 约 66 微秒、cvimodel 768x1280 BF16 平均 0.867 毫秒。 |
| **WLAN / 蓝牙（AIC8800）** | RISC-V v0.4.0：WLAN + NTP + APT 已验证；蓝牙 `hci0` 仅在初次启动时被 soft-block——执行 `rfkill unblock bluetooth` 后进入 UP RUNNING 并在重启后保持；BLE 配对/音频/SPP 尚未测试。ARM64 v0.3.1-arm64：`wlan0` + `hci0` UP RUNNING；`corbian-btattach` 在首次启动时可能需要重试一次；Wi-Fi 未预配置；BLE 配对/音频待完成。 |
| **签名 APT 仓库** | GPG 签名，多架构（`riscv64` + `arm64`），suite `trixie`，`main` 和 `experimental`；`experimental` 的 Pin-Priority -10 仅适用于 APT 安装。 |

**当前版本的已知限制：** 两个当前镜像集的 OS 字符串仍报告 `0.3.1`；未预装
Wi-Fi 配置；启动时时钟滞后，因此 `apt-get update` 前需要 NTP 同步；蓝牙 BLE
配对/音频/SPP（RISC-V）和 BLE 配对/音频（ARM64）尚未测试或待完成；两种架构
上的摄像头图像质量、校准和压力测试待完成，且摄像头 overlay 默认未启用。

**待办事项：** 更新/重启失败后的启动级回退；实验性 GhostWrite 豁免的独立安全
审查；整合的 GPL/FIP 源码归档；许可证法律审查；计划中的恢复介质；ARM64 WLAN
关联矩阵和 BLE 配对/音频；摄像头图像质量/校准/压力测试；8051 驱动：完整的
32 位计数器回绕仅在模拟器中验证，RTC/闹钟、SDIO 和 C906L-mailbox 回归测试
待完成（Stage 1 开发，非受支持功能，不包含在镜像发布版本中）。

## 硬件兼容性

CorBian 面向 **Milk-V Duo S**（Sophgo SG2000，512 MB 内存），该板同时配备
RISC-V T-Head C906 Linux 核心 + C906L RTOS 核心以及 ARM64 Cortex-A53。只有
Duo S 经过硬件验证；其他 Sophgo 芯片/板卡（CV1800B、SG2002、SG2000、CV181x）
为可移植性目标，尚未经过硬件验证。`corbian-hw-detect` 和内核软件包在其他板卡上
会按 fail-closed 原则拒绝运行。

| 组件 | RISC-V（`riscv64`，C906 + C906L） | ARM64（`arm64`，Cortex-A53） |
| --- | --- | --- |
| 平台 / SoC，Debian 13 基础 | 已验证（Milk-V Duo S） | 已验证（Milk-V Duo S） |
| CPU 核心 | 支持 C906 Linux 核心 | 支持 Cortex-A53（v0.3.1-arm64） |
| C906L RTOS + CMDQU mailbox | 已验证（v0.4.0 SD 和 eMMC：`ok/running=1`，1000/1000 次回复，平均 48.5/48.8 微秒） | 已验证（v0.3.1-arm64：mailbox v2 1000/1000，平均 13.8 微秒，`ok/running=1`；SD FIP `35c0d978...`，eMMC FIP `ccef9ec9...`） |
| 内核 | `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3`（实验性，VLEN 128）；保守内核 `7.3.10-corevo` `1.0.0` + `1.0.1` 位于 APT `experimental` | `7.3.10-corevo-arm64` `1.0.1`（Linux 7.3.10 arm64）；软件包位于 APT `experimental` |
| TPU | `cv181x_tpu` 驱动 + 单个 BF16 GEMM 测试模型已验证；用户态 runtime/LLM 栈未为 RISC-V 打包进 APT | `corbian-tpu-runtime` 1.4.0 + `corbian-tpu-userspace` 0.1.1 位于 APT `main`；runtime-health PASS、INT8 GEMM PASS、基准 p50 约 66 微秒、cvimodel 768x1280 BF16 平均 0.867 毫秒 |
| WLAN / 蓝牙（AIC8800） | WLAN 已验证；`hci0` 仅在初次启动时被 soft-block（`rfkill unblock bluetooth` -> UP RUNNING，重启后保持）；BLE 配对/音频/SPP 尚未测试 | `wlan0` + `hci0` UP RUNNING；Wi-Fi 未预配置；`corbian-btattach` 在首次启动时可能需要重试一次；BLE 配对/音频待完成 |
| SD 卡 / eMMC | 已验证（v0.4.0，2027-01-02：回读一致、启动、doctor 17/17 PASS） | 已验证（v0.3.1-arm64，2027-01-02：回读一致、启动、doctor 17/17 PASS、0 个失败单元） |
| XTheadVector 内核支持 | 实验性；由 v0.4.0 镜像启动（`1.0.0~exp3`）；APT 软件包 `1.0.0~exp2` 和 `1.0.0~exp3` 位于 `experimental`（可选，Pin-Priority -10）；结果依赖负载，不作一般速度/安全性声明 | 不适用 |
| 摄像头 / ISP / VPU | 实验性：`corbian-camera` 0.1.0 + `corbian-camera-diag` 0.1.0，overlay `ov5647-j2.dtbo` 可选（默认未启用），已捕获首个 640x480 RAW 帧；质量/校准/压力测试待完成 | 实验性：OV5647 MIPI RAW 640x480 已验证（摄像头 DTB `7843c8ee...`）；摄像头模块/工具在适用处为 GPL-2.0-only；overlay 默认未启用；质量/校准待完成 |
| 看门狗 | 已验证（观察到复位）；未集成到自动恢复 | 未单独验证 |
| USB-NCM 网卡、串行控制台 | 支持（USB-NCM 网卡 `192.168.42.1/24`；`ttyS0` 串行控制台） | 支持串行控制台（bring-up）；USB-NCM 未单独报告 |
| 热管理、PMIC、GPIO、I2C、SPI、UART | 部分支持 | 部分支持 |
| USB 主机/设备 | 计划 / 部分支持 | 未单独验证 |
| 音频、以太网 | 计划；可用性取决于板卡变体 | 未单独验证 |
| 启动链 / 恢复 | 部分支持——`/boot` 清单、备份/校验与恢复；无自动启动回退 | 部分支持——相同工具；无自动启动回退 |
| 硬件配置检测 | 支持 | 支持 |

确切测试范围、测量限制和证据链接参见
[docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md)；ARM64 详情见
[docs/ARM64-STATUS-20270102.md](docs/ARM64-STATUS-20270102.md)。

## 文档

完整文档索引：[docs/README.md](docs/README.md)。

| 文档 | 内容 |
| --- | --- |
| [安装概览](docs/INSTALLATION.md) | 首次启动、连接方式、APT 设置、通过 APT 修复 C906L 心跳 |
| 安装指南 | [Windows/Linux/macOS 安装指南，6 种语言 + 提示词](docs/INSTALLER-WINDOWS-LINUX-MACOS.md) - [SD 卡](docs/INSTALL-SD.md) - [eMMC](docs/INSTALL-EMMC.md) - [现有 Debian 13](docs/INSTALL-DEBIAN.md) - [AI 助手提示词](docs/AI-INSTALL-PROMPTS.md) |
| [仓库布局](docs/REPOSITORY-LAYOUT.md) | 单一分支 `main`：RISC-V 源码在根目录，ARM64 源码在 `arm64/`，版本/tag 命名，多架构 APT |
| [ARM64 状态 2027-01-02](docs/ARM64-STATUS-20270102.md) | ARM64 版本 `v0.3.1-arm64`、SD/eMMC 板级测试、TPU runtime、摄像头和待办事项 |
| [ARM64 源码](arm64/README.md) | ARM64 安装流水线、摄像头工具和版本资源 |
| [8051 源码](8051/README.md) | Stage 1 8051 驱动、固件、工具、测试、文档和 packaging（`8051/`）；RISC-V 和 ARM64 板级测试 PASS，可从 APT `main` 安装（`corbian-8051` 0.2.1），不包含在镜像发布版本中 |
| [硬件兼容性矩阵](docs/HARDWARE-MATRIX.md) | 已验证 / 支持 / 实验性 / 计划组件，测量限制 |
| [发布状态与清单](docs/RELEASE-MANIFEST.md) | 已发布 APT 版本、已构建镜像、验证证据、待办事项 |
| [0.3.1 发布说明](docs/RELEASE-NOTES-0.3.1.md) | 历史版本 `v0.3.1`（2027-01-01）、验证状态以及 v0.3.0 root 锁定事后分析 |
| [0.3.0 发布说明](docs/RELEASE-NOTES-0.3.0.md) | 已被取代的版本 `v0.3.0`（2026-12-31）；已知阻塞问题（root 锁定） |
| [0.2.0 发布说明](docs/RELEASE-NOTES-0.2.0.md) | 较早的候选版本 `v0.2.0-rc1` / `v0.2.0-rc2` 及 2026-12-29 修复 |
| [架构](docs/ARCHITECTURE.md) | 系统组件、打包和启动链 |
| [更新策略](docs/UPDATE-POLICY.md) - [恢复](docs/RECOVERY.md) | 更新、回滚、恢复原厂和恢复 |
| [安全](docs/SECURITY.md) | 仓库签名、登录策略、GhostWrite 例外、漏洞报告 |
| [摄像头 / ISP / VPU 清单](docs/CAMERA-ISP-VPU.md) - [AIC8800 蓝牙](docs/AIC8800-BLUETOOTH.md) | 摄像头清单/计划和实验性状态；AIC8800 蓝牙状态与待办事项 |
| [路线图](docs/ROADMAP.md) | 计划工作 |
| [许可](docs/LICENSES.md) - [GPL 与第三方源码](docs/GPL-SOURCES.md) - [品牌](assets/branding/README.md) | 许可证、源码提供和标志条款 |

## 新闻

CorBian 新闻和版本公告发布在 CorBian 网站（[CorCor.org](https://corcor.org/)
的一个项目）上：

- [新闻索引](https://corbian.corcor.org/zh/news/) - 同时提供 [English](https://corbian.corcor.org/news/)、[Deutsch](https://corbian.corcor.org/de/news/)、[French](https://corbian.corcor.org/fr/news/)、[Spanish](https://corbian.corcor.org/es/news/)、[Russian](https://corbian.corcor.org/ru/news/)
- **CorBian 0.3.1 发布——经过验证的 SD 和 eMMC 镜像，包含蓝牙、C906L 修复和新的诊断工具（2027-01-01，历史）：**
  [English](https://corbian.corcor.org/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth/) |
  [Deutsch](https://corbian.corcor.org/de/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-de/) |
  [Chinese](https://corbian.corcor.org/zh/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-zh/) |
  [French](https://corbian.corcor.org/fr/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-fr/) |
  [Spanish](https://corbian.corcor.org/es/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-es/) |
  [Russian](https://corbian.corcor.org/ru/news/corbian-0-3-1-released-verified-sd-emmc-images-bluetooth-ru/)
- [CorBian 0.3.1 SD 卡和 eMMC 镜像：在 Milk-V Duo S 上安装 Debian 13（安装指南）](https://corbian.corcor.org/news/corbian-sd-emmc-images-validated-debian-13-milk-v-duo-s/)

## 持续集成

[`repository-checks`](.github/workflows/repo-check.yml) 工作流在每次推送到 `main`
和向 `main` 发起 pull request 时运行：仓库与许可证检查、强制 shell 测试套件以及
可重现基础软件包检查。上方徽章显示 `main` 上的最新结果。`main` 是仓库的唯一
分支。

## 许可

受 CorBian Personal Use License 1.1（CPUL-1.1）约束的原始 CorBian 组件采用双
许可模式。CPUL-1.1 是 source-available，而非 OSI 开源：它让 CorBian 对个人、
研究和原型开发保持开放，同时保护自主开发技术在生产和商业用途中的价值。

- **Personal Edition：** 个人私人非商业用途免费。
- **Research and Prototype Use：** 对自然人及组织（包括大学、研究机构、学校和
  公司）免费且自动授予（无需事先批准），用于非商业研究、教学、学生作业、评估
  以及原型和概念验证的开发。
- **Professional Edition：** 单独的书面许可；当包含 CorBian 组件的设备、镜像或
  产品销售、出租或交付给第三方，软件或原型被投入生产运行，或用于任何其他生产
  或商业用途时适用。

在 Personal Use 或 Research and Prototype Use 下创建的非商业 fork、补丁和测试
构建可以发布（例如在 GitHub 上或用于论文），前提是明确注明 CorBian、附带本
许可证并标明修改。超出 Personal Use 或 Research and Prototype Use 的商业转售、
再分发或再发布需要事先书面许可。

CorBian mailbox 内核模块（`kernel/mailbox/`）以及内核补丁和配置为兼容 Linux
内核采用 GPL-2.0-only。TPU 驱动（`cv181x_tpu`）为 GPL-2.0-or-later。TPU
runtime 1.4.0（`corbian-tpu-runtime`，源自 Sophgo/Cvitek 源码）根据项目所有者
决定为 GPL-2.0；ARM64 摄像头模块、工具和补丁在适用处为 GPL-2.0-only。AIC8800
固件按其软件包文档中的供应商条款分发。Debian 软件包保留各自许可证；Debian、
Linux、U-Boot、OpenSBI 及其他第三方组件保留其原始许可证。CorBian 名称和标志为
品牌资产，不在 CPUL-1.1 覆盖范围内。参见 [LICENSE](LICENSE)、
[NOTICE](NOTICE)、[docs/LICENSES.md](docs/LICENSES.md)、
[docs/GPL-SOURCES.md](docs/GPL-SOURCES.md) 和
[assets/branding/README.md](assets/branding/README.md)。

## 常见问题（FAQ）

**CorBian 是什么？**
CorBian 是面向 Milk-V Duo S（Sophgo SG2000）的 Debian 13（Trixie）Linux 发行
版。它支持 RISC-V 64 位（T-Head C906 + C906L）和 ARM64（Cortex-A53）。它将
标准 Debian 13 用户空间（`riscv64` 或 `arm64`）与 Duo S 专属内核和设备树软件
包、最小 initramfs、启动配置、硬件软件包、更新和恢复工具、经过验证的 SD 卡和
eMMC 安装镜像，以及 GPG 签名的多架构 APT 仓库结合在一起。CorBian 是
[CorCor.org](https://corcor.org/) 的一部分。

**当前版本在哪里？**
两个当前版本于 2027-01-02 发布：
[`v0.4.0`](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0)（RISC-V，
构建 `0.4.0-candidate-20270102`）和
[`v0.3.1-arm64`](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64)
（ARM64，构建 `arm64-full` / Run6）。较早的 RISC-V 版本 `v0.3.1`（2027-01-01，
构建 `final-20261231d`）作为历史版本继续提供。v0.3.0 镜像不得使用（root 账户被
锁定）。

**CorBian 支持哪些硬件？**
CorBian 仅在 Milk-V Duo S（Sophgo SG2000，512 MB 内存）上针对其 RISC-V T-Head
C906 + C906L 和 ARM64 Cortex-A53 进行测试和硬件验证。其他 Sophgo 家族成员
（CV1800B、SG2002、SG2000、CV181x；例如 Milk-V Duo 64M、Duo 256M）为可移植性
目标，尚未经过硬件验证。参见[硬件矩阵](docs/HARDWARE-MATRIX.md)和
[验证状态](#验证状态)。

**CorBian 支持 ARM64 吗？**
支持。ARM64（Cortex-A53）支持已集成到单一分支 `main` 的 `arm64/` 下
（`arm64/install/`、`arm64/camera/`），并于 2027-01-02 作为版本 `v0.3.1-arm64`
发布（SD 镜像、eMMC USB 包、构建清单、`SHA256SUMS`），内核为 Linux 7.3.10
arm64 `7.3.10-corevo-arm64` `1.0.1`。SD 和 eMMC 镜像已于 2027-01-02 在
Milk-V Duo S 上验证；参见
[docs/ARM64-STATUS-20270102.md](docs/ARM64-STATUS-20270102.md)。

**如何在 Milk-V Duo S 上安装 CorBian（SD 卡或 eMMC）？**
RISC-V：从 [v0.4.0 版本](https://github.com/corcor-org/CorBian/releases/tag/v0.4.0)
下载 `CorBian-DuoS-riscv64-sd.img.xz` 和 `SHA256SUMS`，eMMC 则下载
`CorBian-DuoS-riscv64-emmc-usb.zip`。ARM64：从
[v0.3.1-arm64 版本](https://github.com/corcor-org/CorBian/releases/tag/v0.3.1-arm64)
下载 `CorBian-DuoS-arm64-sd.img.xz` 或 `CorBian-DuoS-arm64-emmc-usb.zip`。
校验后，将原始镜像写入整张 microSD 卡（例如在 Linux/macOS 上使用 `xz -dc` +
`dd`，在 Windows 上使用 balenaEtcher 或 Raspberry Pi Imager），插入卡并连接
USB-C 供电；eMMC 镜像使用官方 Milk-V CviBurn/CviUsbDownload 流程烧写。首次
登录为 `root` / `corcor`；密码已过期，首次登录时必须修改。参见
[SD 指南](docs/INSTALL-SD.md)、[eMMC 指南](docs/INSTALL-EMMC.md)、
[6 种语言的 Windows/Linux/macOS 安装指南](docs/INSTALLER-WINDOWS-LINUX-MACOS.md)
以及[可复制粘贴的 AI 提示词](docs/AI-INSTALL-PROMPTS.md)。现有 Debian 13 系统
可以改为添加签名的多架构 APT 仓库（[Debian 指南](docs/INSTALL-DEBIAN.md)）。

**CorBian 与 Armbian 有什么区别？**
CorBian 是面向 Milk-V Duo S 的独立 Debian 13（Trixie）发行版，不是 Armbian
的再制版：它不使用 Armbian 软件包仓库、运行时层或软件包源，用户空间基于固定的
官方 Debian 快照构建，并带有自己的内核和设备树软件包、完整的 SD/eMMC 镜像、
签名 APT 仓库以及更新/恢复工具。内核工作从 Linux 7.3.10 加 Sophgo/Armbian 补丁
集开始，该补丁集仍为 GPL-2.0，并在
[docs/GPL-SOURCES.md](docs/GPL-SOURCES.md) 中致谢。Armbian 是独立的社区发行版，
拥有自己的镜像、软件包和支持渠道。

**当前镜像启动哪个内核？**
v0.4.0 RISC-V 镜像启动实验性 XTheadVector 内核
`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp3`（VLEN 128，包含 SG2000 摄像头
模块；内核 Image 与 `1.0.0~exp2` 相比仅增加摄像头模块，其余逐字节相同）。
XTheadVector 为实验性：板级检查（24/24）和基准测试（32/32）于 2026-12-27/28
通过，结果依赖负载，且不作任何一般加速或安全保证；实验性 GhostWrite 豁免的
独立审查仍在进行。APT 仓库在 `experimental` 组件中以 Pin-Priority -10 保留
`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2` + `1.0.0~exp3` 以及保守的
`7.3.10-corevo` `1.0.0` + `1.0.1`，因此 APT 仅按确切版本安装或升级它们；此
APT pin 独立于镜像已启动的内核。ARM64 v0.3.1-arm64 镜像启动 Linux 7.3.10
arm64 `7.3.10-corevo-arm64` `1.0.1`（适用于 Cortex-A53；对应软件包位于
`experimental`）。参见 [docs/HARDWARE-MATRIX.md](docs/HARDWARE-MATRIX.md)。

**CorBian 使用哪个 Debian 版本？**
CorBian 基于 Debian 13（Trixie），由固定的官方 Debian 快照构建，支持
`riscv64` 和 `arm64`。

**APT 仓库包含什么？**
https://corbian.corcor.org/apt/ 处的 GPG 签名仓库为多架构（`riscv64` +
`arm64`），suite `trixie`，组件 `main` 和 `experimental`（Pin-Priority -10
仅适用于 APT 安装）。`main` 当前包含 `corbian-repo` 0.1.10、
`corbian-platform` 0.1.16（`riscv64`/`all`）/ 0.1.17（`arm64`）、
`corbian-bluetooth` 0.1.2、`corbian-c906l` 0.1.3（`riscv64`）、
`corbian-tpu-runtime` 1.4.0 + `corbian-tpu-userspace` 0.1.1（`arm64`）、
`corbian-keyring` 0.1.2、`corbian-firmware-fip` 0.1.2、
`corbian-firmware-aic8800` 0.1.0、`corbian-hw-detect` 0.1.1 以及
`corbian-8051` 0.2.1（`riscv64`/`arm64`，独立 Stage 1 软件包）。`experimental`
组件包含 `corbian-camera` 0.1.0、`corbian-camera-diag` 0.1.0、RISC-V 内核软件包
（`7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2` + `1.0.0~exp3`、
`7.3.10-corevo` `1.0.0` + `1.0.1`）、`corbian-c906l` 0.1.4（`arm64`）以及
`7.3.10-corevo-arm64` `1.0.1`（`arm64`）。keyring 指纹：
`5ACB75AB65C257A0CBF7B8716DF9DA8B6C860E7F`。

**CorBian 是开源的吗？**
原始 CorBian 作品采用 CPUL-1.1，一种 source-available 许可证（非 OSI 开源
许可证）。Linux 内核补丁/配置和 mailbox 模块为 GPL-2.0-only，TPU 驱动为
GPL-2.0-or-later，TPU runtime 1.4.0 为 GPL-2.0，ARM64 摄像头模块/工具在适用处
为 GPL-2.0-only，AIC8800 固件按供应商条款，Debian、Linux、U-Boot、OpenSBI 及
其他第三方组件保留其原始许可证。参见 [docs/LICENSES.md](docs/LICENSES.md)。

**蓝牙状态如何？**
RISC-V v0.4.0：AIC8800 控制器 `hci0` 仅在初次启动时被 soft-block；执行
`rfkill unblock bluetooth` 后为 UP RUNNING，并在重启后保持。BLE 配对、音频和
SPP 尚未测试。ARM64 v0.3.1-arm64：`wlan0` 和 `hci0` 为 UP RUNNING（Wi-Fi 未预
配置）；`corbian-btattach` 在首次启动时可能需要重试一次；BLE 配对和音频仍待
完成。参见 [docs/AIC8800-BLUETOOTH.md](docs/AIC8800-BLUETOOTH.md)。

**CorBian 支持摄像头、ISP 或 VPU 吗？**
摄像头支持为实验性、可选启用，不是稳定功能。RISC-V v0.4.0 镜像安装
`corbian-camera` 0.1.0 和 `corbian-camera-diag` 0.1.0（APT `experimental`）；
overlay `ov5647-j2.dtbo` 默认未在 `/boot/corbian.env` 中启用，且已捕获首个
640x480 RAW 帧。ARM64 v0.3.1-arm64 已验证 OV5647 MIPI RAW 640x480 捕获（摄像头
DTB `7843c8ee...`；overlay 默认未启用）。两种架构上的图像质量、校准和压力测试
仍待完成。除此次 bring-up 外不作 ISP/VPU 支持声明；
[docs/CAMERA-ISP-VPU.md](docs/CAMERA-ISP-VPU.md) 仍为清单和计划。

**当前版本的硬件验证状态如何？**
两个当前版本均于 2027-01-02 在 Milk-V Duo S 上验证：v0.4.0（RISC-V）SD 和
eMMC 镜像回读（SHA-256 一致）并启动，强制修改密码，doctor 17/17 PASS，C906L
`ok/running=1`，mailbox-ping 1000/1000（平均 48.5 微秒 SD / 48.8 微秒 eMMC），
WLAN + NTP + `apt-get update` RC=0，重启 PASS；v0.3.1-arm64 SD 和 eMMC 镜像回读
并启动，强制修改密码，doctor 17/17 PASS，0 个失败的 systemd 单元，C906L
mailbox v2 1000/1000（平均 13.8 微秒），OV5647 RAW 640x480 已验证，TPU
runtime 1.4.0 runtime-health/INT8 GEMM PASS，AIC8800 `wlan0` + `hci0`
UP RUNNING，NTP 后 `apt-get update` RC=0，重启 PASS。较早的 v0.3.1 RISC-V 镜像
于 2027-01-01 验证。状态仅根据真实板级证据更新——主机或模拟结果永远不计作硬件
验证。

**8051 驱动是什么情况？**
是的，8051 驱动项目已发布在本仓库的 `8051/` 目录（ABI v2 内核模块
`corbian-8051.ko` 因使用 GPL-only 内核符号而为 GPL-2.0-only；固件
heartbeat-v2 270 B，SHA-256
`9b60a340f6bae4c97d765dfd6a6e53e8ac5e8573bd63e7c4018a811b29469a83`；工具、
固件和文档为 CPUL-1.1；主机测试 100 PASS / 0 FAIL；无 autoload，默认只读
`allow_write=0`、`owner_confirmed=0`，写路径需显式 opt-in）。2027-01-02 在
Milk-V Duo S 上的两项板级测试均 PASS：
- RISC-V 第二轮（v0.4.0 SD）：preflight 修复接受复位默认 CTRL0
  `0x0520000c` 为可加载，并在保持复位状态下按掩码写入最终配置
  `0x05200084`；在 `allow_write=1`/`owner_confirmed=1` 时模块加载
  heartbeat-v2（状态 loaded，SRAM 回读 OK），使用 bootkey 的 `start` 运行了
  固件（状态 running；2.5 秒内 122 个一致采样：Magic CB51、Version 2、
  Hostkey=Echo=0xC0B18051、State 1、Counter 9->324、Seq 18->648；观察到低字节
  进位跨越 254->258 和 508->514），`stop` 冻结 counter/seq 在 338/676 并保持
  复位；20/20 次重复 start/stop 测试 PASS，`rmmod` 干净，无
  Call Trace/WARNING/BUG/Oops/panic。
- ARM64（v0.3.1-arm64 SD）：只读标志 `0x03cb3ee7`；LOAD OK
  （`CTRL0=0x05200084`，SRAM 回读 OK）；`start` running（2.5 秒内 229 个一致
  采样：Counter 6->320、Seq 12->640；观察到低字节进位跨越 254->256 和
  510->512），`stop` 冻结 counter/seq 在 325/650 并保持复位；20/20 次重复
  测试 PASS，`rmmod` 干净，dmesg 与健康检查 OK。
剩余限制：完整的 32 位计数器回绕仅在模拟器中验证（硬件上观察到低字节进位
跨越），RTC/闹钟、SDIO 和 C906L-mailbox 回归测试待完成。该驱动不属于任何
镜像发布版本（不在 v0.4.0 或 v0.3.1-arm64 中）；源码已在 GitHub 发布，
packaging 位于 `8051/packaging/`。`corbian-8051` 0.2.1 可从签名的多架构
APT 仓库（`main`，riscv64 + arm64）安装；默认只读，写路径需显式 opt-in。
它仍是 Stage 1 开发组件，不是受支持的功能。

**我可以免费将 CorBian 用于研究、教学或原型吗？**
可以。CPUL-1.1 包含免费的 Research and Prototype Use，由许可证文本自动授予——
无需事先批准、注册或书面协议。它涵盖自然人和组织（包括大学、研究机构、学校、
协会和公司），用于非商业研究、教学、学生作业和论文、评估、测试、可行性研究，
以及原型和概念验证的开发、修改和测试（包括公司内部原型制作）。

**何时需要 Professional Edition？**
当包含 CorBian 组件的设备、镜像或产品销售、出租或以其他方式交付给第三方，
软件或原型被投入生产运行（例如作为服务器、网关或客户服务），或用于任何其他
生产或商业用途时，需要单独的付费书面许可——参见
[LICENSES/CPUL-1.1.txt](LICENSES/CPUL-1.1.txt)。

**我可以发布我的 fork、补丁或测试镜像吗？**
可以——在 Personal Use 或 Research and Prototype Use 下创建的非商业 fork、
补丁、修改版本以及实验性或测试构建（包括可重现的测试镜像）可以发布（例如在
公共仓库中或用于论文），前提是明确注明 CorBian 和 CorBian Project、附带
CPUL-1.1 许可证、修改文件继续采用 CPUL-1.1，且发布仍处于 Personal Use 或
Research and Prototype Use 范围内。超出这些免费用途的商业转售、再分发或再发布
需要事先书面许可。

## 联系方式

安全问题与 GPL 源码请求：`apt@corcor.org`

**语言：** [English](README.md) | [Deutsch](README.de.md) | [简体中文](README.zh.md) | [Français](README.fr.md) | [Español](README.es.md) | [Русский](README.ru.md)
