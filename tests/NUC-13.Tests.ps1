$ErrorActionPreference = 'Stop'

Describe 'NUC-13 stack decision boundary' {
    It 'keeps the stack ADR proposed until owner approval and parity evidence exist' {
        $root = Split-Path $PSScriptRoot -Parent
        $doc = Get-Content (Join-Path $root 'planning\reviews\NUC-13-stack-decision.md') -Raw
        $doc | Should -Match 'PROPOSED'
        $doc | Should -Match 'nao aprovado pelo dono|PROPOSED'
        $doc | Should -Match 'BKP-02'
        $doc | Should -Match 'x64 e ARM64'
        $doc | Should -Match 'paridade'
        $doc | Should -Match 'permanece aberto'
    }
}
