Describe 'RST-07 deterministic disk-full restore failure' {
    It 'keeps the original profile intact when staging reports insufficient disk space' {
        $root = Split-Path $PSScriptRoot -Parent
        $isolated = Join-Path $env:TEMP ('dz23-rst07-' + [guid]::NewGuid().ToString('N'))
        try {
            New-Item -ItemType Directory -Path $isolated -Force | Out-Null
            . (Join-Path $root 'claude-contas.ps1') -TestMode -Versao -DataRoot $isolated -Idioma en | Out-Null

            $profile = $DefaultProfileDir
            New-Item -ItemType Directory -Path $profile -Force | Out-Null
            $originalPath = Join-Path $profile 'original.txt'
            Set-Content -LiteralPath $originalPath -Value 'original-before-restore' -Encoding UTF8
            $originalHash = (Get-FileHash -LiteralPath $originalPath -Algorithm SHA256).Hash

            $cfg = Get-Config
            $accountId = [string]$cfg.principal.id
            $backup = Join-Path $BackupDir 'rst07-fixture.dzbackup'
            New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null
            Add-Type -AssemblyName System.IO.Compression
            $zipMemory = [IO.MemoryStream]::new()
            try {
                $archive = [IO.Compression.ZipArchive]::new($zipMemory, [IO.Compression.ZipArchiveMode]::Create, $true)
                try {
                    $payload = [Text.Encoding]::UTF8.GetBytes('replacement-payload')
                    $entry = $archive.CreateEntry('replacement.txt')
                    $output = $entry.Open()
                    try { $output.Write($payload, 0, $payload.Length) } finally { $output.Dispose() }
                    $sha = [Security.Cryptography.SHA256]::Create()
                    try { $payloadHash = [BitConverter]::ToString($sha.ComputeHash($payload)).Replace('-', '') } finally { $sha.Dispose() }
                    $manifest = [pscustomobject]@{
                        format = 'dz23-claude-profile-backup'; formatVersion = 3; accountId = $accountId
                        accountName = 'Principal'; createdAtUtc = [DateTime]::UtcNow.ToString('o')
                        files = @([pscustomobject]@{ path = 'replacement.txt'; length = [long]$payload.Length; sha256 = $payloadHash })
                    }
                    $manifestEntry = $archive.CreateEntry('__DZ23_BACKUP_MANIFEST.json')
                    $writer = [IO.StreamWriter]::new($manifestEntry.Open(), [Text.UTF8Encoding]::new($false))
                    try { $writer.Write(($manifest | ConvertTo-Json -Depth 8)) } finally { $writer.Dispose() }
                } finally { $archive.Dispose() }
                Protect-BackupBytes $zipMemory.ToArray() $backup
            } finally { $zipMemory.Dispose() }

            $script:RestoreFaultProbe = {
                param($phase)
                if ($phase -eq 'during staging') { throw [IO.IOException]::new('There is not enough space on the disk.') }
            }
            $failedClosed = $false
            try { Restore-Profile 'Principal' $backup } catch {
                $failedClosed = $_.Exception.Message -match '(?i)not enough space|disk|espaço'
            }
            if (-not $failedClosed) { throw 'The deterministic disk-full restore failure was not observed.' }
            if (-not (Test-Path -LiteralPath $originalPath -PathType Leaf)) { throw 'Original profile file was removed.' }
            if ((Get-FileHash -LiteralPath $originalPath -Algorithm SHA256).Hash -ne $originalHash) { throw 'Original profile file changed after failed restore.' }
            if (Test-Path -LiteralPath (Join-Path $profile 'replacement.txt')) { throw 'Replacement content was published after failed restore.' }
            if (@(Get-ChildItem -LiteralPath $isolated -Filter 'principal.restore-*' -Directory -Force).Count -ne 0) { throw 'Restore staging directory remained after failure.' }
            if (@(Get-ChildItem -LiteralPath $isolated -Filter 'principal.pre-restore-*' -Directory -Force).Count -ne 0) { throw 'Rollback directory was published before staging completed.' }
        } finally {
            $script:RestoreFaultProbe = $null
            if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
}
