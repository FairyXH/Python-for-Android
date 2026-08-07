# ZhangPython

一个基于官方 CPython Android 构建的 Magisk / KernelSU Python 运行环境模块。

本模块提供完整的 CPython 3.x 运行时，使 Android Root 环境拥有类似 Linux / Windows 的 Python 使用体验。

安装后可以直接：

```bash
python --version
python3 script.py

pip install requests
pip3 install xxx
```

无需依赖 Termux 或其他第三方 Python 环境。

## 特性

- 基于 CPython 官方 Android 支持构建
- ARM64 Android 原生支持
- 完整 Python 标准库
- 内置 pip
- 支持 PyPI 安装纯 Python 包
- 提供系统级 python / python3 / pip / pip3 命令
- 支持 Magisk 和 KernelSU
- 独立运行时，不污染系统分区

## 一、构建环境

推荐：

- Debian 11 / Debian 12
- x86_64

需要：

- Git
- Make
- Java 17+
- Android SDK
- Android NDK

安装：

```bash
apt update
apt install git curl make build-essential openjdk-17-jdk xz-utils zip unzip
```

## 二、获取 CPython 源码

示例：

```bash
wget https://www.python.org/ftp/python/3.13.5/Python-3.13.5.tar.xz
tar -xf Python-3.13.5.tar.xz
cd Python-3.13.5
```

## 三、Android 构建工具

CPython 官方提供 Android 构建目录：

```
Android/
├── android.py
├── android-env.sh
├── README.md
└── testbed/
```

## 四、配置 Android SDK

设置：

```bash
export ANDROID_HOME=/opt/android-sdk
```

查看帮助：

```bash
./Android/android.py --help
```

## 五、构建 Android ARM64 Python

目标：

```
aarch64-linux-android
```

执行：

```bash
cd Android
./android.py build aarch64-linux-android
```

生成：

```
cross-build/
└── aarch64-linux-android/
    └── prefix/
        ├── bin
        ├── include
        └── lib
```

检查：

```bash
file prefix/bin/python3.13
```

应显示：

```
ELF 64-bit LSB pie executable
ARM aarch64
interpreter /system/bin/linker64
```

## 六、生成发布包

CPython 官方提供：

```bash
./android.py package aarch64-linux-android
```

可以生成：

```
python-3.13.5-aarch64-linux-android.tar.gz
```

该包主要用于 CPython Android 构建产物分发、测试和二次集成。

需要注意：

**该发布包并不是直接作为 Magisk/KernelSU Python Runtime 使用的最终目录。**

实际部署 Android 命令行 Python 时，应使用构建过程中生成的：

```
cross-build/
└── aarch64-linux-android/
    └── prefix/
```

目录。

该目录包含真正的运行环境：

```
prefix/

├── bin/
│   └── python3.13        # Android ARM64 ELF 可执行文件
│
├── lib/
│   └── python3.13/       # Python 标准库
│
└── include/
```

部署时，将 `prefix` 目录复制到 Android：

```
/data/Python
```

然后通过启动脚本设置：

```bash
export PYTHONHOME=/data/Python
export LD_LIBRARY_PATH=/data/Python/lib:$LD_LIBRARY_PATH
```

即可运行。

本模块实际采用：

```
cross-build/aarch64-linux-android/prefix
        |
        v
/data/Python
        |
        v
/system/bin/python
```

的方式集成。

也就是说：

* `package` 生成的是官方发布包
* `prefix` 是实际运行时
* Magisk/KernelSU 模块使用的是 `prefix` 内容
* `/system/bin/python` 等入口通过 wrapper 脚本调用真实 Python


## 七、Android 部署

推荐目录：

```
/data/Python
```

结构：

```
/data/Python/
├── bin/
│   └── python3.13
├── lib/
│   └── python3.13
└── include
```

## 八、pip

初始化：

```bash
python3 -m ensurepip
```

检查：

```bash
python3 -m pip --version
```

安装：

```bash
pip install requests
```

默认安装位置：

```
/data/Python/lib/python3.13/site-packages
```

## 九、系统命令

模块提供：

```
/system/bin/python
/system/bin/python3
/system/bin/pip
/system/bin/pip3
```

实际运行：

```
/system/bin/python
        |
        v
/data/Python/bin/python3.13
```

## 十、兼容性

支持：

- requests
- beautifulsoup4
- pyyaml
- rich
- tqdm

部分 C 扩展需要重新编译：

- numpy
- pandas
- opencv
- psutil

原因：

Android ABI：

```
aarch64-linux-android
```

不同于：

```
manylinux_aarch64
```

## 十一、注意事项

Python 3.13 交互模式可能出现：

```
warning:
can't use pyrepl:
No module named 'msvcrt'
```

这是正常现象，不影响 Python 脚本运行。

## 十二、用途

适用于：

- Magisk 自动化
- KernelSU 脚本
- Root 工具
- Android 自动化
- 网络请求
- 爬虫
- 文件处理
- 系统管理

## 十三、许可证

CPython 遵循 Python Software Foundation License。
