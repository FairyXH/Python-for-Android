<div align="center">
<h1>ZhangPython · CPython 3.13.5 for Android</h1>
<p>A Magisk / KernelSU runtime module built from CPython's official Android cross-build: a complete Python 3.13.5 mounted into /system/bin.</p>
<img src="https://img.shields.io/badge/type-Magisk%20module-00AF9C" alt="Magisk"><img src="https://img.shields.io/badge/CPython-3.13.5-3776AB" alt="CPython"><img src="https://img.shields.io/badge/ABI-arm64--v8a%20only-blueviolet" alt="ABI"><img src="https://img.shields.io/badge/root-Magisk%20%7C%20KernelSU%20%7C%20APatch-red" alt="root"><img src="https://img.shields.io/badge/license-PSF-blue" alt="License">
</div>

<p align="center">
🇨🇳 <a href="./README.md">简体中文</a> | 🇺🇸 <a href="./README.en.md">English</a>
</p>

## Table of Contents

- [Introduction](#introduction)
- [Features](#features)
- [Requirements](#requirements)
- [Installation](#installation)
- [Quick Start](#quick-start)
- [Usage](#usage)
- [How It Works](#how-it-works)
- [API Reference](#api-reference)
- [Configuration](#configuration)
- [Project Structure](#project-structure)
- [FAQ](#faq)
- [Contributing](#contributing)
- [License](#license)

## Introduction

ZhangPython is a **Magisk / KernelSU module** that mounts CPython 3.13.5's official Android cross-build (`aarch64-linux-android`) read-only into the system and exposes `python`, `python3`, `pip`, and `pip3` under `/system/bin`.

This repository is **not an application project**. It ships a module skeleton plus a prebuilt runtime:

- `Python.zip` — 87 MB (stored, uncompressed), 9223 entries, ~249 MB extracted;
- `system/bin/*` — four very thin shell wrappers;
- `service.sh` — extracts `Python.zip` into `/data/Python` at boot and fixes permissions.

The cross-compilation of CPython itself is documented under [Usage](#usage), because this repo hosts the **artifact**, not the CPython sources.

## Features

| Capability | Notes |
|---|---|
| Official build chain | Built with CPython's bundled `Android/android.py`, no third-party port |
| Complete stdlib | Includes `ssl`, `sqlite3`, `bz2`, `zoneinfo`; 81 `.so` files in total |
| Bundled pip | Installs pure-Python packages from PyPI |
| System commands | `/system/bin/{python,python3,pip,pip3}` |
| Non-invasive | Runtime lives in `/data/Python`; only wrappers are mounted into `/system` |
| Dual framework | Ships both Magisk `customize.sh` and KernelSU/APatch `install.sh` |
| Single ABI | `aarch64-linux-android` (arm64-v8a) only |

## Requirements

| Item | Value |
|---|---|
| Module ID | `PythonforAndroid` |
| Module version | `v3.13.5` (`versionCode=313`) |
| Python version | 3.13.5 |
| Target triple | `aarch64-linux-android` |
| Device ABI | **arm64-v8a only** |
| ELF type | `ELF 64-bit LSB pie executable`, `e_machine=0xB7` (AArch64), interpreter `/system/bin/linker64` |
| Root solution | Magisk (`update-binary` is the Magisk 20.3+ template) / KernelSU / APatch |
| Build host | Debian 11/12, x86_64 |
| Build deps | Git, Make, JDK 17+, Android SDK, Android NDK |

> [!WARNING]
> There is **no** 32-bit or x86_64 payload. On `armeabi-v7a`, `x86`, or `x86_64` devices the wrappers fail because `linker64` or the instruction set is unavailable.

## Installation

<details>
<summary>Expand: module installation</summary>

1. Download the module zip (contains `module.prop`, `META-INF/`, `system/`, `Python.zip`).
2. Install it via **Magisk** → Modules → Install from storage, or **KernelSU / APatch** → Modules → Install.
3. Reboot.
4. On first boot `service.sh` extracts `Python.zip` to `/data/Python` (~249 MB; tens of seconds depending on storage).
5. Verify:

```bash
su -c 'python --version'
su -c 'pip --version'
```

</details>

> [!WARNING]
> `python` may be briefly unavailable during the first-boot extraction. If `service.sh` has not finished, `/data/Python` is absent and the wrapper fails with `No such file or directory`.

## Quick Start

```bash
# Version
python --version          # Python 3.13.5

# Run a script
python3 /sdcard/test.py

# Install dependencies
pip install requests

# Isolated environment
python -m venv /data/venvs/demo
```

## Usage

### 1. Build environment

Debian 11 / 12 on x86_64:

```bash
apt update
apt install git curl make build-essential openjdk-17-jdk xz-utils zip unzip
```

Plus Android SDK and NDK.

### 2. Fetch CPython sources

```bash
wget https://www.python.org/ftp/python/3.13.5/Python-3.13.5.tar.xz
tar -xf Python-3.13.5.tar.xz
cd Python-3.13.5
```

CPython ships an Android build directory:

```text
Android/
├── android.py
├── android-env.sh
├── README.md
└── testbed/
```

### 3. Configure the SDK and build

```bash
export ANDROID_HOME=/opt/android-sdk
cd Android
./android.py build aarch64-linux-android
```

Output:

```text
cross-build/
└── aarch64-linux-android/
    └── prefix/
        ├── bin/
        ├── include/
        └── lib/
```

Verify:

```bash
file prefix/bin/python3.13
# ELF 64-bit LSB pie executable, ARM aarch64, interpreter /system/bin/linker64
```

### 4. `package` vs `prefix` (important)

CPython also offers:

```bash
./android.py package aarch64-linux-android
# → python-3.13.5-aarch64-linux-android.tar.gz
```

**That official package is not directly usable as a runtime.** This module uses the `cross-build/aarch64-linux-android/prefix` directory:

```text
cross-build/aarch64-linux-android/prefix
        │  zip -r -0
        ▼
   Python.zip            (payload in this repo)
        │  service.sh extracts at boot
        ▼
   /data/Python
        │  wrappers set PYTHONHOME / LD_LIBRARY_PATH
        ▼
   /system/bin/python
```

### 5. Repacking the payload

```bash
cd cross-build/aarch64-linux-android
# The directory must be named Python so extraction into /data yields /data/Python
cp -a prefix Python
zip -r -0 /path/to/module/Python.zip Python
```

> The bundled `Python.zip` has `Python/` as its top-level directory, and `service.sh` runs `unzip -o "$PYTHON_ZIP" -d /data`. A repack must keep that top-level name.

### 6. pip

```bash
python3 -m ensurepip          # if pip is not initialized yet
python3 -m pip --version
pip install requests
```

Default install location:

```text
/data/Python/lib/python3.13/site-packages
```

### 7. C-extension compatibility

Pure-Python packages work out of the box; packages with C extensions must be cross-compiled for `aarch64-linux-android`:

| Package | Status |
|---|---|
| `requests` / `beautifulsoup4` / `pyyaml` / `rich` / `tqdm` | Works (pure Python or existing wheels) |
| `numpy` / `pandas` / `opencv` / `psutil` | Must be cross-compiled |

Root cause: PyPI's `manylinux_aarch64` wheels link glibc, while Android uses bionic — the ABIs are incompatible.

## How It Works

### Component map (experimental diagram)

```mermaid
graph TD
    A[Magisk / KernelSU] -->|mount system/| B["/system/bin wrapper"]
    A -->|late_start service| C[service.sh]
    C -->|unzip on first boot| D["/data/Python"]
    B -->|exec with PYTHONHOME| D
    D --> E[python3.13 + stdlib + site-packages]
    F[Python.zip] -->|payload| C
```

### Mount model

```text
Magisk / KernelSU boot
   ▼
mount module system/ over /system (overlay)
   └─ /system/bin/python  →  wrapper script
   ▼
post-fs-data stage (post-fs-data.sh is a stub)
   ▼
late_start service stage (service.sh)
   ├─ chmod -R 7777 $MODDIR
   ├─ wait for /data
   ├─ if /data/Python missing → unzip Python.zip -d /data
   └─ chmod -R 755 /data/Python
```

### Wrapper call chain

All four entry points are identical except for the `exec` target:

```bash
#!/system/bin/sh
PREFIX=/data/Python
export PYTHONHOME=$PREFIX
export LD_LIBRARY_PATH=$PREFIX/lib:$LD_LIBRARY_PATH
exec $PREFIX/bin/python3.13 "$@"
```

| Entry | Effective command |
|---|---|
| `/system/bin/python` | `python3.13 "$@"` |
| `/system/bin/python3` | `python3.13 "$@"` |
| `/system/bin/pip` | `python3.13 -m pip "$@"` |
| `/system/bin/pip3` | `python3.13 -m pip "$@"` |

`PYTHONHOME` points to `/data/Python` so the interpreter finds the stdlib under `lib/python3.13`; `LD_LIBRARY_PATH` points to `lib/` for `libpython3.13.so` and the OpenSSL/SQLite dependencies.

### Permission model

- The module installs as root and `service.sh` runs as root.
- The runtime directory is `chmod -R 755`, so **all users** can execute the interpreter and read the stdlib.
- `site-packages` lives under `/data/Python`; ordinary apps cannot write it, so installs need root (`su -c 'pip install ...'`).
- The module injects no sepolicy rules (`sepolicy.rule` is comment-only) and sets no `system.prop`.

### Payload facts (from the `Python.zip` listing)

| Metric | Value |
|---|---|
| Archive size | 87,243,191 bytes (~83 MiB) |
| Compression | stored (none) |
| Files | 9223 |
| Extracted size | 261,234,944 bytes (~249 MiB) |
| Shared libraries | 81 `.so` files |
| Key libraries | `libpython3.13.so` (24.5 MiB), `libcrypto_python.so`, `libssl_python.so`, `libsqlite3_python.so` |

> OpenSSL / SQLite libraries are renamed to `*_python.so` in the payload (e.g. `libcrypto_python.so`), while `libcrypto.so` itself is a 0-byte placeholder. This avoids collisions with system libraries — **do not** replace `libcrypto.so` with a real file.

## API Reference

This module exposes no programming API. Its interface is four command-line entry points:

| Command | Equivalent to | Notes |
|---|---|---|
| `python [args]` | `/data/Python/bin/python3.13 [args]` | Generic interpreter |
| `python3 [args]` | same | same |
| `pip [args]` | `python3.13 -m pip [args]` | Package manager |
| `pip3 [args]` | same | same |

Environment contract:

| Variable | Value | Purpose |
|---|---|---|
| `PYTHONHOME` | `/data/Python` | Stdlib and `site-packages` root |
| `LD_LIBRARY_PATH` | `/data/Python/lib:$LD_LIBRARY_PATH` | Dynamic library search path |

## Configuration

### `module.prop`

```properties
id=PythonforAndroid
name=Python 3.13.5
version=v3.13.5
versionCode=313
author=<author>
description=Mounts a Python interpreter into the system (version: 3.13.5)
```

### Install scripts

| File | Framework | Purpose |
|---|---|---|
| `customize.sh` | Magisk | Only sets `SKIPUNZIP=0`, letting Magisk unpack the module and mount `system/` |
| `install.sh` | KernelSU / APatch | Unpacks the module (excluding `META-INF`), validates `Python.zip`, sets recursive permissions |
| `post-fs-data.sh` | generic | Reserved, currently no logic |
| `service.sh` | generic | Extracts the runtime at boot, fixes permissions |
| `uninstall.sh` | generic | Reserved; `/data/Python` is **not** removed |
| `sepolicy.rule` | generic | Reserved, no rules |
| `system.prop` | generic | Reserved, no properties |

> [!WARNING]
> Uninstalling the module does not clean `/data/Python`. Remove it manually with `rm -rf /data/Python` if you want a full cleanup.

## Project Structure

```text
Python_for_Android-3.13.5/
├── module.prop                 # module metadata
├── customize.sh                # Magisk install hook (SKIPUNZIP=0)
├── install.sh                  # KernelSU / APatch install hook
├── post-fs-data.sh             # reserved
├── service.sh                  # boot-time extraction + permissions
├── uninstall.sh                # reserved (does not clean /data/Python)
├── sepolicy.rule               # reserved
├── system.prop                 # reserved
├── Python.zip                  # 87 MB runtime payload (top-level Python/)
├── system/bin/
│   ├── python                  # wrapper → python3.13
│   ├── python3                 # wrapper → python3.13
│   ├── pip                     # wrapper → python3.13 -m pip
│   └── pip3                    # wrapper → python3.13 -m pip
└── META-INF/com/google/android/
    ├── update-binary           # Magisk installer template
    └── updater-script          # "#MAGISK"
```

## FAQ

**Q: `python: not found`.**
`/system/bin` only holds wrappers; the real interpreter lives in `/data/Python`. If `service.sh` has not completed or `Python.zip` is missing, `/data/Python` does not exist and the wrapper's `exec` fails. Reboot once and check whether `/data/Python/bin/python3.13` exists.

**Q: `CANNOT LINK EXECUTABLE ... library "libpython3.13.so" not found`.**
The wrapper did not take effect (for example it was overwritten). Run manually:

```bash
export PYTHONHOME=/data/Python
export LD_LIBRARY_PATH=/data/Python/lib:$LD_LIBRARY_PATH
/data/Python/bin/python3.13 -V
```

**Q: Interactive mode warns `can't use pyrepl: No module named 'msvcrt'`.**
`msvcrt` is Windows-only and is necessarily absent on Android. The warning does not affect script execution; for a clean prompt use `python -i script.py` or `python -c`.

**Q: `pip install numpy` fails.**
Expected. PyPI's manylinux wheels target glibc while Android uses bionic. Packages with C extensions must be cross-compiled with the NDK — see "C-extension compatibility".

**Q: Can I use it alongside Termux?**
Not recommended. The module pins `PYTHONHOME=/data/Python`, which is unaware of Termux's `$PREFIX`; mixing them corrupts `sys.path`.

**Q: 32-bit devices?**
Unsupported. Only `aarch64-linux-android` artifacts are present.

## Contributing

- When repacking `Python.zip`, keep the top-level directory `Python/`, provide at least the original file count, and include `libpython3.13.so`.
- When editing wrappers, preserve the `PYTHONHOME` / `LD_LIBRARY_PATH` semantics or `pip`'s `site-packages` resolution will break.
- Report upstream CPython issues to python/cpython; this repo only covers the Android integration layer.

## License

CPython itself is under the **Python Software Foundation License**. The module scripts (`customize.sh`, `install.sh`, `service.sh`, etc.) and wrappers are integration-layer code distributed under the same license.
