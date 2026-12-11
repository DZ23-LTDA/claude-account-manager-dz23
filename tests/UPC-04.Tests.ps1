$ErrorActionPreference = 'Stop'

Describe 'UPC-04 update safety boundary' {
    BeforeAll {
        $script:Root = Split-Path $PSScriptRoot -Parent
        $script:CoreText = Get-Content -LiteralPath (Join-Path $script:Root 'claude-contas.ps1') -Raw -Encoding UTF8
    }

    It 'keeps the remote update path fail-closed and free of system mutation' {
        $names = @('Get-RemoteScript', 'Update-Tool', 'Invoke-DailyUpdateCheck')
        $forbidden = '(?i)taskkill|Stop-Process|Start-Process|netsh|firewall|Set-ExecutionPolicy|Add-MpPreference|Remove-MpPreference|Copy-Item|Move-Item|Remove-Item|Invoke-WebRequest|Invoke-RestMethod'
        foreach ($name in $names) {
            $start = $script:CoreText.IndexOf("function $name", [StringComparison]::Ordinal)
            $start | Should -BeGreaterThan -1
            $next = $script:CoreText.IndexOf("`nfunction ", $start + 1, [StringComparison]::Ordinal)
            $body = if ($next -gt $start) { $script:CoreText.Substring($start, $next - $start) } else { $script:CoreText.Substring($start) }
            $body | Should -Not -Match $forbidden
        }
        $updateBody = [regex]::Match($script:CoreText, '(?s)function Update-Tool.*?(?=\r?\nfunction |\r?\n# )').Value
        $updateBody | Should -Match '(?i)throw'
        $updateBody | Should -Match '(?i)indispon|disabled|unavailable'
    }

    It 'records the bounded review and its scope limitation' {
        $review = Get-Content -LiteralPath (Join-Path $script:Root 'planning\reviews\UPC-04-update-safety-review.md') -Raw -Encoding UTF8
        $review | Should -Match '(?i)3ed4239'
        $review | Should -Match '(?i)firewall'
        $review | Should -Match '(?i)fluxos distintos|distinct flows'
        $review | Should -Match '(?i)self-verified'
    }
}
