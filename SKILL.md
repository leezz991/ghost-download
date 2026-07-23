---
name: ghost-download
description: Deploy, start, diagnose, and call Ghost Downloader 3 on Windows, then download HTTP/HTTPS files through its aria2-compatible JSON-RPC interface with a reliable direct-download fallback. Use when the user asks to install or deploy Ghost Downloader, let Codex or another AI download a URL, save remote files, batch-download links, test downloader connectivity, or troubleshoot Ghost Downloader RPC.
---

# Ghost Download

Use the bundled PowerShell scripts instead of recreating installation or RPC logic. Resolve all paths relative to this skill directory. Never claim Ghost handled a download when the result reports `engine: powershell`.

## Workflow

1. Confirm the host is Windows and PowerShell 5.1 or later is available.
2. Run `scripts/deploy.ps1` when Ghost Downloader is absent or the user asks to deploy/start it.
3. Run `scripts/download.ps1` for each requested URL. Pass an explicit destination directory whenever the user supplied one.
4. Inspect the returned JSON. Report the absolute `path`, `engine`, and any `ghostError` succinctly.
5. Verify important downloads with `Test-Path`, file size, and a checksum or format-specific check when appropriate.

## Deploy

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File <skill-dir>\scripts\deploy.ps1 -Start
```

The deployment is idempotent. It prefers an existing installation, otherwise silently installs the bundled v4.1.1 Windows x86_64 installer. Use `-ForceInstall` only to repair or replace an existing skill-managed installation.

## Download

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File <skill-dir>\scripts\download.ps1 -Url "https://example.com/file.zip" -Directory "C:\Downloads" -PreferGhost
```

Useful parameters:

- `-OutputName file.zip`: override the URL-derived filename.
- `-Header "Authorization: Bearer ...","Referer: ..."`: send request headers. Treat credentials as secrets and do not echo them.
- `-UserAgent "..."`: override the default browser-like user agent.
- `-PreferGhost`: attempt Ghost RPC first, then safely fall back to PowerShell.
- `-RequireGhost`: fail instead of falling back. Use only when the user explicitly requires Ghost itself.
- `-RpcUrl` and `-Token`: target a customized aria2-compatible endpoint.

Ghost Downloader v4.1.1 may keep its aria2-compatible RPC interface disabled until enabled in the application settings. The normal AI workflow therefore uses `-PreferGhost`: it starts Ghost, probes RPC, and falls back without losing the requested download. The JSON result identifies which engine actually ran.

## Test

Run the self-contained local smoke test; it does not require internet access:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File <skill-dir>\scripts\test.ps1
```

For an external test, use a URL authorized by the user. Do not bypass authentication, access controls, paywalls, DRM, or site terms. Avoid overwriting an existing file unless the user approved it; the download script rejects existing targets unless `-Overwrite` is passed.
