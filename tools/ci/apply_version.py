#!/usr/bin/env python3
"""在导出前把发布版本号同步到 project.godot 与 export_presets.cfg。

用法：python3 tools/ci/apply_version.py <semver> [仓库根目录]

规则：
- project.godot 的 config/version 写入完整版本号（不含前缀 v）。
- macOS 预设：application/short_version 使用 core（X.Y.Z），application/version 使用
  四段纯数字（X.Y.Z.<预发布尾号>，无预发布时为 0）。
- Windows Desktop 预设：application/product_version 与 application/file_version
  写入同一四段纯数字版本。
"""
from __future__ import annotations

import re
import sys
from pathlib import Path

SEMVER_RE = re.compile(
    r'^(?P<major>0|[1-9][0-9]*)\.(?P<minor>0|[1-9][0-9]*)\.(?P<patch>0|[1-9][0-9]*)'
    r'(?:-(?P<pre>(?:0|[1-9][0-9]*|[0-9A-Za-z-]*[A-Za-z-][0-9A-Za-z-]*)'
    r'(?:\.(?:0|[1-9][0-9]*|[0-9A-Za-z-]*[A-Za-z-][0-9A-Za-z-]*))*))?'
    r'(?:\+[0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*)?$'
)


def numeric_versions(version: str) -> tuple[str, str]:
    match = SEMVER_RE.fullmatch(version)
    if not match:
        raise ValueError(f'Invalid SemVer version: {version}')
    major = match.group('major')
    minor = match.group('minor')
    patch = match.group('patch')
    prerelease = match.group('pre')
    core = f'{major}.{minor}.{patch}'
    build = 0
    if prerelease:
        numbers = re.findall(r'\d+', prerelease)
        if numbers:
            build = int(numbers[-1])
    return core, f'{core}.{build}'


def patch_presets(text: str, short_version: str, numeric4: str) -> str:
    # 先找出每个 preset.N 的平台类型。
    platforms: dict[str, str] = {}
    for match in re.finditer(
        r'^\[preset\.(\d+)\][^\n]*\n(.*?)(?=^\[|\Z)', text, re.MULTILINE | re.DOTALL
    ):
        platform_match = re.search(r'^platform="([^"]*)"', match.group(2), re.MULTILINE)
        if platform_match:
            platforms[match.group(1)] = platform_match.group(1)

    updates: dict[str, list[tuple[str, str]]] = {}
    for index, platform in platforms.items():
        section = f'preset.{index}.options'
        if platform == 'macOS':
            updates[section] = [
                ('application/short_version', short_version),
                ('application/version', numeric4),
            ]
        elif platform == 'Windows Desktop':
            updates[section] = [
                ('application/product_version', numeric4),
                ('application/file_version', numeric4),
            ]

    def replace_section(match: re.Match[str]) -> str:
        header = match.group(1)
        section_name = match.group(2)
        body = match.group(3)
        if section_name not in updates:
            return match.group(0)
        for key, value in updates[section_name]:
            line_re = re.compile(rf'^{re.escape(key)}=.*$', re.MULTILINE)
            replacement = f'{key}="{value}"'
            if line_re.search(body):
                body = line_re.sub(lambda _m: replacement, body, count=1)
            else:
                if body and not body.endswith('\n'):
                    body += '\n'
                body += replacement + '\n'
        return header + body

    return re.sub(
        r'^(\[([^\]]+)\][^\n]*\n)(.*?)(?=^\[|\Z)',
        replace_section,
        text,
        flags=re.MULTILINE | re.DOTALL,
    )


def main(argv: list[str]) -> int:
    if len(argv) not in (2, 3):
        print('Usage: apply_version.py <semver> [repo-root]', file=sys.stderr)
        return 2
    version = argv[1]
    root = Path(argv[2]) if len(argv) == 3 else Path(__file__).resolve().parents[2]
    try:
        short_version, numeric4 = numeric_versions(version)
    except ValueError as exc:
        print(str(exc), file=sys.stderr)
        return 1

    project = root / 'project.godot'
    project_text = project.read_text(encoding='utf-8')
    pattern = re.compile(r'^config/version="[^"]*"$', re.MULTILINE)
    if not pattern.search(project_text):
        print(f'config/version not found in {project}', file=sys.stderr)
        return 1
    project_text = pattern.sub(f'config/version="{version}"', project_text, count=1)
    project.write_text(project_text, encoding='utf-8', newline='\n')

    presets = root / 'export_presets.cfg'
    presets_text = presets.read_text(encoding='utf-8')
    presets_text = patch_presets(presets_text, short_version, numeric4)
    presets.write_text(presets_text, encoding='utf-8', newline='\n')

    # Keep console output ASCII-only so Windows cp1252 runners can print it safely.
    print(f'Version synced: {version} (macOS short={short_version}, numeric={numeric4})')
    return 0


if __name__ == '__main__':
    raise SystemExit(main(sys.argv))
