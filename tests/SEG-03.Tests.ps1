Describe 'SEG-03 profile name and path input boundaries' {
    It 'rejects command syntax in names and treats hostile path characters literally' {
        $root = Split-Path $PSScriptRoot -Parent
        $isolated = Join-Path $env:TEMP ('dz23-seg03-' + [guid]::NewGuid().ToString('N'))
        $literalPath = Join-Path $env:TEMP ('dz23-seg03-profile & literal-' + [guid]::NewGuid().ToString('N'))
        try {
            New-Item -ItemType Directory -Path $isolated -Force | Out-Null
            . (Join-Path $root 'claude-contas.ps1') -Versao -DataRoot $isolated -Idioma en | Out-Null
            foreach ($name in @('bad&name', 'bad;name', ("bad" + [char]0x000A + 'name'), ("bad" + [char]0x0001 + 'name'), 'bad|name')) {
                $rejected = $false
                try { $null = Invoke-Adicionar $name $null } catch { $rejected = $true }
                if (-not $rejected) { throw "Injection-shaped profile name was accepted: $name" }
            }
            New-Item -ItemType Directory -Path $literalPath -Force | Out-Null
            $record = Invoke-Adicionar 'Cliente Unicode' $literalPath
            if (-not [string]::Equals([IO.Path]::GetFullPath($record.pasta), [IO.Path]::GetFullPath($literalPath), [StringComparison]::OrdinalIgnoreCase)) {
                throw 'A path containing shell metacharacters was not preserved literally.'
            }
            if (-not (Test-Path -LiteralPath $literalPath -PathType Container)) { throw 'Literal profile directory disappeared.' }
            $cfg = Get-Config
            if (@($cfg.contas | Where-Object { $_.nome -eq 'Cliente Unicode' }).Count -ne 1) { throw 'Literal profile was not persisted.' }
        } finally {
            if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue }
            if (Test-Path -LiteralPath $literalPath) { Remove-Item -LiteralPath $literalPath -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
}
