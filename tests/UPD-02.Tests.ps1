Describe 'UPD-02 update safety state' {
    It 'fails closed in the CLI, disables the GUI action and documents package hash validation' {
        $root = Split-Path $PSScriptRoot -Parent
        $isolated = Join-Path $env:TEMP ('dz23-upd02-' + [guid]::NewGuid().ToString('N'))
        try {
            New-Item -ItemType Directory -Path $isolated -Force | Out-Null
            . (Join-Path $root 'claude-contas.ps1') -Versao -DataRoot $isolated -Idioma en | Out-Null
            $failedClosed = $false
            try { $null = Update-Tool } catch { $failedClosed = $true }
            if (-not $failedClosed) { throw 'Update-Tool did not fail closed.' }
            $gui = Get-Content -LiteralPath (Join-Path $root 'claude-contas-gui.ps1') -Raw -Encoding UTF8
            $doc = Get-Content -LiteralPath (Join-Path $root 'docs\UPDATES.md') -Raw -Encoding UTF8
            if ($gui -notmatch '(?i)Atualiza.{0,40}(?:remota|externa).{0,40}(?:indispon|control[aá]vel)' -or $gui -notmatch 'IsEnabled\s*=\s*"False"') {
                throw 'GUI does not expose the disabled update state.'
            }
            foreach ($term in @('SHA-256', 'manifesto', 'rollback', 'indispon')) {
                if ($doc.IndexOf($term, [StringComparison]::OrdinalIgnoreCase) -lt 0) { throw "Update procedure is missing: $term" }
            }
        } finally {
            if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
}
