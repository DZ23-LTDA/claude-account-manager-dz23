$ErrorActionPreference = 'Stop'

Describe 'QA-05 environment matrix boundary' {
    It 'keeps unexecuted environments explicit and rejects implicit promotion' {
        $root = Split-Path $PSScriptRoot -Parent
        $doc = Get-Content (Join-Path $root 'planning\reviews\QA-05-environment-matrix.md') -Raw
        $doc | Should -Match 'NOT_TESTED'
        $doc | Should -Match 'VM limpa'
        $doc | Should -Match 'ARM64'
        $doc | Should -Match 'QA-05.*bloqueado|QA-05.*permanece bloqueado'
    }
}
