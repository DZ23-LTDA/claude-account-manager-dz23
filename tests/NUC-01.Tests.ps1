BeforeAll {
    $root = Split-Path $PSScriptRoot -Parent
    $corePath = Join-Path $root 'claude-contas.ps1'
    $tokens = $null
    $errors = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($corePath, [ref]$tokens, [ref]$errors)
    if (@($errors).Count -gt 0) { throw 'Core parse failed' }
    $paramBlock = $ast.Find({ param($n) $n -is [System.Management.Automation.Language.ParamBlockAst] }, $true)
    $scriptText = Get-Content -LiteralPath $corePath -Raw
    $guiText = Get-Content -LiteralPath (Join-Path $root 'claude-contas-gui.ps1') -Raw
}

Describe 'NUC-01 isolated data root' {
    It 'exposes an optional DataRoot parameter' {
        @($paramBlock.Parameters.Name.VariablePath.UserPath) | Should -Contain 'DataRoot'
    }

    It 'contains explicit isolated-root routing for manager-owned paths' {
        $scriptText | Should -Match '\$UsingDataRoot\s*=\s*-not\s+\[string\]::IsNullOrWhiteSpace\(\$DataRoot\)'
        $scriptText | Should -Match '\$PerfisDir\s*=\s*if\s*\(\$UsingDataRoot\)'
        $scriptText | Should -Match '\$SkillDir\s*=\s*if\s*\(\$UsingDataRoot\)'
    }

    It 'does not create files in the real manager roots when an isolated root is supplied' {
        $isolated = Join-Path $env:TEMP ('dz23-nuc01-' + [guid]::NewGuid().ToString('N'))
        $realBase = Join-Path $env:LOCALAPPDATA 'ClaudeContas'
        $realProfiles = Join-Path $env:USERPROFILE 'ClaudeContas'
        $before = @($realBase, $realProfiles) | ForEach-Object {
            [pscustomobject]@{ Path = $_; Exists = Test-Path -LiteralPath $_; Hash = if (Test-Path -LiteralPath $_) { (Get-ChildItem -LiteralPath $_ -Recurse -Force -File -ErrorAction SilentlyContinue | Get-FileHash -Algorithm SHA256 | ForEach-Object Hash) -join ',' } else { '' } }
        }
        try {
            & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $corePath -TestMode -Diagnostico -Silencioso -DataRoot $isolated *> $null
            # Diagnostics may legitimately return 1 when Claude is not available;
            # isolation is proven by the filesystem boundary, not app readiness.
            $LASTEXITCODE | Should -BeIn @(0, 1)
            Test-Path -LiteralPath $isolated | Should -Be $true
            $after = @($realBase, $realProfiles) | ForEach-Object {
                [pscustomobject]@{ Path = $_; Exists = Test-Path -LiteralPath $_; Hash = if (Test-Path -LiteralPath $_) { (Get-ChildItem -LiteralPath $_ -Recurse -Force -File -ErrorAction SilentlyContinue | Get-FileHash -Algorithm SHA256 | ForEach-Object Hash) -join ',' } else { '' } }
            }
            ($before | ConvertTo-Json -Compress) | Should -Be ($after | ConvertTo-Json -Compress)
        } finally {
            if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }

    It 'routes the GUI through the same optional DataRoot' {
        $guiText | Should -Match '\[string\]\$DataRoot'
        $guiText | Should -Match '\$Base\s*=\s*if\s*\(\$UsingDataRoot\)'
        $guiText | Should -Match '-DataRoot'
        $guiText | Should -Match '\[switch\]\$TestMode'
        $guiText | Should -Match '\$rootArgs\s*\+=\s*''-TestMode'''
        $guiText | Should -Match '\$MainProfile\s*=\s*if\s*\(\$UsingDataRoot\)'
        $guiText | Should -Match 'Test-UnderManagedRoot'
    }
}
