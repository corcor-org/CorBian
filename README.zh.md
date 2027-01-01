<p align="center">
  <img src="assets/branding/corbian-logo.png?v=20261231" alt="CorBian 标志" width="520">
</p>

> **Note (2027-01-01):** current release is `v0.3.1` (build `final-20261231d`); canonical details are in [README.md](README.md) and [docs/RELEASE-NOTES-0.3.1.md](docs/RELEASE-NOTES-0.3.1.md).

# CorBian

**释放你的 Milk-V Duo S 的潜能。**

Debian 13 · RISC-V 64 位 · 双核运行 · 硬件加速

CorBian 将 Debian 13（Trixie）生态系统与面向 Milk-V Duo S（Sophgo SG2000）
的专用硬件集成结合在一起。

- **Debian 13 Trixie 用户空间** —— 基于固定版本的官方 Debian 快照构建；
  CorBian 仅补充 Duo S 专用内核、设备树、initramfs、启动与恢复组件
  （不预装应用或厂商服务）。
- **Linux 7.3.10 双核运行** —— C906 Linux 与 C906L RTOS 同时运行；
  CMDQU 邮箱经 1000/1000 次往返（0 错误）及负载下 5000/5000 次应答验证。
- **硬件加速** —— TPU 内核集成（`cv181x_tpu`、DMA-BUF/CMA）以及实验性的
  XTheadVector 内核（VLEN 128；24/24 项开发板检查、32/32 项基准测试；
  由 0.3.1 镜像启动，不作一般性能或安全保证）。
- **签名软件包、诊断与恢复** —— GPG 签名 APT 软件仓库、可复现的基础软件包、
  `corbian-doctor`、带更新前备份与文件/软件包回滚的 `corbian-update`、
  `corbian-stock-rollback`，以及用于 `/boot` 清单、备份校验与恢复的
  `corbian-boot-config`。

## 快速开始

- [下载安装镜像与校验值（GitHub Release）](https://github.com/corcor-org/CorBian/releases)
- [安装](docs/INSTALLATION.md)
- [Windows、Linux 和 macOS 安装指南（6 种语言）](docs/INSTALLER-WINDOWS-LINUX-MACOS.md)
- 安装指南：[SD 卡](docs/INSTALL-SD.md) | [eMMC](docs/INSTALL-EMMC.md) | [现有 Debian 13](docs/INSTALL-DEBIAN.md)
- [硬件支持](docs/HARDWARE-MATRIX.md)
- [发布说明 0.3.1](docs/RELEASE-NOTES-0.3.1.md)
- [发布状态与清单](docs/RELEASE-MANIFEST.md)
- [网站](https://corbian.corcor.org/zh/) · [APT 软件仓库](https://corbian.corcor.org/apt/)

可通过已验证的 SD 卡或 eMMC 镜像在 Milk-V Duo S 上安装 CorBian
（[下载与校验值](https://github.com/corcor-org/CorBian/releases)），
也可将 CorBian 添加到现有的 Debian 13（Trixie）`riscv64` 系统。

**发行版 0.3.1（构建 `final-20261231d`）。** 已发布的 SD 和 eMMC 镜像启动实验性的
XTheadVector 内核 `7.3.10-corevo-xtheadvector-exp` `1.0.0~exp2`。`experimental`
APT 组件（Pin-Priority -10）仅适用于 APT 软件包安装与升级，与镜像已启动的内核无关；
保守内核 `7.3.10-corevo` `1.0.0` 是单独的实验性 APT 软件包（按精确版本可选安装）。
`main` 组件包含仓库、平台与固件软件包。确切的已发布版本见
[发布状态与清单](docs/RELEASE-MANIFEST.md)。

对于受覆盖的组件，个人非商业使用、研究工作以及原型开发在 CPUL-1.1 下免费
（包括高校、研究机构和企业的非商业研究、评估测试与原型开发，但不包括生产或
商业使用）；GPL 组件保留其许可证。源码可见，但并非 OSI 认可的开源许可。

**语言：** [English](README.md) · [Deutsch](README.de.md) · [简体中文](README.zh.md) · [Français](README.fr.md) · [Español](README.es.md) · [Русский](README.ru.md)

## 文档

- [架构](docs/ARCHITECTURE.md)
- [安装](docs/INSTALLATION.md)
- [硬件支持与兼容性矩阵](docs/HARDWARE-MATRIX.md)
- [发布状态与清单](docs/RELEASE-MANIFEST.md)
- [更新策略](docs/UPDATE-POLICY.md)
- [恢复](docs/RECOVERY.md)
- [安全](docs/SECURITY.md)
- [路线图](docs/ROADMAP.md)
- [许可](docs/LICENSES.md) · [GPL 与第三方源码](docs/GPL-SOURCES.md)

## 联系方式

安全问题与 GPL 源码请求：`apt@corcor.org`
