Describe 'UPC-03 update channel policy documentation' {
    BeforeAll {
        $script:Root = Split-Path $PSScriptRoot -Parent
        $script:PolicyPath = Join-Path $script:Root 'docs\UPDATES.md'
        $script:GuiPath = Join-Path $script:Root 'claude-contas-gui.ps1'
        $script:Utf8 = New-Object System.Text.UTF8Encoding($false)
        $script:Policy = [IO.File]::ReadAllText($script:PolicyPath, $script:Utf8)
        $script:Gui = [IO.File]::ReadAllText($script:GuiPath, $script:Utf8)
    }

    It 'contains a dated source-backed policy for every relevant channel' {
        if (-not (Test-Path -LiteralPath $script:PolicyPath -PathType Leaf)) { throw 'UPC-03 policy document is missing.' }
        $patterns = @(
            '(?i)Data do registro desta', '2026-12-11', '(?i)Microsoft Store|MSIX',
            '(?i)Download oficial do Claude Desktop', '(?i)Instala.{0,4}o legada|pacote local',
            '(?i)Claude Contas DZ23', 'https://learn\.microsoft\.com/windows/msix/',
            'https://claude\.ai/download', '(?i)Fonte oficial de',
            '(?i)control.{0,8}vel pelo DZ23', '(?i)foi verificad|consultad'
        )
        foreach ($pattern in $patterns) {
            if ($script:Policy -notmatch $pattern) { throw "Policy is missing required structure: $pattern" }
        }
    }

    It 'exposes the external-control warning in the GUI and keeps remote update disabled' {
        $patterns = @(
            '(?i)Atualiza.{0,4}o externa:.*control.{0,8}vel pelo DZ23',
            '(?i)atualizador.*externo.*control',
            'IsEnabled="False"',
            '(?i)atualiza.{0,4}o remota.*DZ23.*indispon'
        )
        foreach ($pattern in $patterns) {
            if ($script:Gui -notmatch $pattern) { throw "GUI is missing required warning: $pattern" }
        }
    }
}
