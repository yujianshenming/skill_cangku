---
name: repair-codex-bundled-plugins
description: Repair and verify Codex bundled control plugins when Browser, Chrome, or Computer Use disappear from the Codex plugin UI, vanish shortly after startup, fail to expose tools, or break after a Codex desktop update on Windows.
---

# Repair Codex Bundled Plugins

## Purpose

Use this skill when Codex bundled plugins such as Browser, Chrome, or Computer Use appear briefly and then disappear, are enabled in `config.toml` but not available in the session, or stop working after a Codex desktop update.

This failure is often caused by the `openai-bundled` marketplace source under `.codex\.tmp\bundled-marketplaces` being refreshed into a partial directory. Fix the durable source and the cache `latest` junctions, not only the temporary directory.

## Workflow

1. Check current state:
   - Confirm `C:\Users\<user>\.codex\plugins\cache\openai-bundled` exists.
   - Check `C:\Users\<user>\.codex\config.toml` for:
     - `[marketplaces.openai-bundled]`
     - `[plugins."browser@openai-bundled"] enabled = true`
     - `[plugins."chrome@openai-bundled"] enabled = true`
     - `[plugins."computer-use@openai-bundled"] enabled = true`
   - Inspect `.codex\.tmp\bundled-marketplaces\openai-bundled\plugins`. If it contains only `chrome`, or is missing `browser` / `computer-use`, treat it as a stale or partial refresh.

2. Run the bundled repair script:
   ```powershell
   powershell -ExecutionPolicy Bypass -File C:\Users\<user>\.codex\skills\repair-codex-bundled-plugins\scripts\Repair-CodexBundledPlugins.ps1
   ```

3. Ask the user to fully quit and reopen Codex if the current conversation still does not expose Browser, Chrome, or Computer Use capabilities. Plugin tool availability is loaded at session start.

4. Verify runtime behavior:
   - Browser: use the Browser skill path to open `https://example.com` and read title `Example Domain`.
   - Chrome: use the Chrome plugin path to connect to the extension, open `https://example.com`, and read title `Example Domain`.
   - Computer Use: run the Computer Use bootstrap and call `sky.list_apps()`. Any non-error app list means the Windows helper is reachable.

## What The Script Does

The script performs these repairs:

- Finds the installed Codex desktop bundled marketplace source under `C:\Program Files\WindowsApps\OpenAI.Codex_*\app\resources\plugins\openai-bundled`.
- Creates a stable marketplace at:
  `C:\Users\<user>\.codex\plugins\fixed-openai-bundled-marketplace`
- Populates that stable marketplace with `browser`, `chrome`, `computer-use`, and `latex` when present.
- Ensures plugin caches exist under:
  `C:\Users\<user>\.codex\plugins\cache\openai-bundled\<plugin>\<version>`
- Repoints each plugin's `latest` junction to the stable cached version, not to `.tmp\bundled-marketplaces`.
- Updates `[marketplaces.openai-bundled].source` in `config.toml` to the stable marketplace.
- Rehydrates the current `.tmp\bundled-marketplaces\openai-bundled` directory so the running app can recover without waiting for a restart.

## Safety Notes

- Do not use `git reset`, system restore, or WindowsApps edits.
- Do not delete the plugin cache. If a non-junction `latest` directory exists, back it up before replacing it.
- Expect Chrome `extension-host.exe` to be locked while Chrome or Codex is running. The script avoids relying on the temporary Chrome host copy.
- If Chrome control still fails after plugin repair, tell the user to reconnect or reinstall the Codex Chrome Extension from the Codex plugin UI.

## Useful Manual Checks

List bundled marketplace plugins:
```powershell
Get-ChildItem -Directory -Force "$env:USERPROFILE\.codex\.tmp\bundled-marketplaces\openai-bundled\plugins" |
  Select-Object Name, LastWriteTime
```

Check stable `latest` junctions:
```powershell
foreach ($p in 'browser','chrome','computer-use') {
  Get-Item -Force "$env:USERPROFILE\.codex\plugins\cache\openai-bundled\$p\latest" |
    Select-Object FullName, LinkType, Target
}
```

Check enabled config:
```powershell
Select-String -Path "$env:USERPROFILE\.codex\config.toml" `
  -Pattern 'marketplaces.openai-bundled|source =|plugins\."(browser|chrome|computer-use)@openai-bundled"'
```
