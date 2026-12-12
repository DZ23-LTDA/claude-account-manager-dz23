Describe 'UI-06 PT-BR/EN localization catalog' {
    It 'provides PT-BR and EN values for every visible named control' {
        $text = Get-Content -LiteralPath (Join-Path (Split-Path $PSScriptRoot -Parent) 'claude-contas-gui.ps1') -Raw -Encoding UTF8
        $keys = @('Version','Refresh','Summary','Open','OpenAll','Close','Login','Add','Import','Rename','Reorder','Remove','DeleteData','Backup','Restore','Diagnose','ExportDiagnostic','Test','Repair','About','Update','Footer','Cancel')
        foreach ($key in $keys) {
            $text | Should -Match ([regex]::Escape("$key = @{ pt ="))
            $text | Should -Match ([regex]::Escape("$key = @{ pt =") + '.*?en =')
        }
        $text | Should -Match '\$UiLanguage'
        $text | Should -Match "'-Idioma'"
        $text | Should -Match 'limit documented|limite documentado'
    }
}
