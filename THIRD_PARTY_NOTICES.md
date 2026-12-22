# THIRD_PARTY_NOTICES — 第三方来源、版权与许可说明

本文档记录 `ZInstaller2.0` 仓库中不属于作者（老张 / PassByYou888）完全原创的代码、文档、算法与资源，以及它们各自的版权和许可。本文档与 `LICENSES/`、`third_party/ZDB2/` 的上游许可材料一起构成仓库的合规说明；不是法律意见，也不构成权利无瑕疵担保。

## 总体结论

- `ZInstaller2.0` 以 GPL-3.0-or-later 分发；根目录 `LICENSE` 为带项目归属头的完整 GPLv3 全文。
- `source/`、`tests/`、`pmmake.pms` 与 `docs/` 下的项目代码与文档为作者原创，保留原始版权头。
- `third_party/ZDB2/` 是从上游仓库 `PassByYou888/ZDB2.0` 拷贝的未修改依赖闭包，用于提供块存储、文件编码、压缩、加密、文本配置与列表工具能力。其自身 `LICENSE` 为 GPL-3.0-or-later，`src/` 与 `dep/` 保留上游 `Z.*` 原名；上游 `LICENSE`、`LICENSE_OVERVIEW.md`、`THIRD_PARTY_NOTICES.md`、`PLATFORM_COMPATIBILITY.md`、`LICENSES/` 均已随目录保留。
- 根 `LICENSES/` 同步保留上游第三方许可全文，便于分发时一次性附带。

## `third_party/ZDB2/` 内的第三方组件

以下条目与上游 `third_party/ZDB2/THIRD_PARTY_NOTICES.md` 保持一致：

- `dep/Z.Delphi.JsonDataObjects.pas` — JsonDataObjects，MIT 许可，作者 Andreas Hausladen；全文见 `LICENSES/MIT.txt`。
- `dep/Z.Cipher.imp_TBlowfish.inc` — mbed TLS 系 Blowfish 实现，Apache-2.0；全文见 `LICENSES/Apache-2.0.txt`。分发二进制时需保留许可与修改说明。
- `dep/Z.MD5_32.obj`、`dep/Z.MD5_64.obj` — 历史汇编 MD5 辅助目标文件，按 LGPL-3.0-or-later 记录；全文见 `LICENSES/LGPL-3.0.txt`。项目整体选择 LGPL-3.0-or-later 以兼容 GPLv3。
- `Z.AES.pas` 与 `Z.Int128.pas` — 上游称已替换为洁净重写版本，并带 Delphi 兼容性修补；本次未修改。
- 本仓库不包含 FFmpeg 源码或共享库、H.264/H.265、MP3/AAC/FLAC/Opus 编解码器、BASS 专有库、zAI 模型或 MySQL / PostgreSQL 代码。

## 修改声明

- 本项目对 `third_party/ZDB2/` 只做整目录拷贝，未修改上游源码、许可文件或第三方声明。
- 本项目自有源码调用 ZDB2 的公开接口，不自称拥有上游代码版权；自有源码文件头已补充 GPL-3.0-or-later 归属声明。

## 残余风险与边界

- 密码学：`Z.Cipher` 中 Serpent / MARS / Twofish / RC6 等历史实现的来源边界未在本次逐行重新审计；ZDB2 的 AES 实现为洁净重写，但仍建议在合规场景自行做独立审查。AES 等密码学算法的专利与出口合规风险由使用者自行评估。
- 加密打包会把密码写入 `zInstall2.conf` 的对应 section，方便安装器读取；该设计适合离线分发场景，不能替代服务器侧密钥管理。请不要把配置文件和安装包暴露给不可信用户。
- 安装器只负责文件展开、MD5 校验、密码预检与生成卸载脚本，不写入 Windows 注册表，不创建快捷方式，也不做服务注册；需要注册表卸载项时由上层安装脚本自行补充。
- 仅 Windows x64 上使用 Delphi 37 Release 编译与运行验证；未在 Linux / macOS 编译，未做长期压测或大体积真实数据压力测试。
- 若发现任何文件中仍残留未注明的第三方代码，请以源码文件头声明与上游许可证原文为准，并向维护者反馈以便后续修订。