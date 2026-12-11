BeforeAll {
    $root = Split-Path $PSScriptRoot -Parent
    $script:CorePath = Join-Path $root 'claude-contas.ps1'
    $script:InfoPath = Join-Path $root 'tools\Get-InstallationInfo.ps1'
    $script:PowerShellPath = (Get-Command powershell.exe -ErrorAction Stop).Source
    $script:PwshPath = (Get-Command pwsh -ErrorAction Stop).Source
    $script:CoreText = Get-Content -LiteralPath $script:CorePath -Raw
}

Describe 'NUC-09 VIA-01 effective Claude data root' {
    It 'does not use a fixed LOCALAPPDATA Claude path as the main profile' {
        $script:CoreText | Should -Match '(?i)function Get-Via01DataRoot'
        $script:CoreText | Should -Match '(?i)Via01DataRootSource'
        $script:CoreText | Should -Not -Match '\$DefaultProfileDir\s*=.*Join-Path\s+\$env:LOCALAPPDATA\s+''Claude'''
    }

    It 'discovers a fixture outside the manager root through the isolated diagnostic' {
        $parent = Join-Path $env:TEMP ('dz23-nuc09-' + [guid]::NewGuid().ToString('N'))
        $manager = Join-Path $parent 'manager-root'
        $fixture = Join-Path $parent 'effective-claude-data'
        New-Item -ItemType Directory -Path (Join-Path $fixture 'Local Storage') -Force | Out-Null
        New-Item -ItemType Directory -Path $manager -Force | Out-Null
        $oldFixture = $env:CLAUDE_CONTAS_VIA_DATA_ROOT
        try {
            $env:CLAUDE_CONTAS_VIA_DATA_ROOT = $fixture
            $output = & $script:PowerShellPath -NoProfile -ExecutionPolicy Bypass -File $script:CorePath -TestMode -Diagnostico -DataRoot $manager 2>&1
            $LASTEXITCODE | Should -Be 0
            ($output -join "`n") | Should -Match ([regex]::Escape([IO.Path]::GetFullPath($fixture)))
            ($output -join "`n") | Should -Match 'source: test-fixture'
            (Test-Path -LiteralPath (Join-Path $manager 'contas.json')) | Should -BeTrue
        } finally {
            if ($null -eq $oldFixture) { Remove-Item Env:CLAUDE_CONTAS_VIA_DATA_ROOT -ErrorAction SilentlyContinue }
            else { $env:CLAUDE_CONTAS_VIA_DATA_ROOT = $oldFixture }
            if (Test-Path -LiteralPath $parent) { Remove-Item -LiteralPath $parent -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }

    It 'publishes the effective root and evidence in structured VIA-01 output' {
        $parent = Join-Path $env:TEMP ('dz23-nuc09-info-' + [guid]::NewGuid().ToString('N'))
        $fixture = Join-Path $parent 'effective-claude-data'
        New-Item -ItemType Directory -Path (Join-Path $fixture 'Preferences') -Force | Out-Null
        try {
            $json = & $script:PwshPath -NoProfile -File $script:InfoPath -AsJson -DataRootFixture $fixture | Out-String
            $LASTEXITCODE | Should -Be 0
            $info = $json | ConvertFrom-Json
            $info.effective_data_root | Should -Be ([IO.Path]::GetFullPath($fixture))
            $info.effective_data_root_source | Should -Be 'test-fixture'
            @($info.effective_data_root_markers) | Should -Contain 'Preferences'
            $info.process_started | Should -BeFalse
            $info.credential_values_read | Should -BeFalse
        } finally {
            if (Test-Path -LiteralPath $parent) { Remove-Item -LiteralPath $parent -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
}
