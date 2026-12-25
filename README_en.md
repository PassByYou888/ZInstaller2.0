# ZInstaller2.0

> **Z-series open-source navigation**: this project is part of the Z-series open-source ecosystem. Project entry [zpascal.net/capability/zinstaller.html](https://zpascal.net/capability/zinstaller.html) · Capability and download overview [zpascal.net](https://zpascal.net/) · Desktop workbench [Z-Studio](https://zpascal.net/zstudio.html) · GitHub [@PassByYou888](https://github.com/PassByYou888) · Feedback [Issues](https://github.com/PassByYou888/ZInstaller2.0/issues)

> Chinese version: [README.md](README.md) | English version: [README_en.md](README_en.md)

> **Development philosophy: human-centered, accelerated by AI.** All projects by Lao Zhang follow this principle: without AI, a human can still take over and continue the work. AI is an accelerator, not a prerequisite.

ZInstaller2.0 is a modern large-scale installer toolkit rebuilt on the **ZDB2.0** block-storage engine. It splits a software directory into one ZDB2 package per top-level subdirectory, writes `zInstall2.conf`, and uses a Delphi FMX, Delphi VCL, or Lazarus + FPC native LCL installer to unpack the packages into the destination directory. It is designed for distributing software trees with many files, very large directories, and offline encrypted packages.

This repository is a complete 2026 rewrite. The old 2021 implementation was removed; the layout, package format, installation core, build tools, and both Delphi and Lazarus UI stacks were redesigned around the modern ZDB2 API and the Pascal Make build workflow.

## Highlights

- **Modern ZDB2 packages**: directories are encoded into `.OX2` packages with `ZDB2_File_Encoder`, using ZDB2 block storage and streaming extraction to keep installer memory usage low.
- **Large-tree partitioning**: the build tool creates one package per top-level subdirectory, and puts loose root files into a `_root` package. Every package has its own `md5` and counts toward `PackageCount`, which keeps very large trees easy to verify and unpack.
- **Plain and encrypted modes**: plain packages use `.OX2`; encrypted packages use `.POX2` with AES-level encryption and a `password` field in the matching config section.
- **Password and MD5 pre-checks**: before installing, every package is checked by MD5 and encrypted packages are pre-checked with `CheckFile`. Failures stop installation immediately with a clear error instead of reporting a false success.
- **Three native installers**: Delphi FMX, Delphi VCL, and a **Lazarus + FPC native LCL installer**; all show the config path, install directory, progress bar, and installation log.
- **Lazarus + FPC UI with four themes**: the LCL installer and LCL Builder are custom-painted native LCL applications with four built-in styles: `midnight`, `aurora`, `ember`, and `cyber`. Switch styles live from the theme buttons or start with `--style=<id>`; the UI includes gradient headers, rounded cards, custom buttons, progress bars, a step list, and status badges.
- **Dual-compiler core**: `ZInstaller2.Core.pas` and `ZInstaller2.Packager.pas` compile with both Delphi 37 and FPC 3.2.2; Core / Packager callbacks use classic `of object` method pointers for Delphi/FPC compatibility.
- **Visual build tools**: the VCL Builder and LCL Builder select source and output directories, software name, default install folder, encryption mode, and password; they can copy the LCL / FMX / VCL installers into the output directory after packaging.
- **Silent install and automated verification**: installers support `--silent --config <conf> --dest <dir>`, and build tools support `--build --source <dir>`. The LCL UI also supports `--ui-smoke`, `--auto-install`, and `--auto-build` for desktop automation. The Delphi self-test covers 24 checks and the FPC self-test covers 26 checks: plain/encrypted packaging, installation, MD5 comparison, wrong password, bad MD5, uninstall script, and silent installation.
- **Complete uninstall script**: installation writes a platform-specific UTF-8 no-BOM script — `uninstall.bat` on Windows and a `#!/bin/sh` `uninstall.sh` on Linux — that removes installed files, prunes empty directories, and deletes itself.
- **Pascal Make projects**: `pmmake.pms` generates and builds all seven projects (four Delphi Win64 projects and three Lazarus / FPC projects) in one command.

## Repository layout

- `source/` — core unit, packager unit, FMX installer, VCL installer, and VCL Builder sources
- `source/lcl/` — Lazarus + FPC native LCL theme engine, custom widgets, LCL installer, and LCL Builder sources
- `tests/` — Delphi and FPC console self-tests for the packaging and installation loop
- `third_party/ZDB2/` — unmodified upstream ZDB2.0 dependency closure (`src/`, `dep/`, license and platform notes)
- `docs/screenshots/` — real UI screenshots of the Builder, FMX / VCL / LCL installers, and LCL Builder, including four LCL themes on both Windows and Linux
- `LICENSES/` — full text of third-party licenses
- `pmmake.pms` — Pascal Make project and build script
- `LICENSE`, `THIRD_PARTY_NOTICES.md` — root license and third-party notices

## Workflow

```mermaid
flowchart LR
  A[Software directory] --> B[zInstaller2BuildTool or LCL Builder]
  B --> C[ZDB2 packages .OX2 or .POX2]
  B --> D[zInstall2.conf]
  C --> E[FMX / VCL / LCL installer]
  D --> E
  E --> F[Destination directory]
  E --> G[install.log and uninstall.bat / uninstall.sh]
```

## Quick start

### 1. Requirements and build

- Verified toolchains: Windows x64 (Delphi 37 Win64 Release, Lazarus 4.x + FPC 3.2.2 x86_64-win64, Pascal Make) and Linux x86_64 (Lazarus 4.2 + FPC 3.2.2, GTK2, building the LCL projects directly with `lazbuild`). macOS is not verified.
- The core, packager, Builder, self-tests, FMX installer, and VCL installer compile with Delphi; the LCL installer, LCL Builder, and FPC self-test compile with Lazarus / FPC. FMX / VCL UI depends on Delphi's VCL/FMX runtime and is not built with FPC; use the LCL build when an FPC-compiled UI is required.
- Make sure `pmmake.exe` is on `PATH`, or call it by its full path.

```powershell
pmmake pmmake.pms --dry-run
pmmake pmmake.pms --build --mode=Release
```

Build outputs are written to `bin/`:

- `bin/zInstaller2FMX.exe` — Delphi FMX installer
- `bin/zInstaller2VCL.exe` — native Delphi VCL installer
- `bin/zInstaller2BuildTool.exe` — Delphi VCL Builder
- `bin/zInstaller2LCL.exe` — Lazarus + FPC LCL installer (four themes)
- `bin/zInstaller2LCLBuildTool.exe` — Lazarus + FPC LCL Builder (four themes)
- `bin/zInstaller2SelfTest.exe` — Delphi 24-check self-test
- `bin/zInstaller2FpcSelfTest.exe` — FPC 26-check self-test

On Linux, `lazbuild` outputs the corresponding files without an `.exe` suffix: `bin/zInstaller2LCL`, `bin/zInstaller2LCLBuildTool`, and `bin/zInstaller2FpcSelfTest`.

### 2. Package a directory

Use the `zInstaller2BuildTool.exe` or `zInstaller2LCLBuildTool.exe` GUI, or call the command line directly:

```powershell
zInstaller2BuildTool.exe --build --source <source-dir> --output <dist-dir> --software "<name>" --folder "<default-install-dir>" [--encrypt --password <password>] [--log <log-file>]
zInstaller2LCLBuildTool.exe --build --source <source-dir> --output <dist-dir> --software "<name>" --folder "<default-install-dir>" [--encrypt --password <password>] [--log <log-file>] [--copy-installers]
```

The LCL Builder GUI also accepts `--source <dir>`, `--output <dir>`, `--software <name>`, `--folder <dir>`, `--style=<id>`, `--ui-smoke`, and `--auto-build`. With `--copy-installers`, any existing `zInstaller2LCL.exe`, `zInstaller2FMX.exe`, and `zInstaller2VCL.exe` in the output directory are copied to the destination directory after packaging.

Packaging rules:

- Each top-level subdirectory becomes one package whose section name is the subdirectory name; `Directory` stores its relative root inside the package.
- Loose files directly under the source root are packed into `_root` with `Directory` set to `.`.
- `zInstall2.conf`, `install.log`, installer executables, and existing `.OX2`/`.POX2` files are skipped automatically.
- `zInstall2.conf` contains a `Main___` section with `Software`, `Folder`, and `PackageCount`; each package section contains `Directory`, `md5`, and, in encrypted mode, `password`.
- Default runtime parameters: 2 worker threads, 1 MiB chunk size, 64-byte encoding block size. Every package gets an MD5 recorded in the config after packaging.

### 3. Install

GUI installation:

- Start `zInstaller2FMX.exe`, `zInstaller2VCL.exe`, or `zInstaller2LCL.exe`.
- If `zInstall2.conf` is next to the installer it is loaded at startup; otherwise click Browse to choose a config and a destination directory.
- Click Start Install. The progress bar and log show verification, unpacking, and writing. Closing is disabled while installation is running.
- On success, `install.log` and the platform uninstall script are written to the destination directory (`uninstall.bat` on Windows, `uninstall.sh` on Linux).
- The LCL installer ships with four UI styles: `midnight`, `aurora`, `ember`, and `cyber`. Switch them from the style area or start with `--style=midnight|aurora|ember|cyber`. The LCL UI also accepts `--config <conf>`, `--dest <dir>`, `--ui-smoke`, and `--auto-install` (start installation automatically after the window appears, for UI automation and screenshots).

Silent installation:

```powershell
zInstaller2FMX.exe --silent --config <zInstall2.conf> --dest <install-dir> --log <install.log>
zInstaller2VCL.exe --silent --config <zInstall2.conf> --dest <install-dir> --log <install.log>
zInstaller2LCL.exe --silent --config <zInstall2.conf> --dest <install-dir> --log <install.log>
```

Exit codes:

- `0`: installation succeeded.
- `1`: installation failed (MD5 mismatch, wrong password, unpack error, and so on); the log records `RESULT: FAIL` and `ERROR:`.
- `2`: missing `--config`.

The UI smoke switch `--ui-smoke` closes the window automatically after about 500 ms for desktop automation checks.

### 4. Uninstall

Run the uninstall script in the destination directory: `uninstall.bat` on Windows or `sh uninstall.sh` on Linux. It deletes files written by the installation, removes empty directories, and finally deletes itself. If you need an entry in Windows Apps & Features, add registry metadata from an upper-level installer or script.

## Code map

- `source/ZInstaller2.Core.pas` — config parsing, environment expansion, relative path resolution, MD5, encrypted package pre-check, install engine, logging, uninstall script generation, and silent command-line entry; Delphi and FPC compatible (byte-wise string sorting/lookup).
- `source/ZInstaller2.Packager.pas` — top-level package partitioning, `_root` package, ZDB2 encoding, MD5, and `zInstall2.conf` output; Delphi and FPC compatible.
- `source/Installer.FMX.Main.pas` — Delphi FMX installer UI, config/folder selection, progress/log handling, and install state control.
- `source/Installer.VCL.Main.pas` — native Delphi VCL installer UI.
- `source/BuildTool.VCL.Main.pas` — Delphi VCL Builder UI, worker thread, packaging and self-check, and command-line build entry.
- `source/lcl/ZInstaller2.LCL.Theme.pas` — four LCL themes, palette/font/radius/motif definitions, gradient and rounded-panel helpers.
- `source/lcl/ZInstaller2.LCL.Widgets.pas` — custom-painted LCL widgets: panels, buttons, progress bar, badge, gradient header, step list, and checkbox.
- `source/lcl/Installer.LCL.Main.pas` — LCL installer UI, background install thread, theme switching, silent/smoke/auto-install options.
- `source/lcl/BuildTool.LCL.Main.pas` — LCL Builder UI, background packaging thread, four-theme switch, and command-line build entry.
- `source/lcl/zInstaller2LCL.lpr`, `source/lcl/zInstaller2LCLBuildTool.lpr` — LCL program entries that set UTF-8 code pages for Chinese paths.
- `tests/zInstaller2SelfTest.dpr` — 24-check Delphi end-to-end self-test.
- `tests/zInstaller2FpcSelfTest.lpr` — 26-check FPC end-to-end self-test (including Chinese file names, wrong password, bad MD5, and uninstall script execution).

## Configuration format

`zInstall2.conf` uses the Z text config format and is generated by `zInstaller2BuildTool`; manual editing is usually unnecessary. Example structure:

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

Keys:

- `Main___.Software` — software name shown by the installer.
- `Main___.Folder` — default install folder name; supports environment-variable expansion and relative paths.
- `Main___.PackageCount` — number of packages.
- `<section>.Directory` — relative package root; `_root` uses `.`.
- `<section>.md5` — package MD5 in hexadecimal.
- `<section>.password` — password for encrypted packages; present only in encrypted mode.

## Verification

All results below are from real runs with Release builds:

- **Windows x64 (Delphi 37 + Lazarus 4.x / FPC 3.2.2)**
  - `pmmake pmmake.pms --build --mode=Release`: `projects=7 dproj=4 lpi=3 failed=0 warnings=0`, `builds=7 buildfailed=0`.
  - Delphi `zInstaller2SelfTest.exe`: 24/24 PASS, covering plain pack/install/tree MD5 comparison, encrypted pack/install/tree comparison, wrong password failure, bad MD5 failure, uninstall script execution and file removal, FMX silent install exit 0, and VCL silent install exit 0.
  - FPC `zInstaller2FpcSelfTest.exe`: 26/26 PASS, covering plain/encrypted packaging and installation, MD5 comparison, Chinese file names, wrong password failure, bad MD5 failure, and `uninstall.bat` execution with file removal.
  - LCL end-to-end run: the LCL Builder CLI packed three packages and exited 0 while copying the LCL / FMX / VCL installers; the LCL installer silently installed and exited 0, with the three installed files matching the source MD5 values; `uninstall.bat` exited 0 and emptied the destination directory; `--ui-smoke` exited 0 for both the LCL installer and LCL Builder.
  - Eight Windows LCL theme screenshots (four installer + four Builder) were captured from freshly rebuilt binaries and visually inspected.
- **Linux x86_64 (Lazarus 4.2 + FPC 3.2.2, GTK2, Xvfb headless desktop)**
  - `lazbuild` compiled `zInstaller2LCL`, `zInstaller2LCLBuildTool`, and `zInstaller2FpcSelfTest`; the FPC self-test reported 26/26 PASS, including the Chinese file name and `uninstall.sh` execution.
  - The LCL Builder CLI packed three packages and exited 0 while copying the Linux LCL installer; the LCL installer silently installed and exited 0, writing `install.log` and `uninstall.sh`; `sh uninstall.sh` exited 0 and emptied the destination directory.
  - `--ui-smoke` exited 0 for both LCL GUI programs; `--auto-build` and `--auto-install` completed packaging/installation through background threads under Xvfb, and the resulting files were checked.
  - Eight Linux LCL theme screenshots (four installer + four Builder) were captured under Xvfb and visually inspected.
- **Limits**: macOS is not verified because no macOS machine or VM was available, so there is no real macOS run or screenshot; the LCL UI is verified on Windows x64 and Linux x86_64 only; FMX / VCL UI remains Windows/Delphi-only and is not built on Linux; no long-running stability test, very-large-package stress test, registry uninstall integration, or shortcuts yet.

## Licensing and legal risk checklist (read before use)

- **GPLv3 distribution duties**: this project is distributed under GPL-3.0-or-later and embeds the GPL-3.0-or-later ZDB2.0 dependency closure. When distributing source or binaries, keep `LICENSE`, `THIRD_PARTY_NOTICES.md`, `LICENSES/`, and the license notices inside `third_party/ZDB2/`, and provide corresponding source under GPLv3. Review GPL compatibility and obligations before closed-source commercial integration; a derivative work cannot be relicensed as closed-source proprietary software.
- **Third-party licenses**: `third_party/ZDB2/dep/` includes JsonDataObjects (MIT), a Blowfish implementation (Apache-2.0), and historical assembly MD5 helper objects (LGPL-3.0-or-later, selected here for GPLv3 compatibility); full texts are in `LICENSES/`. This project does not modify those upstream files.
- **Cryptography and export risk**: AES-level cryptography is used; patent, export-control, and compliance risks are for the user to assess. Encrypted package passwords are stored in `zInstall2.conf` for the installer; security relies on protecting the distribution channel and is not suitable for server-side key management.
- **No warranty and untested scope**: the software is provided “as is”, without express or implied warranty. It was compiled and self-tested only on Windows x64 (Delphi 37, Lazarus / FPC 3.2.2) and Linux x86_64 (Lazarus 4.2 / FPC 3.2.2); macOS, other compilers, and long-running high-load scenarios were not verified.
- **Four-step quick check**: 1) can you accept GPL-3.0-or-later source obligations; 2) can you ship this repository's license and third-party notices; 3) do you accept passwords stored in the offline config and cryptography compliance risk; 4) have you run build and install regression tests in your target environment.
- This checklist is not legal advice and is not a warranty of clean title; consult a qualified lawyer for commercial or compliance questions.

