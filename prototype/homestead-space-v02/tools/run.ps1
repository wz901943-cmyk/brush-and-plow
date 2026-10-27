param(
    [string]$Godot = 'D:\godot\Godot_v4.7.2-stable_win64.exe',
    [switch]$Editor,
    [switch]$Test,
    [switch]$Import,
    [switch]$Telemetry
)
$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
if (-not (Test-Path -LiteralPath $Godot -PathType Leaf)) { throw "Godot executable not found: $Godot. No software will be installed." }
# Process-only environment redirection: do not edit the user's global settings.
$previousAppData = $env:APPDATA
$previousLocalAppData = $env:LOCALAPPDATA
try {
    $env:APPDATA = Join-Path $project '.godot\isolated\Roaming'
    $env:LOCALAPPDATA = Join-Path $project '.godot\isolated\Local'
    New-Item -ItemType Directory -Force -Path $env:APPDATA,$env:LOCALAPPDATA,(Join-Path $project 'evidence') | Out-Null
    $logName = if ($Test) { 'behavior-run.log' } elseif ($Import) { 'import.log' } elseif ($Editor) { 'editor.log' } else { 'latest-run.log' }
    $arguments = @('--path', $project, '--log-file', (Join-Path $project ('evidence\' + $logName)))
    if ($Test) { $arguments += @('--headless', '--fixed-fps', '60', '--script', 'res://tests/run_tests.gd') }
    elseif ($Import) { $arguments += @('--headless', '--editor', '--import', '--quit') }
    elseif ($Editor) { $arguments += '--editor' }
    if ($Telemetry) { $arguments += @('--', '--telemetry') }
    & $Godot @arguments
    if ($LASTEXITCODE -ne 0) { throw "Godot exited with code $LASTEXITCODE. See evidence/$logName." }
}
finally {
    $env:APPDATA = $previousAppData
    $env:LOCALAPPDATA = $previousLocalAppData
}
