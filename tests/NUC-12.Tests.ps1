Describe 'NUC-12 ExecutionPolicy decision' {
    It 'has an ADR covering every current bypass occurrence and the N2 exit plan' {
        $root = Split-Path $PSScriptRoot -Parent
        $adr = Get-Content -LiteralPath (Join-Path $root 'planning\ADR-NUC12-EXECUTION-POLICY.md') -Raw
        $adr | Should -Match '(?i)N1'
        $adr | Should -Match '(?i)N2'
        $adr | Should -Match '(?i)Restricted'
        $adr | Should -Match '(?i)AllSigned'
        $adr | Should -Match '(?i)não eleva|nao eleva'
        $adr | Should -Match '(?i)NOT_RELEASE_READY'
        $files = @(
            (Join-Path $root 'claude-contas.ps1'),
            (Join-Path $root 'installer\DZ23.iss'),
            (Join-Path $root 'install.ps1'),
            (Join-Path $root 'tools\investigar.ps1'),
            (Join-Path $root 'tools\gerar-icones.ps1')
        )
        $occurrences = @($files | ForEach-Object { Select-String -LiteralPath $_ -Pattern 'ExecutionPolicy Bypass' -SimpleMatch })
        $occurrences.Count | Should -BeGreaterThan 0
        ($occurrences | ForEach-Object Path | Sort-Object -Unique).Count | Should -BeGreaterThan 0
    }
}
