Describe 'RST-04 durable restore journal' {
    It 'recovers SWAPPING idempotently and records CLEANED' {
        $root = Split-Path $PSScriptRoot -Parent
        $isolated = Join-Path $env:TEMP ('dz23-rst04-' + [guid]::NewGuid().ToString('N'))
        try {
            New-Item -ItemType Directory -Path $isolated -Force | Out-Null
            . (Join-Path $root 'claude-contas.ps1') -Versao -DataRoot $isolated -Idioma en | Out-Null
            $script:Base = $isolated
            $folder = Join-Path $isolated 'profile'
            $stage = Join-Path $isolated 'profile.restore-stage'
            $rollback = Join-Path $isolated 'profile.rollback'
            New-Item -ItemType Directory -Path $stage,$rollback -Force | Out-Null
            Set-Content -LiteralPath (Join-Path $rollback 'sentinel.txt') -Value 'original' -Encoding UTF8
            $journal = [pscustomobject]@{ version=1; state='SWAPPING'; folder=$folder; stage=$stage; rollback=$rollback; account='Fixture'; updatedAtUtc=[DateTime]::UtcNow.ToString('o') }
            Write-RestoreJournal $journal
            Recover-RestoreJournals
            if (-not (Test-Path -LiteralPath (Join-Path $folder 'sentinel.txt') -PathType Leaf)) { throw 'Rollback was not recovered.' }
            Recover-RestoreJournals
            $saved = Get-Content -LiteralPath (Get-RestoreJournalPath $folder) -Raw -Encoding UTF8 | ConvertFrom-Json
            if ($saved.state -ne 'CLEANED') { throw 'Journal was not made CLEANED.' }
            if (Test-Path -LiteralPath $stage) { throw 'Staging directory was not cleaned.' }
        } finally {
            if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
}
