Describe 'BKP-05 DPAPI CurrentUser protection' {
    It 'roundtrips protected backup bytes and rejects tampering' {
        $root = Split-Path $PSScriptRoot -Parent
        $isolated = Join-Path $env:TEMP ('dz23-bkp05-' + [guid]::NewGuid().ToString('N'))
        $protectedPath = Join-Path $isolated 'fixture.dzbackup'
        try {
            New-Item -ItemType Directory -Path $isolated -Force | Out-Null
            # -Versao loads the functions and returns before the interactive entry point.
            . (Join-Path $root 'claude-contas.ps1') -Versao -DataRoot $isolated -Idioma en | Out-Null
            $expected = [Text.Encoding]::UTF8.GetBytes('DZ23-BKP-05-fixture-payload')
            $plain = [byte[]]$expected.Clone()
            Protect-BackupBytes -plain $plain -destination $protectedPath
            if (-not (Test-Path -LiteralPath $protectedPath -PathType Leaf)) { throw 'Protected artifact was not created.' }
            $stream = Open-ProtectedBackup $protectedPath
            try {
                $actual = New-Object byte[] ([int]$stream.Length)
                [void]$stream.Read($actual, 0, $actual.Length)
            } finally { $stream.Dispose() }
            if (-not [System.Linq.Enumerable]::SequenceEqual($actual, $expected)) { throw 'DPAPI roundtrip changed the payload.' }

            $tampered = [IO.File]::ReadAllBytes($protectedPath)
            $tampered[0] = $tampered[0] -bxor 1
            [IO.File]::WriteAllBytes($protectedPath, $tampered)
            $failedClosed = $false
            try { $null = Open-ProtectedBackup $protectedPath } catch { $failedClosed = $true }
            if (-not $failedClosed) { throw 'Tampered protected backup was accepted.' }
        } finally {
            if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }

    It 'binds the product protection path to CurrentUser' {
        $root = Split-Path $PSScriptRoot -Parent
        $core = [IO.File]::ReadAllText((Join-Path $root 'claude-contas.ps1'), (New-Object Text.UTF8Encoding($false)))
        if ($core -notmatch 'ProtectedData\]::Protect\([\s\S]*?DataProtectionScope\]::CurrentUser' -or
            $core -notmatch 'ProtectedData\]::Unprotect\([\s\S]*?DataProtectionScope\]::CurrentUser') {
            throw 'Product backup path is not bound to DPAPI CurrentUser.'
        }
    }
}
