#!/usr/bin/env bash
# ============================================================================
# 文件：tools/ci/install_godot_linux.sh
# 作用：下载并按仓库内固定的 SHA512 校验 Godot 4.8 标准版与导出模板（Linux x86_64），
#       安装到标准目录，最后向标准输出打印编辑器可执行文件的绝对路径。
# 升级 Godot 版本时必须同步更新下方固定的文件名与 SHA512。
# ============================================================================
set -euo pipefail

GODOT_VERSION="4.8-stable"
TEMPLATES_VERSION="4.8.stable"
BASE_URL="https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}"
EDITOR_ZIP="Godot_v${GODOT_VERSION}_linux.x86_64.zip"
TEMPLATES_TPZ="Godot_v${GODOT_VERSION}_export_templates.tpz"
EDITOR_SHA512="3b56f9fe8f0ea24c9af9ed820d6f7897664aef4aa0fba5fa8cfc2ed6022782bba1a7a1ca69b940e680b0e942b3e154c651db1609c9eb9c96f31f2fad8352193b"
TEMPLATES_SHA512="1a9f118018565249d83751c9278940b08c1c00bf5c02951a55741a122cefed497fe7178832ec3818b3887f7adab03b0e4f07b0526080325292d2a08679f7e307"

workdir="${RUNNER_TEMP:-/tmp}/godot-${GODOT_VERSION}"
mkdir -p "$workdir"
cd "$workdir"

curl -fsSL --retry 3 -o "$EDITOR_ZIP" "${BASE_URL}/${EDITOR_ZIP}"
curl -fsSL --retry 3 -o "$TEMPLATES_TPZ" "${BASE_URL}/${TEMPLATES_TPZ}"

printf '%s  %s\n' "$EDITOR_SHA512" "$EDITOR_ZIP" | sha512sum -c - >/dev/null
printf '%s  %s\n' "$TEMPLATES_SHA512" "$TEMPLATES_TPZ" | sha512sum -c - >/dev/null

rm -rf editor templates
unzip -q "$EDITOR_ZIP" -d editor
BIN=$(find editor -maxdepth 2 -type f -name 'Godot_v*_linux.x86_64' | head -n 1)
if [ -z "$BIN" ]; then
    echo "未找到 Godot 编辑器可执行文件" >&2
    exit 1
fi
chmod +x "$BIN"

unzip -q "$TEMPLATES_TPZ" -d templates
dest="$HOME/.local/share/godot/export_templates/${TEMPLATES_VERSION}"
mkdir -p "$dest"
cp -a templates/templates/. "$dest/"

echo "${workdir}/${BIN}"
