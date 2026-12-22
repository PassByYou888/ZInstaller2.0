# ZInstaller2.0

> **Development philosophy: human-centered, accelerated by AI.** All projects by Lao Zhang follow this principle: without AI, a human can still take over and continue the work. AI is an accelerator, not a prerequisite.

ZInstaller2.0 is a modern large-scale installer toolkit rebuilt on the **ZDB2.0** block-storage engine. It splits a software directory into one ZDB2 package per top-level subdirectory, writes `zInstall2.conf`, and uses an FMX or VCL installer to unpack the packages into the destination directory. It is designed for distributing software trees with many files, very large directories, and offline encrypted packages.

This repository is a complete 2026 rewrite. The old 2021 implementation was removed; the layout, package format, installation core, build tool, FMX installer, and VCL installer were redesigned around the modern ZDB2 API and the Pascal Make build workflow.

## Highlights

- **Modern ZDB2 packages**: directories are encoded into `.OX2` packages with `ZDB2_File_Encoder`, using ZDB2 block storage and streaming extraction to keep installer memory usage low.
- **Large-tree partitioning**: the build tool creates one package per top-level subdirectory, and puts loose root files into a `_root` package. Every package has its own `md5` and counts toward `PackageCount`, which keeps very large trees easy to verify and unpack.
- **Plain and encrypted modes**: plain packages use `.OX2`; encrypted packages use `.POX2` with AES-level encryption and a `password` field in the matching config section.
- **Password and MD5 pre-checks**: before installing, every package is checked by MD5 and encrypted packages are pre-checked with `CheckFile`. Failures stop installation immediately with a clear error instead of reporting a false success.
- **Two native installers**: Delphi FMX and Delphi VCL installers share a dark header plus light card layout, showing the config path, install directory, progress bar, and installation log.
- **Visual build tool**: a VCL Builder selects source and output directories, software name, default install folder, encryption mode, and password; it can copy the FMX/VCL installers into the output directory after packaging.
- **Silent install and automated verification**: installers support `--silent --config <conf> --dest <dir>`, the Builder supports `--build --source <dir>`, and the self-test covers plain/encrypted packaging, installation, MD5 comparison, wrong password, bad MD5, uninstall script, and silent installation.
- **Complete uninstall script**: installation writes a UTF-8 no-BOM `uninstall.bat` that removes installed files, prunes empty directories, and deletes itself.
- **Pascal Make project**: `pmmake.pms` generates and builds all four Delphi Win64 projects in one command.

## Repository layout

- `source/` — core unit, packager unit, FMX installer, VCL installer, and VCL Builder sources
- `tests/` — console self-test for the packaging and installation loop
- `third_party/ZDB2/` — unmodified upstream ZDB2.0 dependency closure (`src/`, `dep/`, license and platform notes)
- `docs/screenshots/` — real UI screenshots of the Builder, FMX installer, and VCL installer
- `LICENSES/` — full text of third-party licenses
- `pmmake.pms` — Pascal Make project and build script
- `LICENSE`, `THIRD_PARTY_NOTICES.md` — root license and third-party notices

## Workflow

```mermaid
flowchart LR
  A[Software directory] --> B[zInstaller2BuildTool]
  B --> C[ZDB2 packages .OX2 or .POX2]
  B --> D[zInstall2.conf]
  C --> E[zInstaller2FMX or zInstaller2VCL]
  D --> E
  E --> F[Destination directory]
  E --> G[install.log and uninstall.bat]
```

## Quick start

### 1. Requirements and build

- Verified toolchain: Windows x64, Delphi 37 (Win64 Release), and Pascal Make (`pmmake.exe`).
- The core, packager, Builder, self-test, FMX installer, and VCL installer compile with Delphi. The VCL/FMX UI depends on Delphi's VCL/FMX runtime and is not built with FPC.
- Make sure `pmmake.exe` is on `PATH`, or call it by its full path.

```powershell
pmmake pmmake.pms --dry-run
pmmake pmmake.pms --build --mode=Release
```

Build outputs are written to `bin/`:

- `bin/zInstaller2FMX.exe` — FMX installer
- `bin/zInstaller2VCL.exe` — native VCL installer
- `bin/zInstaller2BuildTool.exe` — VCL Builder
- `bin/zInstaller2SelfTest.exe` — self-test executable

### 2. Package a directory

