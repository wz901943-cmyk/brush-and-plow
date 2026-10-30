@echo off
setlocal
set "BP_TRIAL_ENGINE=D:\godot\Godot_v4.7.2-stable_win64.exe"
if not exist "%BP_TRIAL_ENGINE%" (
  echo Godot 4.7.2 is required at the configured existing location.
  exit /b 1
)
set "APPDATA=%~dp0.local-data\profiles\play\appdata"
set "LOCALAPPDATA=%~dp0.local-data\profiles\play\localappdata"
set "TEMP=%~dp0.local-data\profiles\play\temp"
set "TMP=%TEMP%"
set "XDG_CACHE_HOME=%~dp0.local-data\profiles\play\cache"
for %%P in ("%APPDATA%" "%LOCALAPPDATA%" "%TEMP%" "%XDG_CACHE_HOME%" "%~dp0.local-data\logs") do if not exist "%%~P" mkdir "%%~P"
if not exist "%~dp0.godot\imported" (
  "%BP_TRIAL_ENGINE%" --headless --accessibility disabled --path "%~dp0." --editor --import --quit --log-file "%~dp0.local-data\logs\first-import.log"
  if errorlevel 1 exit /b 1
)
"%BP_TRIAL_ENGINE%" --path "%~dp0." --log-file "%~dp0.local-data\logs\play.log" %*
exit /b %ERRORLEVEL%
