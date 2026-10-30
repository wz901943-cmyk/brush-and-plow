@echo off
setlocal
if not defined BP_VISUAL_PROFILE set "BP_VISUAL_PROFILE=play-visual-v10"
set "BP_VISUAL_PROFILE_ROOT=%~dp0.local-data\profiles\%BP_VISUAL_PROFILE%"
set "APPDATA=%BP_VISUAL_PROFILE_ROOT%\Roaming"
set "LOCALAPPDATA=%BP_VISUAL_PROFILE_ROOT%\Local"
set "TEMP=%BP_VISUAL_PROFILE_ROOT%\Temp"
set "TMP=%TEMP%"
if not exist "%APPDATA%" mkdir "%APPDATA%"
if not exist "%LOCALAPPDATA%" mkdir "%LOCALAPPDATA%"
if not exist "%TEMP%" mkdir "%TEMP%"
if not exist "%~dp0.local-data\evidence" mkdir "%~dp0.local-data\evidence"
set "BP_VISUAL_GODOT=D:\godot\Godot_v4.7.2-stable_win64.exe"
if not exist "%BP_VISUAL_GODOT%" (
 echo Installed Godot 4.7.2 not found. Nothing was installed.
 pause
 exit /b 1
)
if not exist "%~dp0.godot\imported" set "BP_VISUAL_FORCE_IMPORT=1"
if "%BP_VISUAL_FORCE_IMPORT%"=="1" (
 start "" /wait "%BP_VISUAL_GODOT%" --path "%~dp0." --headless --editor --import --quit --log-file "%~dp0.local-data\evidence\launcher-import.log"
 if errorlevel 1 exit /b 1
)
start "" /wait "%BP_VISUAL_GODOT%" --path "%~dp0." --log-file "%~dp0.local-data\evidence\latest-play.log" %*
exit /b %errorlevel%

