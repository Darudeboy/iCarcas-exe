# Build a portable Windows folder: dist\iCarcas\ (no Python required for end users).
#
# Usage (from iCarcas-exe repo root):
#   .\scripts\build-portable.ps1
#   .\scripts\build-portable.ps1 -SourceDir G:\appstore\iCarcas

param(
    [string]$SourceDir = '',
    [switch]$SkipTools,
    [switch]$SkipSourceClone
)

$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
Set-Location $root

$dist = Join-Path $root 'dist\iCarcas'
$build = Join-Path $root 'build'
$sourceCache = Join-Path $root '_source\iCarcas'

function Resolve-Python {
    $candidates = @(
        (Join-Path $root '.venv\Scripts\python.exe'),
        (Join-Path (Split-Path $SourceDir -Parent) 'iCarcas\.venv\Scripts\python.exe'),
        "$env:LocalAppData\Programs\Python\Python312\python.exe",
        "$env:LocalAppData\Programs\Python\Python313\python.exe"
    )
    foreach ($c in $candidates) {
        if ($c -and (Test-Path $c)) { return $c }
    }
    $py = Get-Command py -ErrorAction SilentlyContinue
    if ($py) {
        & py -3.12 -c "import sys; print(sys.executable)" 2>$null
        if ($LASTEXITCODE -eq 0) {
            return (& py -3.12 -c "import sys; print(sys.executable)").Trim()
        }
    }
    throw 'Python 3.12+ not found. Install from python.org or create .venv in this repo.'
}

# --- locate / fetch source ---
if (-not $SourceDir) {
    $sibling = Join-Path (Split-Path $root -Parent) 'iCarcas'
    if (Test-Path (Join-Path $sibling 'pyproject.toml')) {
        $SourceDir = $sibling
    }
}
if (-not $SourceDir -or -not (Test-Path (Join-Path $SourceDir 'pyproject.toml'))) {
    if ($SkipSourceClone) { throw "Source not found. Pass -SourceDir path\to\iCarcas" }
    Write-Host "Cloning Darudeboy/iCarcas into _source ..."
    if (Test-Path $sourceCache) { Remove-Item -Recurse -Force $sourceCache }
    New-Item -ItemType Directory -Force -Path (Split-Path $sourceCache -Parent) | Out-Null
    git clone --depth 1 https://github.com/Darudeboy/iCarcas.git $sourceCache
    $SourceDir = $sourceCache
}

$SourceDir = (Resolve-Path $SourceDir).Path
Write-Host "Source: $SourceDir"

$py = Resolve-Python
Write-Host "Python: $py"

# --- venv + deps for build ---
$venvPy = Join-Path $root '.venv\Scripts\python.exe'
if (-not (Test-Path $venvPy)) {
    Write-Host 'Creating build .venv ...'
    & $py -m venv (Join-Path $root '.venv')
}
$venvPy = Join-Path $root '.venv\Scripts\python.exe'
& $venvPy -m pip install -U pip
& $venvPy -m pip install -e "$SourceDir[dev]"
& $venvPy -m pip install 'pyinstaller>=6.0'

# --- clean dist ---
if (Test-Path $dist) { Remove-Item -Recurse -Force $dist }
New-Item -ItemType Directory -Force -Path $dist | Out-Null
if (Test-Path $build) { Remove-Item -Recurse -Force $build }

# --- PyInstaller onedir ---
$entry = Join-Path $SourceDir 'src\ios_restore\__main__.py'
$icon = Join-Path $SourceDir 'assets\favicon.ico'
$addData = @()
$resources = Join-Path $SourceDir 'src\ios_restore\ui\resources'
if (Test-Path $resources) {
    $addData += "--add-data=$resources;ios_restore/ui/resources"
}
$piArgs = @(
    '-m', 'PyInstaller',
    '--noconfirm',
    '--clean',
    '--windowed',
    '--name', 'iCarcas',
    '--distpath', (Join-Path $root 'dist'),
    '--workpath', $build,
    '--specpath', $build
)
if (Test-Path $icon) {
    $piArgs += @('--icon', $icon)
}
foreach ($d in $addData) { $piArgs += $d }
# Essentials only — avoid PySide6 WebEngine/Pdf (hundreds of MB).
$piArgs += @(
    '--hidden-import', 'PySide6.QtCore',
    '--hidden-import', 'PySide6.QtGui',
    '--hidden-import', 'PySide6.QtWidgets',
    '--collect-submodules', 'PySide6.QtCore',
    '--collect-submodules', 'PySide6.QtGui',
    '--collect-submodules', 'PySide6.QtWidgets',
    '--collect-binaries', 'PySide6',
    '--exclude-module', 'PySide6.QtWebEngine',
    '--exclude-module', 'PySide6.QtWebEngineCore',
    '--exclude-module', 'PySide6.QtWebEngineWidgets',
    '--exclude-module', 'PySide6.QtPdf',
    '--exclude-module', 'PySide6.QtPdfWidgets',
    $entry
)

