@echo off
setlocal
set "V14_ROOT=%~dp0"
if not defined GODOT_EXE set "GODOT_EXE=D:\godot\Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT_EXE%" (
  echo Godot was not found. Set GODOT_EXE to your existing Godot 4.7.2 executable.
  pause
  exit /b 2
)
set "APPDATA=%V14_ROOT%.local-data\play-profile\appdata"
set "LOCALAPPDATA=%V14_ROOT%.local-data\play-profile\localappdata"
set "TEMP=%V14_ROOT%.local-data\play-profile\temp"
set "TMP=%TEMP%"
if not exist "%APPDATA%" mkdir "%APPDATA%"
if not exist "%LOCALAPPDATA%" mkdir "%LOCALAPPDATA%"
if not exist "%TEMP%" mkdir "%TEMP%"
"%GODOT_EXE%" --path "%V14_ROOT%." --log-file "%V14_ROOT%.local-data\play-profile\game.log" %*
