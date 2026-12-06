@echo off
rem Double-click to install or update NHL Rock the Rink Recompiled.
rem Works inside a cloned repo, a release download, or as a standalone download.
rem Arguments are passed to install.ps1 (for example: -Disc "D:\game.cue").
if exist "%~dp0install.ps1" (
  powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1" %*
) else (
  powershell -NoProfile -ExecutionPolicy Bypass -Command "irm https://raw.githubusercontent.com/Samska/nhl-rtr-recomp/main/install.ps1 | iex"
)
set "rc=%errorlevel%"
echo.
pause
exit /b %rc%
