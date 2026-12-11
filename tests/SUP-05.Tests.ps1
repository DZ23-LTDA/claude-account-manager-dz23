Describe 'SUP-05 manual, troubleshooting, backup, restore and rollback' {
    BeforeAll {
        $root = Split-Path -Parent $PSScriptRoot
        $utf8 = New-Object System.Text.UTF8Encoding($false)
        $readmePt = [IO.File]::ReadAllText((Join-Path $root 'README.pt-BR.md'), $utf8)
        $readmeEn = [IO.File]::ReadAllText((Join-Path $root 'README.md'), $utf8)
        $manual = [IO.File]::ReadAllText((Join-Path $root 'docs\BACKUP-RESTORE.md'), $utf8)
        $support = [IO.File]::ReadAllText((Join-Path $root 'docs\SUPPORT-POLICY.md'), $utf8)
        $core = [IO.File]::ReadAllText((Join-Path $root 'claude-contas.ps1'), $utf8)
        $review = [IO.File]::ReadAllText((Join-Path $root 'planning\reviews\SUP-05-manual-review.md'), $utf8)
    }

    It 'has user manual and troubleshooting entry points in both languages' {
        $assert = { param([bool]$condition, [string]$message); if (-not $condition) { throw $message } }
        & $assert ($readmePt -match 'problemas') 'Portuguese troubleshooting section is missing.'
        & $assert ($readmeEn -match 'Troubleshooting') 'English troubleshooting section is missing.'
        & $assert ($readmePt -match 'docs/BACKUP-RESTORE\.md') 'Portuguese backup manual link is missing.'
        & $assert ($readmeEn -match 'docs/BACKUP-RESTORE\.md') 'English backup manual link is missing.'
        & $assert ($readmePt -match 'Desinstalar') 'Portuguese uninstall section is missing.'
        & $assert ($readmeEn -match 'Uninstall') 'English uninstall section is missing.'
    }

    It 'documents the current protected backup format and its user boundary' {
        $assert = { param([bool]$condition, [string]$message); if (-not $condition) { throw $message } }
        & $assert ($manual -match '\.dzbackup') 'Protected backup extension is missing from the manual.'
        & $assert ($manual -match '(?i)DPAPI') 'DPAPI boundary is missing from the manual.'
        & $assert ($manual -match '(?i)Windows') 'Windows-user boundary is missing from the manual.'
        & $assert ($manual -match '(?i)perfil.*fech|profile.*closed') 'Closed-profile prerequisite is missing from the manual.'
        & $assert ($core -match 'DataProtectionScope\]::CurrentUser') 'Runtime DPAPI scope is not present.'
        & $assert ($core -match '\$dest = Join-Path \$BackupDir.*\.dzbackup') 'Runtime protected extension is not present.'
        & $assert (-not ($manual -match 'ZIP is not encrypted')) 'Manual still contains the obsolete unencrypted ZIP claim.'
    }

    It 'documents validation, rollback, recovery journal and external exclusivity limits' {
        $assert = { param([bool]$condition, [string]$message); if (-not $condition) { throw $message } }
        & $assert ($manual -match '(?i)manifesto') 'Manifest validation is missing from the manual.'
        & $assert ($manual -match 'SHA-256') 'Hash validation is missing from the manual.'
        & $assert ($manual -match '\.pre-restore-') 'Rollback copy is missing from the manual.'
        & $assert ($manual -match 'restore-journals') 'Recovery journal is missing from the manual.'
        & $assert ($manual -match '(?i)lock|external') 'External exclusivity limitation is missing.'
        & $assert ($support -match '(?i)tokens|logs') 'Sanitized support-reporting guidance is missing.'
        & $assert ($review -match 'DOCUMENTO_REVISADO_COM_LIMITACOES') 'Review conclusion marker is missing.'
    }

    It 'does not present untested real-account validation as completed' {
        $assert = { param([bool]$condition, [string]$message); if (-not $condition) { throw $message } }
        & $assert ($review -match '(?i)manual') 'Manual validation limitation is missing from the review.'
        & $assert ($review -match '(?i)self-verified') 'Owner sign-off boundary is missing from the review.'
        & $assert ($readmePt -match '(?i)oficial|testado') 'Portuguese limitations are missing.'
        & $assert ($readmeEn -match '(?i)Unofficial|not tested') 'English limitations are missing.'
    }
}
