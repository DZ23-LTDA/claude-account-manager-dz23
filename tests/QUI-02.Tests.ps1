Describe 'QUI-02 fail-closed process inspection' {
    It 'turns process inspection failure into a mutation-blocking error' {
        $root = Split-Path $PSScriptRoot -Parent
        $isolated = Join-Path $env:TEMP ('dz23-qui02-' + [guid]::NewGuid().ToString('N'))
        try {
            New-Item -ItemType Directory -Path $isolated -Force | Out-Null
            . (Join-Path $root 'claude-contas.ps1') -Versao -DataRoot $isolated -Idioma en | Out-Null
            function global:Get-CimInstance { throw 'fixture inspection failure' }
            $blocked = $false
            try { $null = Get-DesktopProcesses } catch { $blocked = $true }
            if (-not $blocked) { throw 'Process inspection failure did not fail closed.' }
            $body = [IO.File]::ReadAllText((Join-Path $root 'claude-contas.ps1'), (New-Object Text.UTF8Encoding($false)))
            if ($body -notmatch '(?i)Assert-ProfileClosed[\s\S]*Get-DesktopProcesses') { throw 'Mutation path is not guarded by process inspection.' }
        } finally {
            Remove-Item Function:\Get-CimInstance -ErrorAction SilentlyContinue
            if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
}
