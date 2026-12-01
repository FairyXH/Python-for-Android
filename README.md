<div align="center">
<h1>ZhangPython · CPython 3.13.5 for Android</h1>
<p>基于 CPython 官方 Android 交叉编译产物的 Magisk / KernelSU 运行时模块：把完整的 Python 3.13.5 挂进 /system/bin。</p>
<img src="https://img.shields.io/badge/type-Magisk%20module-00AF9C" alt="Magisk"><img src="https://img.shields.io/badge/CPython-3.13.5-3776AB" alt="CPython"><img src="https://img.shields.io/badge/ABI-arm64--v8a%20only-blueviolet" alt="ABI"><img src="https://img.shields.io/badge/root-Magisk%20%7C%20KernelSU%20%7C%20APatch-red" alt="root"><img src="https://img.shields.io/badge/license-PSF-blue" alt="License">
</div>

<p align="center">
🇨🇳 <a href="./README.md">简体中文</a> | 🇺🇸 <a href="./README.en.md">English</a>
</p>

## 目录

- [简介](#简介)
- [特性](#特性)
- [环境要求](#环境要求)
- [安装](#安装)
- [快速开始](#快速开始)
- [使用说明](#使用说明)
- [工作原理](#工作原理)
- [API 参考](#api-参考)
- [配置](#配置)
- [项目结构](#项目结构)
- [常见问题](#常见问题)
- [贡献](#贡献)
- [许可证](#许可证)

## 简介

ZhangPython 是一个 **Magisk / KernelSU 模块**，把 CPython 3.13.5 的 Android 交叉编译产物（`aarch64-linux-android`）以只读方式挂载到系统，并在 `/system/bin` 提供 `python`、`python3`、`pip`、`pip3` 四个入口。

仓库本体**不是应用工程**，而是「模块骨架 + 预编译运行时压缩包」：

- `Python.zip` —— 87 MB（store 模式，未压缩）、9223 个文件、解压后约 249 MB 的完整运行时；
- `system/bin/*` —— 四个极薄的 shell wrapper；
- `service.sh` —— 开机把 `Python.zip` 解到 `/data/Python` 并修正权限。

构建流程（交叉编译 CPython 本身）在 [使用说明](#使用说明) 中完整记录，因为本仓库只托管**产物**，不包含 CPython 源码。

## 特性

| 能力 | 说明 |
|---|---|
| 官方构建链 | 使用 CPython 源码树自带的 `Android/android.py` 交叉编译，不依赖第三方移植 |
| 完整标准库 | 含 `ssl`、`sqlite3`、`bz2`、`zoneinfo` 等，共 81 个 `.so` |
| 内置 pip | 支持从 PyPI 安装纯 Python 包 |
| 系统级命令 | `/system/bin/{python,python3,pip,pip3}` |
| 非侵入 | 运行时落在 `/data/Python`，系统分区只挂 wrapper，不修改 `/system` 实体文件 |
| 双框架兼容 | 同时提供 Magisk 的 `customize.sh` 与 KernelSU/APatch 的 `install.sh` |
| 单 ABI | 仅 `aarch64-linux-android`（arm64-v8a） |

## 环境要求

| 项 | 值 |
|---|---|
| 模块 ID | `PythonforAndroid` |
| 模块版本 | `v3.13.5`（`versionCode=313`） |
| Python 版本 | 3.13.5 |
| 目标三元组 | `aarch64-linux-android` |
| 设备 ABI | **arm64-v8a，仅此一个** |
| ELF 类型 | `ELF 64-bit LSB pie executable`，`e_machine=0xB7`(AArch64)，解释器 `/system/bin/linker64` |
| Root 方案 | Magisk（`update-binary` 为 Magisk 20.3+ 模板）/ KernelSU / APatch |
| 构建主机 | Debian 11/12，x86_64 |
| 构建依赖 | Git、Make、JDK 17+、Android SDK、Android NDK |

> [!WARNING]
> 本模块**不包含** 32 位或 x86_64 产物。`armeabi-v7a`、`x86`、`x86_64` 设备安装后 `python` 会因找不到 `linker64` 或指令集不匹配而无法启动。

## 安装

<details>
<summary>展开：模块安装步骤</summary>

1. 下载模块 zip（含 `module.prop`、`META-INF/`、`system/`、`Python.zip`）。
2. 在 **Magisk** → 模块 → 从本地安装；或 **KernelSU / APatch** → 模块 → 安装。
3. 重启设备。
4. 首次开机 `service.sh` 会把 `Python.zip` 解压到 `/data/Python`（约 249 MB，视存储速度需要数十秒）。
5. 验证：

```bash
su -c 'python --version'
su -c 'pip --version'
```

</details>

> [!WARNING]
> 首次开机解压期间 `python` 可能短暂不可用。若 `service.sh` 尚未跑完，`/data/Python` 不存在，wrapper 会直接报 `No such file or directory`。

## 快速开始

```bash
# 版本
python --version          # Python 3.13.5

# 直接跑脚本
python3 /sdcard/test.py

# 安装依赖
pip install requests

# 单文件依赖隔离
python -m venv /data/venvs/demo
```

## 使用说明

### 一、构建环境

推荐 Debian 11 / 12 + x86_64：

```bash
apt update
apt install git curl make build-essential openjdk-17-jdk xz-utils zip unzip
```

需要额外的 Android SDK 与 NDK。

### 二、获取 CPython 源码

```bash
wget https://www.python.org/ftp/python/3.13.5/Python-3.13.5.tar.xz
tar -xf Python-3.13.5.tar.xz
cd Python-3.13.5
```

CPython 自带 Android 构建目录：

```text
Android/
├── android.py
├── android-env.sh
├── README.md
└── testbed/
```

### 三、配置 SDK 并构建

```bash
export ANDROID_HOME=/opt/android-sdk
cd Android
./android.py build aarch64-linux-android
```

产物：

```text
cross-build/
└── aarch64-linux-android/
    └── prefix/
        ├── bin/
        ├── include/
        └── lib/
```

验证：

```bash
file prefix/bin/python3.13
# ELF 64-bit LSB pie executable, ARM aarch64, interpreter /system/bin/linker64
```

### 四、`package` 与 `prefix` 的区别（关键）

CPython 还提供：

```bash
./android.py package aarch64-linux-android
# → python-3.13.5-aarch64-linux-android.tar.gz
```

**这个官方发布包不能直接当运行时用。** 本模块采用的是 `cross-build/aarch64-linux-android/prefix` 目录：

```text
cross-build/aarch64-linux-android/prefix
        │  zip -r -0
        ▼
   Python.zip            （本仓库内的载荷）
        │  service.sh 开机解压
        ▼
   /data/Python
        │  wrapper 设置 PYTHONHOME / LD_LIBRARY_PATH
        ▼
   /system/bin/python
```

### 五、打包成本仓库的载荷

```bash
cd cross-build/aarch64-linux-android
# 目录名必须为 Python，解压到 /data 后才是 /data/Python
cp -a prefix Python
zip -r -0 /path/to/module/Python.zip Python
```

> 仓库内的 `Python.zip` 顶层目录就是 `Python/`，`service.sh` 执行 `unzip -o "$PYTHON_ZIP" -d /data` 后得到 `/data/Python`。自定义重打包时必须保持这一顶层目录名。

### 六、pip

```bash
python3 -m ensurepip          # 若 pip 尚未初始化
python3 -m pip --version
pip install requests
```

默认安装位置：

```text
/data/Python/lib/python3.13/site-packages
```

### 七、C 扩展兼容性

纯 Python 包开箱即用；带 C 扩展的包需要针对 `aarch64-linux-android` 重新编译：

| 包 | 状态 |
|---|---|
| `requests` / `beautifulsoup4` / `pyyaml` / `rich` / `tqdm` | 可用（纯 Python 或已有轮子） |
| `numpy` / `pandas` / `opencv` / `psutil` | 需要自行交叉编译 |

根因：PyPI 上的 `manylinux_aarch64` 轮子链接 glibc，而 Android 使用 bionic，ABI 不兼容。

## 工作原理

### 组件关系（实验性示意图）

```mermaid
graph TD
    A[Magisk / KernelSU] -->|挂载 system/| B["/system/bin wrapper"]
    A -->|late_start service| C[service.sh]
    C -->|unzip 首次开机| D["/data/Python"]
    B -->|exec 设置 PYTHONHOME| D
    D --> E[python3.13 + 标准库 + site-packages]
    F[Python.zip] -->|载荷| C
```

### 挂载模型

```text
Magisk / KernelSU 启动
   ▼
挂载模块 system/ 到 /system（overlay）
   └─ /system/bin/python  →  wrapper 脚本
   ▼
post-fs-data 阶段（post-fs-data.sh 为空壳，预留）
   ▼
late_start service 阶段（service.sh）
   ├─ chmod -R 7777 $MODDIR
   ├─ 等待 /data 就绪
   ├─ 若 /data/Python 不存在 → unzip Python.zip -d /data
   └─ chmod -R 755 /data/Python
```

### wrapper 调用链

四个入口脚本内容一致，仅 `exec` 的目标不同：

```bash
#!/system/bin/sh
PREFIX=/data/Python
export PYTHONHOME=$PREFIX
export LD_LIBRARY_PATH=$PREFIX/lib:$LD_LIBRARY_PATH
exec $PREFIX/bin/python3.13 "$@"
```

| 入口 | 实际命令 |
|---|---|
| `/system/bin/python` | `python3.13 "$@"` |
| `/system/bin/python3` | `python3.13 "$@"` |
| `/system/bin/pip` | `python3.13 -m pip "$@"` |
| `/system/bin/pip3` | `python3.13 -m pip "$@"` |

`PYTHONHOME` 指向 `/data/Python`，让解释器在 `lib/python3.13` 找标准库；`LD_LIBRARY_PATH` 指向 `lib/`，加载 `libpython3.13.so` 及 OpenSSL/SQLite 等依赖。

### 权限模型

- 模块本身以 root 安装，`service.sh` 以 root 运行。
- 运行时目录被 `chmod -R 755`，因此**所有用户**都可执行解释器、读取标准库。
- `site-packages` 位于 `/data/Python` 下，普通应用无写权限；安装包需 root（`su -c 'pip install ...'`）。
- 模块不注入任何 sepolicy 规则（`sepolicy.rule` 仅有注释），也不修改 `system.prop`。

### 载荷事实（来自 `Python.zip` 清单）

| 指标 | 值 |
|---|---|
| 压缩包大小 | 87,243,191 字节（约 83 MiB） |
| 压缩方式 | store（不压缩） |
| 文件数 | 9223 |
| 解压后大小 | 261,234,944 字节（约 249 MiB） |
| 共享库数量 | 81 个 `.so` |
| 关键库 | `libpython3.13.so`（24.5 MiB）、`libcrypto_python.so`、`libssl_python.so`、`libsqlite3_python.so` |

> 注意 OpenSSL / SQLite 等库在载荷中被重命名为 `*_python.so`（如 `libcrypto_python.so`），而同名的 `libcrypto.so` 为 0 字节占位。这是为避免与系统自带库冲突的常见做法，因此**不要**手工把 `libcrypto.so` 替换成真实文件。

## API 参考

本模块不提供编程 API。对外可用的「接口」就是四个命令行入口：

| 命令 | 等价于 | 说明 |
|---|---|---|
| `python [args]` | `/data/Python/bin/python3.13 [args]` | 通用解释器入口 |
| `python3 [args]` | 同上 | 同上 |
| `pip [args]` | `python3.13 -m pip [args]` | 包管理 |
| `pip3 [args]` | 同上 | 同上 |

环境变量契约：

| 变量 | 值 | 作用 |
|---|---|---|
| `PYTHONHOME` | `/data/Python` | 标准库与 `site-packages` 根 |
| `LD_LIBRARY_PATH` | `/data/Python/lib:$LD_LIBRARY_PATH` | 动态库搜索路径 |

## 配置

### `module.prop`

```properties
id=PythonforAndroid
name=Python 3.13.5
version=v3.13.5
versionCode=313
author=<作者>
description=为系统挂载 Python 解释器(版本: 3.13.5)
```

### 安装脚本

| 文件 | 框架 | 作用 |
|---|---|---|
| `customize.sh` | Magisk | 仅设 `SKIPUNZIP=0`，让 Magisk 解压整个模块并挂载 `system/` |
| `install.sh` | KernelSU / APatch | 解压模块（排除 `META-INF`），校验 `Python.zip`，递归设权限 |
| `post-fs-data.sh` | 通用 | 预留，当前无逻辑 |
| `service.sh` | 通用 | 开机解压运行时、修权限 |
| `uninstall.sh` | 通用 | 预留，当前无清理逻辑（`/data/Python` **不会**被自动删除） |
| `sepolicy.rule` | 通用 | 预留，无规则 |
| `system.prop` | 通用 | 预留，无属性 |

> [!WARNING]
> 卸载模块不会清理 `/data/Python`。如需彻底移除，请手动 `rm -rf /data/Python`。

## 项目结构

```text
Python_for_Android-3.13.5/
├── module.prop                 # 模块元数据
├── customize.sh                # Magisk 安装钩子（SKIPUNZIP=0）
├── install.sh                  # KernelSU / APatch 安装钩子
├── post-fs-data.sh             # 预留
├── service.sh                  # 开机解压 + 权限修正
├── uninstall.sh                # 预留（不清理 /data/Python）
├── sepolicy.rule               # 预留
├── system.prop                 # 预留
├── Python.zip                  # 87 MB 运行时载荷（顶层 Python/）
├── system/bin/
│   ├── python                  # wrapper → python3.13
│   ├── python3                 # wrapper → python3.13
│   ├── pip                     # wrapper → python3.13 -m pip
│   └── pip3                    # wrapper → python3.13 -m pip
└── META-INF/com/google/android/
    ├── update-binary           # Magisk 安装器模板
    └── updater-script          # "#MAGISK"
```

## 常见问题

**Q：`python: not found`。**
`/system/bin` 里只有 wrapper，真正解释器在 `/data/Python`。若 `service.sh` 没跑完或 `Python.zip` 缺失，`/data/Python` 不存在，wrapper 的 `exec` 会失败。重启一次，并检查 `/data/Python/bin/python3.13` 是否存在。

**Q：启动报 `CANNOT LINK EXECUTABLE ... library "libpython3.13.so" not found`。**
wrapper 未生效（例如被别的脚本覆盖）。手工执行：

```bash
export PYTHONHOME=/data/Python
export LD_LIBRARY_PATH=/data/Python/lib:$LD_LIBRARY_PATH
/data/Python/bin/python3.13 -V
```

**Q：交互模式提示 `can't use pyrepl: No module named 'msvcrt'`。**
`msvcrt` 是 Windows 专属模块，Android 上必然缺失。该警告不影响脚本执行，可忽略；需要干净交互时用 `python -i script.py` 或 `python -c`。

**Q：`pip install numpy` 失败。**
预期行为。PyPI 的 manylinux 轮子针对 glibc，Android 是 bionic。需要 C 扩展的包必须用 NDK 交叉编译，见上文「C 扩展兼容性」。

**Q：能否装到 Termux 一起用？**
不建议。本模块把 `PYTHONHOME` 固定为 `/data/Python`，与 Termux 的 `$PREFIX` 运行时互不感知；混用会导致 `sys.path` 混乱。

**Q：支持 32 位设备吗？**
不支持。仓库只包含 `aarch64-linux-android` 产物。

## 贡献

- 重新打包 `Python.zip` 时必须保持顶层目录为 `Python/`、文件数与原包一致或更多、并提供 `libpython3.13.so`。
- 修改 wrapper 时保持 `PYTHONHOME` / `LD_LIBRARY_PATH` 语义，否则 `pip` 的 `site-packages` 会错位。
- CPython 上游问题请提到 python/cpython；本仓库只处理 Android 集成层。

## 许可证

CPython 本体遵循 **Python Software Foundation License**。本仓库的模块脚本（`customize.sh`、`install.sh`、`service.sh` 等）与 wrapper 属集成层代码，随 CPython 同许可分发。
