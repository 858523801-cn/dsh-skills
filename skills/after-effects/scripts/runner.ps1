# runner.ps1 - Windows runner for AE ExtendScript (After Effects 2025+)
# Usage: powershell -NoProfile -ExecutionPolicy Bypass -File runner.ps1 [-Check] [-Background] <script.jsx> [args-json]
#
# The AE executable path is read from ae-path.txt (UTF-8) next to this file.
param(
    [switch]$Check,
    [switch]$Background,
    [switch]$Attempt,
    [string]$ScriptPath,
    [string]$ArgsJson
)

$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$pathFile = Join-Path $here 'ae-path.txt'
$AeExe = if (Test-Path $pathFile) { [IO.File]::ReadAllText($pathFile, [Text.Encoding]::UTF8).Trim() } else { '' }
$TempDir = $env:TEMP
$ArgsFile = Join-Path $TempDir 'ae-assistant-args.json'
$ResultFile = Join-Path $TempDir 'ae-assistant-result.json'
$LogFile = Join-Path $TempDir 'ae-assistant-log.txt'
$PollSeconds = if ($Background) { 15 } else { 180 }

function Log($m) {
    Add-Content -Path $LogFile -Value ("[{0}] {1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $m) -Encoding UTF8
}

if ($Check) {
    "ae_path_file=$pathFile"
    "ae_exe=$AeExe"
    "ae_exists=$(Test-Path $AeExe)"
    if (Test-Path $AeExe) { "ae_version=$((Get-Item $AeExe).VersionInfo.FileVersion)" }
    exit 0
}

if (-not $ScriptPath) { Write-Error 'missing script path'; exit 2 }
if (-not (Test-Path $ScriptPath)) { Write-Error "script not found: $ScriptPath"; exit 2 }
if (-not (Test-Path $AeExe)) { Write-Error "AfterFX.exe not found: $AeExe"; exit 3 }

$ScriptPath = (Resolve-Path $ScriptPath).Path

$existing = Get-Process -Name 'AfterFX' -ErrorAction SilentlyContinue
if ($existing -and -not $Attempt) {
    Write-Output '{"error":{"code":"AE_RUNNING","message":"After Effects is already running; -r does not deliver scripts to an existing instance. Close AE (save first), or use File > Scripts > Run Script File."}}'
    exit 5
}

if ($ArgsJson) { [IO.File]::WriteAllText($ArgsFile, $ArgsJson, (New-Object Text.UTF8Encoding($false))) } else { Remove-Item $ArgsFile -ErrorAction SilentlyContinue }
Remove-Item $ResultFile -ErrorAction SilentlyContinue
Log "RUN $ScriptPath"

$runPath = $ScriptPath
if ($runPath -match ' ') {
    $fso = New-Object -ComObject Scripting.FileSystemObject
    $runPath = $fso.GetFile($runPath).ShortPath
}
Start-Process -FilePath $AeExe -ArgumentList @('-r', $runPath) -WorkingDirectory (Split-Path $AeExe -Parent) | Out-Null

$deadline = (Get-Date).AddSeconds($PollSeconds)
while ((Get-Date) -lt $deadline) {
    if (Test-Path $ResultFile) {
        Start-Sleep -Milliseconds 150
        $txt = [IO.File]::ReadAllText($ResultFile, [Text.Encoding]::UTF8)
        Log "OK bytes=$($txt.Length)"
        Write-Output $txt
        exit 0
    }
    Start-Sleep -Milliseconds 250
}

Log 'TIMEOUT'
Write-Error "Timed out after $PollSeconds s waiting for $ResultFile"
exit 4
