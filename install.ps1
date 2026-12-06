<#
  One-step installer for NHL Rock the Rink Recompiled (Windows).

  Run it any of these ways:
    * double-click Install.bat
    * PowerShell:  irm https://raw.githubusercontent.com/Samska/nhl-rtr-recomp/main/install.ps1 | iex
    * from a release download (Setup.exe or the zip), which needs no Git

  It installs Git and Python if missing (via winget), downloads or updates this
  repository (a release download already holds it and skips Git), asks for
  your NHL Rock the Rink .cue file and builds the game.
  Re-run it at any time to update.
#>
param([string]$Disc)  # optional: skip the file picker
$ErrorActionPreference = 'Continue'
$repoUrl = 'https://github.com/Samska/nhl-rtr-recomp.git'
$defaultDir = Join-Path $env:USERPROFILE 'Games\nhl-rtr-recomp'

function Say($msg) { Write-Host "`n==> $msg" -ForegroundColor Cyan }
# throw, not exit: under "irm | iex" exit would close the user's PowerShell window.
function Fail($msg) { throw "ERROR: $msg" }
function Refresh-Path {
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
                [Environment]::GetEnvironmentVariable('Path', 'User')
}
function Find-Python {
    # The Microsoft Store "python" alias is a stub that prints nothing, so test the version.
    foreach ($c in @('python', 'py') + (Get-ChildItem "$env:LOCALAPPDATA\Programs\Python\Python3*\python.exe" -ErrorAction SilentlyContinue | Sort-Object FullName -Descending | ForEach-Object FullName)) {
        if (-not $c -or -not (Get-Command $c -ErrorAction SilentlyContinue)) { continue }
        $ok = & $c -c "import sys; print(sys.version_info >= (3, 11))" 2>$null
        if ($ok -eq 'True') { return (& $c -c "import sys; print(sys.executable)") }
    }
    return $null
}
function Winget-Install($id, $extra) {
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        Fail "winget is not available. Install $id manually, then run this installer again."
    }
    & winget install --id $id -e --source winget --accept-package-agreements --accept-source-agreements @extra
    Refresh-Path
}

Say 'Checking Python 3.11+'
$py = Find-Python
if (-not $py) {
    Write-Host 'Python 3.11+ not found, installing Python 3.12 with winget...'
    Winget-Install 'Python.Python.3.12' @('--scope', 'user')
    $py = Find-Python
    if (-not $py) { Fail 'Python installation failed. Install Python 3.12 from https://www.python.org and retry.' }
}
# setup.ps1 calls "python": make sure that name resolves to this interpreter.
$env:Path = (Split-Path -Parent $py) + ';' + $env:Path

# Inside a checkout or release download already (Install.bat / Setup.exe)? Otherwise clone one.
$here = if ($PSScriptRoot) { $PSScriptRoot } else { '' }
if ($here -and (Test-Path (Join-Path $here 'scripts\setup.ps1'))) {
    $dir = $here
} else {
    $dir = $defaultDir
}
$snapshot = Test-Path (Join-Path $dir 'release-snapshot.txt')

if (-not $snapshot) {
    Say 'Checking Git'
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
        Write-Host 'Git not found, installing it with winget...'
        Winget-Install 'Git.Git' @()
        if (-not (Get-Command git -ErrorAction SilentlyContinue)) { Fail 'Git installation failed. Install it from https://git-scm.com and retry.' }
    }
}

if ($snapshot) {
    Say "Using the release package in $dir"
} elseif (Test-Path (Join-Path $dir '.git')) {
    Say "Updating $dir"
    & git -C $dir pull --ff-only
    if ($LASTEXITCODE -ne 0) { Write-Host 'Could not update (local changes?). Continuing with the current version.' -ForegroundColor Yellow }
} else {
    Say "Downloading to $dir"
    New-Item -ItemType Directory -Force (Split-Path -Parent $dir) | Out-Null
    & git clone $repoUrl $dir
    if ($LASTEXITCODE -ne 0) { Fail 'git clone failed. Check your internet connection.' }
}

if ($Disc) { & (Join-Path $dir 'scripts\setup.ps1') -Disc $Disc } else { & (Join-Path $dir 'scripts\setup.ps1') }
