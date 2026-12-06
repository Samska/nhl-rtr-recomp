<#
.SYNOPSIS
  Packages a finished build as release downloads: a portable ZIP and a Setup.exe.

.DESCRIPTION
  Run it on the maintainer's PC after scripts\setup.ps1 has built
  build-release\ from the maintainer's own disc. It stages only what the game
  needs to run (the executable, launcher assets, OpenBIOS, the mod catalog, the
  overlay toolchain, default settings and license notices), refuses anything
  that is disc data or personal state, and writes to dist\:

    NHL-Rock-the-Rink-Recomp-v<version>-windows-x64.zip
    NHL-Rock-the-Rink-Recomp-Setup-v<version>.exe   (Inno Setup 6)
    SHA256SUMS.txt

  The downloads contain the recompiled game program but no disc data: players
  pick their own NHL Rock the Rink (USA) .cue the first time they play.
  Inno Setup is installed with winget if missing.

.EXAMPLE
  .\scripts\package_release.ps1
  .\scripts\package_release.ps1 -Version 0.1.0 -NoInstaller
#>
param(
    [string]$Version,
    [string]$BuildDir = 'build-release',
    [string]$Out = 'dist',
    [switch]$NoInstaller
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

function Step($msg) { Write-Host "`n==> $msg" -ForegroundColor Cyan }

if (-not $Version) { $Version = (Get-Content (Join-Path $root 'VERSION') -Raw).Trim() }
$exeName = 'NHL_Rock_the_Rink_Recompiled.exe'
$build = (Resolve-Path $BuildDir).Path
if (-not (Test-Path (Join-Path $build $exeName))) { throw "No $exeName in $build. Run scripts\setup.ps1 first." }

$folder = 'NHL Rock the Rink Recomp'
$out = Join-Path $root $Out
$stageRoot = Join-Path $out 'stage'
$stage = Join-Path $stageRoot $folder
$zipName = "NHL-Rock-the-Rink-Recomp-v$Version-windows-x64.zip"

Step "Staging $folder $Version"
if (Test-Path $stageRoot) { Remove-Item $stageRoot -Recurse -Force }
New-Item -ItemType Directory -Force $stage | Out-Null
function Put($from, $to) {
    $dst = Join-Path $stage $to
    New-Item -ItemType Directory -Force (Split-Path -Parent $dst) | Out-Null
    Copy-Item $from $dst -Recurse -Force
}

Put (Join-Path $build $exeName) $exeName
$contract = Join-Path $build 'NHL_Rock_the_Rink_Recompiled.execution.json'
if (Test-Path $contract) { Put $contract (Split-Path -Leaf $contract) }
foreach ($dir in 'assets', 'bios', 'mods\bundled', 'overlay_toolchain') {
    if (-not (Test-Path (Join-Path $build $dir))) { throw "$dir missing from $build" }
    Put (Join-Path $build $dir) $dir
}
foreach ($f in 'game.toml', 'game_options.toml') { Put (Join-Path $build $f) $f }

# The overlay compiler path is specific to this PC; without it the game uses the bundled tcc.
# (Set-Content rejects an empty value in Windows PowerShell 5.1.)
[IO.File]::WriteAllText((Join-Path $stage 'overlay_toolchain\compiler.txt'), '')

# Default settings: graphics upgrades, widescreen and blurred side bars on; content mods off.
# A portable folder keeps its memory cards in its own saves\ folder.
$settings = (Get-Content (Join-Path $root 'config\settings.toml') -Raw) -replace '"\.\./saves', '"saves'
Set-Content -Encoding utf8 (Join-Path $stage 'settings.toml') $settings
Put (Join-Path $root 'config\mods-state.toml') 'mods\state.toml'

# Licenses and notices.
Put (Join-Path $root 'LICENSE') 'licenses\nhl-rtr-recomp-LICENSE.txt'
Put (Join-Path $root 'psxrecomp\LICENSE') 'licenses\PSXRecomp-LICENSE.txt'
Put (Join-Path $root 'psxrecomp\PERMISSIONS.md') 'licenses\PSXRecomp-PERMISSIONS.md'
Put (Join-Path $root 'psxrecomp\THIRD_PARTY_ATTRIBUTION.md') 'licenses\PSXRecomp-THIRD_PARTY_ATTRIBUTION.md'
Put (Join-Path $root 'recomp-ui\LICENSE') 'licenses\recomp-ui-LICENSE.txt'
$sdl = Get-ChildItem (Join-Path $build '_deps') -Recurse -Filter 'LICENSE.txt' -ErrorAction SilentlyContinue |
    Where-Object { $_.FullName -match 'sdl3?-src' } | Select-Object -First 1
if ($sdl) { Put $sdl.FullName 'licenses\SDL3-LICENSE.txt' }

$start = (Get-Content (Join-Path $root 'installer\START_HERE.txt') -Raw).Replace('@VERSION@', $Version)
Set-Content -Encoding utf8 (Join-Path $stage 'START_HERE.txt') $start

Step 'Checking the package (no disc data, no personal files)'
$problems = @()
$userDir = $env:USERPROFILE
foreach ($file in Get-ChildItem $stage -Recurse -File) {
    $rel = $file.FullName.Substring($stage.Length + 1).Replace('\', '/')
    $ext = $file.Extension.ToLowerInvariant()
    if ($ext -in '.cue', '.iso', '.img', '.chd', '.pbp', '.ccd', '.sub', '.ecm', '.mcd', '.mcr', '.mds', '.mdf') {
        $problems += "disc or memory card file: $rel"
    } elseif ($ext -eq '.bin' -and $rel -ne 'bios/openbios.bin') {
        $problems += ".bin outside the OpenBIOS image: $rel"
    } elseif ($rel -match '^(saves|cache|disc|mods/texture-packs)/' -or
              $file.Name -match '^(disc\.cfg|bios\.cfg|overlay_captures.*|psx_freeze_.*|psx_crash.*|.*\.log)$' -or
              $file.Name -like 'SLUS_*') {
        $problems += "personal or disc-derived file: $rel"
    } elseif ($ext -in '.c', '.cpp', '.cc' -and -not $rel.StartsWith('overlay_toolchain/')) {
        $problems += "source file outside the overlay toolchain: $rel"
    } elseif ($ext -in '.txt', '.toml', '.json', '.ini', '.cfg', '.md' -and $file.Length -lt 4MB -and $userDir -and
              (Select-String -Path $file.FullName -SimpleMatch $userDir -Quiet)) {
        $problems += "contains this PC's user folder path: $rel"
    }
}
if ($problems) { $problems | ForEach-Object { Write-Host "  $_" -ForegroundColor Red }; throw 'Package check failed.' }
$count = (Get-ChildItem $stage -Recurse -File).Count
Write-Host "OK: $count files."

Step "Writing $zipName"
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = Join-Path $out $zipName
if (Test-Path $zip) { Remove-Item $zip -Force }
[IO.Compression.ZipFile]::CreateFromDirectory($stage, $zip, [IO.Compression.CompressionLevel]::Optimal, $true)

$artifacts = @($zip)
if (-not $NoInstaller) {
    Step 'Building Setup.exe (Inno Setup 6)'
    $iscc = @("${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe", "$env:ProgramFiles\Inno Setup 6\ISCC.exe",
              "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $iscc) {
        Write-Host 'Inno Setup not found, installing it with winget...'
        & winget install --id JRSoftware.InnoSetup -e --source winget --accept-package-agreements --accept-source-agreements
        $iscc = @("${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe", "$env:ProgramFiles\Inno Setup 6\ISCC.exe",
                  "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
        if (-not $iscc) { throw 'Inno Setup 6 is required for Setup.exe (or pass -NoInstaller).' }
    }
    & $iscc /Qp "/DAppVersion=$Version" "/DStageDir=$stage" "/DOutDir=$out" (Join-Path $root 'installer\nhl-rtr-recomp.iss')
    if ($LASTEXITCODE -ne 0) { throw "ISCC failed (exit $LASTEXITCODE)" }
    $artifacts += Join-Path $out "NHL-Rock-the-Rink-Recomp-Setup-v$Version.exe"
}

Step 'Checksums'
$sums = foreach ($a in $artifacts) { '{0}  {1}' -f (Get-FileHash $a -Algorithm SHA256).Hash.ToLower(), (Split-Path -Leaf $a) }
$sums | Set-Content -Encoding ascii (Join-Path $out 'SHA256SUMS.txt')
$sums | Write-Host
foreach ($a in $artifacts) { Write-Host ('{0}  {1:N1} MB' -f $a, ((Get-Item $a).Length / 1MB)) }
Step 'Done. Upload the files in dist\ to a GitHub Release (see installer\release-notes.md).'
