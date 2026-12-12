Describe 'VIA-06 and UPC-05/06/07 deterministic supervision contracts' {
    BeforeAll {
        $script:Root = Split-Path $PSScriptRoot -Parent
        $script:Isolated = Join-Path $env:TEMP ('dz23-upc-supervision-' + [guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Path $script:Isolated -Force | Out-Null
        . (Join-Path $script:Root 'claude-contas.ps1') -Versao -DataRoot $script:Isolated -TestMode -Idioma en | Out-Null
    }
    AfterAll { if (Test-Path -LiteralPath $script:Isolated) { Remove-Item -LiteralPath $script:Isolated -Recurse -Force -ErrorAction SilentlyContinue } }

    It 'maps all UPC-05 states without contacting an updater' {
        (Get-ClaudeUpdateState '1.0' '1.0').State | Should -Be 'DISPONIVEL'
        (Get-ClaudeUpdateState '1.1' '1.0').State | Should -Be 'CONTROLE_EXTERNO'
        (Get-ClaudeUpdateState $null '1.0').State | Should -Be 'DESCONHECIDO'
        (Get-ClaudeUpdateState '1.1' '1.0' -Deferred).State | Should -Be 'ADIADO'
    }

    It 'keeps UPC-06 opt-in disabled by default and honors an explicit preference' {
        $cfg = Get-Config
        (Test-StartupUpdateCheckEnabled $cfg) | Should -BeFalse
        $cfg.verificarAtualizacaoNaInicializacao = $true
        (Test-StartupUpdateCheckEnabled $cfg) | Should -BeTrue
    }

    It 'records UPC-07 interruption offers as consent-required and never task-resumable' {
        $records = Register-ExternalUpdateInterruption @('Cliente','Trabalho') 'fixture-new' 'fixture update'
        @($records).Count | Should -Be 2
        $offers = @(Get-ExternalUpdateReopenOffer)
        @($offers).Count | Should -Be 2
        $offers | ForEach-Object {
            $_.RequerConsentimento | Should -BeTrue
            $_.RetomaTarefa | Should -BeFalse
        }
    }

    It 'documents VIA-06 as a bounded resource matrix with untested items explicit' {
        $doc = Get-Content -LiteralPath (Join-Path $script:Root 'docs\VIA-06-resource-matrix.md') -Raw -Encoding UTF8
        foreach ($resource in @('callback','MCP','Cowork','Claude Code',('extens' + [char]0x00F5 + 'es'),('notifica' + [char]0x00E7 + [char]0x00F5 + 'es'))) { $doc | Should -Match ([regex]::Escape($resource)) }
        $doc | Should -Match ('N' + [char]0x00C3 + 'O TESTADO')
        $doc | Should -Match 'sem conta real'
    }
}
