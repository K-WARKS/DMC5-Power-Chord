# Builds release zips into ./dist
$ErrorActionPreference = "Stop"
$root = $PSScriptRoot
$src = Join-Path $root "src/dante_power_chord.lua"
$version = (Select-String -Path $src -Pattern '^-- v(\d+\.\d+(\.\d+)?)' | Select-Object -First 1).Matches[0].Groups[1].Value
if (-not $version) { throw "Version line '-- vX.Y' not found in $src" }

$dist  = Join-Path $root "dist"
$stage = Join-Path $root "dist/_stage"
if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
New-Item -ItemType Directory -Force -Path $dist | Out-Null

# REFramework zip: extract into the game folder
$ref = Join-Path $stage "reframework/reframework/autorun"
New-Item -ItemType Directory -Force -Path $ref | Out-Null
Copy-Item $src $ref
Compress-Archive -Path (Join-Path $stage "reframework/*") -DestinationPath (Join-Path $dist "DMC5-Power-Chord-REFramework-$version.zip") -Force

# Fluffy Mod Manager zip: one mod folder with modinfo.ini
$modDir = Join-Path $stage "fluffy/DMC5 Power Chord"
$fluffyAutorun = Join-Path $modDir "reframework/autorun"
New-Item -ItemType Directory -Force -Path $fluffyAutorun | Out-Null
Copy-Item $src $fluffyAutorun
@"
name=DMC5 Power Chord
version=$version
description=Unified Dante control scheme: hold a chord button for each style's action, with a Home Style. Requires REFramework.
author=K
"@ | Set-Content -Path (Join-Path $modDir "modinfo.ini") -Encoding UTF8
Compress-Archive -Path (Join-Path $stage "fluffy/*") -DestinationPath (Join-Path $dist "DMC5-Power-Chord-Fluffy-$version.zip") -Force

Remove-Item $stage -Recurse -Force
Write-Host "Built v$version into $dist"
