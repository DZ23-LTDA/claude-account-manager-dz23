Describe 'QUI-03 mutation rechecks' {
    It 'rechecks process state before restore commit and protected deletion' {
        $root = Split-Path $PSScriptRoot -Parent
        $core = [IO.File]::ReadAllText((Join-Path $root 'claude-contas.ps1'), (New-Object Text.UTF8Encoding($false)))
        $restore = [regex]::Match($core, 'function Restore-Profile\([\s\S]*?\n\}').Value
        if ($restore.IndexOf("$journal.state = 'SWAPPING'", [StringComparison]::OrdinalIgnoreCase) -lt 0) { throw 'Restore does not journal SWAPPING before commit.' }
        if ($restore.IndexOf('Assert-ProfileClosed $folder', [StringComparison]::OrdinalIgnoreCase) -lt 0) { throw 'Restore has no pre-commit process recheck.' }
        if ($restore.IndexOf('Move-Item -LiteralPath $stage', [StringComparison]::OrdinalIgnoreCase) -lt 0) { throw 'Restore commit move is missing.' }
        $delete = [regex]::Match($core, 'function Invoke-ExcluirDados\([\s\S]*?\n\}').Value
        if ($delete.IndexOf('Assert-ProfileClosed $candidate', [StringComparison]::OrdinalIgnoreCase) -lt 0 -or
            $delete.IndexOf('Remove-Item -LiteralPath $candidate', [StringComparison]::OrdinalIgnoreCase) -lt 0) {
            throw 'Protected deletion does not recheck process state before mutation.'
        }
    }
}
