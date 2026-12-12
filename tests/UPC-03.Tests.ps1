Describe 'UPC-03 update channel policy documentation' {
    BeforeAll {
        $script:Root = Split-Path $PSScriptRoot -Parent
        $script:PolicyPath = Join-Path $script:Root 'docs\UPDATES.md'
        $script:GuiPath = Join-Path $script:Root 'claude-contas-gui.ps1'
        $script:Policy = Get-Content -LiteralPath $script:PolicyPath -Raw -Encoding UTF8
        $script:Gui = Get-Content -LiteralPath $script:GuiPath -Raw -Encoding UTF8
    }

    It 'contains a dated source-backed policy for every relevant channel' {
        if (-not (Test-Path -LiteralPath $script:PolicyPath -PathType Leaf)) { throw 'UPC-03 policy document is missing.' }
        $patterns = @(
            '(?i)Data do registro desta política', '2026-12-11', '(?i)Microsoft Store|MSIX',
            '(?i)Download oficial do Claude Desktop', '(?i)Instalação legada|pacote local',
            '(?i)Claude Contas DZ23', 'https://learn\.microsoft\.com/windows/msix/',
            'https://claude\.ai/download', '(?i)Fonte oficial de referência',
            '(?i)Não controlável pelo DZ23', '(?i)não foi verificado|não verificada|não consultado'
        )
        foreach ($pattern in $patterns) {
            if ($script:Policy -notmatch $pattern) { throw "Policy is missing required structure: $pattern" }
        }
    }

    It 'exposes the external-control warning in the GUI and keeps remote update disabled' {
        $patterns = @(
            '(?i)Atualização externa: não controlável pelo DZ23',
            '(?i)atualizador.*externo.*não controlável',
            'IsEnabled="False"',
            '(?i)atualização remota.*DZ23.*indisponível'
        )
        foreach ($pattern in $patterns) {
            if ($script:Gui -notmatch $pattern) { throw "GUI is missing required warning: $pattern" }
        }
    }
}
