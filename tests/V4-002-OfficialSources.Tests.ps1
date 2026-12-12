Describe 'V4-002 official third-party viability boundary' {
    It 'records the documented 3P gateway without claiming local model parity' {
        $root = Split-Path $PSScriptRoot -Parent
        $document = Get-Content -LiteralPath (Join-Path $root 'planning\V4-OFFICIAL-VIABILITY-SOURCES.md') -Raw -Encoding UTF8

        $document | Should -Match 'Claude Desktop on third-party \(3P\)'
        $document | Should -Match '18426225-move-from-claude-enterprise-to-claude-desktop-on-a-cloud-provider'
        $document | Should -Match '18466110-compare-cloud-providers'
        $document | Should -Match '(?i)legada deste computador'
        $document | Should -Match '(?i)NOT_TESTED'
        $document | Should -Not -Match '(?i)paridade.*(comprovada|concluída|concluida)'
    }
}
