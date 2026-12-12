$ErrorActionPreference = 'Stop'

Describe 'QA-08 independent review contract' {
    BeforeAll {
        $root = Split-Path $PSScriptRoot -Parent
        $contract = Get-Content -LiteralPath (Join-Path $root 'planning\QA-08-contract.md') -Raw -Encoding UTF8
        $report = Get-Content -LiteralPath (Join-Path $root 'docs\QA-08-validation.md') -Raw -Encoding UTF8
    }

    It 'defines a deterministic, read-only, synthetic-safe contract and report' {
        foreach ($marker in @(
            'id: QA-08', 'version: 1.0.0', ('Proveni' + [char]0x00EA + 'ncia'), ('Determinismo'),
            'Somente leitura', 'Achado rastreável', 'Reteste', 'Independência',
            'Critérios de reprovação', 'QA08-C01', 'QA08-C05'
        )) {
            $contract | Should -Match ([regex]::Escape($marker))
        }
        foreach ($marker in @(
            'id: QA-08', 'data_origin: repository-docs', 'real_accounts: NOT_RUN',
            'QA08-F001', 'QA08-F002', 'QA08-F003', 'REAL_ACCOUNTS: NOT_RUN',
            'CONTRACT_RESULT: PASS (independent-reviewed)', 'reteste', 'Limites'
        )) {
            $report | Should -Match ([regex]::Escape($marker))
        }
        $contract | Should -Match 'Pester 6\.3\.0'
        $contract | Should -Match 'PowerShell 7'
        $contract | Should -Match 'nenhum relógio, rede, aleatoriedade'
        $contract | Should -Match 'não acessa credenciais'
        $contract | Should -Match 'não altera `planning/REQUIREMENTS\.json`'
        $report | Should -Match 'Não houve acesso a Claude Desktop, contas, credenciais'
        $report | Should -Not -Match '(?i)conta real.*(validad|executad|passou)'
        $report | Should -Not -Match '(?i)Invoke-WebRequest|Start-Process|Get-Credential|ConvertTo-SecureString'
        $contract | Should -Not -Match '(?i)Invoke-WebRequest|Start-Process|Get-Credential|ConvertTo-SecureString'
    }

    It 'keeps the QA-08 contract files in the approved documentation and test paths' {
        $root = Split-Path $PSScriptRoot -Parent
        foreach ($relativePath in @(
            'docs\QA-08-validation.md',
            'planning\QA-08-contract.md',
            'tests\QA-08.Tests.ps1'
        )) {
            $fullPath = Join-Path $root $relativePath
            Test-Path -LiteralPath $fullPath | Should -BeTrue
        }
    }
}
