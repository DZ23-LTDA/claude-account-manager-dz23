$ErrorActionPreference = 'Stop'

Describe 'QUI-07 Restart Manager integration' {
    It 'reports the test host that holds a registered file without touching Claude processes' {
        $root = Split-Path $PSScriptRoot -Parent
        $isolated = Join-Path $env:TEMP ('dz23-qui07-integration-' + [guid]::NewGuid().ToString('N'))
        $stream = $null
        try {
            New-Item -ItemType Directory -Path $isolated -Force | Out-Null
            . (Join-Path $root 'claude-contas.ps1') -Versao -DataRoot $isolated -TestMode -Idioma en | Out-Null
            $folder = Join-Path $isolated 'profile'
            $fixture = Join-Path $folder 'in-use.txt'
            New-Item -ItemType Directory -Path $folder -Force | Out-Null
            Set-Content -LiteralPath $fixture -Value 'fixture' -Encoding UTF8
            $stream = [IO.File]::Open($fixture, [IO.FileMode]::Open, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)

            $owners = @(Get-RestartManagerOwners @($fixture))
            $owners.Count | Should -BeGreaterThan 0
            @($owners | Where-Object { $_.ProcessId -eq $PID }).Count | Should -BeGreaterThan 0

            function Get-DesktopProcesses { @() }
            $TestMode = $false
            { Assert-ProfileClosed $folder } | Should -Throw '*Restart Manager*'
        } finally {
            if ($stream) { $stream.Dispose() }
            Remove-Item Function:\Get-DesktopProcesses -ErrorAction SilentlyContinue
            if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
}
