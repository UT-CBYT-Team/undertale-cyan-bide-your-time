#!/usr/bin/env bash
# ============================================================================
# 文件：tools/ci/package_linux.sh
# 作用：将 Linux 导出产物打包为 AppImage、deb 与 rpm。
# 用法：package_linux.sh <version> <binary> <output-dir> [x86_64|arm64|armhf]
# 架构别名：amd64→x86_64、aarch64→arm64、armv7/armv7hl/arm32→armhf；
# 环境变量：GODOT_BIN（用于将 icon.svg 渲染为 PNG，默认 godot）
# ============================================================================
set -euo pipefail

VERSION="${1:?缺少版本号}"
BIN="${2:?缺少 Linux 可执行文件路径}"
OUTDIR="${3:?缺少输出目录}"
TARGET_ARCH="${4:-x86_64}"
GODOT_BIN="${GODOT_BIN:-godot}"
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

APP_ID="cyan-bide-your-time"
MAINTAINER="UT-CBYT-Team <295488275+CyberNova2333@users.noreply.github.com>"
# Debian/Ubuntu 运行时依赖：libc6 覆盖二进制直接 NEEDED 的 libc/libm；其余为 Godot 运行时 dlopen 的桌面图形/音频库。
DEB_DEPENDS="libc6, libx11-6, libxcursor1, libxext6, libxinerama1, libxi6, libxrandr2, libgl1, libegl1, libfontconfig1, libpulse0, libudev1, libwayland-client0, libdecor-0-0, libasound2 | libasound2t64"
SUMMARY="Undertale fan game - Cyan Bide Your Time"
DESCRIPTION="《静待佳机》（Cyan Bide Your Time）是一款基于 Godot 4.8 与 GDScript 的《Undertale》同人游戏。"
APPIMAGETOOL_URL="https://github.com/AppImage/appimagetool/releases/download/1.9.1/appimagetool-x86_64.AppImage"
APPIMAGETOOL_SHA256="ed4ce84f0d9caff66f50bcca6ff6f35aae54ce8135408b3fa33abfc3cb384eb0"
APPIMAGE_RUNTIME_BASE_URL="https://github.com/AppImage/type2-runtime/releases/download/20251108"

case "$TARGET_ARCH" in
    x86_64|amd64)
        TARGET_ARCH="x86_64"; APPIMAGE_ARCH="x86_64"; APPIMAGE_RUNTIME_NAME="runtime-x86_64"
        APPIMAGE_RUNTIME_SHA256="2fca8b443c92510f1483a883f60061ad09b46b978b2631c807cd873a47ec260d"
        DEB_ARCH="amd64"; RPM_ARCH="x86_64" ;;
    arm64|aarch64)
        TARGET_ARCH="arm64"; APPIMAGE_ARCH="aarch64"; APPIMAGE_RUNTIME_NAME="runtime-aarch64"
        APPIMAGE_RUNTIME_SHA256="00cbdfcf917cc6c0ff6d3347d59e0ca1f7f45a6df1a428a0d6d8a78664d87444"
        DEB_ARCH="arm64"; RPM_ARCH="aarch64" ;;
    armhf|armv7|armv7hl|arm32)
        TARGET_ARCH="armhf"; APPIMAGE_ARCH="armhf"; APPIMAGE_RUNTIME_NAME="runtime-armhf"
        APPIMAGE_RUNTIME_SHA256="e9060d37577b8a29914ec12d8740add24e19ff29012fb1fa0f60daf62db0688d"
        DEB_ARCH="armhf"; RPM_ARCH="armv7hl" ;;
    *)
        echo "不支持的 Linux 架构：$TARGET_ARCH（可选 x86_64、arm64、armhf）" >&2
        exit 1 ;;
esac

if ! [[ "$VERSION" =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(-(0|[1-9][0-9]*|[0-9A-Za-z-]*[A-Za-z-][0-9A-Za-z-]*)(\.(0|[1-9][0-9]*|[0-9A-Za-z-]*[A-Za-z-][0-9A-Za-z-]*))*)?(\+[0-9A-Za-z-]+(\.[0-9A-Za-z-]+)*)?$ ]]; then
    echo "非法版本号：$VERSION" >&2
    exit 1
