$ErrorActionPreference = 'Stop'

Describe 'VIA-05 version compatibility gate' {
    It 'blocks multiple profiles and destructive entry points on an unknown or failed smoke' {
        $root = Split-Path $PSScriptRoot -Parent
        $isolated = Join-Path $env:TEMP ('dz23-via05-' + [guid]::NewGuid().ToString('N'))
        $profile = $null
        try {
            New-Item -ItemType Directory -Path $isolated -Force | Out-Null
            . (Join-Path $root 'claude-contas.ps1') -Versao -DataRoot $isolated -TestMode -Idioma en | Out-Null
            $TestMode = $true
            $DefaultProfileDir = Join-Path $isolated 'principal'
            $PerfisDir = Join-Path $isolated 'perfis'
            New-Item -ItemType Directory -Path $DefaultProfileDir,$PerfisDir -Force | Out-Null

            $profile = Join-Path $PerfisDir 'Cliente'
            New-Item -ItemType Directory -Path $profile -Force | Out-Null
            $cfg = Get-Config
            $cfg.contas = @([pscustomobject]@{ id = ([guid]::NewGuid().ToString()); nome = 'Cliente'; numero = 2; cor = '#111111'; pasta = $profile })
            $cfg.ultimaVersaoClaude = 'fixture-old'
            Save-Config $cfg

            $script:fixtureVersion = ''
            function Get-ClaudeVersion { return $script:fixtureVersion }
            function Get-ClaudeLauncher { [pscustomobject]@{ Path = 'fixture.exe'; Kind = 'fixture' } }
            $script:smokeCalls = 0
            function Invoke-Testar { $script:smokeCalls++; return $false }

            (Invoke-VersionCompatibilityGate -Quiet) | Should -BeFalse
            $script:smokeCalls | Should -Be 0
            (Get-Config).ultimaVersaoClaude | Should -Be 'fixture-old'

            $script:fixtureVersion = 'fixture-new'
            (Invoke-VersionCompatibilityGate -Quiet) | Should -BeFalse
            $script:smokeCalls | Should -Be 1
            (Get-Config).ultimaVersaoClaude | Should -Be 'fixture-old'
            (Invoke-AbrirTodas) | Should -BeFalse
            (Test-Path -LiteralPath (Join-Path $isolated 'test-launches.json')) | Should -BeFalse

            $command = "-NoProfile -ExecutionPolicy Bypass -File `"$(Join-Path $root 'claude-contas.ps1')`" -AbrirTodas -TestMode -DataRoot `"$isolated`" -Idioma en"
            $null = & powershell.exe -NoProfile -ExecutionPolicy Bypass -Command $command 2>&1
            $LASTEXITCODE | Should -Be 1

            function Invoke-VersionCompatibilityGate { return $false }
            $ConfirmarExclusao = $true
            { Assert-VersionCompatibilityForMutation } | Should -Throw '*VIA-05*'
            { Restore-Profile 'Cliente' (Join-Path $isolated 'missing.dzbackup') } | Should -Throw '*VIA-05*'
            { Invoke-Remover 'Cliente' } | Should -Throw '*VIA-05*'
            { Invoke-ExcluirDados 'Cliente' } | Should -Throw '*VIA-05*'
            (Get-Config).contas.Count | Should -Be 1
            (Test-Path -LiteralPath $profile -PathType Container) | Should -BeTrue
        } finally {
            Remove-Item Function:\Get-ClaudeVersion,Function:\Get-ClaudeLauncher,Function:\Invoke-Testar,Function:\Invoke-VersionCompatibilityGate -ErrorAction SilentlyContinue
            if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
}
