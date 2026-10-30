param(
    [string]$Godot = 'D:\godot\Godot_v4.7.2-stable_win64.exe',
    [switch]$Editor,
    [switch]$Test,
    [switch]$Import,
    [switch]$Telemetry,
    [switch]$WindowTest,
    [switch]$ProceduralAudio
)
$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
if (-not (Test-Path -LiteralPath $Godot -PathType Leaf)) { throw "Godot executable not found: $Godot. No software will be installed." }
# Process-only environment redirection: do not edit the user's global settings.
$previousAppData = $env:APPDATA
$previousLocalAppData = $env:LOCALAPPDATA
try {
    $profileName = if ($WindowTest) { 'isolated-window-test-' + $PID } else { 'isolated' }
    $env:APPDATA = Join-Path $project ('.godot\' + $profileName + '\Roaming')
    $env:LOCALAPPDATA = Join-Path $project ('.godot\' + $profileName + '\Local')
    New-Item -ItemType Directory -Force -Path $env:APPDATA,$env:LOCALAPPDATA,(Join-Path $project 'evidence') | Out-Null
    $logName = if ($Test) { 'behavior-run.log' } elseif ($Import) { 'import.log' } elseif ($WindowTest) { 'window-watering-run-' + $PID + '.log' } elseif ($Editor) { 'editor.log' } else { 'latest-run.log' }
    $arguments = @('--path', $project, '--log-file', (Join-Path $project ('evidence\' + $logName)))
    if ($Test) { $arguments += @('--headless', '--fixed-fps', '60', '--script', 'res://tests/run_tests.gd') }
    elseif ($Import) { $arguments += @('--headless', '--editor', '--import', '--quit') }
    elseif ($Editor) { $arguments += '--editor' }
    $userArguments = @()
    if ($Telemetry) { $userArguments += '--telemetry' }
    if ($WindowTest) { $userArguments += '--window-test' }
    if ($ProceduralAudio) { $userArguments += '--procedural-water-audio' }
    if ($userArguments.Count -gt 0) { $arguments += @('--') + $userArguments }
    # Windows GUI executables do not reliably populate LASTEXITCODE in Windows
    # PowerShell. Wait on our own process and inspect that process's exit code.
    $quotedArguments = $arguments | ForEach-Object { '"' + $_.Replace('"', '\"') + '"' }
    $startOptions = @{ FilePath = $Godot; ArgumentList = $quotedArguments; WorkingDirectory = $project; Wait = $true; PassThru = $true }
    $startOptions.WindowStyle = if ($Test -or $Import) { 'Hidden' } else { 'Normal' }
    $engineProcess = Start-Process @startOptions
    if ($engineProcess.ExitCode -ne 0) { throw "Godot exited with code $($engineProcess.ExitCode). See evidence/$logName." }
}
finally {
    $env:APPDATA = $previousAppData
    $env:LOCALAPPDATA = $previousLocalAppData
}
