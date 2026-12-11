$ErrorActionPreference = 'Stop'

Describe 'QUI-04 cooperative close and timeout' {
    BeforeAll {
        $script:Root = Split-Path $PSScriptRoot -Parent
        $script:CoreText = Get-Content -LiteralPath (Join-Path $script:Root 'claude-contas.ps1') -Raw -Encoding UTF8
    }

    It 'has no forced termination in the close path' {
        $stopBody = [regex]::Match($script:CoreText, '(?s)function Stop-Tree\(\[int\]\$procId\) \{(?<body>.*?)\n\}').Groups['body'].Value
        $closeBody = [regex]::Match($script:CoreText, '(?s)function Invoke-Fechar.*?(?=\r?\nfunction |\r?\n# )').Value
        $stopBody | Should -Not -Match '(?i)taskkill|Stop-Process|/F|\-Force'
        $closeBody | Should -Not -Match '(?i)taskkill|Stop-Process|/F|\-Force'
        $closeBody | Should -Match 'Stop-Tree'
    }

    It 'fails closed when a cooperative-close phantom ignores the request' {
        $definition = [regex]::Match($script:CoreText, '(?s)function Stop-Tree\(\[int\]\$procId\) \{.*?(?=\r?\n# )').Value
        $definition | Should -Match 'CloseMainWindow'

        $script:cimCalls = 0
        $script:closeCalled = $false
        $script:forcedCalled = $false
        function global:Get-CimInstance {
            $script:cimCalls++
            [pscustomobject]@{ ProcessId = 4242 }
        }
        function global:Get-Process {
            $p = [pscustomobject]@{ MainWindowHandle = 99 }
            $p | Add-Member -MemberType ScriptMethod -Name CloseMainWindow -Value { $script:closeCalled = $true; return $true }
            $p
        }
        function global:Start-Sleep { }
        function global:Stop-Process { $script:forcedCalled = $true }
        Invoke-Expression $definition

        { Stop-Tree 4242 } | Should -Throw
        $script:closeCalled | Should -BeTrue
        $script:cimCalls | Should -BeGreaterOrEqual 21
        $script:forcedCalled | Should -BeFalse
    }
}
