Describe 'UPC-01 Claude version change detection' {
    It 'records the observed version, runs the smoke on change, and skips it when unchanged' {
        $root = Split-Path $PSScriptRoot -Parent
        $isolated = Join-Path $env:TEMP ('dz23-upc01-' + [guid]::NewGuid().ToString('N'))
        try {
            New-Item -ItemType Directory -Path $isolated -Force | Out-Null
            $shortcut = Join-Path $isolated 'principal.lnk'
            New-Item -ItemType File -Path $shortcut -Force | Out-Null
            . (Join-Path $root 'claude-contas.ps1') -Versao -DataRoot $isolated -Idioma en | Out-Null
            # Keep the fixture independent of any VIA-01 environment left by
            # another test file in the shared Pester process.
            $DefaultProfileDir = Join-Path $isolated 'principal'
            $PerfisDir = Join-Path $isolated 'perfis'
            New-Item -ItemType Directory -Path $DefaultProfileDir,$PerfisDir -Force | Out-Null
            $cfg = Get-Config
            $cfg.ultimaVersaoClaude = 'fixture-old'
            Save-Config $cfg

            function Get-ClaudeVersion { 'fixture-new' }
            function Get-ClaudeLauncher { [pscustomobject]@{ Path = 'fixture.exe'; Kind = 'fixture' } }
            function Get-ShortcutPaths([string]$name) { ,$shortcut }
            $script:smokeCount = 0
            function Invoke-Testar { $script:smokeCount++; return $true }

            Invoke-Manutencao
            $afterChange = Get-Config
            if ($script:smokeCount -ne 1) { throw 'Version change did not trigger exactly one smoke test.' }
            if ($afterChange.ultimaVersaoClaude -ne 'fixture-new') { throw 'Successful smoke did not record the new version.' }
            if ([string]::IsNullOrWhiteSpace([string]$afterChange.ultimoTeste) -or $afterChange.ultimoTeste -notmatch 'fixture-new') {
                throw 'Version change was not recorded in the last-test field.'
            }

            Invoke-Manutencao
            if ($script:smokeCount -ne 1) { throw 'Unchanged version triggered another smoke test.' }
        } finally {
            Remove-Item Function:\Get-ClaudeVersion,Function:\Get-ClaudeLauncher,Function:\Get-ShortcutPaths,Function:\Invoke-Testar -ErrorAction SilentlyContinue
            if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
}
