[CmdletBinding()]
param(
    [string]$GodotPath,
    [switch]$SkipWindows,
    [switch]$SkipWeb
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$distRoot = Join-Path $projectRoot 'dist'

$candidates = @()
if ($GodotPath) { $candidates += $GodotPath }
if ($env:GODOT_PATH) { $candidates += $env:GODOT_PATH }
$candidates += 'e:\HUST\DancingLine\.tools\godot\Godot_v4.7.2-stable_win64_console.exe'
$candidates += 'e:\HUST\DancingLine\.tools\godot\Godot_v4.7.2-stable_win64.exe'
foreach ($cmd in @('godot', 'godot4')) {
    $found = Get-Command $cmd -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($found) { $candidates += $found.Source }
}
$engine = $candidates | Where-Object { $_ -and (Test-Path -LiteralPath $_ -PathType Leaf) } | Select-Object -First 1
if (-not $engine) { throw 'Godot 4.7.2 executable not found. Pass -GodotPath.' }
$engine = (Resolve-Path -LiteralPath $engine).Path
Write-Host "Using Godot: $engine"

# Build compact MiSans font subset + binary runtime caches before Godot import & export
Write-Host 'Generating compact MiSans font subset...'
& python (Join-Path $PSScriptRoot 'subset_misans.py')
if ($LASTEXITCODE -ne 0) { throw "subset_misans.py failed with code $LASTEXITCODE" }

# Ensure dist/ is ignored by Godot resource scanner, then import resources cleanly
New-Item -ItemType Directory -Path $distRoot -Force | Out-Null
Set-Content -LiteralPath (Join-Path $distRoot '.gdignore') -Value '' -Encoding ascii
& $engine --headless --audio-driver Dummy --path $projectRoot --import
if ($LASTEXITCODE -ne 0) { throw "Godot --import failed with code $LASTEXITCODE" }

Write-Host 'Baking binary runtime data & pre-extruded TextMesh caches...'
& $engine --headless --audio-driver Dummy --path $projectRoot --script 'res://tools/bake_runtime_cache.gd'
if ($LASTEXITCODE -ne 0) { throw "bake_runtime_cache.gd failed with code $LASTEXITCODE" }

if (-not $SkipWindows) {
    $winDir = Join-Path $distRoot 'windows'
    if (Test-Path $winDir) { Remove-Item -LiteralPath $winDir -Recurse -Force }
    New-Item -ItemType Directory -Path $winDir -Force | Out-Null
    $exePath = Join-Path $winDir 'WorldExecuteMe.exe'
    Write-Host 'Exporting Windows Desktop release...'
    & $engine --headless --audio-driver Dummy --path $projectRoot --export-release 'Windows Desktop' $exePath
    if ($LASTEXITCODE -ne 0) { throw "Windows export failed with code $LASTEXITCODE" }

    Copy-Item -LiteralPath (Join-Path $projectRoot 'README.md') -Destination (Join-Path $winDir 'README.md') -Force
    Copy-Item -LiteralPath (Join-Path $projectRoot 'LICENSE') -Destination (Join-Path $winDir 'LICENSE') -Force
    Copy-Item -LiteralPath (Join-Path $projectRoot 'Levels\WorldExecuteMe\SOURCES.md') -Destination (Join-Path $winDir 'SOURCES.md') -Force

    $zipPath = Join-Path $distRoot 'WorldExecuteMe-Windows-x64.zip'
    if (Test-Path $zipPath) { Remove-Item -LiteralPath $zipPath -Force }
    Compress-Archive -Path (Join-Path $winDir '*') -DestinationPath $zipPath -CompressionLevel Optimal
    $zipMb = [Math]::Round((Get-Item $zipPath).Length / 1MB, 2)
    Write-Host "WINDOWS_RELEASE_OK zip=$zipPath size_mb=$zipMb"
}

if (-not $SkipWeb) {
    $webDir = Join-Path $distRoot 'web'
    if (Test-Path $webDir) { Remove-Item -LiteralPath $webDir -Recurse -Force }
    New-Item -ItemType Directory -Path $webDir -Force | Out-Null
    $htmlPath = Join-Path $webDir 'index.html'
    Write-Host 'Exporting single-thread Web release...'
    & $engine --headless --audio-driver Dummy --path $projectRoot --export-release 'Web' $htmlPath
    if ($LASTEXITCODE -ne 0) { throw "Web export failed with code $LASTEXITCODE" }

    Write-Host 'Patching Web Audio runtime (zero-copy buffer + async native decode + live AudioContext clock)...'
    & python (Join-Path $PSScriptRoot 'patch_web_audio.py') (Join-Path $webDir 'index.js')
    if ($LASTEXITCODE -ne 0) { throw "patch_web_audio.py failed with code $LASTEXITCODE" }

    Copy-Item -LiteralPath (Join-Path $projectRoot 'Levels\WorldExecuteMe\audio.mp3') -Destination (Join-Path $webDir 'audio.mp3') -Force
    Copy-Item -LiteralPath (Join-Path $projectRoot 'web\robots.txt') -Destination (Join-Path $webDir 'robots.txt') -Force
    $webMb = [Math]::Round(((Get-ChildItem -LiteralPath $webDir -File | Measure-Object -Property Length -Sum).Sum) / 1MB, 2)
    Write-Host "WEB_RELEASE_OK dir=$webDir total_mb=$webMb"
}