Use the `zInstaller2BuildTool.exe` GUI, or call the command line directly:

```powershell
zInstaller2BuildTool.exe --build --source <source-dir> --output <dist-dir> --software "<name>" --folder "<default-install-dir>" [--encrypt --password <password>] [--log <log-file>]
```

Packaging rules:

- Each top-level subdirectory becomes one package whose section name is the subdirectory name; `Directory` stores its relative root inside the package.
- Loose files directly under the source root are packed into `_root` with `Directory` set to `.`.
- `zInstall2.conf`, `install.log`, installer executables, and existing `.OX2`/`.POX2` files are skipped automatically.
- `zInstall2.conf` contains a `Main___` section with `Software`, `Folder`, and `PackageCount`; each package section contains `Directory`, `md5`, and, in encrypted mode, `password`.
- Default runtime parameters: 2 worker threads, 1 MiB chunk size, 64-byte encoding block size. Every package gets an MD5 recorded in the config after packaging.

### 3. Install

GUI installation:

- Start `zInstaller2FMX.exe` or `zInstaller2VCL.exe`.
- If `zInstall2.conf` is next to the installer it is loaded at startup; otherwise click Browse to choose a config and a destination directory.
- Click Start Install. The progress bar and log show verification, unpacking, and writing. Closing is disabled while installation is running.
- On success, `install.log` and `uninstall.bat` are written to the destination directory.

Silent installation:

```powershell
zInstaller2FMX.exe --silent --config <zInstall2.conf> --dest <install-dir> --log <install.log>
zInstaller2VCL.exe --silent --config <zInstall2.conf> --dest <install-dir> --log <install.log>
```

Exit codes:

- `0`: installation succeeded.
- `1`: installation failed (MD5 mismatch, wrong password, unpack error, and so on); the log records `RESULT: FAIL` and `ERROR:`.
- `2`: missing `--config`.

The UI smoke switch `--ui-smoke` closes the window automatically after about 500 ms for desktop automation checks.

### 4. Uninstall

Run `uninstall.bat` in the destination directory. It deletes files written by the installation, removes empty directories, and finally deletes itself. If you need an entry in Windows Apps & Features, add registry metadata from an upper-level installer or script.

## Code map

- `source/ZInstaller2.Core.pas` — config parsing, environment expansion, relative path resolution, MD5, encrypted package pre-check, install engine, logging, uninstall script generation, and silent command-line entry.
- `source/ZInstaller2.Packager.pas` — top-level package partitioning, `_root` package, ZDB2 encoding, MD5, and `zInstall2.conf` output.
- `source/Installer.FMX.Main.pas` — FMX installer UI, config/folder selection, progress/log handling, and install state control.
- `source/Installer.VCL.Main.pas` — native VCL installer UI.
- `source/BuildTool.VCL.Main.pas` — Builder UI, worker thread, packaging and self-check, and command-line build entry.
- `tests/zInstaller2SelfTest.dpr` — 24-check end-to-end self-test.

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

All results below were measured on Windows x64 with Delphi 37 Win64 Release:

- `pmmake pmmake.pms --build --mode=Release`: `projects=4 dproj=4 lpi=0 failed=0 warnings=0`, `builds=4 buildfailed=0`.
- `zInstaller2SelfTest.exe`: 24/24 PASS, covering plain pack/install/tree MD5 comparison, encrypted pack/install/tree comparison, wrong password failure, bad MD5 failure, uninstall script execution and file removal, FMX silent install exit 0, and VCL silent install exit 0.
- `--ui-smoke` for all three GUI programs: FMX installer, VCL installer, and Builder all start and exit with code 0; the three UI screenshots were generated and inspected.
- Limits: no long-running stability test, no pressure test with very large real-world packages, no non-Windows validation, and no registry uninstall entry or shortcuts yet.

## Licensing and legal risk checklist (read before use)

