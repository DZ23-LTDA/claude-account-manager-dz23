$ErrorActionPreference = 'Stop'

Describe 'UI-10 resource metrics identity gate' {
    BeforeAll {
        $root = Split-Path $PSScriptRoot -Parent
        $text = Get-Content -LiteralPath (Join-Path $root 'claude-contas-gui.ps1') -Raw -Encoding UTF8
        $match = [regex]::Match($text, '(?s)(function Get-UiResourceMetrics\([\s\S]*?\n\})')
        if (-not $match.Success) { throw 'UI-10 resource function could not be isolated.' }
        . ([scriptblock]::Create("function Get-UiText([string]`$key) { if (`$key -eq 'Unavailable') { return 'Indisponível' } return `$key }`n" + $match.Groups[1].Value))
    }

    It 'shows unavailable without a live QUI identity, including plausible numeric fields' {
        $probe = [pscustomobject]@{ State = 'OPEN'; IdentityState = 'DESCONHECIDA'; IdentitySource = 'QUI'; CpuPercent = '18.5'; WorkingSetBytes = '104857600' }
        $metrics = Get-UiResourceMetrics $probe
        $metrics.Available | Should -BeFalse
        $metrics.Cpu | Should -Be 'Indisponível'
        $metrics.Ram | Should -Be 'Indisponível'
    }

    It 'does not expose numbers unless the exact profile identity is confirmed by QUI' {
        $confirmed = [pscustomobject]@{ State = 'OPEN'; IdentityState = 'CONFIRMADA'; IdentitySource = 'QUI'; CpuPercent = '18.5'; WorkingSetBytes = '104857600' }
        $metrics = Get-UiResourceMetrics $confirmed
        $metrics.Available | Should -BeTrue
        $metrics.Cpu | Should -Match '18[,.]5%'
        $metrics.Ram | Should -Match '100 MB'
        $missingMeasurement = Get-UiResourceMetrics ([pscustomobject]@{ State = 'OPEN'; IdentityState = 'CONFIRMADA'; IdentitySource = 'QUI' })
        $missingMeasurement.Available | Should -BeFalse
        $missingMeasurement.Cpu | Should -Be 'Indisponível'
    }

    It 'renders CPU and RAM columns in the profile grid and never invents row values' {
        $text | Should -Match 'Binding="\{Binding cpu\}"'
        $text | Should -Match 'Binding="\{Binding ram\}"'
        $text | Should -Match 'Get-UiResourceMetrics \$probe'
        $text | Should -Match 'cpu=\$metrics\.Cpu;ram=\$metrics\.Ram'
        $text | Should -Match 'IDENTITY_NOT_CONFIRMED'
    }
}
