$ErrorActionPreference = 'Stop'

Describe 'UI-09 navigation, search and onboarding contract' {
    BeforeAll {
        $root = Split-Path $PSScriptRoot -Parent
        $script:GuiText = Get-Content -LiteralPath (Join-Path $root 'claude-contas-gui.ps1') -Raw -Encoding UTF8
        $script:NavigationViewTitle = [pscustomobject]@{ Text = '' }
        $script:AccountsGrid = [pscustomobject]@{ Visibility = ''; ItemsSource = $null }
        $script:NavigationContent = [pscustomobject]@{ Visibility = ''; Content = $null }
        $script:ProfileSearchBox = [pscustomobject]@{ Text = '' }
        $script:SummaryText = [pscustomobject]@{ Text = '' }
        $script:UsePT = $true
        $script:UsingDataRoot = $true
        $script:BackupRoot = Join-Path $TestDrive 'backups'
        New-Item -ItemType Directory -Path $script:BackupRoot -Force | Out-Null
        $script:AllAccountRows = @(
            [pscustomobject]@{ nome = 'Trabalho'; tipo = 'Principal' },
            [pscustomobject]@{ nome = 'Pesquisa'; tipo = 'Extra' }
        )
        function Get-UiText([string]$key) {
            $titles = @{ ProfilesViewTitle = 'Profiles'; BackupsViewTitle = 'Backups'; DiagnosticsViewTitle = 'Diagnostics'; SettingsViewTitle = 'Settings'; UpdatesViewTitle = 'Updates'; HelpViewTitle = 'Help' }
            if ($titles.ContainsKey($key)) { return $titles[$key] }
            return $key
        }
        function New-NavigationPanel([string]$body, [string[]]$items = @()) {
            return [pscustomobject]@{ Body = $body; Items = @($items) }
        }
        $match = [regex]::Match($script:GuiText, '(?s)(function Set-NavigationView[\s\S]*?\n\})')
        if (-not $match.Success) { throw 'UI-09 navigation function could not be isolated.' }
        . ([scriptblock]::Create($match.Groups[1].Value))
        $match = [regex]::Match($script:GuiText, '(?s)(function Apply-ProfileFilter[\s\S]*?\n\})')
        if (-not $match.Success) { throw 'UI-09 filter function could not be isolated.' }
        . ([scriptblock]::Create($match.Groups[1].Value))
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

    It 'executes all navigation destinations and filters profile rows behaviorally' {
        foreach ($view in @('Profiles','Backups','Diagnostics','Settings','Updates','Help')) {
            Set-NavigationView $view
            $script:NavigationViewTitle.Text | Should -Be $view
        }
        $script:AccountsGrid.Visibility | Should -Be 'Collapsed'
        $script:NavigationContent.Visibility | Should -Be 'Visible'
        Set-NavigationView 'Profiles'
        $script:AccountsGrid.Visibility | Should -Be 'Visible'
        $script:ProfileSearchBox.Text = 'pesq'
        Apply-ProfileFilter
        @($script:AccountsGrid.ItemsSource).Count | Should -Be 1
        $script:AccountsGrid.ItemsSource[0].nome | Should -Be 'Pesquisa'
        $script:SummaryText.Text | Should -Match '1 de 2'
    }
}
