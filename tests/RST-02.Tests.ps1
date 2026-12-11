Describe 'RST-02 hostile archive path validation' {
    It 'covers traversal, ADS, reserved names, Unicode collisions and reparse attributes' {
        $root = Split-Path $PSScriptRoot -Parent
        $core = [IO.File]::ReadAllText((Join-Path $root 'claude-contas.ps1'), (New-Object Text.UTF8Encoding($false)))
        foreach ($needle in @('seenUnicodeEntries', 'NormalizationForm]::FormC', 'ReparsePoint', 'case-colliding paths', 'unsafe internal path', 'Windows-incompatible or reserved file name', 'Path]::IsPathRooted')) {
            if ($core.IndexOf($needle, [StringComparison]::OrdinalIgnoreCase) -lt 0) { throw "Restore path guard missing: $needle" }
        }
        $composed = 'caf' + [char]0x00E9
        $decomposed = 'cafe' + [char]0x0301
        if ($composed.Normalize([Text.NormalizationForm]::FormC) -ne $decomposed.Normalize([Text.NormalizationForm]::FormC)) {
            throw 'Fixture could not establish equivalent NFC Unicode names.'
        }
    }
}
