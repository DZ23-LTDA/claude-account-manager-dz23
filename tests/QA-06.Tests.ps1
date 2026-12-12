$ErrorActionPreference = 'Stop'

Describe 'QA-06 performance baseline boundary' {
    It 'does not treat absent product samples as a passing performance gate' {
        $root = Split-Path $PSScriptRoot -Parent
        $doc = Get-Content (Join-Path $root 'planning\reviews\QA-06-performance-baseline.md') -Raw
        ([regex]::Matches($doc, 'NOT_RUN')).Count | Should -BeGreaterThan 0
        $doc | Should -Match '30 amostras'
        $doc | Should -Match 'NOT_TESTED'
        $doc | Should -Match 'nao deve ser promovido|promovido por este documento'
    }
}
