Describe 'SUP-04 support and vulnerability policy' {
    It 'contains the critical triage, mitigation and Claude release compatibility cadence' {
        $root=Split-Path $PSScriptRoot -Parent;$text=Get-Content (Join-Path $root 'docs\SUPPORT-POLICY.md') -Raw
        $text|Should -Match '(?i)24\s*h';$text|Should -Match '(?i)72\s*h';$text|Should -Match '(?i)vulnerab|seguran';$text|Should -Match '(?i)cada release|cada versão|compatibilidade';$text|Should -Match '(?i)reavali'
    }
}
