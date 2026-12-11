Describe 'SEG-02 sanitized and bounded logs' {
    It 'redacts sensitive fixtures and rotates the central log' {
        $root = Split-Path $PSScriptRoot -Parent
        $isolated = Join-Path $env:TEMP ('dz23-seg02-' + [guid]::NewGuid().ToString('N'))
        try {
            New-Item -ItemType Directory -Path $isolated -Force | Out-Null
            . (Join-Path $root 'claude-contas.ps1') -Versao -DataRoot $isolated -Idioma en | Out-Null
            $lines = 1..3000 | ForEach-Object { ('fixture-{0:d4} ' -f $_) + ('x' * 400) }
            Set-Content -LiteralPath $LogFile -Value $lines -Encoding UTF8
            Write-Log 'token=SEG02_TOKEN cookie=SEG02_COOKIE callback=https://example.invalid/callback?code=SEG02_CODE'
            $saved = Get-Content -LiteralPath $LogFile -Raw -Encoding UTF8
            if ($saved.IndexOf('SEG02_TOKEN', [StringComparison]::Ordinal) -ge 0 -or
                $saved.IndexOf('SEG02_COOKIE', [StringComparison]::Ordinal) -ge 0 -or
                $saved.IndexOf('SEG02_CODE', [StringComparison]::Ordinal) -ge 0) {
                throw 'Sensitive fixture survived log sanitization.'
            }
            if ((Get-Content -LiteralPath $LogFile).Count -gt 2001) { throw 'Log rotation retained more than the configured tail.' }
            if ((Get-Item -LiteralPath $LogFile).Length -ge 1048576) { throw 'Log rotation did not keep the retained log below 1 MiB.' }
        } finally {
            if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
}