- **GPLv3 distribution duties**: this project is distributed under GPL-3.0-or-later and embeds the GPL-3.0-or-later ZDB2.0 dependency closure. When distributing source or binaries, keep `LICENSE`, `THIRD_PARTY_NOTICES.md`, `LICENSES/`, and the license notices inside `third_party/ZDB2/`, and provide corresponding source under GPLv3. Review GPL compatibility and obligations before closed-source commercial integration; a derivative work cannot be relicensed as closed-source proprietary software.
- **Third-party licenses**: `third_party/ZDB2/dep/` includes JsonDataObjects (MIT), a Blowfish implementation (Apache-2.0), and historical assembly MD5 helper objects (LGPL-3.0-or-later, selected here for GPLv3 compatibility); full texts are in `LICENSES/`. This project does not modify those upstream files.
- **Cryptography and export risk**: AES-level cryptography is used; patent, export-control, and compliance risks are for the user to assess. Encrypted package passwords are stored in `zInstall2.conf` for the installer; security relies on protecting the distribution channel and is not suitable for server-side key management.
- **No warranty and untested scope**: the software is provided “as is”, without express or implied warranty. It was compiled and self-tested only on Windows x64 with Delphi 37; other platforms, other compilers, and long-running high-load scenarios were not verified.
- **Four-step quick check**: 1) can you accept GPL-3.0-or-later source obligations; 2) can you ship this repository's license and third-party notices; 3) do you accept passwords stored in the offline config and cryptography compliance risk; 4) have you run build and install regression tests in your target environment.
- This checklist is not legal advice and is not a warranty of clean title; consult a qualified lawyer for commercial or compliance questions.

## Dependencies

- **Build dependencies**: Pascal Make (`pmmake.exe`) and Delphi 37 (Win64 Release) for project generation and compilation; UI programs use standard Delphi VCL/FMX components.
- **Runtime dependencies**: Windows x64; the FMX installer uses the FMX runtime, while the VCL installer and Builder use the VCL runtime; all are linked into the executables, with no external DLL dependency.
- **Core library dependency**: [ZDB2.0](https://github.com/PassByYou888/ZDB2.0) (GPL-3.0-or-later), vendored under `third_party/ZDB2/` as a self-contained dependency closure.
- **Related projects**: [zInstaller](https://github.com/PassByYou888/zInstaller) (the 2021 legacy version replaced by this project), [ZDB2.0](https://github.com/PassByYou888/ZDB2.0).
- **Requirements**: Windows x64; other platforms are unverified.

## Technology systems

By source-file classification:

- Object Data and Storage System (S02)
- Toolchain and Release Tooling System (S20)

## Code statistics

- Original Pascal source files: 9 (`source/` 8 + `tests/` 1)
- Physical lines: 2,876
- Code lines (non-empty, non-comment): 2,586
- Language composition: Object Pascal 100%
- Scope: original `.pas`/`.dpr` files under `source/` and `tests/` only; `third_party/`, project files, screenshots, and binaries are excluded.

## Hypothetical AI regeneration cost estimate

> Note: this repository was not necessarily generated entirely by AI; much of it may be human-written. The following is only a hypothetical estimate of “what if the entire project were regenerated by AI from scratch”, not an actual cost. Prices use December 2026 API list prices (1 USD ≈ 7.1 CNY), assume daytime work (no off-peak discounts), and conservatively assume more than 3 failed attempts on average (1 success + 3 retries = 4 attempts). Each attempt is estimated at 5x source tokens for input and 2x for output, excluding caching and batch discounts.

- Source size: about 25,800 tokens (sampled at 3.34 characters per token)
- Hypothetical token usage: about 516,000 input tokens and 206,400 output tokens
- DeepSeek (deepseek-v4-pro daytime price): about CNY 10.2 (USD 1.44)
- Claude (Claude Sonnet 5.5/5.6): about CNY 22.0 (USD 3.10)
- GPT (GPT-6.2 Sol): about CNY 22.0 (USD 3.10)

## Screenshots

- ZInstaller2 Builder: choose source and output directories, software name, and default install folder; supports encrypted packaging and copying installers to the output directory.

![ZInstaller2 Builder UI](docs/screenshots/zInstaller2_BuildTool.jpg)

- FMX installer: dark header with light cards, config/folder selection, progress, and log display.

![ZInstaller2 FMX installer UI](docs/screenshots/zInstaller2_FMX_Installer.jpg)

- Native VCL installer: same layout and interaction as the FMX installer for distributions preferring native VCL appearance.

![ZInstaller2 VCL installer UI](docs/screenshots/zInstaller2_VCL_Installer.jpg)

## About the author

**Lao Zhang (QQ: 600585)** — independent developer (PassByYou888), long-time maintainer of the Z open-source family. Projects and feedback: <https://github.com/PassByYou888>.