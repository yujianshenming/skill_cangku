param(
  [string]$CodexHome = $(if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $env:USERPROFILE ".codex" }),
  [string]$AppBundledMarketplace = ""
)

$ErrorActionPreference = "Stop"

function Write-Step($Message) {
  Write-Host "[repair-codex-bundled-plugins] $Message"
}

function Invoke-RobocopySafe($Source, $Destination, [switch]$Mirror) {
  if (-not (Test-Path -LiteralPath $Source)) {
    throw "Missing source: $Source"
  }
  New-Item -ItemType Directory -Path $Destination -Force | Out-Null
  $mode = if ($Mirror) { "/MIR" } else { "/E" }
  & robocopy $Source $Destination $mode /R:0 /W:0 /NFL /NDL /NJH /NJS /NP | Out-Null
  $code = $LASTEXITCODE
  if ($code -ge 8) {
    throw "robocopy failed with exit code $code from '$Source' to '$Destination'"
  }
}

function Get-PluginVersion($PluginRoot) {
  $manifest = Join-Path $PluginRoot ".codex-plugin\plugin.json"
  if (-not (Test-Path -LiteralPath $manifest)) {
    throw "Missing plugin manifest: $manifest"
  }
  $json = Get-Content -Raw -LiteralPath $manifest | ConvertFrom-Json
  if (-not $json.version) {
    throw "Missing version in manifest: $manifest"
  }
  return [string]$json.version
}

function Remove-LinkOrBackup($Path) {
  if (-not (Test-Path -LiteralPath $Path)) {
    return
  }
  $item = Get-Item -LiteralPath $Path -Force
  if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
    [System.IO.Directory]::Delete($Path)
    return
  }
  $backup = "$Path.backup-$(Get-Date -Format yyyyMMdd-HHmmss)"
  Move-Item -LiteralPath $Path -Destination $backup -Force
  Write-Step "Backed up non-junction latest directory to $backup"
}

