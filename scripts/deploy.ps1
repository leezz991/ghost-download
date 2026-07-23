[CmdletBinding()]
param(
    [string]$InstallDirectory = (Join-Path $env:LOCALAPPDATA "Programs\GhostDownloader"),
    [switch]$Start,
    [switch]$ForceInstall
)

$ErrorActionPreference = "Stop"
$skillRoot = Split-Path -Parent $PSScriptRoot
$installer = Join-Path $skillRoot "assets\Ghost-Downloader-v4.1.1-Windows-x86_64-Setup.exe"

$candidates = @(
    (Join-Path $InstallDirectory "Ghost-Downloader-3.exe"),
    (Join-Path $env:LOCALAPPDATA "Programs\Ghost Downloader 3\Ghost-Downloader-3.exe"),
    (Join-Path $env:LOCALAPPDATA "Ghost Downloader 3\Ghost-Downloader-3.exe"),
    (Join-Path $env:ProgramFiles "Ghost Downloader 3\Ghost-Downloader-3.exe")
)

$executable = $candidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if ($ForceInstall -or -not $executable) {
    if (-not (Test-Path -LiteralPath $installer)) {
        throw "Bundled installer is missing: $installer"
    }
    New-Item -ItemType Directory -Force -Path $InstallDirectory | Out-Null
    $arguments = @("/VERYSILENT", "/SUPPRESSMSGBOXES", "/NORESTART", "/DIR=$InstallDirectory")
    $process = Start-Process -FilePath $installer -ArgumentList $arguments -Wait -PassThru
    if ($process.ExitCode -ne 0) {
        throw "Ghost Downloader installer exited with code $($process.ExitCode)."
    }
    $executable = Get-ChildItem -LiteralPath $InstallDirectory -Filter "Ghost-Downloader-3.exe" -Recurse -File |
        Select-Object -First 1 -ExpandProperty FullName
    if (-not $executable) {
        throw "Installation completed but Ghost-Downloader-3.exe was not found under $InstallDirectory."
    }
}

if ($Start -and -not (Get-Process -Name "Ghost-Downloader-3" -ErrorAction SilentlyContinue)) {
    Start-Process -FilePath $executable | Out-Null
}

[pscustomobject]@{
    ok = $true
    executable = $executable
    started = [bool]$Start
} | ConvertTo-Json -Compress