## Dependencies

- **Build dependencies**: Pascal Make (`pmmake.exe`) generates the projects; Delphi 37 (Win64 Release) builds the FMX / VCL UI and Delphi self-test; Lazarus 4.x + FPC 3.2.2 builds the LCL UI and FPC self-test on both Windows and Linux (on Linux, build the `.lpi` projects directly with `lazbuild`).
- **Runtime dependencies**: on Windows x64, the FMX installer uses the FMX runtime, the VCL installer and Builder use the VCL runtime, and the LCL installer and Builder use the LCL runtime, all linked into the executables; on Linux x86_64, the LCL installer and Builder require the system GTK2 runtime libraries.
- **Core library dependency**: [ZDB2.0](https://github.com/PassByYou888/ZDB2.0) (GPL-3.0-or-later), vendored under `third_party/ZDB2/` as a self-contained dependency closure.
- **Related projects**: [zInstaller](https://github.com/PassByYou888/zInstaller) (the 2021 legacy version replaced by this project), [ZDB2.0](https://github.com/PassByYou888/ZDB2.0).
- **Requirements**: Windows x64 (Delphi + Lazarus / FPC) and Linux x86_64 (Lazarus / FPC + GTK2); macOS is not verified.

## Technology systems

By source-file classification:

- Object Data and Storage System (S02)
- Toolchain and Release Tooling System (S20)

## Code statistics

- Original Pascal source files: 16 (`source/` 14 + `tests/` 2)
- Physical lines: 6,989
- Code lines (non-empty, non-comment): 6,290
- Language composition: Object Pascal 100%
- Scope: original `.pas`/`.dpr`/`.lpr` files under `source/` and `tests/` only; `third_party/`, project files, screenshots, and binaries are excluded.

## Hypothetical AI regeneration cost estimate

> Note: this repository was not necessarily generated entirely by AI; much of it may be human-written. The following is only a hypothetical estimate of “what if the entire project were regenerated by AI from scratch”, not an actual cost. Prices use December 2026 API list prices (1 USD ≈ 7.1 CNY), assume daytime work (no off-peak discounts), and conservatively assume more than 3 failed attempts on average (1 success + 3 retries = 4 attempts). Each attempt is estimated at 5x source tokens for input and 2x for output, excluding caching and batch discounts.

- Source size: about 62,700 tokens (sampled at 3.34 characters per token)
- Hypothetical token usage: about 1,255,000 input tokens and 502,000 output tokens
- DeepSeek (deepseek-v4-pro daytime price): about CNY 24.8 (USD 3.49)
- Claude (Claude Sonnet 5.5/5.6): about CNY 53.5 (USD 7.53)
- GPT (GPT-6.2 Sol): about CNY 53.5 (USD 7.53)

## Screenshots

Screenshots are grouped by platform; the LCL installer and LCL Builder have four themes on both Windows and Linux.

### Delphi UI (Windows)

- ZInstaller2 Builder: choose source and output directories, software name, and default install folder; supports encrypted packaging and copying installers to the output directory.

![ZInstaller2 Builder UI](docs/screenshots/zInstaller2_BuildTool.jpg)

- FMX installer: dark header with light cards, config/folder selection, progress, and log display.

![ZInstaller2 FMX installer UI](docs/screenshots/zInstaller2_FMX_Installer.jpg)

- Native VCL installer: same layout and interaction as the FMX installer for distributions preferring native VCL appearance.

![ZInstaller2 VCL installer UI](docs/screenshots/zInstaller2_VCL_Installer.jpg)

### LCL UI: Windows x64

- Lazarus + FPC LCL installer (midnight): deep blue header, cyan primary action, and custom step list.

![LCL installer midnight Windows](docs/screenshots/zInstaller2_LCL_Installer_midnight_windows.jpg)

- LCL installer (aurora): light blue-purple gradient header and white cards.

![LCL installer aurora Windows](docs/screenshots/zInstaller2_LCL_Installer_aurora_windows.jpg)

- LCL installer (ember): warm paper background, wine/amber accents, and small radii.

![LCL installer ember Windows](docs/screenshots/zInstaller2_LCL_Installer_ember_windows.jpg)

- LCL installer (cyber): near-black background, neon green highlights, and sharp panels.

![LCL installer cyber Windows](docs/screenshots/zInstaller2_LCL_Installer_cyber_windows.jpg)

- Lazarus + FPC LCL Builder (midnight): build settings, encryption options, and four-theme switch.

![LCL Builder midnight Windows](docs/screenshots/zInstaller2_LCL_Builder_midnight_windows.jpg)

- LCL Builder (aurora).

![LCL Builder aurora Windows](docs/screenshots/zInstaller2_LCL_Builder_aurora_windows.jpg)

- LCL Builder (ember).

![LCL Builder ember Windows](docs/screenshots/zInstaller2_LCL_Builder_ember_windows.jpg)

- LCL Builder (cyber).

![LCL Builder cyber Windows](docs/screenshots/zInstaller2_LCL_Builder_cyber_windows.jpg)

### LCL UI: Linux x86_64

- Lazarus + FPC LCL installer (midnight, Linux/GTK2).

![LCL installer midnight Linux](docs/screenshots/zInstaller2_LCL_Installer_midnight_linux.jpg)

- LCL installer (aurora, Linux/GTK2).

![LCL installer aurora Linux](docs/screenshots/zInstaller2_LCL_Installer_aurora_linux.jpg)

- LCL installer (ember, Linux/GTK2).

![LCL installer ember Linux](docs/screenshots/zInstaller2_LCL_Installer_ember_linux.jpg)

- LCL installer (cyber, Linux/GTK2).

![LCL installer cyber Linux](docs/screenshots/zInstaller2_LCL_Installer_cyber_linux.jpg)

- LCL Builder (midnight, Linux/GTK2).

![LCL Builder midnight Linux](docs/screenshots/zInstaller2_LCL_Builder_midnight_linux.jpg)

- LCL Builder (aurora, Linux/GTK2).

![LCL Builder aurora Linux](docs/screenshots/zInstaller2_LCL_Builder_aurora_linux.jpg)

- LCL Builder (ember, Linux/GTK2).

![LCL Builder ember Linux](docs/screenshots/zInstaller2_LCL_Builder_ember_linux.jpg)

- LCL Builder (cyber, Linux/GTK2).

![LCL Builder cyber Linux](docs/screenshots/zInstaller2_LCL_Builder_cyber_linux.jpg)

## About the author

**Lao Zhang (QQ: 600585)** — independent developer (PassByYou888), long-time maintainer of the Z open-source family. Projects and feedback: <https://github.com/PassByYou888>.
