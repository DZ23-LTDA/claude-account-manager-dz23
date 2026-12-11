$ErrorActionPreference = 'Stop'

Describe 'VIA-07 Anthropic terms review' {
    It 'ships official sources, a dated conservative conclusion and owner confirmation gate' {
        $root = Split-Path $PSScriptRoot -Parent
        $note = Get-Content -LiteralPath (Join-Path $root 'docs\ANTHROPIC-TERMS.md') -Raw -Encoding UTF8
        $adr = Get-Content -LiteralPath (Join-Path $root 'planning\ADR-VIA07-TERMS-MULTIPLE-ACCOUNTS.md') -Raw -Encoding UTF8

        $note | Should -Match 'https://www\.anthropic\.com/legal'
        $note | Should -Match 'https://assets\.claude\.com/.+\.pdf'
        $note | Should -Match '2026-12-11'
        $note | Should -Match '(?i)does not declare'
        $note | Should -Match '(?i)credenciais'
        $note | Should -Match '(?i)automatizado|automated'
        $adr | Should -Match '(?i)CONDITIONAL|OWNER_CONFIRMATION_REQUIRED'
        $adr | Should -Match '(?i)this is not legal advice'
    }
}