Write-Host 'Running PyInstaller ...'
& $venvPy @piArgs
if ($LASTEXITCODE -ne 0) { throw "PyInstaller failed: $LASTEXITCODE" }

$built = Join-Path $root 'dist\iCarcas'
if (-not (Test-Path (Join-Path $built 'iCarcas.exe'))) {
    throw "iCarcas.exe not found in $built"
}

# --- data + changelog next to exe ---
$dataSrc = Join-Path $SourceDir 'data'
if (Test-Path $dataSrc) {
    Copy-Item $dataSrc (Join-Path $dist 'data') -Recurse -Force
}
$changelog = Join-Path $SourceDir 'CHANGELOG.md'
if (Test-Path $changelog) {
    Copy-Item $changelog (Join-Path $dist 'CHANGELOG.md') -Force
}
$assets = Join-Path $SourceDir 'assets'
if (Test-Path $assets) {
    Copy-Item $assets (Join-Path $dist 'assets') -Recurse -Force
}

# --- tools (CLI binaries + PowerShell/Python helper scripts) ---
$toolsRoot = Join-Path $dist 'tools'
$toolsOut = Join-Path $toolsRoot 'libimobiledevice'
New-Item -ItemType Directory -Force -Path $toolsOut | Out-Null
if (-not $SkipTools) {
    $localTools = Join-Path $SourceDir 'tools\libimobiledevice'
    if (Test-Path (Join-Path $localTools 'idevice_id.exe')) {
        Write-Host "Copying CLI from source ..."
        Copy-Item (Join-Path $localTools '*') $toolsOut -Recurse -Force
    } else {
        Write-Host "Fetching CLI ..."
        & (Join-Path $PSScriptRoot 'fetch-tools.ps1') -OutDir $toolsOut
    }
}
# Scripts required by GUI (download-one.ps1 etc.) — must sit in tools\, not only libimobiledevice\
$scriptsSrc = Join-Path $SourceDir 'tools'
$scriptNames = @(
    'download-one.ps1', 'download_one.py',
    'list-versions-dump.ps1', 'list_versions_dump.py',
    'list-purchases-dump.ps1', 'list_purchases_dump.py',
    'list-purchases-find.ps1', 'bulk-download.ps1'
)
foreach ($name in $scriptNames) {
    $src = Join-Path $scriptsSrc $name
    if (Test-Path $src) {
        Copy-Item $src (Join-Path $toolsRoot $name) -Force
        Write-Host "OK  tools\$name"
    }
}

# --- launcher + readme for end user ---
$bat = @"
@echo off
cd /d "%~dp0"
start "" "%~dp0iCarcas.exe"
"@
Set-Content -Path (Join-Path $dist 'Запуск.bat') -Value $bat -Encoding ASCII

$readmeUser = @"
iCarcas — portable (Windows)

1) Один раз поставьте драйверы Apple:
   winget install --id Apple.AppleMobileDeviceSupport -e

2) Запустите iCarcas.exe (или Запуск.bat)

3) Кабель → «Доверять» на устройстве → в углу «iOS…» и «Войти…»

Папка packages\ появится рядом — туда сохраняются IPA.
Подробнее: https://github.com/Darudeboy/iCarcas-exe
"@
Set-Content -Path (Join-Path $dist 'README.txt') -Value $readmeUser -Encoding UTF8

New-Item -ItemType Directory -Force -Path (Join-Path $dist 'packages') | Out-Null

Write-Host ""
Write-Host "Done: $dist"
Write-Host "Zip this folder for a GitHub Release."
