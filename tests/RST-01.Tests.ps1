Describe 'RST-01 authenticate before restore staging' {
    It 'rejects a tampered protected artifact before creating staging' {
        $root = Split-Path $PSScriptRoot -Parent
        $isolated = Join-Path $env:TEMP ('dz23-rst01-' + [guid]::NewGuid().ToString('N'))
        $archive = Join-Path $isolated 'fixture.dzbackup'
        $stage = Join-Path $isolated 'profile.restore-stage'
        try {
            New-Item -ItemType Directory -Path $isolated -Force | Out-Null
            . (Join-Path $root 'claude-contas.ps1') -Versao -DataRoot $isolated -Idioma en | Out-Null
            Protect-BackupBytes ([Text.Encoding]::UTF8.GetBytes('RST-01-fixture')) $archive
            $bytes = [IO.File]::ReadAllBytes($archive)
            $bytes[$bytes.Length - 1] = $bytes[$bytes.Length - 1] -bxor 1
            [IO.File]::WriteAllBytes($archive, $bytes)
            $failedClosed = $false
            try { $null = Open-ProtectedBackup $archive } catch { $failedClosed = $true }
            if (-not $failedClosed) { throw 'Tampered protected artifact was accepted.' }
            if (Test-Path -LiteralPath $stage) { throw 'Staging was created before authentication.' }
            $core = [IO.File]::ReadAllText((Join-Path $root 'claude-contas.ps1'), (New-Object Text.UTF8Encoding($false)))
            $restore = [regex]::Match($core, 'function Restore-Profile\([\s\S]*?\n\}').Value
            if ($restore.IndexOf('Open-ProtectedBackup', [StringComparison]::OrdinalIgnoreCase) -lt 0 -or
                $restore.IndexOf('Open-ProtectedBackup', [StringComparison]::OrdinalIgnoreCase) -gt $restore.IndexOf('New-Item -ItemType Directory -Path $stage', [StringComparison]::OrdinalIgnoreCase)) {
                throw 'Restore creates staging before authenticating the protected artifact.'
            }
        } finally {
            if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
}
