Describe 'UI-06 PT-BR/EN localization catalog' {
    It 'provides PT-BR and EN values for every visible named control' {
        $text = Get-Content -LiteralPath (Join-Path (Split-Path $PSScriptRoot -Parent) 'claude-contas-gui.ps1') -Raw -Encoding UTF8
        $keys = @('AppTitle','Subtitle','Description','Registered','Inspection','ActionsHeading','MaintenanceHeading','Version','Refresh','Summary','Open','OpenAll','Close','Login','Add','Import','Rename','Reorder','Remove','DeleteData','Backup','Restore','Diagnose','ExportDiagnostic','Test','Repair','About','Update','Footer','CancelOperation','CoreMissing','ColumnNumber','ColumnProfile','ColumnSession','ColumnProcess','ColumnType','ColumnCpu','ColumnRam','Unavailable','Busy','Ready','NoOperation','CancelWaiting','CancelRejected','CancelFailed','BusyError','SelectProfile','ConfirmRequired','InvalidArgument','AboutTitle','AboutClose','DiagnosticPrepareFailed','DiagnosticPreview','DiagnosticIntro','DiagnosticConsent','SaveFile','Cancel','SaveDiagnostic','DiagnosticExported','MainLogin','Info','NewProfileName','ImportedProfileName','InvalidName','Validation','NewPosition','PositionInvalid','RemoveQuestion','ConfirmRemoval','MainCannotRemove','DeleteQuestion','DeleteData','MainCannotDelete','BackupQuestion','SensitiveBackup','RestoreQuestion','ConfirmRestore','ResourceUnavailable','OpenProgress','OpenAllProgress','CloseProgress','LoginProgress','AddProgress','ImportProgress','RenameProgress','ReorderProgress','RemoveProgress','DeleteProgress','BackupProgress','RestoreProgress','DiagnoseProgress','TestProgress','RepairProgress','InvalidPosition','SelectBackup','OperationCancelled','OperationSucceeded','OperationError')
        foreach ($key in $keys) {
            $text | Should -Match ([regex]::Escape("$key = @{ pt ="))
            $text | Should -Match ([regex]::Escape("$key = @{ pt =") + '.*?en =')
        }
        $text | Should -Match '\$UiLanguage'
        $text | Should -Match "'-Idioma'"
        $text | Should -Match 'limit documented|limite documentado'
        $text | Should -Not -Match "MessageBox\]::Show\('[^']*[^\x00-\x7F]"
        $text | Should -Not -Match "InputBox\('[^']*[^\x00-\x7F]"
        $text | Should -Not -Match "Start-Action[^\r\n]*'[^\x00-\x7F][^']*\.\.\."
    }

    It 'executes the localization lookup for both supported languages' {
        $text = Get-Content -LiteralPath (Join-Path (Split-Path $PSScriptRoot -Parent) 'claude-contas-gui.ps1') -Raw -Encoding UTF8
        $match = [regex]::Match($text, '(?s)(function Get-UiText[\s\S]*?)\nfunction Format-UiText')
        if (-not $match.Success) { throw 'Get-UiText function could not be isolated.' }
        $UsePT = $true
        . ([scriptblock]::Create($match.Groups[1].Value))
        Get-UiText 'NavProfiles' | Should -Be 'Perfis'
        $UsePT = $false
        Get-UiText 'NavProfiles' | Should -Be 'Profiles'
        Get-UiText 'NoBackups' | Should -Be 'No local backups found.'
    }
}
