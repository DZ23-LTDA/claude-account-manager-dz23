Describe 'BKP-04 streaming backup and restore' {
    It 'roundtrips a controlled 1 GiB fixture without loading it into memory' {
        $root = Split-Path $PSScriptRoot -Parent
        $isolated = Join-Path $env:TEMP ('dz23-bkp04-' + [guid]::NewGuid().ToString('N'))
        $profileFile = Join-Path (Join-Path $isolated 'principal') 'stream-fixture.bin'
        $size = [long]1GB
        $backupPath = $null
        try {
            New-Item -ItemType Directory -Path (Split-Path $profileFile -Parent) -Force | Out-Null
            $fixture = [IO.FileStream]::new($profileFile, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write, [IO.FileShare]::None, 1048576, [IO.FileOptions]::SequentialScan)
            $random = [Security.Cryptography.RandomNumberGenerator]::Create()
            $buffer = New-Object byte[] (1MB)
            try {
                for ($block = 0; $block -lt 1024; $block++) {
                    $random.GetBytes($buffer)
                    $fixture.Write($buffer, 0, $buffer.Length)
                }
                $fixture.Flush($true)
            } finally { $random.Dispose(); [Array]::Clear($buffer, 0, $buffer.Length); $fixture.Dispose() }

            . (Join-Path $root 'claude-contas.ps1') -Versao -TestMode -DataRoot $isolated -Idioma en | Out-Null
            # The fixture is isolated; do not inspect or touch the user's real
            # Claude processes while measuring the streaming implementation.
            Set-Item -Path Function:\Assert-ProfileClosed -Value { param([string]$Folder) }
            $before = (Get-Process -Id $PID).WorkingSet64
            $peakBeforeBackup = (Get-Process -Id $PID).PeakWorkingSet64
            $backupPath = Backup-Profile 'Principal'
            $afterBackup = (Get-Process -Id $PID).WorkingSet64
            $peakAfterBackup = (Get-Process -Id $PID).PeakWorkingSet64
            if (-not $backupPath -or -not (Test-Path -LiteralPath $backupPath -PathType Leaf)) { throw 'Streaming backup was not published.' }
            if ((Get-Item -LiteralPath $backupPath).Length -le 0) { throw 'Streaming backup is empty.' }
            if (($peakAfterBackup - $peakBeforeBackup) -gt 256MB) { throw "Backup working-set peak exceeded 256 MiB: $($peakAfterBackup - $peakBeforeBackup) bytes." }

            [IO.File]::WriteAllText($profileFile, 'BKP-04-restore-marker')
            $beforeRestore = (Get-Process -Id $PID).WorkingSet64
            $peakBeforeRestore = (Get-Process -Id $PID).PeakWorkingSet64
            Restore-Profile 'Principal' $backupPath
            $afterRestore = (Get-Process -Id $PID).WorkingSet64
            $peakAfterRestore = (Get-Process -Id $PID).PeakWorkingSet64
            if ((Get-Item -LiteralPath $profileFile).Length -ne $size) { throw 'Restore did not recover the 1 GiB fixture length.' }
            if (($peakAfterRestore - $peakBeforeRestore) -gt 256MB) { throw "Restore working-set peak exceeded 256 MiB: $($peakAfterRestore - $peakBeforeRestore) bytes." }
            if ($afterBackup - $before -gt 256MB -or $afterRestore - $beforeRestore -gt 256MB) { throw 'Observed working-set increment exceeded 256 MiB.' }
        } finally {
            if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
}
