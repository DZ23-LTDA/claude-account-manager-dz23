Describe 'UI-01 real profile-state mapping' {
    BeforeAll {
        $script:Root = Split-Path $PSScriptRoot -Parent
        $script:GuiPath = Join-Path $script:Root 'claude-contas-gui.ps1'
        $script:GuiText = Get-Content -LiteralPath $script:GuiPath -Raw -Encoding UTF8
        $match = [regex]::Match($script:GuiText, '(?s)(function ConvertTo-UiProfileState\([\s\S]*?\n\})\s*function Get-ProfileProcessProbe')
        if (-not $match.Success) { throw 'UI-01 mapping function could not be isolated.' }
        . ([scriptblock]::Create($match.Groups[1].Value))
    }

    It 'maps QUI fixtures to exactly the five user-visible states' {
        $fixtures = @(
            [pscustomobject]@{ State = 'OPEN'; Expected = 'Aberto' }
            [pscustomobject]@{ State = 'CLOSED'; Expected = 'Fechado' }
            [pscustomobject]@{ State = 'STARTING'; Expected = 'Iniciando' }
            [pscustomobject]@{ State = 'ERROR'; Expected = 'Erro' }
            [pscustomobject]@{ State = 'UNKNOWN'; Expected = 'Desconhecido' }
        )
        foreach ($fixture in $fixtures) {
            $actual = ConvertTo-UiProfileState ([pscustomobject]@{ State = $fixture.State; Source = 'QUI' })
            if ($actual -ne $fixture.Expected) { throw "State $($fixture.State) mapped to '$actual', expected '$($fixture.Expected)'" }
        }
        if ((ConvertTo-UiProfileState $null) -ne 'Desconhecido') { throw 'Null inspection did not map to Desconhecido.' }
        if ((ConvertTo-UiProfileState ([pscustomobject]@{ State = 'future-state'; Source = 'QUI' })) -ne 'Desconhecido') { throw 'Unknown inspection state did not map to Desconhecido.' }
    }

    It 'uses QUI evidence in the GUI and never treats an old log as authentication' {
        if ($script:GuiText -notmatch 'ConvertTo-UiProfileState') { throw 'GUI does not use the UI-01 mapping.' }
        if ($script:GuiText -notmatch "Source = 'QUI'") { throw 'GUI probe does not identify QUI as its evidence source.' }
        $executableGuiText = [regex]::Replace($script:GuiText, '(?m)^\s*#.*$', '')
        if ($executableGuiText -match '(?i)Get-SessionLabel|main\.log|account active and logged in|autenticado por log') { throw 'GUI still contains the forbidden old-log authentication path.' }
    }
}
