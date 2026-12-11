Describe 'LOG-03 sanitized callback and credential logging' {
    It 'redacts tokens, cookies and callback URLs in the central log sink' {
        $root = Split-Path $PSScriptRoot -Parent
        $isolated = Join-Path $env:TEMP ('dz23-log03-' + [guid]::NewGuid().ToString('N'))
        try {
            New-Item -ItemType Directory -Path $isolated -Force | Out-Null
            . (Join-Path $root 'claude-contas.ps1') -Versao -DataRoot $isolated -Idioma en | Out-Null
            Write-Log 'fixture token=SECRET_TOKEN cookie=SECRET_COOKIE callback=https://example.invalid/callback?code=SECRET_CODE'
            $log = Get-Content -LiteralPath $LogFile -Raw -Encoding UTF8
            foreach ($secret in @('SECRET_TOKEN', 'SECRET_COOKIE', 'SECRET_CODE', 'https://example.invalid/callback')) {
                if ($log.IndexOf($secret, [StringComparison]::Ordinal) -ge 0) { throw "Sensitive fixture leaked into log: $secret" }
            }
            if ($log -notmatch '\[REDACTED\]' -or $log -notmatch '\[URL_REDACTED\]') { throw 'Redaction markers are missing.' }
        } finally {
            if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }

    It 'does not register protocol handlers or read callback secrets from the manager source' {
        $root = Split-Path $PSScriptRoot -Parent
        $body = [IO.File]::ReadAllText((Join-Path $root 'claude-contas.ps1'), (New-Object Text.UTF8Encoding($false)))
        if ($body -match '(?im)Register-Protocol|New-ProtocolHandler|Set-ProtocolHandler') { throw 'Protocol handler registration was introduced.' }
        if ($body -match '(?im)Write-Log\s+.*(?:\$token|\$cookie|\$callbackUrl)') { throw 'A raw callback or credential variable is passed to Write-Log.' }
        if ($body -match '(?im)Write-Log\s+.*\$url' -and $body -notmatch '(?im)\[bool\]\$url') { throw 'A raw callback URL is passed to Write-Log.' }
    }
}
