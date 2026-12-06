@echo off
rem Double-click to install or update NHL Rock the Rink Recompiled.
rem Works inside a cloned repo or as a standalone download.
if exist "%~dp0install.ps1" (
  powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1"
) else (
  powershell -NoProfile -ExecutionPolicy Bypass -Command "irm https://raw.githubusercontent.com/Samska/nhl-rtr-recomp/main/install.ps1 | iex"
)
echo.
pause
