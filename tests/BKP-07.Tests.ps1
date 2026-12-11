Describe 'BKP-07 disposable backup exclusions' {
    It 'documents and enforces the default cache and log exclusion list' {
        $root = Split-Path $PSScriptRoot -Parent
        $core = [IO.File]::ReadAllText((Join-Path $root 'claude-contas.ps1'), (New-Object Text.UTF8Encoding($false)))
        $manual = [IO.File]::ReadAllText((Join-Path $root 'docs\BACKUP-RESTORE.md'), (New-Object Text.UTF8Encoding($false)))
        foreach ($name in @('Cache', 'Code Cache', 'GPUCache', 'DawnCache', 'Crashpad', 'logs', 'blob_storage', 'CacheStorage')) {
            if ($core.IndexOf($name, [StringComparison]::OrdinalIgnoreCase) -lt 0) { throw "Runtime exclusion is missing: $name" }
            if ($manual.IndexOf($name, [StringComparison]::OrdinalIgnoreCase) -lt 0) { throw "Manual exclusion is missing: $name" }
        }
        if ($core.IndexOf('Test-BackupExcludedItem', [StringComparison]::OrdinalIgnoreCase) -lt 0) { throw 'Backup does not filter excluded items.' }
    }
}
