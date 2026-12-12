$ErrorActionPreference = 'Stop'

Describe 'UI-09 navigation, search and onboarding contract' {
    BeforeAll {
        $root = Split-Path $PSScriptRoot -Parent
        $script:GuiText = Get-Content -LiteralPath (Join-Path $root 'claude-contas-gui.ps1') -Raw -Encoding UTF8
    }

    It 'exposes all required navigation destinations and a profile search control' {
        foreach ($name in @('ProfilesNavButton','BackupsNavButton','DiagnosticsNavButton','SettingsNavButton','UpdatesNavButton','HelpNavButton')) {
            $script:GuiText | Should -Match ([regex]::Escape(('x:Name="' + $name + '"')))
        }
        $script:GuiText | Should -Match 'x:Name="ProfileSearchBox"'
        $script:GuiText | Should -Match 'x:Name="ClearSearchButton"'
        $script:GuiText | Should -Match 'function Set-NavigationView'
        $script:GuiText | Should -Match 'function Apply-ProfileFilter'
    }

    It 'wires navigation buttons, search changes and clear-search behavior' {
        foreach ($view in @('Profiles','Backups','Diagnostics','Settings','Updates','Help')) {
            $script:GuiText | Should -Match ([regex]::Escape("Set-NavigationView '$view'"))
        }
        $script:GuiText | Should -Match '\$ProfileSearchBox\.Add_TextChanged'
        $script:GuiText | Should -Match '\$ClearSearchButton\.Add_Click'
        $script:GuiText | Should -Match '\$script:AllAccountRows = @\(\$rows\)'
    }

    It 'provides safe first-run onboarding and does not write in TestMode' {
        $script:GuiText | Should -Match 'function Show-Onboarding'
        $script:GuiText | Should -Match '\$TestMode -or \$script:OnboardingShown'
        $script:GuiText | Should -Match 'Show-Onboarding'
        $script:GuiText | Should -Match 'NoBackups = @\{ pt ='
    }
}
