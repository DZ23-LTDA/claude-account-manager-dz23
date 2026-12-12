$ErrorActionPreference = 'Stop'
function global:Assert-ContainsPattern { param([string]$Text,[string]$Pattern,[string]$Message); if ($Text -notmatch $Pattern) { throw $Message } }
Describe 'INS-05..07 release boundary' {
    It 'documents one per-user installer source and deterministic manifest coverage' {
        $root=Split-Path $PSScriptRoot -Parent;$iss=Get-Content (Join-Path $root 'installer\DZ23.iss') -Raw;$engine=Get-Content (Join-Path $root 'installer\DZ23.Installation.ps1') -Raw
        Assert-ContainsPattern $iss 'PrivilegesRequired=lowest' 'Installer is not user-scoped.'; Assert-ContainsPattern $iss 'Uninstallable=yes' 'Installer is not uninstallable.'; Assert-ContainsPattern $iss 'Source: "\.\.\\(claude-contas|install|uninstall)' 'Installer source coverage is incomplete.'; Assert-ContainsPattern $engine 'install-manifest\.json' 'Manifest handling is missing.'; Assert-ContainsPattern $engine 'CurrentUser' 'Current-user scope is missing.'
    }
    It 'keeps VM, RC5 upgrade and production signing claims explicitly unverified' {
        $root=Split-Path $PSScriptRoot -Parent;$docs=(Get-Content (Join-Path $root 'docs\INSTALL-RELEASE.md') -Raw); Assert-ContainsPattern $docs 'INS-06' 'INS-06 boundary is undocumented.'; Assert-ContainsPattern $docs 'INS-07' 'INS-07 boundary is undocumented.'; Assert-ContainsPattern $docs '(?i)não verificado|not verified' 'Unverified status is not explicit.'; Assert-ContainsPattern $docs '(?i)SmartScreen' 'SmartScreen boundary is undocumented.'
    }
}
