<#
.SYNOPSIS
  Builds NHL Rock the Rink Recompiled from YOUR OWN disc dump (Windows).

.DESCRIPTION
  1. Fetches the PSXRecomp framework and recomp-ui launcher (git submodules).
  2. Downloads the framework's pinned clang/cmake toolchain (shared cache).
  3. Verifies your disc against the known SLUS-01085 hashes.
  4. Recompiles the game EXE and the FRONT.BIN / INGAME.BIN overlays to C,
     locally, from your disc. Nothing from the game is downloaded.
  5. Generates the roster (2025-26) and Portuguese menu mods from your disc.
  6. Builds build-release\NHL_Rock_the_Rink_Recompiled.exe and installs the
     default settings (4K, PGXP, xBR, widescreen, CD x4) on first setup.

  Without -Disc it reuses the disc from a previous run, or opens a file picker.
  Most people should just double-click Install.bat instead.

.EXAMPLE
  .\scripts\setup.ps1 -Disc "D:\Games\PS1\NHL Rock the Rink.cue"
#>
param(
    [string]$Disc,
    [switch]$NoShortcut
)
# Not 'Stop': Windows PowerShell turns any native stderr line into a fatal error.
# Native exit codes are checked by Run; cmdlets that must not fail use -ErrorAction Stop.
$ErrorActionPreference = 'Continue'
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

function Step($msg) { Write-Host "`n==> $msg" -ForegroundColor Cyan }
function Run {
    & $args[0] $args[1..($args.Count - 1)]
    if ($LASTEXITCODE -ne 0) { throw "Failed (exit $LASTEXITCODE): $($args -join ' ')" }
}

Step 'Checking prerequisites'
foreach ($tool in 'git', 'python') {
    if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) { throw "$tool not found on PATH. See the README." }
}
$pyver = & python -c "import sys; print(sys.version_info >= (3, 11))"
if ($pyver -ne 'True') { throw 'Python 3.11 or newer is required.' }
$linked = Join-Path $root 'disc\NHL Rock the Rink.cue'
if (-not $Disc -and (Test-Path $linked)) {
    $Disc = $linked
    Write-Host "Using the disc from the previous install: $linked"
}
if (-not $Disc) {
    Add-Type -AssemblyName System.Windows.Forms
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Title = 'Select your NHL Rock the Rink (USA) .cue file'
    $dlg.Filter = 'CUE sheet (*.cue)|*.cue'
    if ($dlg.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) { throw 'No disc selected.' }
    $Disc = $dlg.FileName
}
$cue = (Resolve-Path $Disc -ErrorAction Stop).Path
if ([IO.Path]::GetExtension($cue) -ne '.cue') { throw "Pass the .cue file of your dump (got: $cue)" }

Step 'Fetching submodules (psxrecomp, recomp-ui)'
Run git submodule update --init --recursive

Step 'Applying local psxrecomp patches'
foreach ($patch in Get-ChildItem (Join-Path $root 'patches') -Filter 'psxrecomp-*.patch' | Sort-Object Name) {
    & git -C psxrecomp apply --reverse --check $patch.FullName 2>$null
    if ($LASTEXITCODE -ne 0) { Run git -C psxrecomp apply $patch.FullName } else { Write-Host "$($patch.Name): already applied" }
}

Step 'Preparing toolchain (clang + cmake, shared cache)'
$tc = & python psxrecomp\psxrecomp_cli.py ensure-toolchain --project-root . 2>&1 | Tee-Object -Variable tcLog
if ($LASTEXITCODE -ne 0) { $tcLog | Write-Host; throw 'ensure-toolchain failed' }
$bin = ($tcLog | Select-String 'Toolchain ready: (.+)$' | Select-Object -Last 1).Matches.Groups[1].Value.Trim()
if (-not $bin) { throw 'Could not find the toolchain folder.' }
$env:PSXRECOMP_TOOLCHAIN_DIR = Split-Path -Parent $bin
$env:Path = "$bin;$env:Path"
# Bundled fmt 9.1.1 + clang 22 + FMT_HEADER_ONLY fails consteval; same flag the original build used.
$env:CXXFLAGS = '-DFMT_CONSTEVAL='

Step 'Verifying the disc'
& python psxrecomp\psxrecomp_cli.py verify-disc --config game.toml --project-root . --disc $cue
if ($LASTEXITCODE -ne 0) { throw "$cue is not a matching NHL Rock the Rink (USA, SLUS-01085) dump. See the hashes in the README." }

Step 'Linking the disc into disc\'
New-Item -ItemType Directory -Force disc | Out-Null
$srcDir = Split-Path -Parent $cue
foreach ($line in Get-Content $cue) {
    if ($line -match '^\s*FILE\s+"(.+)"') {
        $dst = Join-Path 'disc' $Matches[1]
        if (-not (Test-Path $dst)) {
            try { New-Item -ItemType HardLink -Path $dst -Target (Join-Path $srcDir $Matches[1]) -ErrorAction Stop | Out-Null }
            catch { Copy-Item (Join-Path $srcDir $Matches[1]) $dst -ErrorAction Stop }
        }
    }
}
if ($cue -ne $linked) { Copy-Item $cue $linked -Force -ErrorAction Stop }

Step 'Recompiling the game from YOUR disc (writes generated\, takes a while)'
Run python psxrecomp\psxrecomp_cli.py generate --config game.toml --project-root . --disc 'disc\NHL Rock the Rink.cue'

Step 'Generating content mods from YOUR disc (rosters, new teams, Portuguese menus; all off by default)'
Run python mods_src\roster\build_roster_mod.py 'disc\NHL Rock the Rink.cue'
Run python mods_src\newteams\build_newteams_mod.py 'disc\NHL Rock the Rink.cue'
Run python mods_src\ptbr\build_ptbr_mod.py 'disc\NHL Rock the Rink.cue'

Step 'Building the executable (takes a while)'
Run python psxrecomp\psxrecomp_cli.py rebuild --config game.toml --project-root . --build-dir build-release --no-pgo `
    '--cmake-extra=-DCMAKE_CXX_FLAGS=-DFMT_CONSTEVAL='

Step 'Installing default settings (first run only)'
if (-not (Test-Path 'build-release\settings.toml')) { Copy-Item 'config\settings.toml' 'build-release\settings.toml' }
New-Item -ItemType Directory -Force 'build-release\mods' | Out-Null
if (-not (Test-Path 'build-release\mods\state.toml')) { Copy-Item 'config\mods-state.toml' 'build-release\mods\state.toml' }

$exe = Join-Path $root 'build-release\NHL_Rock_the_Rink_Recompiled.exe'
if (-not (Test-Path $exe)) { throw "Build finished but $exe does not exist." }
$discArg = Join-Path $root 'disc\NHL Rock the Rink.cue'
if (-not $NoShortcut) {
    $lnk = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path ([Environment]::GetFolderPath('Desktop')) 'NHL Rock the Rink (Recomp).lnk'))
    $lnk.TargetPath = $exe
    $lnk.Arguments = "--game game.toml --disc `"$discArg`" --no-launcher"
    $lnk.WorkingDirectory = Split-Path -Parent $exe
    $lnk.Save()
}
Step 'Done!'
if (-not $NoShortcut) { Write-Host 'Desktop shortcut created.' }
Write-Host "To play, run:`n  & `"$exe`" --game game.toml --disc `"$discArg`" --no-launcher  (from build-release\)"
