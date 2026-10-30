@echo off
setlocal
set "BP_GODOT_EXE=D:\godot\Godot_v4.7.2-stable_win64.exe"
if not exist "%BP_GODOT_EXE%" (
  echo Godot 4.7.2 was not found at the configured local path.
  exit /b 1
)
set "APPDATA=%~dp0.local-data\profile\appdata"
set "LOCALAPPDATA=%~dp0.local-data\profile\localappdata"
set "TEMP=%~dp0.local-data\profile\temp"
set "TMP=%TEMP%"
if not exist "%APPDATA%" mkdir "%APPDATA%"
if not exist "%LOCALAPPDATA%" mkdir "%LOCALAPPDATA%"
if not exist "%TEMP%" mkdir "%TEMP%"
if not exist "%~dp0.local-data\logs" mkdir "%~dp0.local-data\logs"
if not exist "%~dp0.godot\imported" (
  "%BP_GODOT_EXE%" --headless --path "%~dp0." --editor --import --quit --log-file "%~dp0.local-data\logs\first-import.log"
  if errorlevel 1 exit /b 1
)
"%BP_GODOT_EXE%" --path "%~dp0." --log-file "%~dp0.local-data\logs\player.log" %*
exit /b %ERRORLEVEL%
