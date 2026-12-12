Describe 'V4-003 manual validation runbook' {
    It 'contains the external-validation gates and safety boundaries' {
        $root = Split-Path $PSScriptRoot -Parent
        $runbook = Get-Content -LiteralPath (Join-Path $root 'docs\V4-MANUAL-VALIDATION-RUNBOOK.md') -Raw -Encoding UTF8

        foreach ($section in @('## E1', '## E2', '## EV1', '## EV2', '## EV3', '## EV4', '## EV5', '## EV6', '## EV7', '## EV8', '## EV9', '## EV10', '## EV11', '## EV12')) {
            $runbook | Should -Match ([regex]::Escape($section))
        }
        $runbook | Should -Match '(?i)credenciais'
        $runbook | Should -Match '(?i)127\.0\.0\.1'
        $runbook | Should -Match '(?i)renomear.*modelo|modelo.*renomear'
        $runbook | Should -Match '(?i)BLOCKED_EXTERNAL'
        $runbook | Should -Match '(?i)interface original'
    }
}
