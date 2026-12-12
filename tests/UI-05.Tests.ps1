$ErrorActionPreference = 'Stop'

$root = Split-Path $PSScriptRoot -Parent
Describe 'UI-05 keyboard and visual clarity contract' {
    BeforeAll {
        $script:GuiText = Get-Content -LiteralPath (Join-Path (Split-Path $PSScriptRoot -Parent) 'claude-contas-gui.ps1') -Raw -Encoding UTF8
        $xamlStart = $script:GuiText.IndexOf("[xml]`$xaml = @'")
        $xamlEnd = $script:GuiText.IndexOf("'@", $xamlStart + 1)
        if ($xamlStart -lt 0 -or $xamlEnd -lt 0) { throw 'GUI XAML fixture could not be isolated.' }
        $xamlBody = $script:GuiText.Substring($xamlStart).Split("`n", 2)[1]
        $xamlBody = $xamlBody.Substring(0, $xamlBody.LastIndexOf("`n'@"))
        $script:Xaml = [xml]$xamlBody
    }

    It 'has valid WPF markup with a local keyboard navigation scope' {
        $script:GuiText | Should -Match 'KeyboardNavigation\.TabNavigation="Local"'
        $script:GuiText | Should -Match 'AutomationProperties\.Name="Claude Contas'
        $script:GuiText | Should -Match 'FocusVisualStyle'
        $script:GuiText | Should -Match 'BorderBrush="#1D4ED8"'
    }

    It 'exposes named controls to assistive technology and keeps progress out of tab order' {
        foreach ($name in @('Abrir perfil','Fechar perfil','Entrar ou autenticar','Criar backup protegido','Restaurar backup protegido',('Cancelar opera' + [char]0x00E7 + [char]0x00E3 + 'o'))) {
            $script:GuiText | Should -Match ([regex]::Escape(('AutomationProperties.Name="' + $name + '"')))
        }
        $script:GuiText | Should -Match 'ProgressBar x:Name="OperationProgress"[^>]*IsTabStop="False"'
        $script:GuiText | Should -Match 'AutomationProperties.LiveSetting="Polite"'
    }

    It 'provides a visible keyboard path for every long-running operation' {
        foreach ($button in @('BackupButton','RestoreButton','DiagnoseButton','TestButton','RepairButton','CancelButton')) {
            $script:GuiText | Should -Match ([regex]::Escape("`$$button"))
        }
        $script:GuiText | Should -Match 'CancelButton\.Add_Click'
        $script:GuiText | Should -Match 'KeyboardNavigation.TabNavigation="Local"'
    }
}
