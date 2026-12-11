# SSD 健康

**在一个原生 macOS 窗口中，查看 SSD 累计主机读写量、控制器估算的剩余耐久度和 APFS 空间分布。**

![SSD 健康窗口（已遮蔽设备标识和实际读数）](../screenshots/ssd-health-zh-Hant.png)

[繁體中文](../README.md) · [English](README.en.md) · [日本語](README.ja.md) · [한국어](README.ko.md)

## 项目背景

对于 **8 GB M1、16 GB 等小内存的 M 系列 Mac**，运行大型项目、多任务、虚拟机或生成式 AI 工作负载时，统一内存可能承受较大压力。macOS 会压缩内存，也可能在启动磁盘上使用 Swap；大量、持续的 Swap 工作负载会增加磁盘读写。这并不代表每台小内存 Mac 都一定会出现大量 Swap，也不能仅凭 SSD 累计写入量判断写入来自 Swap。

本工具展示 SSD 控制器报告的累计主机读写量、厂商估算的耐久度使用比例，以及主要 APFS 容器的可用空间。累计数据是 SSD **投入使用以来、跨多次启动的总量**，不是单次启动计数。应用目前不读取或归因 macOS Swap 统计。

## 功能

- 显示 NVMe SMART 累计主机读取、写入、通电时数、备用空间和介质错误。
- 以仪表展示控制器报告的 Percentage Used 估算值；它不是寿命倒计时或精确的剩余年数。
- 以分布条展示 APFS 数据卷宗、macOS 卷宗、其他／管理空间和共享可用容量。
- 支持繁体中文、简体中文、英文、日文和韩文，可从「SSD 健康 → 语言」即时切换。
- 原生 SwiftUI／AppKit 界面、深色外观、刷新按钮和 ⌘R 快捷键。
- 数据只在本机读取，不上传、不联网、不含分析或追踪。

## 兼容性与限制

- Universal 2：Apple Silicon（arm64）和 Intel（x86_64）；最低 macOS 14。
- SMART 健康数据需要 macOS 将内置 NVMe 设备公开为可读取 SMART 的设备。不支持外接磁盘，也不保证所有 SSD、转接器或旧款 Intel／T2 Mac 都能提供数据。
- 空间分布取自 macOS `diskutil` 的 APFS 容器摘要，不会扫描文件内容。
- 累计主机写入量不等同 NAND 闪存的物理写入量，也无法证明写入来自 Swap。请在 macOS「活动监视器」的「内存」页签查看内存压力与 Swap Used。
- 下载映像采用本机 ad hoc 签名，尚未用 Developer ID 签名和 Apple 公证，因此 macOS Gatekeeper 可能提示。免提示公开发行需要开发者证书签名及公证。

## 下载与安装

在 [Releases](https://github.com/Lii010-Cyrus/ssd-health-monitor/releases) 下载 `SSD-Health-*-macOS-universal.dmg`，打开映像并把 App 拖到「Applications」。`.sha256` 文件可用于校验下载。

## 从源码构建

需要带 Swift 6 的 Xcode 和 macOS 14 SDK：

```sh
bash build.sh
bash package.sh
```

产物位于 `.build/SSD Health.app` 和 `.build/release/`。构建会分别编译 arm64 与 x86_64，并合成 Universal 2 应用和安装 DMG。

## 数据来源

NVMe 累计读写量与 Percentage Used 来自控制器 SMART／Health Information Log。NVMe 规范将 Percentage Used 定义为基于实际使用和厂商预测的寿命估算比例，且允许超过 100%。读写单位为 1,000 个 512-byte 单位。应用仅读取数据，不会向 SSD 发送格式化、修复或写入命令。

参考：[Apple 活动监视器：查看内存使用情况](https://support.apple.com/zh-cn/guide/activity-monitor/view-memory-usage-actmntr1004/mac) · [NVM Express Base Specification 2.0c](https://nvmexpress.org/wp-content/uploads/NVM-Express-Base-Specification-2.0c-2022.10.04-Ratified.pdf#page=196)

## 隐私

项目截图只展示应用窗口，设备标识与实际读数均已遮蔽。运行时仅在本机读取 IOKit NVMe SMART 数据和 APFS 容量摘要，不联网，不收集、保存或传送报告。
