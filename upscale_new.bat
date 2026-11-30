@echo off
rem Upscales (4x) the textures dumped while you played. Close the game first.
tasklist /FI "IMAGENAME eq NHL_Rock_the_Rink_Recompiled.exe" | find /I "NHL_Rock" >nul && (
  echo Close the game first.
  pause
  exit /b 1
)
python "%~dp0tools\upscale_new.py"
pause