function Set-TomlOpenAiBundledSource($ConfigPath, $StableMarketplace) {
  if (-not (Test-Path -LiteralPath $ConfigPath)) {
    throw "Missing config.toml: $ConfigPath"
  }

  $desiredSource = "source = '\\?\$StableMarketplace'"
  $lines = [System.Collections.Generic.List[string]]::new()
  (Get-Content -LiteralPath $ConfigPath) | ForEach-Object { [void]$lines.Add($_) }

  $sectionIndex = -1
  for ($i = 0; $i -lt $lines.Count; $i++) {
    if ($lines[$i] -eq "[marketplaces.openai-bundled]") {
      $sectionIndex = $i
      break
    }
  }

  if ($sectionIndex -lt 0) {
    $lines.Insert(0, "")
    $lines.Insert(0, $desiredSource)
    $lines.Insert(0, 'source_type = "local"')
    $lines.Insert(0, ('last_updated = "' + (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ") + '"'))
    $lines.Insert(0, "[marketplaces.openai-bundled]")
  } else {
    $nextSection = $lines.Count
    for ($i = $sectionIndex + 1; $i -lt $lines.Count; $i++) {
      if ($lines[$i] -match '^\[.+\]$') {
        $nextSection = $i
        break
      }
    }

    $sourceLine = -1
    for ($i = $sectionIndex + 1; $i -lt $nextSection; $i++) {
      if ($lines[$i] -match '^source\s*=') {
        $sourceLine = $i
        break
      }
    }
    if ($sourceLine -ge 0) {
      $lines[$sourceLine] = $desiredSource
    } else {
      $lines.Insert($nextSection, $desiredSource)
    }
  }

  $plugins = @("browser", "chrome", "computer-use")
  foreach ($plugin in $plugins) {
    $header = "[plugins.`"$plugin@openai-bundled`"]"
    $found = $false
    for ($i = 0; $i -lt $lines.Count; $i++) {
      if ($lines[$i] -eq $header) {
        $found = $true
        $nextSection = $lines.Count
        for ($j = $i + 1; $j -lt $lines.Count; $j++) {
          if ($lines[$j] -match '^\[.+\]$') {
            $nextSection = $j
            break
          }
        }
        $enabledLine = -1
        for ($j = $i + 1; $j -lt $nextSection; $j++) {
          if ($lines[$j] -match '^enabled\s*=') {
            $enabledLine = $j
            break
          }
        }
        if ($enabledLine -ge 0) {
          $lines[$enabledLine] = "enabled = true"
        } else {
          $lines.Insert($nextSection, "enabled = true")
        }
        break
      }
    }
    if (-not $found) {
      $lines.Add("")
      $lines.Add($header)
      $lines.Add("enabled = true")
    }
  }

  Set-Content -LiteralPath $ConfigPath -Value $lines -Encoding UTF8
}

$CodexHome = (Resolve-Path -LiteralPath $CodexHome).Path
$cacheRoot = Join-Path $CodexHome "plugins\cache\openai-bundled"
$stableMarketplace = Join-Path $CodexHome "plugins\fixed-openai-bundled-marketplace"
$configPath = Join-Path $CodexHome "config.toml"
$tmpMarketplace = Join-Path $CodexHome ".tmp\bundled-marketplaces\openai-bundled"

if (-not $AppBundledMarketplace) {
  $processCandidates = Get-Process -Name "Codex" -ErrorAction SilentlyContinue |
    Where-Object { $_.Path } |
    ForEach-Object {
      $appDir = Split-Path -Parent $_.Path
      Join-Path $appDir "resources\plugins\openai-bundled"
    } |
    Where-Object { Test-Path -LiteralPath $_ }

  $packageCandidates = Get-ChildItem -Directory -Force "C:\Program Files\WindowsApps" -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -like "OpenAI.Codex_*" } |
    ForEach-Object { Join-Path $_.FullName "app\resources\plugins\openai-bundled" } |
    Where-Object { Test-Path -LiteralPath $_ }

  $combinedCandidates = @()
  $combinedCandidates += @($processCandidates)
  $combinedCandidates += @($packageCandidates)
  $candidates = @($combinedCandidates | Select-Object -Unique | Sort-Object -Descending)
  if (-not $candidates -or $candidates.Count -eq 0) {
    throw "Could not find OpenAI Codex bundled marketplace under WindowsApps"
  }
  $AppBundledMarketplace = $candidates[0]
}

$AppBundledMarketplace = (Resolve-Path -LiteralPath $AppBundledMarketplace).Path
Write-Step "Using app bundled marketplace: $AppBundledMarketplace"

$sourcePlugins = Join-Path $AppBundledMarketplace "plugins"
$sourceMarketplaceJson = Join-Path $AppBundledMarketplace ".agents\plugins\marketplace.json"
if (-not (Test-Path -LiteralPath $sourceMarketplaceJson)) {
  throw "Missing marketplace.json: $sourceMarketplaceJson"
}

New-Item -ItemType Directory -Path (Join-Path $stableMarketplace ".agents\plugins") -Force | Out-Null
New-Item -ItemType Directory -Path (Join-Path $stableMarketplace "plugins") -Force | Out-Null
Copy-Item -LiteralPath $sourceMarketplaceJson -Destination (Join-Path $stableMarketplace ".agents\plugins") -Force

$controlPlugins = @("browser", "chrome", "computer-use")
foreach ($plugin in $controlPlugins) {
  $sourceRoot = Join-Path $sourcePlugins $plugin
  if (-not (Test-Path -LiteralPath $sourceRoot)) {
    throw "Bundled plugin source not found: $sourceRoot"
  }

  $version = Get-PluginVersion $sourceRoot
  $cacheVersionRoot = Join-Path (Join-Path $cacheRoot $plugin) $version
  if (-not (Test-Path -LiteralPath (Join-Path $cacheVersionRoot ".codex-plugin\plugin.json"))) {
    Write-Step "Rebuilding cache for $plugin $version"
    Invoke-RobocopySafe -Source $sourceRoot -Destination $cacheVersionRoot
  }

  $stablePluginRoot = Join-Path (Join-Path $stableMarketplace "plugins") $plugin
  Write-Step "Syncing stable marketplace plugin $plugin $version"
  Invoke-RobocopySafe -Source $cacheVersionRoot -Destination $stablePluginRoot -Mirror

  $latest = Join-Path (Join-Path $cacheRoot $plugin) "latest"
  Remove-LinkOrBackup $latest
  New-Item -ItemType Junction -Path $latest -Target $cacheVersionRoot | Out-Null
}

$latexSource = Join-Path $sourcePlugins "latex"
if (Test-Path -LiteralPath $latexSource) {
  Write-Step "Syncing optional latex bundled plugin"
  Invoke-RobocopySafe -Source $latexSource -Destination (Join-Path (Join-Path $stableMarketplace "plugins") "latex") -Mirror
}

Write-Step "Updating config.toml"
Set-TomlOpenAiBundledSource -ConfigPath $configPath -StableMarketplace $stableMarketplace

if (Test-Path -LiteralPath $tmpMarketplace) {
  Write-Step "Rehydrating current temporary marketplace"
  New-Item -ItemType Directory -Path $tmpMarketplace -Force | Out-Null
  Invoke-RobocopySafe -Source (Join-Path $stableMarketplace ".agents") -Destination (Join-Path $tmpMarketplace ".agents") -Mirror
  foreach ($plugin in @("browser", "computer-use", "latex")) {
    $src = Join-Path (Join-Path $stableMarketplace "plugins") $plugin
    if (Test-Path -LiteralPath $src) {
      Invoke-RobocopySafe -Source $src -Destination (Join-Path (Join-Path $tmpMarketplace "plugins") $plugin) -Mirror
    }
  }
  $chromeSrc = Join-Path (Join-Path $stableMarketplace "plugins") "chrome"
  $chromeDst = Join-Path (Join-Path $tmpMarketplace "plugins") "chrome"
  if (Test-Path -LiteralPath $chromeSrc) {
    New-Item -ItemType Directory -Path $chromeDst -Force | Out-Null
    foreach ($child in Get-ChildItem -LiteralPath $chromeSrc -Force | Where-Object { $_.Name -ne "extension-host" }) {
      Copy-Item -LiteralPath $child.FullName -Destination $chromeDst -Recurse -Force
    }
  }
}

Write-Step "Verification"
foreach ($plugin in $controlPlugins) {
  $latest = Get-Item -LiteralPath (Join-Path (Join-Path $cacheRoot $plugin) "latest") -Force
  $stableManifest = Join-Path (Join-Path (Join-Path $stableMarketplace "plugins") $plugin) ".codex-plugin\plugin.json"
  [PSCustomObject]@{
    Plugin = $plugin
    LatestLinkType = $latest.LinkType
    LatestTarget = ($latest.Target -join ";")
    StableManifest = (Test-Path -LiteralPath $stableManifest)
  }
}

Write-Step "Done. Fully quit and reopen Codex if plugin tools are not visible in the current conversation."
