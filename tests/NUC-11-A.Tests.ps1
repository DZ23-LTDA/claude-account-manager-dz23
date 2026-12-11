Describe 'NUC-11-A profile management in an isolated DataRoot' {
BeforeAll {
    $script:CorePath = Join-Path (Split-Path $PSScriptRoot -Parent) 'claude-contas.ps1'
    $script:PowerShellPath = (Get-Command powershell.exe -ErrorAction Stop).Source

    function New-TestWorkspace {
        $parent = Join-Path ([IO.Path]::GetTempPath()) ('dz23-nuc11a-' + [guid]::NewGuid().ToString('N'))
        $root = Join-Path $parent 'data'
        $fixture = Join-Path $parent 'fixture-existente'
        New-Item -ItemType Directory -Path $root, $fixture -Force | Out-Null
        Set-Content -LiteralPath (Join-Path $fixture 'session.txt') -Value 'fixture-content' -Encoding UTF8
        return [pscustomobject]@{ Parent = $parent; Root = $root; Fixture = $fixture }
    }

    function Invoke-Core([string[]]$Arguments) {
        $all = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $script:CorePath,
            '-TestMode', '-Silencioso', '-DataRoot', $script:Workspace.Root) + $Arguments
        $output = & $script:PowerShellPath @all 2>&1 | Out-String
        if ($LASTEXITCODE -ne 0) { throw "Core command failed ($LASTEXITCODE): $output" }
        return $output
    }

    function Read-TestConfig {
        return (Get-Content -LiteralPath (Join-Path $script:Workspace.Root 'contas.json') -Raw -Encoding UTF8 | ConvertFrom-Json)
    }

    function Get-Account([string]$Name, $Config = (Read-TestConfig)) {
        return @($Config.contas | Where-Object { $_.nome -eq $Name }) | Select-Object -First 1
    }
}

BeforeEach {
    $script:Workspace = New-TestWorkspace
}

AfterEach {
    if ($script:Workspace -and (Test-Path -LiteralPath $script:Workspace.Parent)) {
        Remove-Item -LiteralPath $script:Workspace.Parent -Recurse -Force -ErrorAction Stop
    }
}

    It 'creates a profile only inside the temporary DataRoot' {
        Invoke-Core @('-Adicionar', 'Criado') | Out-Null

        $config = Read-TestConfig
        $account = Get-Account 'Criado' $config
        $account | Should -Not -BeNullOrEmpty
        ([IO.Path]::GetFullPath($account.pasta)).StartsWith(([IO.Path]::GetFullPath($script:Workspace.Root) + '\'), [StringComparison]::OrdinalIgnoreCase) | Should -BeTrue
        Test-Path -LiteralPath $account.pasta -PathType Container | Should -BeTrue
    }

    It 'imports an existing fixture folder without copying or following reparse points' {
        Invoke-Core @('-Importar', 'Importado', '-Pasta', $script:Workspace.Fixture) | Out-Null

        $config = Read-TestConfig
        $account = Get-Account 'Importado' $config
        ([IO.Path]::GetFullPath($account.pasta)).Equals(([IO.Path]::GetFullPath($script:Workspace.Fixture)), [StringComparison]::OrdinalIgnoreCase) | Should -BeTrue
        [guid]::TryParse([string]$account.id, [ref]([guid]::Empty)) | Should -BeTrue
        (Get-Content -LiteralPath (Join-Path $script:Workspace.Fixture 'session.txt') -Raw).Trim() | Should -Be 'fixture-content'
    }

    It 'renames a profile while preserving its GUID and folder' {
        Invoke-Core @('-Adicionar', 'Antes') | Out-Null
        $before = Get-Account 'Antes'

        Invoke-Core @('-Renomear', 'Antes', '-Para', 'Depois') | Out-Null

        $after = Get-Account 'Depois'
        $after.id | Should -Be $before.id
        $after.pasta | Should -Be $before.pasta
        (Get-Account 'Antes') | Should -BeNullOrEmpty
    }

    It 'reorders profiles in contas.json while preserving each GUID and folder' {
        foreach ($name in @('A', 'B', 'C')) { Invoke-Core @('-Adicionar', $name) | Out-Null }
        $before = Read-TestConfig
        $identity = @{}
        foreach ($account in $before.contas) { $identity[$account.nome] = @([string]$account.id, [string]$account.pasta) }

        Invoke-Core @('-Reordenar', 'C', '-Posicao', '1') | Out-Null

        $after = Read-TestConfig
        @($after.contas | Sort-Object numero | ForEach-Object nome) | Should -Be @('C', 'A', 'B')
        foreach ($account in $after.contas) {
            $account.id | Should -Be $identity[$account.nome][0]
            $account.pasta | Should -Be $identity[$account.nome][1]
        }
        @($after.contas | Sort-Object numero | ForEach-Object numero) | Should -Be @(2, 3, 4)
    }

    It 'removes only the registration and preserves the profile data' {
        Invoke-Core @('-Adicionar', 'Remover') | Out-Null
        $account = Get-Account 'Remover'
        $marker = Join-Path $account.pasta 'keep-me.txt'
        Set-Content -LiteralPath $marker -Value 'preserve' -Encoding UTF8

        Invoke-Core @('-Remover', 'Remover') | Out-Null

        (Get-Account 'Remover') | Should -BeNullOrEmpty
        Test-Path -LiteralPath $account.pasta -PathType Container | Should -BeTrue
        (Get-Content -LiteralPath $marker -Raw).Trim() | Should -Be 'preserve'
    }
}
