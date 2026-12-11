Describe 'RST-05 restored file hashes' {
    It 'verifies hashes for Unicode, hidden, nested and long-path files' {
        $root = Split-Path $PSScriptRoot -Parent
        $isolated = Join-Path $env:TEMP ('dz23-rst05-' + [guid]::NewGuid().ToString('N'))
        try {
            New-Item -ItemType Directory -Path $isolated -Force | Out-Null
            . (Join-Path $root 'claude-contas.ps1') -Versao -DataRoot $isolated -Idioma en | Out-Null
            $stage = Join-Path $isolated 'stage'
            New-Item -ItemType Directory -Path $stage -Force | Out-Null
            $longDir = Join-Path $stage ('nested-' + ('x' * 35) + '\inner-' + ('y' * 35))
            New-Item -ItemType Directory -Path $longDir -Force | Out-Null
            $paths = @(
                (Join-Path $stage 'café.txt'),
                (Join-Path $stage '.hidden-fixture'),
                (Join-Path $longDir 'payload.txt')
            )
            Set-Content -LiteralPath $paths[0] -Value 'unicode' -Encoding UTF8
            Set-Content -LiteralPath $paths[1] -Value 'hidden' -Encoding UTF8
            Set-Content -LiteralPath $paths[2] -Value 'nested-long-path' -Encoding UTF8
            $records = @($paths | ForEach-Object {
                $item = Get-Item -LiteralPath $_ -Force
                [pscustomobject]@{ path = $_.Substring($stage.Length + 1).Replace('\','/'); length = [long]$item.Length; sha256 = (Get-FileHash -LiteralPath $_ -Algorithm SHA256).Hash }
            })
            Assert-RestoredManifest $stage $records
            $tampered = [IO.File]::ReadAllBytes($paths[0]); $tampered[0] = $tampered[0] -bxor 1; [IO.File]::WriteAllBytes($paths[0], $tampered)
            $failedClosed = $false
            try { Assert-RestoredManifest $stage $records } catch { $failedClosed = $true }
            if (-not $failedClosed) { throw 'Tampered restored file was accepted.' }
        } finally {
            if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
}
