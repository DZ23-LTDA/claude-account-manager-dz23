#requires -Version 5.1
[CmdletBinding()]
param(
    [switch]$AsJson
)

$ErrorActionPreference = 'Stop'
$localAppData = [Environment]::GetFolderPath('LocalApplicationData')
$userProfile = [Environment]::GetFolderPath('UserProfile')
$legacyRoot = Join-Path $localAppData 'AnthropicClaude'
$legacyLauncher = Join-Path $legacyRoot 'claude.exe'
$alias = Join-Path $localAppData 'Microsoft\WindowsApps\claude-desktop.exe'

$legacyVersions = @()
if (Test-Path -LiteralPath $legacyRoot) {
    $legacyVersions = @(Get-ChildItem -LiteralPath $legacyRoot -Directory -Filter 'app-*' -ErrorAction SilentlyContinue |
        Sort-Object Name -Descending |
        ForEach-Object { $_.Name.Substring(4) })
}

$appx = @(Get-AppxPackage -Name '*Claude*' -ErrorAction SilentlyContinue | ForEach-Object {
    [pscustomobject]@{ Name = $_.Name; Version = $_.Version.ToString(); Architecture = $_.Architecture.ToString() }
})
$launcher = if (Test-Path -LiteralPath $alias) { $alias } elseif (Test-Path -LiteralPath $legacyLauncher) { $legacyLauncher } else { $null }
$kind = if ($appx.Count -gt 0) { 'appx' } elseif (Test-Path -LiteralPath $legacyLauncher) { 'legacy' } elseif (Test-Path -LiteralPath $alias) { 'alias-only' } else { 'not-detected' }

$result = [pscustomobject]@{
    observed_at_utc = [DateTime]::UtcNow.ToString('o')
    install_kind = $kind
    launcher_path = $launcher
    legacy_root_exists = Test-Path -LiteralPath $legacyRoot
    legacy_launcher_exists = Test-Path -LiteralPath $legacyLauncher
    alias_exists = Test-Path -LiteralPath $alias
    legacy_versions = $legacyVersions
    appx_packages = $appx
    data_roots_checked = @(
        (Join-Path $localAppData 'Claude')
        (Join-Path $localAppData 'ClaudeContas')
        (Join-Path $userProfile 'ClaudeContas')
    )
    credential_values_read = $false
    process_started = $false
}

if ($AsJson) { $result | ConvertTo-Json -Depth 6 } else { $result | Format-List }
