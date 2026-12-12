$ErrorActionPreference = 'Stop'

Describe 'QA-07 soak and UI Automation boundary' {
    It 'requires real duration and UI Automation evidence before approval' {
        $root = Split-Path $PSScriptRoot -Parent
        $doc = Get-Content (Join-Path $root 'planning\reviews\QA-07-soak-ui-automation.md') -Raw
        $doc | Should -Match '24 h'
        $doc | Should -Match 'UI Automation'
        $doc | Should -Match 'NOT_TESTED'
        $doc | Should -Match 'NOT_RELEASE_READY'
    }
}
