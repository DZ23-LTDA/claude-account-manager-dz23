$ErrorActionPreference = 'Stop'

Describe 'QUI-07 Restart Manager boundary' {
    It 'does not infer Restart Manager integration from a filesystem handle' {
        $root = Split-Path $PSScriptRoot -Parent
        $doc = Get-Content (Join-Path $root 'planning\reviews\QUI-07-restart-manager.md') -Raw
        $fixture = Join-Path $env:TEMP ('dz23-qui07-' + [guid]::NewGuid().ToString('N') + '.tmp')
        $stream = $null
        try {
            $stream = [IO.File]::Open($fixture, [IO.FileMode]::CreateNew, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
            (Test-Path $fixture) | Should -BeTrue
            $doc | Should -Match 'NOT_TESTED'
            $doc | Should -Match 'nao prova|Restart Manager foi consultado'
        } finally {
            if ($stream) { $stream.Dispose() }
            if (Test-Path $fixture) { Remove-Item $fixture -Force }
        }
    }
}
