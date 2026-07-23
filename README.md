# Ghost Download Codex Skill

Ghost Download is a Codex skill for Windows that deploys, starts, tests, and calls Ghost Downloader 3 from automation. It can download HTTP and HTTPS files through Ghost Downloader's aria2-compatible JSON-RPC interface, with a reliable PowerShell direct-download fallback.

## What It Includes

- `SKILL.md`: Codex skill instructions.
- `scripts/deploy.ps1`: Finds or installs Ghost Downloader 3 and can start it.
- `scripts/download.ps1`: Downloads a URL to a target directory.
- `scripts/test.ps1`: Runs a local offline smoke test.
- `assets/Ghost-Downloader-v4.1.1-Windows-x86_64-Setup.exe`: Bundled Ghost Downloader installer used by `deploy.ps1`.

## Requirements

- Windows
- PowerShell 5.1 or later
- Codex skills support

Ghost Downloader's aria2-compatible RPC interface may need to be enabled in the Ghost Downloader application settings. The normal workflow uses `-PreferGhost`, which tries Ghost first and falls back to PowerShell if RPC is unavailable.

## Install As A Codex Skill

Copy this folder to your Codex skills directory:

```powershell
Copy-Item -Recurse . "$env:USERPROFILE\.codex\skills\ghost-download"
```

The skill becomes available to Codex on the next turn.

## Deploy Or Start Ghost Downloader

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\deploy.ps1 -Start
```

The deploy script is idempotent. It prefers an existing Ghost Downloader installation. If none is found, it installs the bundled Windows x86_64 installer.

## Download A File

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\download.ps1 `
  -Url "https://example.com/file.zip" `
  -Directory "C:\Downloads" `
  -PreferGhost
```

The script returns compact JSON. Important fields:

- `ok`: whether the script completed successfully.
- `engine`: `ghost` or `powershell`.
- `path`: absolute destination path.
- `ghostError`: Ghost RPC error when fallback was used.

Do not claim Ghost handled a download when `engine` is `powershell`.

## Useful Options

- `-OutputName file.zip`: set the saved file name.
- `-Header "Authorization: Bearer ...","Referer: ..."`: pass request headers.
- `-UserAgent "..."`: override the default browser-like user agent.
- `-PreferGhost`: try Ghost RPC first, then fall back to PowerShell.
- `-RequireGhost`: fail instead of falling back.
- `-Overwrite`: replace an existing target file.
- `-RpcUrl` and `-Token`: use a customized aria2-compatible RPC endpoint.

## Test

Run the offline smoke test:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\test.ps1
```

Expected result:

```json
{"ok":true,"engine":"powershell","path":"...\\received.txt","bytes":34,"ghostError":null}
```

## Safety Notes

- Only download URLs you are authorized to access.
- Do not bypass authentication, access controls, paywalls, DRM, or site terms.
- Treat authorization headers and RPC tokens as secrets.
- Avoid overwriting existing files unless explicitly intended.
