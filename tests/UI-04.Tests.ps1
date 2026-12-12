$ErrorActionPreference = 'Stop'

Describe 'UI-04 specific confirmation for destructive actions' {
    BeforeAll {
        $script:Root = Split-Path $PSScriptRoot -Parent
        $script:GuiPath = Join-Path $script:Root 'claude-contas-gui.ps1'
        $script:GuiText = Get-Content -LiteralPath $script:GuiPath -Raw -Encoding UTF8
        $definitions = [regex]::Match($script:GuiText, '(?s)(function Get-UiActionDefinitions[\s\S]*?\n\})\s*function Resolve-UiAction')
        $resolver = [regex]::Match($script:GuiText, '(?s)(function Resolve-UiAction[\s\S]*?\n\})\s*function Show-UiActionError')
        if (-not $definitions.Success -or -not $resolver.Success) { throw 'UI action contract could not be isolated.' }
        function Get-UiText([string]$key) { return $key }
        . ([scriptblock]::Create($definitions.Groups[1].Value))
        . ([scriptblock]::Create($resolver.Groups[1].Value))
        $script:SelectedFixture = [pscustomobject]@{ numero = 2; nome = 'Fixture' }
    }

    It 'requires confirmation for every destructive action and no other action' {
        $definitions = Get-UiActionDefinitions
        $destructive = @($definitions.Values | Where-Object Destructive | ForEach-Object Name | Sort-Object)
        if ((@($destructive) -join ',') -ne 'DeleteData,Remove,Restore') { throw "Unexpected destructive action set: $($destructive -join ',')" }
        foreach ($name in $destructive) {
            $denied = Resolve-UiAction $name $script:SelectedFixture $false $false
            if ($denied.Status -ne 'CONFIRMATION_REQUIRED') { throw "$name allowed an unconfirmed destructive action." }
            $approved = Resolve-UiAction $name $script:SelectedFixture $false $true
            if ($approved.Status -ne 'READY') { throw "$name did not become ready after explicit confirmation." }
        }
        $backup = Resolve-UiAction 'Backup' $script:SelectedFixture $false $false
        if ($backup.Status -ne 'READY') { throw 'Non-destructive backup was incorrectly treated as destructive.' }
    }

    It 'keeps destructive confirmation text and guarded core arguments visible in the GUI' {
        foreach ($text in @('Confirmar remo.{0,3}o','Excluir dados','Confirmar restaura.{0,3}o')) {
            if ($script:GuiText -notmatch $text) { throw "Missing specific confirmation text: $text" }
        }
        if ($script:GuiText -notmatch "-ConfirmarExclusao") { throw 'Delete-data action lacks its explicit confirmation argument.' }
        if ($script:GuiText -notmatch [regex]::Escape("Resolve-UiAction 'Remove'") -or $script:GuiText -notmatch [regex]::Escape("`$ans -eq 'Yes'")) { throw 'Remove action is not guarded by its confirmation result.' }
        if ($script:GuiText -notmatch [regex]::Escape("Resolve-UiAction 'Restore'") -or $script:GuiText -notmatch [regex]::Escape("`$ans -eq 'Yes'")) { throw 'Restore action is not guarded by its confirmation result.' }
    }
}
