[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"
$testRoot = Join-Path ([IO.Path]::GetTempPath()) ("ghost-download-test-" + [guid]::NewGuid().ToString("N"))
$sourceRoot = Join-Path $testRoot "source"
$destinationRoot = Join-Path $testRoot "download"
$listener = $null

try {
    New-Item -ItemType Directory -Force -Path $sourceRoot, $destinationRoot | Out-Null
    $expected = "ghost-download skill smoke test"
    [IO.File]::WriteAllText((Join-Path $sourceRoot "hello.txt"), $expected, [Text.Encoding]::UTF8)

    $portProbe = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback, 0)
    $portProbe.Start()
    $port = ([Net.IPEndPoint]$portProbe.LocalEndpoint).Port
    $portProbe.Stop()
    $baseUrl = "http://127.0.0.1:$port/"
    $listener = [Net.HttpListener]::new()
    $listener.Prefixes.Add($baseUrl)
    $listener.Start()
    $server = $listener.GetContextAsync()

    $downloadJob = Start-Job -ScriptBlock {
        param($script, $directory, $url)
        & $script -Url $url -Directory $directory -OutputName "received.txt"
    } -ArgumentList (Join-Path $PSScriptRoot "download.ps1"), $destinationRoot, ($baseUrl + "hello.txt")

    $context = $server.GetAwaiter().GetResult()
    $bytes = [IO.File]::ReadAllBytes((Join-Path $sourceRoot "hello.txt"))
    $context.Response.ContentLength64 = $bytes.Length
    $context.Response.OutputStream.Write($bytes, 0, $bytes.Length)
    $context.Response.Close()

    Wait-Job $downloadJob -Timeout 15 | Out-Null
    $output = Receive-Job $downloadJob
    if ($downloadJob.State -ne "Completed") { throw "Download job did not complete: $($downloadJob.State)" }
    $actual = [IO.File]::ReadAllText((Join-Path $destinationRoot "received.txt"), [Text.Encoding]::UTF8)
    if ($actual -ne $expected) { throw "Downloaded content did not match the source." }
    $output
} finally {
    if ($listener) { $listener.Close() }
    if ($downloadJob) { Remove-Job $downloadJob -Force -ErrorAction SilentlyContinue }
    if (Test-Path -LiteralPath $testRoot) { Remove-Item -LiteralPath $testRoot -Recurse -Force }
}
