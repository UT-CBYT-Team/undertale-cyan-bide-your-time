#!/usr/bin/env bash
# ============================================================================
# 文件：tools/ci/install_godot_macos.sh
# 作用：下载并按仓库内固定的 SHA512 校验 Godot 4.8 标准版与导出模板（macOS，按当前 CPU 架构选择镜像），
#       安装到标准目录，最后向标准输出打印编辑器可执行文件的绝对路径。
# 升级 Godot 版本时必须同步更新下方固定的文件名与 SHA512。
# ============================================================================
set -euo pipefail

GODOT_VERSION="4.8-stable"
TEMPLATES_VERSION="4.8.stable"
BASE_URL="https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}"
TEMPLATES_TPZ="Godot_v${GODOT_VERSION}_export_templates.tpz"
TEMPLATES_SHA512="1a9f118018565249d83751c9278940b08c1c00bf5c02951a55741a122cefed497fe7178832ec3818b3887f7adab03b0e4f07b0526080325292d2a08679f7e307"

case "$(uname -m)" in
    arm64)
        EDITOR_ZIP="Godot_v${GODOT_VERSION}_macos.arm64.zip"
        EDITOR_SHA512="3df1db4f3b3ecfaf9d759166e3129881a3cf88e3c2ad9190cbd6d7831c42826aa13aa468e71d83c27368c6fabd0f5689b6902ce3ce350e60a04ac081ae8991b5"
        ;;
    x86_64)
        EDITOR_ZIP="Godot_v${GODOT_VERSION}_macos.x86_64.zip"
        EDITOR_SHA512="17bfb243272f764d2b29e3748f102ea9a4115b8f2dd40d88b951415b996d158b70dd79f9df3236bab06084ae06123e5374b098a4f84e6b070904f17c9e9eb5f8"
        ;;
    *)
        echo "不支持的 macOS 架构：$(uname -m)" >&2
        exit 1
        ;;
esac

workdir="${RUNNER_TEMP:-/tmp}/godot-${GODOT_VERSION}"
mkdir -p "$workdir"
cd "$workdir"

curl -fsSL --retry 3 -o "$EDITOR_ZIP" "${BASE_URL}/${EDITOR_ZIP}"
curl -fsSL --retry 3 -o "$TEMPLATES_TPZ" "${BASE_URL}/${TEMPLATES_TPZ}"

printf '%s  %s\n' "$EDITOR_SHA512" "$EDITOR_ZIP" | shasum -a 512 -c - >/dev/null
printf '%s  %s\n' "$TEMPLATES_SHA512" "$TEMPLATES_TPZ" | shasum -a 512 -c - >/dev/null

rm -rf editor templates
unzip -q "$EDITOR_ZIP" -d editor
APP=$(find editor -maxdepth 2 -type d -name 'Godot.app' | head -n 1)
if [ -z "$APP" ] || [ ! -x "$APP/Contents/MacOS/Godot" ]; then
    echo "未找到 Godot.app 编辑器" >&2
    exit 1
fi
chmod +x "$APP/Contents/MacOS/Godot"

unzip -q "$TEMPLATES_TPZ" -d templates
dest="$HOME/Library/Application Support/Godot/export_templates/${TEMPLATES_VERSION}"
mkdir -p "$dest"
cp -a templates/templates/. "$dest/"

echo "${workdir}/${APP}/Contents/MacOS/Godot"
