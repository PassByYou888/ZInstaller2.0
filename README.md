# ZInstaller2.0

> **Z 系开源项目导航**：本项目属于 Z 系开源生态。项目入口 [zpascal.net/capability/zinstaller.html](https://zpascal.net/capability/zinstaller.html) · 能力与下载总览 [zpascal.net](https://zpascal.net/) · 桌面工作台 [Z-Studio](https://zpascal.net/zstudio.html) · 开源主页 [GitHub @PassByYou888](https://github.com/PassByYou888) · 问题反馈 [Issues](https://github.com/PassByYou888/ZInstaller2.0/issues)

> 中文版：[README.md](README.md) | English version: [README_en.md](README_en.md)

> **开发理念：以人类为中心，借助 AI 的力量。** 老张的所有项目都坚持这一原则：离开 AI 之后，人类仍然可以胜任并接手现有的开发。AI 只是加速开发的力量，不是接手项目的门槛。

ZInstaller2.0 是基于现代 **ZDB2.0** 块存储引擎重新设计的大数据安装程序与打包工具链。它把待安装目录按一级子目录拆成多个 ZDB2 数据包，生成 `zInstall2.conf`，再由 Delphi FMX、Delphi VCL 或 Lazarus + FPC 原生 LCL 安装器按需展开到目标目录；适合分发大量文件、超大体积目录和需要离线加密分发的软件包。

本仓库是 2026 年的全新重写版本：旧版 2021 实现已删除，目录结构、打包格式、安装核心、打包工具以及 Delphi / Lazarus 双体系界面均按现代 Z 体系与 Pascal Make 工程体系重新设计。

## 核心特性

- **现代 ZDB2 数据包**：使用 `ZDB2_File_Encoder` 把目录压缩编码为 `.OX2` 数据包；支持 ZDB2 的块存储与流式展开，降低安装端内存占用。
- **大数据分卷思路**：打包工具按一级子目录分别生成安装包，根目录散落文件归入 `_root` 包；每个包独立计入 `PackageCount`、独立记录 `md5`，便于大目录分批展开和校验。
- **明文与加密两种模式**：明文包扩展名为 `.OX2`；启用 AES 级别加密时生成 `.POX2`，并在配置对应 section 写入 `password` 供安装器读取。
- **密码与 MD5 双重预检**：安装前逐包校验 MD5、做加密包 `CheckFile` 预检；校验失败立即终止并报告明确错误，不会“表面成功”。
- **三种原生安装界面**：提供 Delphi FMX 安装器、Delphi VCL 安装器与 **Lazarus + FPC 原生 LCL 安装器**；界面上显示配置路径、安装目录、进度条与安装日志。
- **Lazarus + FPC 四主题界面**：LCL 安装器与 LCL Builder 均为原生 LCL 自绘界面，内置 4 套风格：`midnight` 流光夜幕、`aurora` 极光晨光、`ember` 琥珀暖纸、`cyber` 赛博终端；可通过界面风格按钮实时切换，也可用 `--style=<id>` 启动参数指定；包含渐变头部、圆角卡片、自绘按钮、进度条、步骤指示与状态徽章。
- **双编译器共享核心**：`ZInstaller2.Core.pas` 与 `ZInstaller2.Packager.pas` 同时通过 Delphi 37 与 FPC 3.2.2 编译；Core / Packager 事件回调改为传统 `of object` 方法指针，兼容 FPC 与 Delphi。
- **可视化打包工具**：VCL Builder 与 LCL Builder 均支持选择源目录、输出目录、软件名、默认安装目录、是否加密与安装密码；可在完成后把 LCL / FMX / VCL 安装器复制到输出目录。
- **静默安装与自动化验证**：安装器支持 `--silent --config <conf> --dest <dir>`，打包工具支持 `--build --source <dir>`；LCL 界面还提供 `--ui-smoke`、`--auto-install`、`--auto-build` 便于桌面自动化验证；Delphi 自测 24 项、FPC 自测 26 项覆盖明文/加密打包、安装、MD5 对比、错误密码、坏 MD5、卸载脚本和静默安装。
- **完整卸载脚本**：安装完成后按平台生成 UTF-8 无 BOM 的卸载脚本——Windows 下为 `uninstall.bat`，Linux 下为 `#!/bin/sh` 的 `uninstall.sh`；脚本删除已安装文件、清理空目录并自删除。
- **Pascal Make 工程**：仓库根目录提供 `pmmake.pms`，一条命令生成并构建 7 个工程（4 个 Delphi Win64 工程 + 3 个 Lazarus / FPC 工程）。

## 仓库结构

- `source/` — 核心库、打包库、FMX 安装器、VCL 安装器与 VCL 打包工具源码
- `source/lcl/` — Lazarus + FPC 原生 LCL 主题引擎、自绘控件、LCL 安装器与 LCL Builder 源码
- `tests/` — Delphi 与 FPC 两套命令行自测程序，验证打包与安装闭环
- `third_party/ZDB2/` — 未修改的上游 ZDB2.0 依赖闭包（`src/`、`dep/`、许可与平台说明）
- `docs/screenshots/` — Builder、FMX / VCL / LCL 安装器与 LCL Builder 真实界面截图（含 Windows 与 Linux 两个平台的 4 套 LCL 主题截图）
- `LICENSES/` — 第三方许可全文
- `pmmake.pms` — Pascal Make 工程与构建脚本
- `LICENSE`、`THIRD_PARTY_NOTICES.md` — 根许可与第三方来源说明

## 工作流程

```mermaid
flowchart LR
  A[待安装软件目录] --> B[zInstaller2BuildTool 或 LCL Builder]
  B --> C[ZDB2 安装包 .OX2 或 .POX2]
  B --> D[zInstall2.conf]
  C --> E[FMX / VCL / LCL 安装器]
  D --> E
  E --> F[目标安装目录]
  E --> G[install.log 与 uninstall.bat / uninstall.sh]
```

## 快速开始

### 1. 环境与编译

- 已验证工具链：Windows x64（Delphi 37 Win64 Release、Lazarus 4.x + FPC 3.2.2 x86_64-win64、Pascal Make）；Linux x86_64（Lazarus 4.2 + FPC 3.2.2、GTK2，使用 `lazbuild` 直接构建 LCL 工程）。macOS 尚未验证。
- 核心库、打包库、Builder、自测程序、FMX 安装器与 VCL 安装器通过 Delphi 编译；LCL 安装器、LCL Builder 与 FPC 自测程序通过 Lazarus / FPC 编译。FMX / VCL 界面依赖 Delphi 的 VCL/FMX 运行时，不走 FPC；需要 FPC 可编译的界面时使用 LCL 版本。
- 编译前确认 `pmmake.exe` 在 `PATH` 中，或使用完整路径调用。

```powershell
pmmake pmmake.pms --dry-run
pmmake pmmake.pms --build --mode=Release
```

编译产物输出到 `bin/`：

- `bin/zInstaller2FMX.exe` — Delphi FMX 安装器
- `bin/zInstaller2VCL.exe` — Delphi VCL 原生安装器
- `bin/zInstaller2BuildTool.exe` — Delphi VCL 打包工具
- `bin/zInstaller2LCL.exe` — Lazarus + FPC LCL 安装器（4 套主题）
- `bin/zInstaller2LCLBuildTool.exe` — Lazarus + FPC LCL 打包工具（4 套主题）
- `bin/zInstaller2SelfTest.exe` — Delphi 24 项自测程序
- `bin/zInstaller2FpcSelfTest.exe` — FPC 26 项自测程序

Linux 下由 `lazbuild` 构建的对应产物不带 `.exe` 后缀，输出到 `bin/zInstaller2LCL`、`bin/zInstaller2LCLBuildTool` 与 `bin/zInstaller2FpcSelfTest`。

### 2. 打包

使用 `zInstaller2BuildTool.exe` 或 `zInstaller2LCLBuildTool.exe` 界面，或直接调用命令行：

```powershell
zInstaller2BuildTool.exe --build --source <source-dir> --output <dist-dir> --software "<name>" --folder "<default-install-dir>" [--encrypt --password <password>] [--log <log-file>]
zInstaller2LCLBuildTool.exe --build --source <source-dir> --output <dist-dir> --software "<name>" --folder "<default-install-dir>" [--encrypt --password <password>] [--log <log-file>] [--copy-installers]
```

LCL Builder 的图形界面还支持启动参数 `--source <dir>`、`--output <dir>`、`--software <name>`、`--folder <dir>`、`--style=<id>`、`--ui-smoke`、`--auto-build`；`--copy-installers` 会在打包完成后把输出目录中已存在的 `zInstaller2LCL.exe`、`zInstaller2FMX.exe`、`zInstaller2VCL.exe` 复制到输出目录。

打包规则：

- 源目录下的每个一级子目录打成一个包，section 名为该子目录名，`Directory` 记录包内相对目录。
- 根目录下不在子目录中的散落文件打入 `_root` 包，配置中 `Directory` 为 `.`。
- 自动跳过 `zInstall2.conf`、`install.log`、安装器可执行文件以及已存在的 `.OX2`/`.POX2` 文件。
- 生成 `zInstall2.conf`：`Main___` section 包含 `Software`、`Folder`、`PackageCount`；每个包 section 包含 `Directory`、`md5`，加密模式额外写 `password`。
- 默认线程数为 2，分块大小 1 MiB，编码块大小 64；打包完成后对每个安装包计算 MD5 并写入配置。

### 3. 安装

图形界面安装：

- 双击 `zInstaller2FMX.exe`、`zInstaller2VCL.exe` 或 `zInstaller2LCL.exe`。
- 如果 `zInstall2.conf` 与安装器位于同一目录，启动时自动载入；也可以点击“浏览...”选择配置并选择目标安装目录。
- 点击“开始安装”，进度条与日志会显示校验、解包与写入状态；安装中禁止关闭窗口。
- 安装完成后在目标目录生成 `install.log` 与平台对应的卸载脚本（Windows 为 `uninstall.bat`，Linux 为 `uninstall.sh`）。
- LCL 安装器内置 4 套界面风格：`midnight`（流光夜幕）、`aurora`（极光晨光）、`ember`（琥珀暖纸）、`cyber`（赛博终端）；可在界面右侧风格区切换，或启动时指定 `--style=midnight|aurora|ember|cyber`。LCL 界面还支持 `--config <conf>`、`--dest <dir>`、`--ui-smoke`、`--auto-install`（窗口显示后自动开始安装，用于自动化截图与流程验证）。

静默安装：

```powershell
zInstaller2FMX.exe --silent --config <zInstall2.conf> --dest <install-dir> --log <install.log>
zInstaller2VCL.exe --silent --config <zInstall2.conf> --dest <install-dir> --log <install.log>
zInstaller2LCL.exe --silent --config <zInstall2.conf> --dest <install-dir> --log <install.log>
```

静默模式返回码约定：

- `0`：安装成功。
- `1`：安装失败（MD5 校验失败、密码错误、解包失败等），日志会记录 `RESULT: FAIL` 与 `ERROR:`。
- `2`：缺少 `--config` 参数。

界面冒烟模式 `--ui-smoke` 会在启动约 500 毫秒后自动关闭，用于桌面自动化检查。

### 4. 卸载

进入目标安装目录运行卸载脚本：Windows 运行 `uninstall.bat`，Linux 运行 `sh uninstall.sh`。脚本会删除本次安装写入的文件、清理空目录，最后自删除；如需在 Windows“应用和功能”中显示卸载项，请由上层安装包或脚本自行写入注册表信息。

## 代码地图

- `source/ZInstaller2.Core.pas` — 配置解析、环境变量展开、相对路径解析、MD5 计算、密码包预检、安装引擎、日志与卸载脚本生成、静默命令行入口；兼容 Delphi 与 FPC（纯字节字符串排序/查重）。
- `source/ZInstaller2.Packager.pas` — 一级子目录分包、`_root` 包、ZDB2 编码、MD5 与 `zInstall2.conf` 写入；兼容 Delphi 与 FPC。
- `source/Installer.FMX.Main.pas` — Delphi FMX 安装器界面、配置/目录选择、进度与日志、安装状态控制。
- `source/Installer.VCL.Main.pas` — Delphi VCL 原生安装器界面。
- `source/BuildTool.VCL.Main.pas` — Delphi VCL Builder 界面、工作线程、打包与自检、命令行构建入口。
- `source/lcl/ZInstaller2.LCL.Theme.pas` — LCL 4 套主题、配色/字体/圆角/motif、渐变与圆角面板绘制辅助。
- `source/lcl/ZInstaller2.LCL.Widgets.pas` — LCL 自绘控件：面板、按钮、进度条、徽章、渐变头部、步骤列表与复选框。
- `source/lcl/Installer.LCL.Main.pas` — LCL 安装器界面、后台安装线程、风格切换、静默/冒烟/自动安装参数。
- `source/lcl/BuildTool.LCL.Main.pas` — LCL Builder 界面、后台打包线程、4 主题切换与命令行构建入口。
- `source/lcl/zInstaller2LCL.lpr`、`source/lcl/zInstaller2LCLBuildTool.lpr` — LCL 程序入口，设置 UTF-8 代码页以支持中文路径。
- `tests/zInstaller2SelfTest.dpr` — Delphi 24 项闭环自测。
- `tests/zInstaller2FpcSelfTest.lpr` — FPC 26 项闭环自测（含中文文件名、错误密码、坏 MD5 与卸载脚本执行）。

## 配置格式说明

`zInstall2.conf` 是 Z 体系文本配置格式，由 `zInstaller2BuildTool` 自动生成，通常不需要手工编辑。示意结构如下：

```ini
[Main___]
Software=DemoApp
Folder=DemoApp
PackageCount=2

[app]
Directory=app
md5=<md5-hex>
password=<only-for-encrypted-packages>

[_root]
Directory=.
md5=<md5-hex>
```

配置键说明：

- `Main___.Software` — 安装界面显示的软件名称。
- `Main___.Folder` — 默认安装目录名；支持环境变量展开与相对路径解析。
- `Main___.PackageCount` — 安装包数量。
- `<section>.Directory` — 包内顶层目录；`_root` 包的值为 `.`。
- `<section>.md5` — 安装包 MD5 十六进制值。
- `<section>.password` — 加密包密码；仅加密模式出现。

## 验证结果

以下为实测结果（Release 构建）：

- **Windows x64（Delphi 37 + Lazarus 4.x / FPC 3.2.2）**
  - `pmmake pmmake.pms --build --mode=Release`：`projects=7 dproj=4 lpi=3 failed=0 warnings=0`，`builds=7 buildfailed=0`。
  - Delphi `zInstaller2SelfTest.exe`：24/24 PASS，覆盖明文打包/安装/目录树 MD5 对比、加密打包/安装/目录树对比、错误密码失败、坏 MD5 失败、卸载脚本执行与文件删除、FMX 静默安装 exit 0、VCL 静默安装 exit 0。
  - FPC `zInstaller2FpcSelfTest.exe`：26/26 PASS，覆盖明文/加密打包与安装、MD5 对比、中文文件名、错误密码失败、坏 MD5 失败、`uninstall.bat` 执行并删除文件。
  - LCL 端到端实跑：LCL Builder 命令行打包 3 个包返回 0 并复制 LCL / FMX / VCL 安装器；LCL 安装器静默安装返回 0，安装后的 3 个文件与源文件 MD5 一致；执行 `uninstall.bat` 返回 0 并清空安装目录；LCL 安装器与 LCL Builder 的 `--ui-smoke` 均退出 0。
  - 8 张 Windows LCL 主题截图（安装器 4 张 + Builder 4 张）已由重新构建的 Windows 程序生成并人工目检。
- **Linux x86_64（Lazarus 4.2 + FPC 3.2.2，GTK2，Xvfb 无头桌面）**
  - 用 `lazbuild` 成功编译 `zInstaller2LCL`、`zInstaller2LCLBuildTool` 与 `zInstaller2FpcSelfTest`；FPC 自测 26/26 PASS（含中文文件名与 `uninstall.sh` 执行）。
  - LCL Builder 命令行打包 3 个包返回 0，并把 Linux LCL 安装器复制到输出目录；LCL 安装器静默安装返回 0，生成 `install.log` 与 `uninstall.sh`；执行 `sh uninstall.sh` 返回 0 并清空安装目录。
  - `--ui-smoke` 两个 LCL 界面程序均退出 0；`--auto-build` 与 `--auto-install` 在 Xvfb 下通过后台线程完成打包/安装，文件结果已核对。
  - 8 张 Linux LCL 主题截图（安装器 4 张 + Builder 4 张）已在 Xvfb 下生成并人工目检。
- **限制边界**：macOS 未验证，当前没有可用的 macOS 实机或虚拟机环境，因此没有 macOS 实跑截图；LCL 界面仅验证 Windows x64 与 Linux x86_64；FMX / VCL 界面仅 Delphi Windows 编译，Linux 下未构建；未做长期稳定性压测、超大真实数据包压力测试、注册表卸载项与安装快捷方式。

## 授权与法律风险自评清单（使用前必读）

- **GPLv3 分发义务**：本项目以 GPL-3.0-or-later 分发，并内嵌 GPL-3.0-or-later 的 ZDB2.0 依赖闭包。分发源码或二进制时，须保留 `LICENSE`、`THIRD_PARTY_NOTICES.md`、`LICENSES/` 以及 `third_party/ZDB2/` 中的版权与许可文本，并按 GPLv3 提供对应源码。闭源商业集成前必须自行确认 GPL 兼容性与义务，不能把衍生作品改为闭源专有许可。
- **第三方组件许可**：`third_party/ZDB2/dep/` 中包含 JsonDataObjects（MIT）、Blowfish 实现（Apache-2.0）、历史汇编 MD5 辅助目标文件（LGPL-3.0-or-later，本项目选择 LGPL-3.0-or-later 以兼容 GPLv3）；全文见 `LICENSES/`。本项目未修改这些上游文件。
- **加密与导出风险**：存在 AES 等密码学算法使用；算法专利、出口管制与合规风险由使用者自行评估。已知加密包密码会写入 `zInstall2.conf` 供安装器读取，安全性依赖分发渠道保护，不适用于需要服务器侧密钥管理的场景。
- **无担保与未实测范围**：软件按“现状”提供，不附带任何明示或暗示担保；仅在 Windows x64（Delphi 37、Lazarus / FPC 3.2.2）与 Linux x86_64（Lazarus 4.2 / FPC 3.2.2）环境完成编译与自测，macOS、其他编译器与长时间大压力场景未验证。
- **四步快速自评**：一、是否能接受 GPL-3.0-or-later 的源码开放义务；二、是否能随分发附带本仓库许可与第三方声明；三、是否接受密码写入离线配置与密码学合规风险；四、是否在目标环境完成编译与安装回归测试。
- 本清单不是法律意见，不构成权利无瑕疵担保；有商业或合规疑问时请咨询专业法律顾问。

## 项目依赖关系

- **构建依赖**：Pascal Make（`pmmake.exe`）用于生成工程；Delphi 37（Win64 Release）用于构建 FMX / VCL 界面与 Delphi 自测；Lazarus 4.x + FPC 3.2.2 用于在 Windows 与 Linux 上构建 LCL 界面与 FPC 自测（Linux 下直接使用 `lazbuild` 构建 `.lpi`）。
- **运行依赖**：Windows x64 下，FMX 安装器依赖 FMX 运行时，VCL 安装器与 Builder 依赖 VCL 运行时，LCL 安装器与 LCL Builder 依赖 LCL 运行时，均链接进可执行文件；Linux x86_64 下，LCL 安装器与 LCL Builder 依赖系统 GTK2 运行库。
- **核心库依赖**：[ZDB2.0](https://github.com/PassByYou888/ZDB2.0)（GPL-3.0-or-later），本仓库把它放在 `third_party/ZDB2/` 作为自包含依赖闭包。
- **相关项目**：[zInstaller](https://github.com/PassByYou888/zInstaller)（2021 旧版，已由本项目替代）、[ZDB2.0](https://github.com/PassByYou888/ZDB2.0)。
- **环境要求**：Windows x64（Delphi + Lazarus / FPC）、Linux x86_64（Lazarus / FPC + GTK2）；macOS 未验证。

## 技术体系构成

按项目源码文件归类：

- 对象数据与存储体系（S02）
- 工具链与发布工具体系（S20）

## 代码量统计

- 自有 Pascal 代码文件：16 个（`source/` 14 个 + `tests/` 2 个）
- 物理行：6,989 行
- 代码行（非空、非纯注释）：6,290 行
- 语言构成：Object Pascal 100%
- 统计口径：仅统计 `source/` 与 `tests/` 下的 `.pas`/`.dpr`/`.lpr` 自有源码，不统计 `third_party/`、工程文件、截图与二进制。

## AI 重生成成本假设估算

> 说明：本仓库代码不一定是全部由 AI 生成，很多可能由人工编写；以下仅为“如果本项目全部代码由 AI 从零重新生成”的假设性估算，不代表实际发生费用。价格按 2026 年 12 月 API 标价（1 美元 ≈ 7.1 元人民币）；假设白天工作（不使用夜间空闲折扣），按平均每个项目会失败 3 次以上保守计算（1 次成功 + 3 次失败重试，共 4 次尝试），每轮尝试按源码 token 的输入 5 倍、输出 2 倍计算，不含缓存与 Batch 折扣。

- 源码规模：约 62,700 tokens（按 3.34 字符/token 抽样换算）
- 假设 token 消耗：输入约 1,255,000 tokens、输出约 502,000 tokens
- DeepSeek（deepseek-v4-pro 白天价）：约 ¥24.8（$3.49）
- Claude（Claude Sonnet 5.5/5.6）：约 ¥53.5（$7.53）
- GPT（GPT-6.2 Sol）：约 ¥53.5（$7.53）

## 界面截图

以下截图按平台分组；LCL 安装器与 LCL Builder 在 Windows 与 Linux 上各提供 4 套主题截图。

### Delphi 界面（Windows）

- 打包工具 ZInstaller2 Builder：选择源目录、输出目录、软件名、默认安装目录，支持加密打包并复制安装器到输出目录。

![ZInstaller2 Builder 界面](docs/screenshots/zInstaller2_BuildTool.jpg)

- FMX 安装器：深色标题区加浅色卡片，支持配置/目录选择、进度与日志显示。

![ZInstaller2 FMX 安装器界面](docs/screenshots/zInstaller2_FMX_Installer.jpg)

- VCL 原生安装器：与 FMX 安装器一致的布局与交互，适合偏好原生 VCL 外观的分发场景。

![ZInstaller2 VCL 安装器界面](docs/screenshots/zInstaller2_VCL_Installer.jpg)

### LCL 界面：Windows x64

- Lazarus + FPC LCL 安装器（流光夜幕 `midnight`）：深蓝标题区、青色主按钮与自绘步骤列表。

![LCL 安装器 流光夜幕 Windows](docs/screenshots/zInstaller2_LCL_Installer_midnight_windows.jpg)

- LCL 安装器（极光晨光 `aurora`）：浅色蓝紫渐变头部与白色卡片。

![LCL 安装器 极光晨光 Windows](docs/screenshots/zInstaller2_LCL_Installer_aurora_windows.jpg)

- LCL 安装器（琥珀暖纸 `ember`）：暖纸底色、酒红与琥珀点缀、小圆角。

![LCL 安装器 琥珀暖纸 Windows](docs/screenshots/zInstaller2_LCL_Installer_ember_windows.jpg)

- LCL 安装器（赛博终端 `cyber`）：近黑底色、荧光绿高亮与尖角面板。

![LCL 安装器 赛博终端 Windows](docs/screenshots/zInstaller2_LCL_Installer_cyber_windows.jpg)

- Lazarus + FPC LCL Builder（流光夜幕 `midnight`）：打包配置、加密选项与 4 主题切换。

![LCL Builder 流光夜幕 Windows](docs/screenshots/zInstaller2_LCL_Builder_midnight_windows.jpg)

- LCL Builder（极光晨光 `aurora`）。

![LCL Builder 极光晨光 Windows](docs/screenshots/zInstaller2_LCL_Builder_aurora_windows.jpg)

- LCL Builder（琥珀暖纸 `ember`）。

![LCL Builder 琥珀暖纸 Windows](docs/screenshots/zInstaller2_LCL_Builder_ember_windows.jpg)

- LCL Builder（赛博终端 `cyber`）。

![LCL Builder 赛博终端 Windows](docs/screenshots/zInstaller2_LCL_Builder_cyber_windows.jpg)

### LCL 界面：Linux x86_64

- Lazarus + FPC LCL 安装器（流光夜幕 `midnight`，Linux/GTK2）。

![LCL 安装器 流光夜幕 Linux](docs/screenshots/zInstaller2_LCL_Installer_midnight_linux.jpg)

- LCL 安装器（极光晨光 `aurora`，Linux/GTK2）。

![LCL 安装器 极光晨光 Linux](docs/screenshots/zInstaller2_LCL_Installer_aurora_linux.jpg)

- LCL 安装器（琥珀暖纸 `ember`，Linux/GTK2）。

![LCL 安装器 琥珀暖纸 Linux](docs/screenshots/zInstaller2_LCL_Installer_ember_linux.jpg)

- LCL 安装器（赛博终端 `cyber`，Linux/GTK2）。

![LCL 安装器 赛博终端 Linux](docs/screenshots/zInstaller2_LCL_Installer_cyber_linux.jpg)

- LCL Builder（流光夜幕 `midnight`，Linux/GTK2）。

![LCL Builder 流光夜幕 Linux](docs/screenshots/zInstaller2_LCL_Builder_midnight_linux.jpg)

- LCL Builder（极光晨光 `aurora`，Linux/GTK2）。

![LCL Builder 极光晨光 Linux](docs/screenshots/zInstaller2_LCL_Builder_aurora_linux.jpg)

- LCL Builder（琥珀暖纸 `ember`，Linux/GTK2）。

![LCL Builder 琥珀暖纸 Linux](docs/screenshots/zInstaller2_LCL_Builder_ember_linux.jpg)

- LCL Builder（赛博终端 `cyber`，Linux/GTK2）。

![LCL Builder 赛博终端 Linux](docs/screenshots/zInstaller2_LCL_Builder_cyber_linux.jpg)

## 关于作者

**老张（QQ: 600585）** — 独立开发者（PassByYou888），长期维护 Z 系开源项目。项目与反馈：<https://github.com/PassByYou888>。
