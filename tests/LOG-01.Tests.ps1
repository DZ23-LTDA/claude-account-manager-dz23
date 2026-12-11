Describe 'LOG-01 serialized guided login' {
    It 'rejects a concurrent guided login before touching profile state' {
        $isolated = Join-Path $env:TEMP ('dz23-log01-' + [guid]::NewGuid().ToString('N'))
        $lock = $null
        try {
            New-Item -ItemType Directory -Path $isolated -Force | Out-Null
            . (Join-Path (Split-Path $PSScriptRoot -Parent) 'claude-contas.ps1') -Versao -DataRoot $isolated -TestMode -Idioma en | Out-Null
            $lockPath = Join-Path (Join-Path $isolated 'locks') 'lifecycle.lock'
            New-Item -ItemType Directory -Path (Split-Path -Parent $lockPath) -Force | Out-Null
            $lock = [IO.File]::Open($lockPath, [IO.FileMode]::OpenOrCreate, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)

            $message = $null
            try { Invoke-Entrar 'Cliente' } catch { $message = $_.Exception.Message }

            if ([string]::IsNullOrWhiteSpace($message) -or $message -notmatch '(?i)(outra operação|another operation).*(recurso|resource)') {
                throw "Concurrent login was not rejected with the busy-resource message: $message"
            }
        } finally {
            if ($lock) { $lock.Dispose() }
            if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
}
