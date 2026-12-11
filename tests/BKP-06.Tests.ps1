Describe 'BKP-06 archive resource limits' {
    It 'guards backup and restore against entries, expansion, depth and staging exhaustion' {
        $root = Split-Path $PSScriptRoot -Parent
        $core = [IO.File]::ReadAllText((Join-Path $root 'claude-contas.ps1'), (New-Object Text.UTF8Encoding($false)))
        $backup = [regex]::Match($core, 'function Backup-Profile\(\[string\]\$nome\) \{(?<body>[\s\S]*?)\n\}').Groups['body'].Value
        $restore = [regex]::Match($core, 'function Restore-Profile\(\[string\]\$nome, \[string\]\$archivePath\) \{(?<body>[\s\S]*?)\n\}').Groups['body'].Value
        foreach ($needle in @('50000', '10737418240', '67108864', 'profundidade', 'zipMemory.Length')) {
            if ($backup.IndexOf($needle, [StringComparison]::OrdinalIgnoreCase) -lt 0) { throw "Backup guard missing: $needle" }
        }
        foreach ($needle in @('entryCount', 'compressedBytes', '1000', 'segments.Count -gt 64', 'AvailableFreeSpace', 'remainingBytes')) {
            if ($restore.IndexOf($needle, [StringComparison]::OrdinalIgnoreCase) -lt 0) { throw "Restore guard missing: $needle" }
        }
    }
}
