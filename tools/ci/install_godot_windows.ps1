# ============================================================================
# 文件：tools/ci/install_godot_windows.ps1
# 作用：下载并按仓库内固定的 SHA512 校验 Godot 4.8 标准版与导出模板（Windows x86_64），
#       安装到标准目录，最后向标准输出打印编辑器可执行文件的绝对路径。
# 升级 Godot 版本时必须同步更新下方固定的文件名与 SHA512。
# ============================================================================
$ErrorActionPreference = 'Stop'

$godotVersion = '4.8-stable'
$templatesVersion = '4.8.stable'
$baseUrl = "https://github.com/godotengine/godot/releases/download/$godotVersion"
$editorZip = "Godot_v${godotVersion}_win64.exe.zip"
$templatesTpz = "Godot_v${godotVersion}_export_templates.tpz"
$editorSha512 = '77434f7784af1cdec189904028a8ba1fe491c101d95eed480f9fe09d960eb33c06bd1115b03f5ad70a644315973b869296eb1cc9b8be45940b0acce4a0dd9b7a'
$templatesSha512 = '1a9f118018565249d83751c9278940b08c1c00bf5c02951a55741a122cefed497fe7178832ec3818b3887f7adab03b0e4f07b0526080325292d2a08679f7e307'

$workdir = Join-Path $env:RUNNER_TEMP "godot-$godotVersion"
New-Item -ItemType Directory -Force -Path $workdir | Out-Null
Set-Location $workdir

Invoke-WebRequest -Uri "$baseUrl/$editorZip" -OutFile $editorZip
Invoke-WebRequest -Uri "$baseUrl/$templatesTpz" -OutFile $templatesTpz

function Assert-Sha512([string]$name, [string]$expected) {
    $actual = (Get-FileHash -Algorithm SHA512 -Path $name).Hash.ToLowerInvariant()
    if ($actual -ne $expected.ToLowerInvariant()) { throw "$name SHA512 校验失败" }
}

Assert-Sha512 $editorZip $editorSha512
Assert-Sha512 $templatesTpz $templatesSha512

if (Test-Path 'editor') { Remove-Item -Recurse -Force 'editor' }
Expand-Archive -Path $editorZip -DestinationPath 'editor' -Force
$bin = Get-ChildItem -Path 'editor' -Recurse -Filter 'Godot_v*_win64_console.exe' | Select-Object -First 1
if (-not $bin) {
    $bin = Get-ChildItem -Path 'editor' -Recurse -Filter 'Godot_v*_win64.exe' | Select-Object -First 1
}
if (-not $bin) { throw '未找到 Godot 编辑器可执行文件' }
# 使用带控制台的包装可执行文件，便于命令行等待与输出
$editorPath = $bin.FullName

Add-Type -AssemblyName System.IO.Compression.FileSystem
if (Test-Path 'templates') { Remove-Item -Recurse -Force 'templates' }
[System.IO.Compression.ZipFile]::ExtractToDirectory((Join-Path $workdir $templatesTpz), (Join-Path $workdir 'templates'))
$dest = Join-Path $env:APPDATA "Godot\export_templates\$templatesVersion"
New-Item -ItemType Directory -Force -Path $dest | Out-Null
Copy-Item -Path (Join-Path $workdir 'templates\templates\*') -Destination $dest -Recurse -Force

Write-Output $editorPath
