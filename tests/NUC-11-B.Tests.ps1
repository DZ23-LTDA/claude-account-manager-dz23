Describe 'NUC-11-B selective cooperative close' {
BeforeAll {
    $script:CorePath = Join-Path (Split-Path $PSScriptRoot -Parent) 'claude-contas.ps1'
    $script:PowerShellPath = (Get-Command powershell.exe -ErrorAction Stop).Source

    function New-TestWorkspace {
        $parent = Join-Path ([IO.Path]::GetTempPath()) ('dz23-nuc11b-' + [guid]::NewGuid().ToString('N'))
        $root = Join-Path $parent 'data'
        New-Item -ItemType Directory -Path $root -Force | Out-Null
        Set-Content -LiteralPath (Join-Path $root 'test-claude-version.txt') -Value 'fixture-known' -Encoding UTF8
        [pscustomobject]@{ Parent = $parent; Root = $root }
    }

    function Invoke-Core([string[]]$Arguments) {
        $all = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $script:CorePath,
            '-TestMode', '-DataRoot', $script:Workspace.Root) + $Arguments
        $output = & $script:PowerShellPath @all 2>&1 | Out-String
        if ($LASTEXITCODE -ne 0) { throw "Core command failed ($LASTEXITCODE): $output" }
        $output
    }

    function Read-TestConfig {
        Get-Content -LiteralPath (Join-Path $script:Workspace.Root 'contas.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    }

    function Read-TestLedger {
        $parsed = Get-Content -LiteralPath (Join-Path $script:Workspace.Root 'test-launches.json') -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($parsed -is [Array] -and $parsed.Count -eq 1 -and $parsed[0].folder -is [Array]) {
            $folders = @($parsed[0].folder)
            $times = @($parsed[0].startedAtUtc)
            return @(for ($i = 0; $i -lt $folders.Count; $i++) {
                [pscustomobject]@{
                    folder = $folders[$i]
                    startedAtUtc = if ($i -lt $times.Count) { $times[$i] } else { $null }
                }
            })
        }
        @($parsed)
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

    It 'requires a protected backup before deleting an isolated profile' {
        Invoke-Core @('-Adicionar', 'Apagar') | Out-Null
        $config = Read-TestConfig
        $account = @($config.contas | Where-Object nome -eq 'Apagar')[0]
        Set-Content -LiteralPath (Join-Path $account.pasta 'marker.txt') -Value 'keep-a-recoverable-copy' -Encoding UTF8

        Invoke-Core @('-ExcluirDados', '-Remover', 'Apagar', '-ConfirmarExclusao') | Out-Null

        Test-Path -LiteralPath $account.pasta | Should -BeFalse
        @((Read-TestConfig).contas | Where-Object nome -eq 'Apagar').Count | Should -Be 0
        $backups = @(Get-ChildItem -LiteralPath (Join-Path $script:Workspace.Root 'backups') -Filter '*.dzbackup' -File)
        $backups.Count | Should -Be 1
    }

    It 'preserves the profile when protected backup creation fails' {
        Invoke-Core @('-Adicionar', 'FalhaBackup') | Out-Null
        $config = Read-TestConfig
        $account = @($config.contas | Where-Object nome -eq 'FalhaBackup')[0]
        New-Item -ItemType File -Path (Join-Path $account.pasta '__DZ23_BACKUP_MANIFEST.json') -Force | Out-Null

        { Invoke-Core @('-ExcluirDados', '-Remover', 'FalhaBackup', '-ConfirmarExclusao') } | Should -Throw

        Test-Path -LiteralPath $account.pasta -PathType Container | Should -BeTrue
        @((Read-TestConfig).contas | Where-Object nome -eq 'FalhaBackup').Count | Should -Be 1
    }

    It 'opens one selected profile through the real CLI flow using the isolated launcher ledger' {
        Invoke-Core @('-Adicionar', 'AbrirUm') | Out-Null
        Invoke-Core @('-Abrir', 'AbrirUm') | Out-Null

        $ledger = @(Read-TestLedger)
        @($ledger | Where-Object { $_.folder -like '*AbrirUm*' }).Count | Should -Be 1
    }

    It 'opens all registered profiles and confirms each isolated launch' {
        Invoke-Core @('-Adicionar', 'AbrirA') | Out-Null
        Invoke-Core @('-Adicionar', 'AbrirB') | Out-Null
        # The TestMode version fixture is already smoke-approved. Mark it as
        # known-good so this contract test never starts a real Claude process.
        $cfg = Read-TestConfig
        $cfg.ultimaVersaoClaude = 'fixture-known'
        $cfg | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $script:Workspace.Root 'contas.json') -Encoding UTF8
        Invoke-Core @('-AbrirTodas') | Out-Null

        $ledger = @(Read-TestLedger)
        $ledger.Count | Should -Be 3
        @($ledger | Where-Object { $_.folder -like '*AbrirA*' }).Count | Should -Be 1
        @($ledger | Where-Object { $_.folder -like '*AbrirB*' }).Count | Should -Be 1
        @($ledger | Where-Object { -not $_.folder }).Count | Should -Be 1
    }
}
