<#
.SYNOPSIS
  Builds NHL Rock the Rink Recompiled from YOUR OWN disc dump (Windows).

.DESCRIPTION
  1. Fetches the PSXRecomp framework and recomp-ui launcher (git submodules).
  2. Downloads the framework's pinned clang/cmake toolchain (shared cache).
  3. Verifies your disc against the known SLUS-01085 hashes.
  4. Recompiles the game EXE and the FRONT.BIN / INGAME.BIN overlays to C,
     locally, from your disc. Nothing from the game is downloaded.
  5. Builds build-release\NHL_Rock_the_Rink_Recompiled.exe and installs the
     default settings (4K, PGXP, xBR, widescreen, CD x4) on first setup.

.EXAMPLE
  .\scripts\setup.ps1 -Disc "D:\Jogos\PS1\NHL Rock the Rink.cue"
#>
param(
    [Parameter(Mandatory = $true)][string]$Disc,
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
    if ($LASTEXITCODE -ne 0) { throw "Falhou (exit $LASTEXITCODE): $($args -join ' ')" }
}

Step 'Verificando pre-requisitos'
foreach ($tool in 'git', 'python') {
    if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) { throw "$tool nao encontrado no PATH. Veja o README." }
}
$pyver = & python -c "import sys; print(sys.version_info >= (3, 11))"
if ($pyver -ne 'True') { throw 'Python 3.11 ou mais novo e necessario.' }
$cue = (Resolve-Path $Disc -ErrorAction Stop).Path
if ([IO.Path]::GetExtension($cue) -ne '.cue') { throw "Passe o arquivo .cue do seu dump (recebido: $cue)" }

Step 'Baixando submodulos (psxrecomp, recomp-ui)'
Run git submodule update --init --recursive

Step 'Aplicando patch local do psxrecomp'
$patch = Join-Path $root 'patches\psxrecomp-test-registration.patch'
& git -C psxrecomp apply --reverse --check $patch 2>$null
if ($LASTEXITCODE -ne 0) { Run git -C psxrecomp apply $patch } else { Write-Host 'ja aplicado' }

Step 'Preparando toolchain (clang + cmake, cache compartilhado)'
$tc = & python psxrecomp\psxrecomp_cli.py ensure-toolchain --project-root . 2>&1 | Tee-Object -Variable tcLog
if ($LASTEXITCODE -ne 0) { $tcLog | Write-Host; throw 'ensure-toolchain falhou' }
$bin = ($tcLog | Select-String 'Toolchain ready: (.+)$' | Select-Object -Last 1).Matches.Groups[1].Value.Trim()
if (-not $bin) { throw 'Nao consegui descobrir a pasta do toolchain.' }
$env:PSXRECOMP_TOOLCHAIN_DIR = Split-Path -Parent $bin
$env:Path = "$bin;$env:Path"
# Bundled fmt 9.1.1 + clang 22 + FMT_HEADER_ONLY fails consteval; same flag the original build used.
$env:CXXFLAGS = '-DFMT_CONSTEVAL='

Step 'Verificando o disco'
Run python psxrecomp\psxrecomp_cli.py verify-disc --config game.toml --project-root . --disc $cue

Step 'Ligando o disco em disc\'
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
Copy-Item $cue 'disc\NHL Rock the Rink.cue' -Force

Step 'Recompilando o jogo a partir do SEU disco (gera generated\, demora)'
Run python psxrecomp\psxrecomp_cli.py generate --config game.toml --project-root . --disc 'disc\NHL Rock the Rink.cue'

Step 'Compilando o executavel (demora)'
Run python psxrecomp\psxrecomp_cli.py rebuild --config game.toml --project-root . --build-dir build-release --no-pgo `
    '--cmake-extra=-DCMAKE_CXX_FLAGS=-DFMT_CONSTEVAL='

Step 'Instalando configuracoes padrao (so na primeira vez)'
if (-not (Test-Path 'build-release\settings.toml')) { Copy-Item 'config\settings.toml' 'build-release\settings.toml' }
New-Item -ItemType Directory -Force 'build-release\mods' | Out-Null
if (-not (Test-Path 'build-release\mods\state.toml')) { Copy-Item 'config\mods-state.toml' 'build-release\mods\state.toml' }

$exe = Join-Path $root 'build-release\NHL_Rock_the_Rink_Recompiled.exe'
if (-not (Test-Path $exe)) { throw "Build terminou mas $exe nao existe." }
$discArg = Join-Path $root 'disc\NHL Rock the Rink.cue'
if (-not $NoShortcut) {
    $lnk = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path ([Environment]::GetFolderPath('Desktop')) 'NHL Rock the Rink (Recomp).lnk'))
    $lnk.TargetPath = $exe
    $lnk.Arguments = "--game game.toml --disc `"$discArg`" --no-launcher"
    $lnk.WorkingDirectory = Split-Path -Parent $exe
    $lnk.Save()
}
Step 'Pronto!'
if (-not $NoShortcut) { Write-Host 'Atalho criado na Area de Trabalho.' }
Write-Host "Para jogar, rode:`n  & `"$exe`" --game game.toml --disc `"$discArg`" --no-launcher  (a partir de build-release\)"