fi
# 将 SemVer 转为 Debian/RPM 兼容的版本号：预发布后缀改用 ~（排序低于正式版），
# 构建元数据保留为 +；标识内的连字符替换为点，避免被 Debian 当作修订号分隔符。
semver_to_native_version() {
    local version="$1"
    local build=""
    if [[ "$version" == *+* ]]; then
        build="${version#*+}"
        version="${version%%+*}"
    fi
    local native="$version"
    if [[ "$version" == *-* ]]; then
        local core="${version%%-*}"
        local pre="${version#*-}"
        pre="${pre//-/.}"
        native="${core}~${pre}"
    fi
    if [ -n "$build" ]; then
        build="${build//-/.}"
        native="${native}+${build}"
    fi
    printf '%s' "$native"
}
DEB_VERSION="$(semver_to_native_version "$VERSION")"
RPM_VERSION="$(semver_to_native_version "$VERSION")"
if [ ! -x "$BIN" ]; then
    echo "可执行文件不存在或不可执行：$BIN" >&2
    exit 1
fi
mkdir -p "$OUTDIR"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

# 1) 用 Godot 无头模式将工程图标渲染为 256x256 PNG；图标路径从 project.godot 的 config/icon 读取
ICON_REL=$(sed -n 's/^config\/icon="res:\/\/\(.*\)"$/\1/p' "$REPO_ROOT/project.godot" | head -n 1)
ICON_PATH="$REPO_ROOT/${ICON_REL:-icon.svg}"
if [ ! -f "$ICON_PATH" ]; then
    echo "图标文件不存在：$ICON_PATH" >&2
    exit 1
fi
mkdir -p "$WORK/iconproj"
"$GODOT_BIN" --headless --path "$WORK/iconproj" --script "$REPO_ROOT/tools/ci/render_icon.gd" -- \
    "$ICON_PATH" "$WORK/icon.png" >/dev/null 2>&1
if [ ! -s "$WORK/icon.png" ]; then
    echo "图标渲染失败" >&2
    exit 1
fi

# 2) 生成 Freedesktop .desktop 文件
cat > "$WORK/$APP_ID.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=静待佳机
Name[en]=Cyan Bide Your Time
Comment=《Undertale》同人游戏
Comment[en]=Undertale fan game
Exec=$APP_ID
Icon=$APP_ID
Terminal=false
Categories=Game;
StartupWMClass=$APP_ID
EOF

copy_docs() {
    mkdir -p "$1"
    cp "$REPO_ROOT/LICENSE" "$REPO_ROOT/LICENSE-ASSETS" "$REPO_ROOT/README.md" "$REPO_ROOT/FAN_CONTENT_POLICY.md" "$1/"
}

# 3) AppImage
APPDIR="$WORK/AppDir"
mkdir -p "$APPDIR/usr/bin" "$APPDIR/usr/share/applications" "$APPDIR/usr/share/icons/hicolor/256x256/apps"
install -m 755 "$BIN" "$APPDIR/usr/bin/$APP_ID"
install -m 644 "$WORK/$APP_ID.desktop" "$APPDIR/$APP_ID.desktop"
install -m 644 "$WORK/$APP_ID.desktop" "$APPDIR/usr/share/applications/$APP_ID.desktop"
install -m 644 "$WORK/icon.png" "$APPDIR/$APP_ID.png"
install -m 644 "$WORK/icon.png" "$APPDIR/usr/share/icons/hicolor/256x256/apps/$APP_ID.png"
copy_docs "$APPDIR/usr/share/doc/$APP_ID"
cat > "$APPDIR/AppRun" <<EOF
#!/bin/sh
HERE="\$(dirname "\$(readlink -f "\$0")")"
exec "\$HERE/usr/bin/$APP_ID" "\$@"
EOF
chmod 755 "$APPDIR/AppRun"

TOOL="$WORK/appimagetool"
curl -fsSL --retry 3 -o "$TOOL" "$APPIMAGETOOL_URL"
echo "${APPIMAGETOOL_SHA256}  ${TOOL}" | sha256sum -c - >/dev/null
chmod +x "$TOOL"
RUNTIME="$WORK/$APPIMAGE_RUNTIME_NAME"
curl -fsSL --retry 3 -o "$RUNTIME" "${APPIMAGE_RUNTIME_BASE_URL}/${APPIMAGE_RUNTIME_NAME}"
echo "${APPIMAGE_RUNTIME_SHA256}  ${RUNTIME}" | sha256sum -c - >/dev/null
chmod +x "$RUNTIME"
APPIMAGE_EXTRACT_AND_RUN=1 ARCH="$APPIMAGE_ARCH" "$TOOL" --no-appstream --runtime-file "$RUNTIME" "$APPDIR" \
    "$OUTDIR/CyanBideYourTime-${VERSION}-linux-${TARGET_ARCH}.AppImage" >/dev/null

