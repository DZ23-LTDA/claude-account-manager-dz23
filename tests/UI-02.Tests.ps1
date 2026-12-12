$ErrorActionPreference = 'Stop'

Describe 'UI-02 visible action outcomes in TestMode' {
    BeforeAll {
        $script:Root = Split-Path $PSScriptRoot -Parent
        $script:GuiPath = Join-Path $script:Root 'claude-contas-gui.ps1'
        $script:GuiText = Get-Content -LiteralPath $script:GuiPath -Raw -Encoding UTF8
        $definitions = [regex]::Match($script:GuiText, '(?s)(function Get-UiActionDefinitions[\s\S]*?\n\})\s*function Resolve-UiAction')
        $resolver = [regex]::Match($script:GuiText, '(?s)(function Resolve-UiAction[\s\S]*?\n\})\s*function Show-UiActionError')
        if (-not $definitions.Success -or -not $resolver.Success) { throw 'UI action contract could not be isolated.' }
        function Get-UiText([string]$key) {
            if ($key -in @('Busy','BusyError')) { return 'Outra operação está em andamento.' }
            return $key
        }
        . ([scriptblock]::Create($definitions.Groups[1].Value))
        . ([scriptblock]::Create($resolver.Groups[1].Value))
        $script:SelectedFixture = [pscustomobject]@{ numero = 2; nome = 'Fixture'; status = 'Fechado' }
    }

    It 'declares every GUI action and wires each button to an outcome path' {
        $expected = @('Open','OpenAll','Close','Login','Add','Import','Rename','Reorder','Remove','DeleteData','Backup','Restore','Diagnose','ExportDiagnostic','Test','Repair','About','Refresh')
        $definitions = Get-UiActionDefinitions
        foreach ($name in $expected) {
            if (-not $definitions.ContainsKey($name)) { throw "Missing action definition: $name" }
        }
        foreach ($button in @('OpenButton','OpenAllButton','CloseButton','LoginButton','AddButton','ImportButton','RenameButton','ReorderButton','RemoveButton','DeleteDataButton','BackupButton','RestoreButton','DiagnoseButton','ExportDiagnosticButton','TestButton','RepairButton','AboutButton')) {
            if ($script:GuiText -notmatch [regex]::Escape("`$$button.Add_Click")) { throw "Button $button has no click handler." }
        }
        if ($script:GuiText -notmatch 'Show-UiActionError' -or $script:GuiText -notmatch 'exitCode -eq 0') { throw 'GUI has no visible blocked/error and completion paths.' }
    }

    It 'returns a deterministic visible outcome for selection, busy, and fixture actions' {
        $definitions = Get-UiActionDefinitions
        foreach ($name in $definitions.Keys) {
            $withoutSelection = Resolve-UiAction $name $null $false
            if ($definitions[$name].RequiresSelection) {
                if ($withoutSelection.Status -ne 'BLOCKED') { throw "$name did not block without a selected profile." }
            } elseif ($definitions[$name].Destructive) {
                if ($withoutSelection.Status -ne 'CONFIRMATION_REQUIRED') { throw "$name did not require confirmation." }
            } elseif ($withoutSelection.Status -ne 'READY') {
                throw "$name unexpectedly blocked without a selection."
            }
            $busy = Resolve-UiAction $name $script:SelectedFixture $true
            if ($busy.Status -ne 'BLOCKED' -or $busy.Message -notmatch '(?i)opera.{0,4}est.{0,3}em andamento') { throw "$name has no visible busy outcome." }
        }
        $ready = Resolve-UiAction 'Open' $script:SelectedFixture $false
        if ($ready.Status -ne 'READY') { throw 'Fixture action did not reach READY.' }
    }

    It 'propagates TestMode and only starts the PowerShell core entrypoint' {
        if ($script:GuiText -notmatch '\$rootArgs \+= ''-TestMode''') { throw 'GUI does not propagate TestMode to the core.' }
        if ($script:GuiText -match '(?i)Start-Process\s+.*claude(?:\.exe|[- ])') { throw 'GUI launches a real Claude executable directly.' }
        if ($script:GuiText -notmatch "FilePath = 'powershell\.exe'") { throw 'GUI core invocation is not isolated through PowerShell.' }
    }
}
