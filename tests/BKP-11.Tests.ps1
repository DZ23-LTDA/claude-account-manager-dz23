Describe 'BKP-11 atomic backup publication and inventory' {
    It 'publishes atomically with a private ACL, applies retention and writes a verified inventory' {
        $root = Split-Path $PSScriptRoot -Parent
        $isolated = Join-Path $env:TEMP ('dz23-bkp11-' + [guid]::NewGuid().ToString('N'))
        try {
            New-Item -ItemType Directory -Path $isolated -Force | Out-Null
            . (Join-Path $root 'claude-contas.ps1') -TestMode -Versao -DataRoot $isolated -Idioma en | Out-Null
            $profile = $DefaultProfileDir
            New-Item -ItemType Directory -Path $profile -Force | Out-Null
            Set-Content -LiteralPath (Join-Path $profile 'session.txt') -Value 'BKP-11 fixture' -Encoding UTF8

            $cfg = Get-Config
            $cfg.backup.retentionCount = 2
            Save-Config $cfg

            $first = Backup-Profile 'Principal'
            Start-Sleep -Milliseconds 20
            $second = Backup-Profile 'Principal'
            Start-Sleep -Milliseconds 20
            $third = Backup-Profile 'Principal'

            $backups = @(Get-ChildItem -LiteralPath $BackupDir -Filter '*.dzbackup' -File -Force)
            if ($backups.Count -ne 2) { throw "Retention kept $($backups.Count) artifacts instead of 2." }
            if (@(Get-ChildItem -LiteralPath $BackupDir -Filter '*.partial-*' -File -Force).Count -ne 0) {
                throw 'A partial backup artifact remained after publication.'
            }

            $identity = [Security.Principal.WindowsIdentity]::GetCurrent().Name
            $dirAcl = Get-Acl -LiteralPath $BackupDir
            if (@($dirAcl.Access | Where-Object { $_.IdentityReference.Value -eq $identity -and $_.FileSystemRights -match 'FullControl' }).Count -eq 0) {
                throw 'Backup directory does not grant verified full control to the current user.'
            }
            foreach ($backup in $backups) {
                $artifactPath = Join-Path $BackupDir ([string]$backup.Name)
                $acl = Get-Acl -LiteralPath $artifactPath
                if (@($acl.Access | Where-Object { $_.IdentityReference.Value -eq $identity -and $_.FileSystemRights -match 'FullControl' }).Count -eq 0) {
                    throw "Backup artifact ACL was not verified: $($backup.Name)"
                }
            }

            $inventoryPath = Join-Path $BackupDir 'inventory.json'
            if (-not (Test-Path -LiteralPath $inventoryPath -PathType Leaf)) { throw 'Backup inventory was not published.' }
            $inventory = Get-Content -LiteralPath $inventoryPath -Raw -Encoding UTF8 | ConvertFrom-Json
            if ($inventory.format -ne 'dz23-backup-inventory' -or $inventory.retentionCount -ne 2) { throw 'Backup inventory metadata is invalid.' }
            if (@($inventory.backups).Count -ne 2) { throw 'Backup inventory does not match retained artifacts.' }
            foreach ($entry in @($inventory.backups)) {
                $file = Join-Path $BackupDir $entry.name
                if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { throw "Inventory references a missing artifact: $($entry.name)" }
                if ((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ne $entry.sha256) { throw "Inventory hash mismatch: $($entry.name)" }
            }
        } finally {
            $script:BackupCancellationProbe = $null
            $script:BackupCancellationRequested = $false
            if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }

    It 'cancels before publication and leaves no partial or published artifact' {
        $root = Split-Path $PSScriptRoot -Parent
        $isolated = Join-Path $env:TEMP ('dz23-bkp11-cancel-' + [guid]::NewGuid().ToString('N'))
        try {
            New-Item -ItemType Directory -Path $isolated -Force | Out-Null
            . (Join-Path $root 'claude-contas.ps1') -TestMode -Versao -DataRoot $isolated -Idioma en | Out-Null
            New-Item -ItemType Directory -Path $DefaultProfileDir -Force | Out-Null
            Set-Content -LiteralPath (Join-Path $DefaultProfileDir 'session.txt') -Value 'cancel fixture' -Encoding UTF8
            $script:BackupCancellationProbe = { param($phase) return ($phase -eq 'before publication') }
            $cancelled = $false
            try { $null = Backup-Profile 'Principal' } catch { $cancelled = $_.Exception.Message -match '(?i)cancel' }
            if (-not $cancelled) { throw 'Backup cancellation was not observed.' }
            $published = @(Get-ChildItem -LiteralPath $BackupDir -Filter '*.dzbackup' -File -Force)
            $partials = @(Get-ChildItem -LiteralPath $BackupDir -Filter '*.partial-*' -File -Force)
            if ($published.Count -ne 0 -or $partials.Count -ne 0) { throw 'Cancellation left a published or partial artifact.' }
        } finally {
            $script:BackupCancellationProbe = $null
            $script:BackupCancellationRequested = $false
            if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
}