# 4) deb
DEBROOT="$WORK/deb"
mkdir -p "$DEBROOT/DEBIAN" "$DEBROOT/usr/bin" "$DEBROOT/usr/share/applications" "$DEBROOT/usr/share/icons/hicolor/256x256/apps"
install -m 755 "$BIN" "$DEBROOT/usr/bin/$APP_ID"
install -m 644 "$WORK/$APP_ID.desktop" "$DEBROOT/usr/share/applications/$APP_ID.desktop"
install -m 644 "$WORK/icon.png" "$DEBROOT/usr/share/icons/hicolor/256x256/apps/$APP_ID.png"
copy_docs "$DEBROOT/usr/share/doc/$APP_ID"
SIZE_KB=$(du -sk "$DEBROOT/usr" | cut -f1)
cat > "$DEBROOT/DEBIAN/control" <<EOF
Package: $APP_ID
Version: $DEB_VERSION
Section: games
Priority: optional
Architecture: $DEB_ARCH
Installed-Size: $SIZE_KB
Maintainer: $MAINTAINER
Depends: $DEB_DEPENDS
Description: $SUMMARY
 $DESCRIPTION
EOF
dpkg-deb --root-owner-group --build "$DEBROOT" "$OUTDIR/${APP_ID}_${DEB_VERSION}_${DEB_ARCH}.deb" >/dev/null

# 5) rpm（Version 字段已由 semver_to_native_version 转为 ~ / + 形式，不含连字符）
TOPDIR="$WORK/rpmbuild"
mkdir -p "$TOPDIR/BUILD" "$TOPDIR/RPMS" "$TOPDIR/SOURCES" "$TOPDIR/SPECS" "$TOPDIR/SRPMS"
cp "$BIN" "$TOPDIR/SOURCES/$APP_ID"
cp "$WORK/$APP_ID.desktop" "$TOPDIR/SOURCES/$APP_ID.desktop"
cp "$WORK/icon.png" "$TOPDIR/SOURCES/$APP_ID.png"
cp "$REPO_ROOT/LICENSE" "$REPO_ROOT/LICENSE-ASSETS" "$REPO_ROOT/README.md" "$REPO_ROOT/FAN_CONTENT_POLICY.md" "$TOPDIR/SOURCES/"
cat > "$TOPDIR/SPECS/$APP_ID.spec" <<EOF
Name: $APP_ID
Version: $RPM_VERSION
Release: 1
Summary: $SUMMARY
License: AGPL-3.0-only AND CC-BY-NC-4.0
URL: https://github.com/UT-CBYT-Team/undertale-cyan-bide-your-time
Packager: $MAINTAINER

%description
$DESCRIPTION

%install
install -Dm755 %{_sourcedir}/$APP_ID %{buildroot}%{_bindir}/$APP_ID
install -Dm644 %{_sourcedir}/$APP_ID.desktop %{buildroot}%{_datadir}/applications/$APP_ID.desktop
install -Dm644 %{_sourcedir}/$APP_ID.png %{buildroot}%{_datadir}/icons/hicolor/256x256/apps/$APP_ID.png
install -Dm644 %{_sourcedir}/LICENSE %{buildroot}%{_datadir}/doc/$APP_ID/LICENSE
install -Dm644 %{_sourcedir}/LICENSE-ASSETS %{buildroot}%{_datadir}/doc/$APP_ID/LICENSE-ASSETS
install -Dm644 %{_sourcedir}/README.md %{buildroot}%{_datadir}/doc/$APP_ID/README.md
install -Dm644 %{_sourcedir}/FAN_CONTENT_POLICY.md %{buildroot}%{_datadir}/doc/$APP_ID/FAN_CONTENT_POLICY.md

%files
%{_bindir}/$APP_ID
%{_datadir}/applications/$APP_ID.desktop
%{_datadir}/icons/hicolor/256x256/apps/$APP_ID.png
%{_datadir}/doc/$APP_ID/LICENSE
%{_datadir}/doc/$APP_ID/LICENSE-ASSETS
%{_datadir}/doc/$APP_ID/README.md
%{_datadir}/doc/$APP_ID/FAN_CONTENT_POLICY.md
EOF
rpmbuild -bb --define "_topdir $TOPDIR" --define "debug_package %{nil}" \
    --target "${RPM_ARCH}-linux" "$TOPDIR/SPECS/$APP_ID.spec" >/dev/null
cp "$TOPDIR/RPMS/${RPM_ARCH}/${APP_ID}-${RPM_VERSION}-1.${RPM_ARCH}.rpm" "$OUTDIR/"

ls -lh "$OUTDIR"
