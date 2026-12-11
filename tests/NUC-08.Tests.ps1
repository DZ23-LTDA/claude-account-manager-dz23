Describe 'NUC-08 CLI and GUI contract' {
BeforeAll {
    $script:ProjectRoot = Split-Path $PSScriptRoot -Parent
    $script:CorePath = Join-Path $script:ProjectRoot 'claude-contas.ps1'
    $script:GuiPath = Join-Path $script:ProjectRoot 'claude-contas-gui.ps1'
    $script:ExitCodesPath = Join-Path $script:ProjectRoot 'docs\EXIT-CODES.md'
    $script:PowerShellPath = (Get-Command powershell.exe -ErrorAction Stop).Source

    function New-TestWorkspace {
        $parent = Join-Path ([IO.Path]::GetTempPath()) ('dz23-nuc08-' + [guid]::NewGuid().ToString('N'))
        $root = Join-Path $parent 'data'
        New-Item -ItemType Directory -Path $root -Force | Out-Null
        [pscustomobject]@{ Parent = $parent; Root = $root }
    }

    function Invoke-Core([string[]]$Arguments) {
        $all = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $script:CorePath,
            '-TestMode', '-Silencioso', '-DataRoot', $script:Workspace.Root) + $Arguments
        $output = & $script:PowerShellPath @all 2>&1 | Out-String
        [pscustomobject]@{ ExitCode = $LASTEXITCODE; Output = $output }
    }
}

BeforeEach { $script:Workspace = New-TestWorkspace }

AfterEach {
    if ($script:Workspace -and (Test-Path -LiteralPath $script:Workspace.Parent)) {
        Remove-Item -LiteralPath $script:Workspace.Parent -Recurse -Force -ErrorAction Stop
    }
}

    It 'tests the documented success and failure exit codes through the CLI' {
        $success = Invoke-Core @('-Adicionar', 'Cliente-01')
        $success.ExitCode | Should -Be 0

        $failure = Invoke-Core @('-Abrir', 'Perfil inexistente')
        $failure.ExitCode | Should -Be 1
    }

    It 'keeps GUI actions on the shared core and observes non-zero exits' {
        $gui = Get-Content -LiteralPath $script:GuiPath -Raw -Encoding UTF8
        $gui | Should -Match '(?i)function Invoke-Core'
        $gui | Should -Match '(?i)Start-Action.*-Abrir|Start-Action.*-AbrirTodas'
        $gui | Should -Match '(?i)exitCode -eq 0'
        $gui | Should -Match '(?i)terminou com erro.*código'
        $gui | Should -Not -Match '(?i)Invoke-Abrir|Invoke-Adicionar|Invoke-Remover|Invoke-Renomear'
    }

    It 'uses an argument array and rejects command-injection characters at the GUI boundary' {
        $gui = Get-Content -LiteralPath $script:GuiPath -Raw -Encoding UTF8
        $gui | Should -Match '(?i)\$parts\s*=\s*@\('
        $gui | Should -Match '(?i)function\s+Invoke-Core\(\[string\[\]\]\$ArgsText'
        $gui | Should -Match '(?i)ArgumentList\s*=\s*\$launchArgs'
        $gui | Should -Not -Match '(?i)\$start\.Arguments\s*='
        $gui | Should -Not -Match '(?i)\)\s*-join\s+[''\"]\s*[''\"]'
        $gui | Should -Match '(?i)x00-\\x1f'
        $gui | Should -Match '(?i)InputBox'
        $gui | Should -Match '(?i)\^\[\\p\{L\}\\p\{N\} _\.-\]'
        $gui | Should -Not -Match '(?i)cmd\.exe|Invoke-Expression|iex\s'
    }

    It 'documents the same binary exit contract used by the tests' {
        $docs = Get-Content -LiteralPath $script:ExitCodesPath -Raw -Encoding UTF8
        $docs | Should -Match '(?m)^\| `0` \|'
        $docs | Should -Match '(?m)^\| `1` \|'
        $docs | Should -Match '(?i)qualquer código diferente de zero'
        $docs | Should -Match '(?i)arrays? \(`string\[\]`\)|string\[\]'
    }
}
