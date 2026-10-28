@echo off
setlocal
set "BP_V09_PROFILE=play-v09"
set "BP_V09_PROFILE_ROOT=%~dp0.local-data\profiles\play-v09"
set "APPDATA=%BP_V09_PROFILE_ROOT%\Roaming"
set "LOCALAPPDATA=%BP_V09_PROFILE_ROOT%\Local"
set "TEMP=%BP_V09_PROFILE_ROOT%\Temp"
set "TMP=%TEMP%"
if not exist "%APPDATA%" mkdir "%APPDATA%"
if not exist "%LOCALAPPDATA%" mkdir "%LOCALAPPDATA%"
if not exist "%TEMP%" mkdir "%TEMP%"
if not exist "%~dp0.local-data\evidence" mkdir "%~dp0.local-data\evidence"
set "BP_V09_GODOT=D:\godot\Godot_v4.7.2-stable_win64.exe"
if not exist "%BP_V09_GODOT%" (
 echo Existing Godot 4.7.2 not found. Use tools\run.ps1 -Godot with an installed path.
 pause
 exit /b 1
)
start "" /wait "%BP_V09_GODOT%" --path "%~dp0." --log-file "%~dp0.local-data\evidence\latest-play.log"
if errorlevel 1 pause
endlocal
