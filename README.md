# ZInstaller2.0

> **开发理念：以人类为中心，借助 AI 的力量。** 老张的所有项目都坚持这一原则：离开 AI 之后，人类仍然可以胜任并接手现有的开发。AI 只是加速开发的力量，不是接手项目的门槛。

ZInstaller2.0 是基于现代 **ZDB2.0** 块存储引擎重新设计的大数据安装程序与打包工具链。它把待安装目录按一级子目录拆成多个 ZDB2 数据包，生成 `zInstall2.conf`，再由 FMX 或 VCL 安装器按需展开到目标目录；适合分发大量文件、超大体积目录和需要离线加密分发的软件包。

本仓库是 2026 年的全新重写版本：旧版 2021 实现已删除，目录结构、打包格式、安装核心、打包工具、FMX 安装器与 VCL 安装器均按现代 Z 体系与 Pascal Make 工程体系重新设计。

## 核心特性

- **现代 ZDB2 数据包**：使用 `ZDB2_File_Encoder` 把目录压缩编码为 `.OX2` 数据包；支持 ZDB2 的块存储与流式展开，降低安装端内存占用。
- **大数据分卷思路**：打包工具按一级子目录分别生成安装包，根目录散落文件归入 `_root` 包；每个包独立计入 `PackageCount`、独立记录 `md5`，便于大目录分批展开和校验。
- **明文与加密两种模式**：明文包扩展名为 `.OX2`；启用 AES 级别加密时生成 `.POX2`，并在配置对应 section 写入 `password` 供安装器读取。
- **密码与 MD5 双重预检**：安装前逐包校验 MD5、做加密包 `CheckFile` 预检；校验失败立即终止并报告明确错误，不会“表面成功”。
- **两种原生安装界面**：提供 Delphi FMX 安装器与 Delphi VCL 安装器，均为深色标题区加浅色卡片的现代布局；显示配置路径、安装目录、进度条与安装日志。
- **可视化打包工具**：VCL Builder 支持选择源目录、输出目录、软件名、默认安装目录、是否加密与安装密码；可在完成后把 FMX/VCL 安装器复制到输出目录。
- **静默安装与自动化验证**：安装器支持 `--silent --config <conf> --dest <dir>`，打包工具支持 `--build --source <dir>`；自测程序覆盖明文/加密打包、安装、MD5 对比、错误密码、坏 MD5、卸载脚本和静默安装。
- **完整卸载脚本**：安装完成后在目标目录生成 UTF-8 无 BOM 的 `uninstall.bat`，删除已安装文件、清理空目录并自删除。
- **Pascal Make 工程**：仓库根目录提供 `pmmake.pms`，一条命令生成并构建四个 Delphi Win64 工程。

## 仓库结构

- `source/` — 核心库、打包库、FMX 安装器、VCL 安装器与 VCL 打包工具源码
- `tests/` — 命令行自测程序，验证打包与安装闭环
- `third_party/ZDB2/` — 未修改的上游 ZDB2.0 依赖闭包（`src/`、`dep/`、许可与平台说明）
- `docs/screenshots/` — Builder、FMX 安装器、VCL 安装器的真实界面截图
- `LICENSES/` — 第三方许可全文
- `pmmake.pms` — Pascal Make 工程与构建脚本
- `LICENSE`、`THIRD_PARTY_NOTICES.md` — 根许可与第三方来源说明

## 工作流程

```mermaid
flowchart LR
  A[待安装软件目录] --> B[zInstaller2BuildTool]
  B --> C[ZDB2 安装包 .OX2 或 .POX2]
  B --> D[zInstall2.conf]
  C --> E[zInstaller2FMX 或 zInstaller2VCL]
  D --> E
  E --> F[目标安装目录]
  E --> G[install.log 与 uninstall.bat]
```

## 快速开始

### 1. 环境与编译

- 已验证工具链：Windows x64、Delphi 37（Win64 Release）、Pascal Make（`pmmake.exe`）。
- 核心库、打包库、Builder、自测程序、FMX 安装器与 VCL 安装器均已通过 Delphi 编译；VCL/FMX 界面依赖 Delphi 的 VCL/FMX 运行时，不支持用 FPC 直接编译 UI。
- 编译前确认 `pmmake.exe` 在 `PATH` 中，或使用完整路径调用。

```powershell
pmmake pmmake.pms --dry-run
pmmake pmmake.pms --build --mode=Release
```

编译产物输出到 `bin/`：

- `bin/zInstaller2FMX.exe` — FMX 安装器
- `bin/zInstaller2VCL.exe` — VCL 原生安装器
- `bin/zInstaller2BuildTool.exe` — VCL 打包工具
- `bin/zInstaller2SelfTest.exe` — 自测程序

