$ErrorActionPreference = 'Stop'

Describe 'QUI-08 external application exclusivity limit' {
    It 'documents the limit in the backup/restore manual and both GUI confirmations' {
        $root = Split-Path $PSScriptRoot -Parent
        $manual = Get-Content -LiteralPath (Join-Path $root 'docs\BACKUP-RESTORE.md') -Raw -Encoding UTF8
        $gui = Get-Content -LiteralPath (Join-Path $root 'claude-contas-gui.ps1') -Raw -Encoding UTF8

        $manual | Should -Match '(?i)Claude ou qualquer aplicativo externo'
        ([regex]::Matches($gui, '(?i)Claude ou outro aplicativo externo')).Count | Should -Be 2
    }
}
