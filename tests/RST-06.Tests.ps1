Describe 'RST-06 external recreation boundary' {
    It 'aborts the commit when the destination profile is recreated externally' {
        $root = Split-Path $PSScriptRoot -Parent
        $isolated = Join-Path $env:TEMP ('dz23-rst06-' + [guid]::NewGuid().ToString('N'))
        try {
            New-Item -ItemType Directory -Path $isolated -Force | Out-Null
            . (Join-Path $root 'claude-contas.ps1') -Versao -DataRoot $isolated -Idioma en | Out-Null
            $folder = Join-Path $isolated 'profile'
            $stage = Join-Path $isolated 'profile.restore-stage'
            New-Item -ItemType Directory -Path $folder,$stage -Force | Out-Null
            $failedClosed = $false
            try { Assert-RestoreCommitTargetAvailable $folder $stage } catch { $failedClosed = $true }
            if (-not $failedClosed) { throw 'Recreated destination was accepted for restore commit.' }
            Remove-Item -LiteralPath $folder -Recurse -Force
            Assert-RestoreCommitTargetAvailable $folder $stage
        } finally {
            if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
}
