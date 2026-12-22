## ZInstaller2.0解决了TB级规模的大数据安装问题

- **ZInstaller2.0** 相比 [**https://github.com/PassByYou888/zInstaller**](https://github.com/PassByYou888/zInstaller) 使用了全新的ZDB2.0架构制作文件数据包
- 支持在100M内存条件下多线程解压安装超大体积的数据文件（可以支持到TB级规模）
- 打包工具支持多线程IO，可以快速打包数以万计的大规模目录和文件
- 安装程序运行端采用FMX编写
- ZAI工具链使用**ZInstaller2.0**打包制作，实现了高效展开单个10G体量的大数据文件
- **ZInstaller2.0** 支持高效率数据加密

## 简单使用入门

- 编译**ZInstaller2.0**需要ZDB2.0支持，[https://github.com/PassByYou888/ZDB2.0](https://github.com/PassByYou888/ZDB2.0) **使用前最好先更新一下**
- 制作安装程序包：使用 **zInstaller2BuildTool.exe** 对目标目录分批打包，生成 **zInstall2.conf**
- 运行安装程序：自己构建和编译**zInstaller2.exe**，定义好名字，将**zInstall2.conf**和数据包copy到同目录中
- 运行安装程序完成安装
- 系统卸载信息会自动生成一个unstall.bat，自己去编写注册表卸载信息


by.qq600585

2021-3-24

---

## 技术体系构成

按项目源码文件归类：

- 工具链与发布工具体系（S20）
- 对象数据与存储体系（S02）

## 代码量统计

- 代码行（非空、非注释）：572 行
- 物理行：678 行
- 代码文件：5 个
- 语言构成：Pascal 572 行（100.0%）
- 统计口径：代码行为非空且非注释行，不统计二进制、窗体与工程描述文件。

---

## AI 重生成成本假设估算

> 说明：本仓库代码不一定是全部由 AI 生成，很多可能由人工编写；以下仅为“如果本项目全部代码由 AI 从零重新生成”的假设性估算，不代表实际发生费用。价格按 2026 年 12 月 API 标价（1 美元 ≈ 7.1 元人民币）；假设白天工作（不使用 DeepSeek 夜间空闲折扣），平均失败 1.5 次（1 次成功 + 1.5 次失败重试，共 2.5 次尝试），每轮尝试按源码 token 的输入 5 倍、输出 2 倍计算，不含缓存与 Batch 折扣。

- 源码规模：约 6,153 tokens（按 3.34 字符/token 抽样换算）
- 假设 token 消耗：输入约 76,912 tokens、输出约 30,765 tokens
- DeepSeek（deepseek-v4-pro 白天价）：约 ¥1.52（$0.21）
- Claude（Claude Sonnet 5.5/5.6）：约 ¥3.28（$0.46）
- GPT（GPT-6.2 Sol）：约 ¥3.28（$0.46）
