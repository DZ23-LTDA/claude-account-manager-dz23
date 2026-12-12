$ErrorActionPreference = 'Stop'

$root = Split-Path $PSScriptRoot -Parent
Describe 'UI-03 asynchronous operation recovery in TestMode' {
    BeforeAll {
        $script:GuiText = Get-Content -LiteralPath (Join-Path (Split-Path $PSScriptRoot -Parent) 'claude-contas-gui.ps1') -Raw -Encoding UTF8
        $outcomeMatch = [regex]::Match($script:GuiText, '(?s)(function Get-UiProcessOutcome[\s\S]*?\n\})\s*function Show-AboutDialog')
        if (-not $outcomeMatch.Success) { throw 'UI-03 process outcome contract could not be isolated.' }
        function Get-UiText([string]$key) {
            switch ($key) {
                'OperationCancelled' { return 'Cancelamento solicitado com segurança.' }
                'OperationSucceeded' { return 'Nenhuma nova mutação foi iniciada.' }
                default { return $key }
            }
        }
        function Format-UiText([string]$key, [object[]]$values) {
            if ($key -eq 'OperationError') { return 'A operação terminou com erro; nenhuma nova mutação foi iniciada. Código: {0}' -f $values[0] }
            return $key
        }
        . ([scriptblock]::Create($outcomeMatch.Groups[1].Value))
    }

    It 'reports success, cancellation, and error as distinct recoverable states' {
        (Get-UiProcessOutcome 0 $false).State | Should -Be 'SUCCEEDED'
        (Get-UiProcessOutcome 7 $false).State | Should -Be 'ERROR'
        (Get-UiProcessOutcome 7 $true).State | Should -Be 'CANCELLED'
        (Get-UiProcessOutcome 7 $false).Message | Should -Match 'nenhuma nova mutação|Atualize a lista'
        (Get-UiProcessOutcome 7 $true).Message | Should -Match ('seguran' + [char]0x00E7 + 'a')
    }

    It 'uses process lifetime as progress and requests cooperative cancellation only' {
        $script:GuiText | Should -Match 'BusyTimer'
        $script:GuiText | Should -Match 'OperationProgress\.IsIndeterminate = \$busy'
        $script:GuiText | Should -Match 'CloseMainWindow\(\)'
        $script:GuiText | Should -Not -Match '(?i)Stop-Process|taskkill\.exe|Kill\(\)'
        $script:GuiText | Should -Match '\$rootArgs \+= ''-TestMode'''
        $script:GuiText | Should -Match 'CancelButton\.Add_Click'
    }

    It 'keeps failure recovery conservative and visible' {
        $script:GuiText | Should -Match ('A opera' + [char]0x00E7 + [char]0x00E3 + 'o terminou com erro')
        $script:GuiText | Should -Match ('Nenhuma nova muta' + [char]0x00E7 + [char]0x00E3 + 'o foi iniciada')
        $script:GuiText | Should -Match 'Refresh-Accounts'
        $script:GuiText | Should -Match 'OperationStatus\.Text = \$outcome\.State'
    }
}
