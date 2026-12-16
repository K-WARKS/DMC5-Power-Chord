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
$shot = Join-Path $root "docs/screenshot.png"
$modinfo = "name=DMC5 Power Chord`r`nversion=$version`r`ndescription=Unified Dante control scheme: hold a chord button for each style's action, with a Home Style. Requires REFramework.`r`nauthor=K`r`n"
if (Test-Path $shot) { Copy-Item $shot (Join-Path $modDir "screenshot.png"); $modinfo += "screenshot=screenshot.png`r`n" }
# no BOM: Fluffy Mod Manager reads modinfo.ini as plain text
[System.IO.File]::WriteAllText((Join-Path $modDir "modinfo.ini"), $modinfo, (New-Object System.Text.UTF8Encoding $false))
Compress-Archive -Path (Join-Path $stage "fluffy/*") -DestinationPath (Join-Path $dist "DMC5-Power-Chord-Fluffy-$version.zip") -Force

Remove-Item $stage -Recurse -Force
Write-Host "Built v$version into $dist"
