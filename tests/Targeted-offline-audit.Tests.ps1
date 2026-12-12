$ErrorActionPreference = 'Stop'

Describe 'Targeted offline audit contract' {
    BeforeAll {
        $root = Split-Path $PSScriptRoot -Parent
        $script:report = Get-Content (Join-Path $root 'planning\reviews\2026-12-12-targeted-audit-bkp09-upd08-ins06-ins07-seg05-qa05-qa06-qa07.md') -Raw -Encoding UTF8
    }

    It 'covers exactly the requested requirements and preserves their external limits' {
        foreach ($id in @('BKP-09','UPD-08','INS-06','INS-07','SEG-05','QA-05','QA-06','QA-07')) {
            $script:report | Should -Match ("\| " + [regex]::Escape($id) + " \|")
            $script:report | Should -Match ([regex]::Escape($id) + '.*NOT_STARTED')
        }
        $script:report | Should -Match 'endpoint e certificado reais'
        $script:report | Should -Match 'VM limpa'
        $script:report | Should -Match '30 amostras'
        $script:report | Should -Match '24 horas'
        $script:report | Should -Match 'ownerAcceptance'
    }

    It 'does not present fixture-only checks as release evidence' {
        $script:report | Should -Match 'Conclus.o:'
        $script:report | Should -Match 'fixture assinada/injetada'
        $script:report | Should -Match 'EVIDENCE: `Invoke-Pester`'
        $script:report | Should -Match 'NOT_RELEASE_READY'
        $script:report | Should -Not -Match 'todos os oito.*VERIFIED'
    }
}
