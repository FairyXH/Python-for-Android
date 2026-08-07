#!/system/bin/sh

MODDIR=${0%/*}

chmod -R 7777 "${MODDIR}"

PYTHON_DIR="/data/Python"
PYTHON_ZIP="$MODDIR/Python.zip"

# 等待 data 分区挂载
while [ ! -d /data ]; do
    sleep 1
done

# 不存在则解压
if [ ! -d "$PYTHON_DIR" ]; then
    echo "[ZhangPython] Python directory missing, extracting..."

    if [ -f "$PYTHON_ZIP" ]; then
        mkdir -p /data

        unzip -o "$PYTHON_ZIP" -d /data

        echo "[ZhangPython] Extract finished"
    else
        echo "[ZhangPython] Python.zip not found"
        exit 1
    fi
fi


# 设置权限
if [ -d "$PYTHON_DIR" ]; then
    chmod -R 755 "$PYTHON_DIR"
    echo "[ZhangPython] Permission fixed"
fi


exit 0