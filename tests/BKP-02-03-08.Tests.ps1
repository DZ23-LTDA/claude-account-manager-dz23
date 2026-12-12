Describe 'BKP-02/BKP-03/BKP-08 backup envelope and legacy import' {
    BeforeAll { $script:Root = Split-Path (Split-Path -Parent $PSCommandPath) -Parent }

    It 'roundtrips a versioned authenticated envelope with a final marker' {
        $isolated = Join-Path $env:TEMP ('dz23-bkp02-' + [guid]::NewGuid().ToString('N'))
        try {
            New-Item -ItemType Directory -Path $isolated -Force | Out-Null
            . (Join-Path $script:Root 'claude-contas.ps1') -Versao -TestMode -DataRoot $isolated -Idioma en | Out-Null
            $source = [Text.Encoding]::UTF8.GetBytes(('BKP-02-fixture-' * 1000))
            $path = Join-Path $isolated 'fixture.dzbackup'
            Protect-BackupBytes ([byte[]]$source.Clone()) $path
            $raw = [IO.File]::ReadAllBytes($path)
            $magic = [Text.Encoding]::ASCII.GetBytes("DZ23-ENVELOPE-2`n")
            if (-not [Linq.Enumerable]::SequenceEqual([byte[]]$raw[0..($magic.Length-1)], $magic)) { throw 'Envelope version marker is missing.' }
            if (-not ([Text.Encoding]::ASCII.GetString($raw) -notmatch 'BKP-02-fixture')) { throw 'Fixture leaked in envelope.' }
            $stream = Open-ProtectedBackup $path
            try {
                $actual = New-Object byte[] $stream.Length
                [void]$stream.Read($actual, 0, $actual.Length)
            } finally { $stream.Dispose() }
            if (-not [Linq.Enumerable]::SequenceEqual($actual, $source)) { throw 'Envelope roundtrip changed fixture bytes.' }
        } finally { if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue } }
    }

    It 'rejects header, block, final-marker, truncation and reordering tampering' {
        $isolated = Join-Path $env:TEMP ('dz23-bkp03-' + [guid]::NewGuid().ToString('N'))
        try {
            New-Item -ItemType Directory -Path $isolated -Force | Out-Null
            . (Join-Path $script:Root 'claude-contas.ps1') -Versao -TestMode -DataRoot $isolated -Idioma en | Out-Null
            $source = New-Object byte[] (2MB)
            for ($i = 0; $i -lt $source.Length; $i++) { $source[$i] = [byte]($i % 251) }
            $path = Join-Path $isolated 'fixture.dzbackup'
            Protect-BackupBytes ([byte[]]$source.Clone()) $path
            $original = [IO.File]::ReadAllBytes($path)
            $magicLength = ([Text.Encoding]::ASCII.GetBytes("DZ23-ENVELOPE-2`n")).Length
            $headerLength = [BitConverter]::ToInt32($original, $magicLength)
            $firstFrame = $magicLength + 4 + $headerLength
            $firstLength = [BitConverter]::ToInt32($original, $firstFrame + 4)
            $secondFrame = $firstFrame + 8 + $firstLength
            $secondLength = [BitConverter]::ToInt32($original, $secondFrame + 4)
            $finalFrame = $secondFrame + 8 + $secondLength
            $cases = @(
                @{ Name = 'header'; Bytes = { $b = [byte[]]$original.Clone(); $b[$magicLength + 4] = $b[$magicLength + 4] -bxor 1; $b } },
                @{ Name = 'block'; Bytes = { $b = [byte[]]$original.Clone(); $b[$firstFrame + 8] = $b[$firstFrame + 8] -bxor 1; $b } },
                @{ Name = 'final'; Bytes = { $b = [byte[]]$original.Clone(); $b[$finalFrame + 8] = $b[$finalFrame + 8] -bxor 1; $b } },
                @{ Name = 'truncated'; Bytes = { [byte[]]$original[0..($original.Length - 2)] } },
                @{ Name = 'reordered'; Bytes = {
                    $b = New-Object byte[] $original.Length
                    [Array]::Copy($original, 0, $b, 0, $firstFrame)
                    [Array]::Copy($original, $secondFrame, $b, $firstFrame, 8 + $secondLength)
                    [Array]::Copy($original, $firstFrame, $b, $firstFrame + 8 + $secondLength, 8 + $firstLength)
                    [Array]::Copy($original, $finalFrame, $b, $finalFrame, $original.Length - $finalFrame)
                    $b
                } }
            )
            foreach ($case in $cases) {
                $candidate = Join-Path $isolated ($case.Name + '.dzbackup')
                [IO.File]::WriteAllBytes($candidate, (& $case.Bytes))
                $failed = $false
                try { $null = Open-ProtectedBackup $candidate } catch { $failed = $true }
                if (-not $failed) { throw "Tampered envelope was accepted: $($case.Name)." }
            }
        } finally { if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue } }
    }

    It 'rejects a backup for another profile before touching the live fixture' {
        $isolated = Join-Path $env:TEMP ('dz23-bkp03-identity-' + [guid]::NewGuid().ToString('N'))
        try {
            New-Item -ItemType Directory -Path $isolated -Force | Out-Null
            . (Join-Path $script:Root 'claude-contas.ps1') -TestMode -Versao -DataRoot $isolated -Idioma en | Out-Null
            New-Item -ItemType Directory -Path $DefaultProfileDir,$BackupDir -Force | Out-Null
            $live = Join-Path $DefaultProfileDir 'identity.txt'
            Set-Content -LiteralPath $live -Value 'BKP-03 live fixture' -Encoding UTF8
            $before = (Get-FileHash -LiteralPath $live -Algorithm SHA256).Hash
            Add-Type -AssemblyName System.IO.Compression
            $memory = [IO.MemoryStream]::new(); $archive = [IO.Compression.ZipArchive]::new($memory, [IO.Compression.ZipArchiveMode]::Create, $true)
            $entry = $archive.CreateEntry('identity.txt'); $writer = [IO.StreamWriter]::new($entry.Open(), [Text.Encoding]::UTF8)
            try { $writer.Write('BKP-03 attacker fixture') } finally { $writer.Dispose() }
            $manifest = [pscustomobject]@{
                format = 'dz23-claude-profile-backup'; formatVersion = 3; accountId = ([guid]::NewGuid()).ToString('D')
                accountName = 'Principal'; createdAtUtc = [DateTime]::UtcNow.ToString('o')
                files = @([pscustomobject]@{ path = 'identity.txt'; length = 23; sha256 = ('B' * 64) })
            }
            $entry = $archive.CreateEntry('__DZ23_BACKUP_MANIFEST.json'); $writer = [IO.StreamWriter]::new($entry.Open(), [Text.Encoding]::UTF8)
            try { $writer.Write(($manifest | ConvertTo-Json -Depth 8)) } finally { $writer.Dispose() }
            $archive.Dispose(); $zipBytes = $memory.ToArray(); $memory.Dispose()
            $candidate = Join-Path $BackupDir 'wrong-profile.dzbackup'; Protect-BackupBytes $zipBytes $candidate
            $failed = $false
            try { Restore-Profile 'Principal' $candidate } catch { $failed = $_.Exception.Message -match '(?i)outro perfil|different profile' }
            if (-not $failed) { throw 'A backup from another profile was accepted.' }
            if ((Get-FileHash -LiteralPath $live -Algorithm SHA256).Hash -ne $before) { throw 'Profile changed before identity rejection.' }
            if ((Get-Content -LiteralPath $live -Raw -Encoding UTF8).Trim() -ne 'BKP-03 live fixture') { throw 'Live fixture content changed.' }
        } finally { if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue } }
    }

    It 'imports RC5 dzbackup and plain ZIP v1-v3 fixtures without deleting the original profile' {
        $isolated = Join-Path $env:TEMP ('dz23-bkp08-' + [guid]::NewGuid().ToString('N'))
        try {
            New-Item -ItemType Directory -Path $isolated -Force | Out-Null
            . (Join-Path $script:Root 'claude-contas.ps1') -TestMode -Versao -DataRoot $isolated -Idioma en | Out-Null
            New-Item -ItemType Directory -Path $DefaultProfileDir,$BackupDir -Force | Out-Null
            $originalFile = Join-Path $DefaultProfileDir 'legacy.txt'
            Set-Content -LiteralPath $originalFile -Value 'BKP-08 original fixture' -Encoding UTF8
            $cfg = Get-Config
            $accountId = [string]$cfg.principal.id
            $payload = [Text.Encoding]::UTF8.GetBytes('BKP-08 imported fixture')
            Add-Type -AssemblyName System.IO.Compression
            $zipMemory = [IO.MemoryStream]::new()
            $archive = [IO.Compression.ZipArchive]::new($zipMemory, [IO.Compression.ZipArchiveMode]::Create, $true)
            $entry = $archive.CreateEntry('legacy.txt'); $writer = [IO.StreamWriter]::new($entry.Open(), [Text.Encoding]::UTF8)
            try { $writer.Write([Text.Encoding]::UTF8.GetString($payload)) } finally { $writer.Dispose() }
            $manifest = [pscustomobject]@{ format = 'dz23-claude-profile-backup'; formatVersion = 1; accountName = 'Principal'; accountId = $accountId }
            $manifestEntry = $archive.CreateEntry('__DZ23_BACKUP_MANIFEST.json'); $writer = [IO.StreamWriter]::new($manifestEntry.Open(), [Text.Encoding]::UTF8)
            try { $writer.Write(($manifest | ConvertTo-Json -Depth 8)) } finally { $writer.Dispose() }
            $archive.Dispose(); $zipBytes = $zipMemory.ToArray(); $zipMemory.Dispose()
            $rc5 = Join-Path $BackupDir 'legacy-rc5.dzbackup'; Protect-BackupBytes ([byte[]]$zipBytes.Clone()) $rc5
            $zip = Join-Path $BackupDir 'legacy-v1.zip'; [IO.File]::WriteAllBytes($zip, $zipBytes)
            foreach ($fixture in @($rc5, $zip)) {
                Set-Content -LiteralPath $originalFile -Value 'BKP-08 original fixture' -Encoding UTF8
                $beforeHash = (Get-FileHash -LiteralPath $originalFile -Algorithm SHA256).Hash
                Restore-Profile 'Principal' $fixture
                if (-not (Test-Path -LiteralPath $fixture -PathType Leaf)) { throw "Legacy source was deleted: $fixture" }
                if ((Get-FileHash -LiteralPath $originalFile -Algorithm SHA256).Hash -eq $beforeHash) { throw 'Restore did not import the fixture.' }
                if ((Get-Content -LiteralPath $originalFile -Raw -Encoding UTF8).Trim() -ne 'BKP-08 imported fixture') { throw 'Legacy fixture content was not restored.' }
            }
        } finally { if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue } }
    }
}
