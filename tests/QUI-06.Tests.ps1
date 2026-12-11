$ErrorActionPreference = 'Stop'

Describe 'QUI-06 process-idle evidence boundary' {
    BeforeAll {
        $script:Root = Split-Path $PSScriptRoot -Parent
        $script:CoreText = Get-Content -LiteralPath (Join-Path $script:Root 'claude-contas.ps1') -Raw
    }

    It 'does not use CPU or process timestamps in process identity or close decisions' {
        $functionNames = @(
            'Get-DesktopProcesses', 'Get-MainProcesses', 'Test-SameFolder',
            'Get-InstanceOf', 'Get-DefaultInstance', 'Stop-Tree',
            'Backup-Profile', 'Restore-Profile', 'Invoke-ExcluirDados', 'Invoke-Remover'
        )
        $forbidden = '(?i)ProcessorTime|WorkingSet|TotalProcessorTime|PercentProcessorTime|\bCPU\b|\bStartTime\b|\bCreationTime\b|\bCreationDate\b|LastWriteTime'
        foreach ($name in $functionNames) {
            $start = $script:CoreText.IndexOf("function $name", [StringComparison]::Ordinal)
            $start | Should -BeGreaterThan -1
            $next = $script:CoreText.IndexOf("`nfunction ", $start + 1, [StringComparison]::Ordinal)
            $body = if ($next -gt $start) { $script:CoreText.Substring($start, $next - $start) } else { $script:CoreText.Substring($start) }
            $body | Should -Not -Match $forbidden
        }
    }

    It 'keeps the three documented LastWriteTime uses outside idle proof' {
        $script:CoreText | Should -Match '(?s)function Start-ClaudeWith.*?LastWriteTime.*?Remove-Item'
        $script:CoreText | Should -Match '(?s)function Get-ProfileState.*?LastSeen = .*LastWriteTime'
        $script:CoreText | Should -Match '(?s)function Invoke-Entrar.*?LastWriteTime -gt \$t0'
        ([regex]::Matches($script:CoreText, '(?<!\w)LastWriteTime(?!\w)')).Count | Should -Be 3
    }

    It 'records the bounded code review and its limited conclusion' {
        $review = Get-Content -LiteralPath (Join-Path $script:Root 'planning\reviews\QUI-06-code-review.md') -Raw
        $review | Should -Match '(?i)eeb6e2411885e3da8bf57cb9a503667ba2930151'
        $review | Should -Match '(?i)não são usados como prova|nao sao usados como prova'
        $review | Should -Match '(?i)self-verified'
        $review | Should -Match '(?i)não afirma|nao afirma'
    }
}
