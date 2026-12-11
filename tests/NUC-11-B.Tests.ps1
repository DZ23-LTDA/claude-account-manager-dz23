Describe 'NUC-11-B selective cooperative close' {
BeforeAll {
    $script:CorePath = Join-Path (Split-Path $PSScriptRoot -Parent) 'claude-contas.ps1'
    $script:PowerShellPath = (Get-Command powershell.exe -ErrorAction Stop).Source

    function New-TestWorkspace {
        $parent = Join-Path ([IO.Path]::GetTempPath()) ('dz23-nuc11b-' + [guid]::NewGuid().ToString('N'))
        $root = Join-Path $parent 'data'
        New-Item -ItemType Directory -Path $root -Force | Out-Null
        [pscustomobject]@{ Parent = $parent; Root = $root }
    }

    function Invoke-Core([string[]]$Arguments) {
        $all = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $script:CorePath,
            '-TestMode', '-Silencioso', '-DataRoot', $script:Workspace.Root) + $Arguments
        $output = & $script:PowerShellPath @all 2>&1 | Out-String
        if ($LASTEXITCODE -ne 0) { throw "Core command failed ($LASTEXITCODE): $output" }
        $output
    }

    function Read-TestConfig {
        Get-Content -LiteralPath (Join-Path $script:Workspace.Root 'contas.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    }
}

BeforeEach { $script:Workspace = New-TestWorkspace }

AfterEach {
    if ($script:Workspace -and (Test-Path -LiteralPath $script:Workspace.Parent)) {
        Remove-Item -LiteralPath $script:Workspace.Parent -Recurse -Force -ErrorAction Stop
    }
}

    It 'closes a selected profile operation without touching real Claude when isolated and already closed' {
        Invoke-Core @('-Adicionar', 'Fechavel') | Out-Null
        Invoke-Core @('-Fechar', 'Fechavel') | Out-Null

        $config = Read-TestConfig
        @($config.contas | Where-Object nome -eq 'Fechavel').Count | Should -Be 1
        Test-Path -LiteralPath (Join-Path $script:Workspace.Root 'perfis') -PathType Container | Should -BeTrue
    }

    It 'keeps the cooperative close implementation free of forced termination' {
        $core = Get-Content -LiteralPath $script:CorePath -Raw -Encoding UTF8
        $close = [regex]::Match($core, '(?s)function Invoke-Fechar.*?(?=\nfunction |\n# )').Value
        $close | Should -Match 'Stop-Tree'
        $close | Should -Not -Match '(?i)taskkill|/F|Stop-Process'
    }
}
