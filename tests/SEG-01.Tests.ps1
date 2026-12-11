$ErrorActionPreference = 'Stop'

Describe 'SEG-01 reviewed STRIDE threat model' {
    It 'covers the six STRIDE categories and seven mandatory scenarios without claiming control efficacy' {
        $root = Split-Path $PSScriptRoot -Parent
        $model = Get-Content -LiteralPath (Join-Path $root 'planning\THREAT-MODEL.md') -Raw -Encoding UTF8
        $review = Get-Content -LiteralPath (Join-Path $root 'planning\reviews\SEG-01-independent-review.md') -Raw -Encoding UTF8

        foreach ($category in @('Spoofing','Tampering','Repudiation','Information Disclosure','Denial of Service','Elevation of Privilege')) {
            $pattern = [regex]::Escape($category)
            $model | Should -Match $pattern
        }
        foreach ($scenario in @('Mesmo','Outro','Arquivo malicioso','Rede hostil','Atualiza','Corrida','Crash/')) {
            $pattern = [regex]::Escape($scenario)
            $model | Should -Match $pattern
        }
        ([regex]::Matches($model, '(?m)^\| `(?:S|T|R|I|D|E)-\d{2}` \|')).Count | Should -Be 22
        ([regex]::Matches($model, '(?m)^\| `(?:S|T|R|I|D|E)-\d{2}` \|[^\r\n]*\| `(?:OD|OD)-\d{2}`')).Count | Should -BeGreaterThan 0
        $model | Should -Match '(?i)Estado atual'
        $model | Should -Match '(?i)DOCUMENTO_COMPLETO'
        $review | Should -Match '(?i)Poincare'
        $review | Should -Match '(?i)DOCUMENTO_REVISADO_COM_LIMITACOES'
        $review | Should -Match '(?i)does not prove control efficacy'
    }
}
