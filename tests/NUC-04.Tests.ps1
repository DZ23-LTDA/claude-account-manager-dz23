BeforeAll {
    $root = Split-Path $PSScriptRoot -Parent
    $corePath = Join-Path $root 'claude-contas.ps1'
}

Describe 'NUC-04 configuration recovery' {
    It 'preserves an invalid configuration instead of silently resetting it' {
        $isolated = Join-Path $env:TEMP ('dz23-nuc04-' + [guid]::NewGuid().ToString('N'))
        $config = Join-Path $isolated 'contas.json'
        try {
            & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $corePath -TestMode -Diagnostico -Silencioso -DataRoot $isolated *> $null
            $firstExit = $LASTEXITCODE
            $firstExit | Should -Be 0
            $invalid = '{ this is not valid JSON'
            Set-Content -LiteralPath $config -Value $invalid -Encoding UTF8
            & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $corePath -TestMode -Diagnostico -Silencioso -DataRoot $isolated *> $null
            $LASTEXITCODE | Should -Be 1
            (Get-Content -LiteralPath $config -Raw -Encoding UTF8).Trim() | Should -Be $invalid
            @(Get-ChildItem -LiteralPath $isolated -Filter 'contas.json.corrompido-*.bak' -File) | Should -HaveCount 1
        } finally {
            if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
}
