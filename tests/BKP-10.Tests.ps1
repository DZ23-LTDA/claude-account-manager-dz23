Describe 'BKP-10 backup contents disclosure' {
    It 'keeps manual, GUI warning and runtime backup scope aligned' {
        $root = Split-Path $PSScriptRoot -Parent
        $manual = [IO.File]::ReadAllText((Join-Path $root 'docs\BACKUP-RESTORE.md'), (New-Object Text.UTF8Encoding($false)))
        $gui = [IO.File]::ReadAllText((Join-Path $root 'claude-contas-gui.ps1'), (New-Object Text.UTF8Encoding($false)))
        $core = [IO.File]::ReadAllText((Join-Path $root 'claude-contas.ps1'), (New-Object Text.UTF8Encoding($false)))
        foreach ($text in @($manual, $gui)) {
            foreach ($term in @('cookies', 'hist', 'config')) {
                if ($text.IndexOf($term, [StringComparison]::OrdinalIgnoreCase) -lt 0) { throw "Backup scope disclosure is missing: $term" }
            }
            if ($text.IndexOf('.dzbackup', [StringComparison]::OrdinalIgnoreCase) -lt 0) { throw 'Protected artifact extension is not disclosed.' }
        }
        if ($core -notmatch '(?i)files = @\(\$fileRecords') { throw 'Runtime manifest does not define the backup contents.' }
        if ($manual -notmatch '(?i)mesmo usuário Windows|same Windows user') { throw 'DPAPI user boundary is missing from the manual.' }
        if ($gui -notmatch '(?i)credenciais locais|local session|credentials') { throw 'Sensitive-data warning is missing from the GUI.' }
    }
}