### 2. 打包

使用 `zInstaller2BuildTool.exe` 界面，或直接调用命令行：

```powershell
zInstaller2BuildTool.exe --build --source <source-dir> --output <dist-dir> --software "<name>" --folder "<default-install-dir>" [--encrypt --password <password>] [--log <log-file>]
```

打包规则：

- 源目录下的每个一级子目录打成一个包，section 名为该子目录名，`Directory` 记录包内相对目录。
- 根目录下不在子目录中的散落文件打入 `_root` 包，配置中 `Directory` 为 `.`。
- 自动跳过 `zInstall2.conf`、`install.log`、安装器可执行文件以及已存在的 `.OX2`/`.POX2` 文件。
- 生成 `zInstall2.conf`：`Main___` section 包含 `Software`、`Folder`、`PackageCount`；每个包 section 包含 `Directory`、`md5`，加密模式额外写 `password`。
- 默认线程数为 2，分块大小 1 MiB，编码块大小 64；打包完成后对每个安装包计算 MD5 并写入配置。

### 3. 安装

图形界面安装：

- 双击 `zInstaller2FMX.exe` 或 `zInstaller2VCL.exe`。
- 如果 `zInstall2.conf` 与安装器位于同一目录，启动时自动载入；也可以点击“浏览...”选择配置并选择目标安装目录。
- 点击“开始安装”，进度条与日志会显示校验、解包与写入状态；安装中禁止关闭窗口。
- 安装完成后在目标目录生成 `install.log` 和 `uninstall.bat`。

静默安装：

```powershell
zInstaller2FMX.exe --silent --config <zInstall2.conf> --dest <install-dir> --log <install.log>
zInstaller2VCL.exe --silent --config <zInstall2.conf> --dest <install-dir> --log <install.log>
```

静默模式返回码约定：

- `0`：安装成功。
- `1`：安装失败（MD5 校验失败、密码错误、解包失败等），日志会记录 `RESULT: FAIL` 与 `ERROR:`。
- `2`：缺少 `--config` 参数。

界面冒烟模式 `--ui-smoke` 会在启动约 500 毫秒后自动关闭，用于桌面自动化检查。

### 4. 卸载

进入目标安装目录运行 `uninstall.bat`。脚本会删除本次安装写入的文件、清理空目录，最后自删除；如需在 Windows“应用和功能”中显示卸载项，请由上层安装包或脚本自行写入注册表信息。

## 代码地图

- `source/ZInstaller2.Core.pas` — 配置解析、环境变量展开、相对路径解析、MD5 计算、密码包预检、安装引擎、日志与卸载脚本生成、静默命令行入口。
- `source/ZInstaller2.Packager.pas` — 一级子目录分包、`_root` 包、ZDB2 编码、MD5 与 `zInstall2.conf` 写入。
- `source/Installer.FMX.Main.pas` — FMX 安装器界面、配置/目录选择、进度与日志、安装状态控制。
- `source/Installer.VCL.Main.pas` — VCL 原生安装器界面。
- `source/BuildTool.VCL.Main.pas` — Builder 界面、工作线程、打包与自检、命令行构建入口。
- `tests/zInstaller2SelfTest.dpr` — 24 项闭环自测。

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

以下均为 Windows x64、Delphi 37 Win64 Release 环境下的实测结果：

- `pmmake pmmake.pms --build --mode=Release`：`projects=4 dproj=4 lpi=0 failed=0 warnings=0`，`builds=4 buildfailed=0`。
- `zInstaller2SelfTest.exe`：24/24 PASS，覆盖明文打包/安装/目录树 MD5 对比、加密打包/安装/目录树对比、错误密码失败、坏 MD5 失败、卸载脚本执行与文件删除、FMX 静默安装 exit 0、VCL 静默安装 exit 0。
- 三个 GUI 程序 `--ui-smoke`：FMX 安装器、VCL 安装器、Builder 均正常启动并以退出码 0 结束；三张界面截图已生成并人工目检。
- 限制边界：未做长期稳定性压测、超大真实数据包压力测试、非 Windows 平台验证；未实现注册表卸载项与安装快捷方式。

## 授权与法律风险自评清单（使用前必读）

