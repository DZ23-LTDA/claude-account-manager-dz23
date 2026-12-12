$ErrorActionPreference = 'Stop'
Describe 'INS-05..07 release boundary' {
    It 'documents one per-user installer source and deterministic manifest coverage' {
        $root=Split-Path $PSScriptRoot -Parent;$iss=Get-Content (Join-Path $root 'installer\DZ23.iss') -Raw;$engine=Get-Content (Join-Path $root 'installer\DZ23.Installation.ps1') -Raw
        $iss|Should -Match 'PrivilegesRequired=lowest';$iss|Should -Match 'Uninstallable=yes';$iss|Should -Match 'Source: "\.\.\\(claude-contas|install|uninstall)';$engine|Should -Match 'install-manifest\.json';$engine|Should -Match 'CurrentUser'
    }
    It 'keeps VM, RC5 upgrade and production signing claims explicitly unverified' {
        $root=Split-Path $PSScriptRoot -Parent;$docs=(Get-Content (Join-Path $root 'docs\INSTALL-RELEASE.md') -Raw);$docs|Should -Match 'INS-06';$docs|Should -Match 'INS-07';$docs|Should -Match '(?i)não verificado|not verified';$docs|Should -Match '(?i)SmartScreen'
    }
}
