Describe 'BKP-01 no plaintext backup artifact' {
    It 'does not leave the fixture marker in any file while protecting bytes' {
        $root = Split-Path $PSScriptRoot -Parent
        $isolated = Join-Path $env:TEMP ('dz23-bkp01-' + [guid]::NewGuid().ToString('N'))
        $protectedPath = Join-Path $isolated 'fixture.dzbackup'
        $marker = 'DZ23-PLAINTEXT-MARKER-BKP01'
        try {
            New-Item -ItemType Directory -Path $isolated -Force | Out-Null
            . (Join-Path $root 'claude-contas.ps1') -Versao -DataRoot $isolated -Idioma en | Out-Null
            $expected = [Text.Encoding]::UTF8.GetBytes($marker)
            $plain = [byte[]]$expected.Clone()
            Protect-BackupBytes -plain $plain -destination $protectedPath
            $files = @(Get-ChildItem -LiteralPath $isolated -File -Recurse -Force)
            if (@($files | Where-Object { $_.Extension -ieq '.zip' -or $_.Name -like '*.partial-*' }).Count -ne 0) {
                throw 'A readable ZIP or partial artifact was left on disk.'
            }
            foreach ($file in $files) {
                $text = [Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($file.FullName))
                if ($text.Contains($marker)) { throw "Plaintext marker leaked to $($file.Name)." }
            }
        } finally {
            if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }

    It 'builds the profile archive in memory before DPAPI publication' {
        $root = Split-Path $PSScriptRoot -Parent
        $core = [IO.File]::ReadAllText((Join-Path $root 'claude-contas.ps1'), (New-Object Text.UTF8Encoding($false)))
        $body = [regex]::Match($core, 'function Backup-Profile\(\[string\]\$nome\) \{(?<body>[\s\S]*?)\n\}').Groups['body'].Value
        if ($body -notmatch '(?i)MemoryStream' -or
            $body -notmatch '(?i)Protect-BackupBytes \$zipBytes' -or
            $body -match '(?i)File\]::Open\(\$tmp|Protect-BackupFile \$tmp') {
            throw 'Backup path does not prove in-memory creation before protection.'
        }
    }
}
