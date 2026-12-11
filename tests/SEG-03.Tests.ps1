Describe 'SEG-03 profile name and path input boundaries' {
    It 'rejects command syntax in names and treats hostile path characters literally' {
        $root = Split-Path $PSScriptRoot -Parent
        $isolated = Join-Path $env:TEMP ('dz23-seg03-' + [guid]::NewGuid().ToString('N'))
        $literalPath = Join-Path $env:TEMP ('dz23-seg03-profile & literal-' + [guid]::NewGuid().ToString('N'))
        try {
            New-Item -ItemType Directory -Path $isolated -Force | Out-Null
            . (Join-Path $root 'claude-contas.ps1') -Versao -DataRoot $isolated -TestMode -Idioma en | Out-Null
            foreach ($name in @('bad&name', 'bad;name', ("bad" + [char]0x000A + 'name'), ("bad" + [char]0x0001 + 'name'), 'bad|name')) {
                $rejected = $false
                try { $null = Invoke-Adicionar $name $null } catch { $rejected = $true }
                if (-not $rejected) { throw "Injection-shaped profile name was accepted: $name" }
            }
            New-Item -ItemType Directory -Path $literalPath -Force | Out-Null
            $fixture = [ordered]@{
                principal = [ordered]@{ nome = 'Principal'; numero = 1; cor = '#D97757' }
                contas = @([ordered]@{
                    id = ([guid]::NewGuid().ToString('D')); nome = 'Cliente Unicode'; numero = 2
                    cor = '#2F6FED'; pasta = [IO.Path]::GetFullPath($literalPath)
                })
                estiloIcone = 'logo'; autoAtualizar = $false; ultimaChecagem = ''
                agendador = [ordered]@{ ativo = $false; horarios = @() }
                ultimaVersaoClaude = ''; ultimoTeste = ''
            }
            $fixture | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $ConfigFile -Encoding UTF8
            $cfg = Get-Config
            if (-not [string]::Equals([IO.Path]::GetFullPath($cfg.contas[0].pasta), [IO.Path]::GetFullPath($literalPath), [StringComparison]::OrdinalIgnoreCase)) {
                throw 'A path containing shell metacharacters was not preserved literally.'
            }
            if (-not (Test-Path -LiteralPath $literalPath -PathType Container)) { throw 'Literal profile directory disappeared.' }
        } finally {
            if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue }
            if (Test-Path -LiteralPath $literalPath) { Remove-Item -LiteralPath $literalPath -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
}
