#requires -Version 5.1
[CmdletBinding()]
param(
    [switch]$AsJson,
    [string]$DataRootFixture
)

$ErrorActionPreference = 'Stop'
$localAppData = [Environment]::GetFolderPath('LocalApplicationData')
$roaming = [Environment]::GetFolderPath('ApplicationData')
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
$dataCandidates = @(
    [pscustomobject]@{ path = (Join-Path $roaming 'Claude'); source = 'appdata-roaming'; priority = 20 },
    [pscustomobject]@{ path = (Join-Path $localAppData 'Claude'); source = 'localappdata'; priority = 10 }
)
if ($DataRootFixture) {
    $fixtureFull = [IO.Path]::GetFullPath($DataRootFixture).TrimEnd('\')
    $dataCandidates = @([pscustomobject]@{ path = $fixtureFull; source = 'test-fixture'; priority = 100 }) + $dataCandidates
}
$dataEvidence = foreach ($candidate in $dataCandidates) {
    $candidatePath = [IO.Path]::GetFullPath([string]$candidate.path).TrimEnd('\')
    if (-not (Test-Path -LiteralPath $candidatePath -PathType Container)) { continue }
    $markers = @('Preferences', 'Local State', 'Local Storage', 'Network', 'logs') |
        Where-Object { Test-Path -LiteralPath (Join-Path $candidatePath $_) }
    if (@($markers).Count -gt 0) {
        [pscustomobject]@{ path = $candidatePath; source = $candidate.source; score = ([int]$candidate.priority + @($markers).Count); markers = @($markers) }
    }
}
$effectiveData = @($dataEvidence | Sort-Object score -Descending | Select-Object -First 1)

$result = [pscustomobject]@{
    observed_at_utc = [DateTime]::UtcNow.ToString('o')
    install_kind = $kind
    launcher_path = $launcher
    legacy_root_exists = Test-Path -LiteralPath $legacyRoot
    legacy_launcher_exists = Test-Path -LiteralPath $legacyLauncher
    alias_exists = Test-Path -LiteralPath $alias
    legacy_versions = $legacyVersions
    appx_packages = $appx
    effective_data_root = if ($effectiveData) { $effectiveData.path } else { $null }
    effective_data_root_source = if ($effectiveData) { $effectiveData.source } else { 'not-detected' }
    effective_data_root_markers = if ($effectiveData) { $effectiveData.markers } else { @() }
    data_roots_checked = @(
        (Join-Path $localAppData 'Claude')
        (Join-Path $localAppData 'ClaudeContas')
        (Join-Path $userProfile 'ClaudeContas')
    )
    credential_values_read = $false
    process_started = $false
}

if ($AsJson) { $result | ConvertTo-Json -Depth 6 } else { $result | Format-List }