- **GPLv3 分发义务**：本项目以 GPL-3.0-or-later 分发，并内嵌 GPL-3.0-or-later 的 ZDB2.0 依赖闭包。分发源码或二进制时，须保留 `LICENSE`、`THIRD_PARTY_NOTICES.md`、`LICENSES/` 以及 `third_party/ZDB2/` 中的版权与许可文本，并按 GPLv3 提供对应源码。闭源商业集成前必须自行确认 GPL 兼容性与义务，不能把衍生作品改为闭源专有许可。
- **第三方组件许可**：`third_party/ZDB2/dep/` 中包含 JsonDataObjects（MIT）、Blowfish 实现（Apache-2.0）、历史汇编 MD5 辅助目标文件（LGPL-3.0-or-later，本项目选择 LGPL-3.0-or-later 以兼容 GPLv3）；全文见 `LICENSES/`。本项目未修改这些上游文件。
- **加密与导出风险**：存在 AES 等密码学算法使用；算法专利、出口管制与合规风险由使用者自行评估。已知加密包密码会写入 `zInstall2.conf` 供安装器读取，安全性依赖分发渠道保护，不适用于需要服务器侧密钥管理的场景。
- **无担保与未实测范围**：软件按“现状”提供，不附带任何明示或暗示担保；仅在 Windows x64、Delphi 37 环境完成编译与自测，其他平台、其他编译器与长时间大压力场景未验证。
- **四步快速自评**：一、是否能接受 GPL-3.0-or-later 的源码开放义务；二、是否能随分发附带本仓库许可与第三方声明；三、是否接受密码写入离线配置与密码学合规风险；四、是否在目标环境完成编译与安装回归测试。
- 本清单不是法律意见，不构成权利无瑕疵担保；有商业或合规疑问时请咨询专业法律顾问。

## 项目依赖关系

- **构建依赖**：Pascal Make（`pmmake.exe`）与 Delphi 37（Win64 Release）用于生成工程与编译；界面程序依赖 Delphi VCL/FMX 标准组件。
- **运行依赖**：Windows x64；FMX 安装器依赖 FMX 运行时，VCL 安装器与 Builder 依赖 VCL 运行时；均静态链接进可执行文件，不依赖外部 DLL。
- **核心库依赖**：[ZDB2.0](https://github.com/PassByYou888/ZDB2.0)（GPL-3.0-or-later），本仓库把它放在 `third_party/ZDB2/` 作为自包含依赖闭包。
- **相关项目**：[zInstaller](https://github.com/PassByYou888/zInstaller)（2021 旧版，已由本项目替代）、[ZDB2.0](https://github.com/PassByYou888/ZDB2.0)。
- **环境要求**：Windows x64；其他平台未验证。

## 技术体系构成

按项目源码文件归类：

- 对象数据与存储体系（S02）
- 工具链与发布工具体系（S20）

## 代码量统计

- 自有 Pascal 代码文件：9 个（`source/` 8 个 + `tests/` 1 个）
- 物理行：2,876 行
- 代码行（非空、非纯注释）：2,586 行
- 语言构成：Object Pascal 100%
- 统计口径：仅统计 `source/` 与 `tests/` 下的 `.pas`/`.dpr` 自有源码，不统计 `third_party/`、工程文件、截图与二进制。

## AI 重生成成本假设估算

> 说明：本仓库代码不一定是全部由 AI 生成，很多可能由人工编写；以下仅为“如果本项目全部代码由 AI 从零重新生成”的假设性估算，不代表实际发生费用。价格按 2026 年 12 月 API 标价（1 美元 ≈ 7.1 元人民币）；假设白天工作（不使用夜间空闲折扣），按平均每个项目会失败 3 次以上保守计算（1 次成功 + 3 次失败重试，共 4 次尝试），每轮尝试按源码 token 的输入 5 倍、输出 2 倍计算，不含缓存与 Batch 折扣。

- 源码规模：约 25,800 tokens（按 3.34 字符/token 抽样换算）
- 假设 token 消耗：输入约 516,000 tokens、输出约 206,400 tokens
- DeepSeek（deepseek-v4-pro 白天价）：约 ¥10.2（$1.44）
- Claude（Claude Sonnet 5.5/5.6）：约 ¥22.0（$3.10）
- GPT（GPT-6.2 Sol）：约 ¥22.0（$3.10）

## 界面截图

- 打包工具 ZInstaller2 Builder：选择源目录、输出目录、软件名、默认安装目录，支持加密打包并复制安装器到输出目录。

![ZInstaller2 Builder 界面](docs/screenshots/zInstaller2_BuildTool.jpg)

- FMX 安装器：深色标题区加浅色卡片，支持配置/目录选择、进度与日志显示。

![ZInstaller2 FMX 安装器界面](docs/screenshots/zInstaller2_FMX_Installer.jpg)

- VCL 原生安装器：与 FMX 安装器一致的布局与交互，适合偏好原生 VCL 外观的分发场景。

![ZInstaller2 VCL 安装器界面](docs/screenshots/zInstaller2_VCL_Installer.jpg)

## 关于作者

**老张（QQ: 600585）** — 独立开发者（PassByYou888），长期维护 Z 系开源项目。项目与反馈：<https://github.com/PassByYou888>。