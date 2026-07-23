[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [ValidatePattern('^https?://')]
    [string]$Url,
    [string]$OutputName,
    [string]$Directory = (Join-Path ([Environment]::GetFolderPath('UserProfile')) "Downloads"),
    [string[]]$Header = @(),
    [string]$UserAgent = "Mozilla/5.0 (Windows NT 10.0; Win64; x64)",
    [switch]$PreferGhost,
    [switch]$RequireGhost,
    [switch]$Overwrite,
    [string]$RpcUrl = "http://127.0.0.1:16800/jsonrpc",
    [string]$Token = "",
    [int]$TimeoutSeconds = 60
)

$ErrorActionPreference = "Stop"
New-Item -ItemType Directory -Force -Path $Directory | Out-Null
$Directory = (Resolve-Path -LiteralPath $Directory).Path

if (-not $OutputName) {
    $OutputName = [IO.Path]::GetFileName(([Uri]$Url).LocalPath)
    if (-not $OutputName) { $OutputName = "download.bin" }
}
if ($OutputName -ne [IO.Path]::GetFileName($OutputName)) {
    throw "OutputName must be a file name, not a path."
}

$target = Join-Path $Directory $OutputName
if ((Test-Path -LiteralPath $target) -and -not $Overwrite) {
    throw "Target already exists: $target. Pass -Overwrite to replace it."
}

$ghostError = $null
if ($PreferGhost -or $RequireGhost) {
    try {
        & (Join-Path $PSScriptRoot "deploy.ps1") -Start | Out-Null
        $probeParams = @()
        if ($Token) { $probeParams += "token:$Token" }
        $probe = @{ jsonrpc = "2.0"; id = "ghost-probe"; method = "aria2.getVersion"; params = $probeParams } |
            ConvertTo-Json -Depth 6
        Invoke-RestMethod -Uri $RpcUrl -Method Post -ContentType "application/json" -Body $probe -TimeoutSec 5 | Out-Null

        $options = @{ dir = $Directory; out = $OutputName; header = $Header; "user-agent" = $UserAgent }
        $rpcParams = @()
        if ($Token) { $rpcParams += "token:$Token" }
        $rpcParams += ,@($Url)
        $rpcParams += $options
        $request = @{ jsonrpc = "2.0"; id = "ghost-add-uri"; method = "aria2.addUri"; params = $rpcParams } |
            ConvertTo-Json -Depth 10
        $response = Invoke-RestMethod -Uri $RpcUrl -Method Post -ContentType "application/json" -Body $request -TimeoutSec 10
        [pscustomobject]@{ ok = $true; engine = "ghost"; path = $target; gid = $response.result; queued = $true } |
            ConvertTo-Json -Compress
        exit 0
    } catch {
        $ghostError = $_.Exception.Message
        if ($RequireGhost) { throw "Ghost RPC download failed: $ghostError" }
    }
}

$headers = @{}
foreach ($line in $Header) {
    $parts = $line -split ":", 2
    if ($parts.Count -ne 2 -or -not $parts[0].Trim()) { throw "Invalid header format. Use 'Name: Value'." }
    $headers[$parts[0].Trim()] = $parts[1].Trim()
}

$temporary = "$target.part"
try {
    Invoke-WebRequest -Uri $Url -OutFile $temporary -Headers $headers -UserAgent $UserAgent -TimeoutSec $TimeoutSeconds
    Move-Item -LiteralPath $temporary -Destination $target -Force
} catch {
    if (Test-Path -LiteralPath $temporary) { Remove-Item -LiteralPath $temporary -Force }
    throw
}

[pscustomobject]@{
    ok = $true
    engine = "powershell"
    path = $target
    bytes = (Get-Item -LiteralPath $target).Length
    ghostError = $ghostError
} | ConvertTo-Json -Compress
