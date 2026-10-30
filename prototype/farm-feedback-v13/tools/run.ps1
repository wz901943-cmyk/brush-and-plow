param(
    [ValidateSet('Play','Import','LegacyItems','LegacyFarm','Models','Scene','ReviewFaults','RecoveryStartup','ClickUpgrade','PrepareClick','TableCorner','TableStartup','Hud','Calendar','Icons','Aspect','FarmArt','Feedback','Editor')][string]$Mode = 'Play',
    [string]$Profile = '',
    [string]$Godot = 'D:\godot\Godot_v4.7.2-stable_win64.exe',
    [switch]$QA,
    [ValidateSet('zh','en')][string]$Language = 'zh'
)
$ErrorActionPreference = 'Stop'
$project = [IO.Path]::GetFullPath((Split-Path -Parent $PSScriptRoot))
if ($Profile -eq '') { $Profile = if ($Mode -eq 'Play') { 'play-farm-feedback-v13' } else { 'test-' + $Mode.ToLowerInvariant() + '-' + [DateTime]::UtcNow.ToString('yyyyMMddTHHmmssfff') + '-' + $PID } }
if ($Profile -notmatch '^[A-Za-z0-9_-]{1,80}$') { throw 'Invalid local profile name.' }
if (-not (Test-Path -LiteralPath $Godot -PathType Leaf)) { throw 'Existing Godot not found. No software will be installed.' }
$previous = @{APPDATA=$env:APPDATA;LOCALAPPDATA=$env:LOCALAPPDATA;TEMP=$env:TEMP;TMP=$env:TMP;BP_V09_PROFILE_ROOT=$env:BP_V09_PROFILE_ROOT;BP_V09_PROFILE=$env:BP_V09_PROFILE}
$started = [DateTime]::UtcNow
try {
    $profileRoot = Join-Path $project ('.local-data\profiles\' + $Profile)
    $env:APPDATA = Join-Path $profileRoot 'Roaming'
    $env:LOCALAPPDATA = Join-Path $profileRoot 'Local'
    $env:TEMP = Join-Path $profileRoot 'Temp'
    $env:TMP = $env:TEMP
    $env:BP_V09_PROFILE_ROOT = $profileRoot
    $env:BP_V09_PROFILE = $Profile
    $evidence = Join-Path $project '.local-data\evidence'
    New-Item -ItemType Directory -Force -Path $env:APPDATA,$env:LOCALAPPDATA,$env:TEMP,$evidence | Out-Null
    $log = Join-Path $evidence ($Profile + '.log')
    $arguments = @('--path',$project,'--log-file',$log)
    $headless = $Mode -notin @('Play','Editor')
    if ($Mode -eq 'Import') { $arguments += @('--headless','--editor','--import','--quit') }
    elseif ($headless) {
        $script = @{LegacyItems='res://tests/item_model_test.gd';LegacyFarm='res://tests/farm_model_test.gd';Models='res://tests/test_models.gd';Scene='res://tests/test_scene.gd';ReviewFaults='res://tests/test_review_regressions.gd';RecoveryStartup='res://tests/test_recovery_startup.gd';ClickUpgrade='res://tests/test_click_upgrade.gd';PrepareClick='res://tests/prepare_click_native.gd';TableCorner='res://tests/test_table_corner.gd';TableStartup='res://tests/test_table_startup.gd';Hud='res://tests/test_compact_hud.gd';Calendar='res://tests/test_calendar.gd';Icons='res://tests/test_calendar_icons.gd';Aspect='res://tests/test_viewport_aspect.gd';FarmArt='res://tests/test_farm_patch_art.gd';Feedback='res://tests/test_farm_feedback.gd'}[$Mode]
        $arguments += @('--headless','--audio-driver','Dummy','--fixed-fps','60','--script',$script)
    } elseif ($Mode -eq 'Editor') { $arguments += '--editor' }
    $userArgs = @('--language=' + $Language)
    if ($QA) { $userArgs += '--qa' }
    $arguments += @('--') + $userArgs
    $quoted = $arguments | ForEach-Object { '"' + $_.Replace('"','\"') + '"' }
    $style = if ($headless) { 'Hidden' } else { 'Normal' }
    $engine = Start-Process -FilePath $Godot -ArgumentList $quoted -WorkingDirectory $project -WindowStyle $style -PassThru
    $receiptPath = Join-Path $evidence ('launch-' + $Profile + '.json')
    $receipt = @{mode=$Mode;profile=$Profile;pid=$engine.Id;project=$project;log=$log;appdata=$env:APPDATA;localappdata=$env:LOCALAPPDATA;temp=$env:TEMP;started_utc=$started.ToString('o');headless=$headless;language=$Language;qa=[bool]$QA}
    $receipt | ConvertTo-Json | Set-Content -LiteralPath $receiptPath -Encoding UTF8
    $engine.WaitForExit()
    $receipt.engine_exit_code = $engine.ExitCode
    $receipt.finished_utc = [DateTime]::UtcNow.ToString('o')
    $receipt | ConvertTo-Json | Set-Content -LiteralPath $receiptPath -Encoding UTF8
    Write-Output ($Mode + ': engine exit ' + $engine.ExitCode + ' | profile=' + $Profile)
    if ($engine.ExitCode -ne 0) { throw ('Godot failed; see ' + $log) }
}
finally {
    $env:APPDATA=$previous.APPDATA; $env:LOCALAPPDATA=$previous.LOCALAPPDATA; $env:TEMP=$previous.TEMP; $env:TMP=$previous.TMP
    $env:BP_V09_PROFILE_ROOT=$previous.BP_V09_PROFILE_ROOT; $env:BP_V09_PROFILE=$previous.BP_V09_PROFILE
}

