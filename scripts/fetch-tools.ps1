# Download libimobiledevice suite + ipatool into a tools\libimobiledevice folder.

param(
    [Parameter(Mandatory = $true)]
    [string]$OutDir
)

$ErrorActionPreference = 'Stop'
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

$tmp = Join-Path $env:TEMP ("icarcas-tools-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $tmp | Out-Null

try {
    $suiteUrl = 'https://github.com/L1ghtmann/libimobiledevice/releases/download/suite-exe-21d57a9/libimobile-suite-latest_x86_64-mingw64.tar.xz'
    $suiteXz = Join-Path $tmp 'suite.tar.xz'
    Write-Host "Downloading libimobiledevice suite..."
    Invoke-WebRequest -Uri $suiteUrl -OutFile $suiteXz -UseBasicParsing
    tar -xf $suiteXz -C $OutDir

    $ipatoolUrl = 'https://github.com/majd/ipatool/releases/download/v2.8.1/ipatool-2.8.1-windows-amd64.tar.gz'
    $ipatoolTg = Join-Path $tmp 'ipatool.tar.gz'
    Write-Host "Downloading ipatool..."
    Invoke-WebRequest -Uri $ipatoolUrl -OutFile $ipatoolTg -UseBasicParsing
    $ipatoolExtract = Join-Path $tmp 'ipatool'
    New-Item -ItemType Directory -Force -Path $ipatoolExtract | Out-Null
    tar -xf $ipatoolTg -C $ipatoolExtract
    $exe = Get-ChildItem $ipatoolExtract -Recurse -Filter 'ipatool*.exe' | Select-Object -First 1
    if (-not $exe) { throw 'ipatool exe not found in archive' }
    Copy-Item $exe.FullName (Join-Path $OutDir 'ipatool.exe') -Force

    $needed = @(
        'ipatool.exe',
        'idevice_id.exe',
        'ideviceinfo.exe',
        'ideviceinstaller.exe',
        'idevicepair.exe'
    )
    foreach ($name in $needed) {
        $path = Join-Path $OutDir $name
        if (-not (Test-Path $path)) { throw "Missing after fetch: $name" }
        Write-Host "OK  $name"
    }
}
finally {
    Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
}
