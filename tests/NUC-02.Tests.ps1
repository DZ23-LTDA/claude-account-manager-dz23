BeforeAll {
    $root = Split-Path $PSScriptRoot -Parent
    $core = Join-Path $root 'claude-contas.ps1'
    $powershell = (Get-Command powershell.exe -ErrorAction Stop).Source
}

Describe 'NUC-02 stable profile identities' {
    It 'migrates legacy profiles idempotently and preserves IDs across rename and slot changes' {
        $isolated = Join-Path $env:TEMP ('dz23-nuc02-' + [guid]::NewGuid().ToString('N'))
        $profile = Join-Path $env:TEMP ('dz23-nuc02-profile-' + [guid]::NewGuid().ToString('N'))
        try {
            New-Item -ItemType Directory -Path $isolated,$profile -Force | Out-Null
            $legacy = [ordered]@{
                principal = [ordered]@{ nome = 'Principal'; numero = 1; cor = '#D97757' }
                contas = @([ordered]@{ nome = 'Cliente'; numero = 2; cor = '#2F6FED'; pasta = $profile })
                estiloIcone = 'logo'
                autoAtualizar = $false
                ultimaChecagem = ''
                agendador = [ordered]@{ ativo = $false; horarios = @() }
                ultimaVersaoClaude = ''
                ultimoTeste = ''
            }
            $config = Join-Path $isolated 'contas.json'
            $legacy | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $config -Encoding UTF8

            & $powershell -NoProfile -ExecutionPolicy Bypass -File $core -DataRoot $isolated -TestMode -Diagnostico -Silencioso *> $null
            $firstExit = $LASTEXITCODE
            $first = Get-Content -LiteralPath $config -Raw -Encoding UTF8 | ConvertFrom-Json

            $principalId = [string]$first.principal.id
            $accountId = [string]$first.contas[0].id
            [guid]::TryParse($principalId, [ref]([guid]::Empty)) | Should -BeTrue
            [guid]::TryParse($accountId, [ref]([guid]::Empty)) | Should -BeTrue
            $firstExit | Should -Be 0

            $first.contas[0].nome = 'Cliente Renomeado'
            $first.contas[0].numero = 9
            $first | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $config -Encoding UTF8

            & $powershell -NoProfile -ExecutionPolicy Bypass -File $core -DataRoot $isolated -TestMode -Diagnostico -Silencioso *> $null
            $secondExit = $LASTEXITCODE
            $second = Get-Content -LiteralPath $config -Raw -Encoding UTF8 | ConvertFrom-Json

            $secondExit | Should -Be 0
            [string]$second.principal.id | Should -Be $principalId
            [string]$second.contas[0].id | Should -Be $accountId
            [string]$second.contas[0].nome | Should -Be 'Cliente Renomeado'
            [int]$second.contas[0].numero | Should -Be 9
        }
        finally {
            if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue }
            if (Test-Path -LiteralPath $profile) { Remove-Item -LiteralPath $profile -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
}
