Describe 'VIA-02 isolated user-data-dir boundary' {
    It 'writes only the requested fixture launch record and preserves other managed profiles' {
        $root = Split-Path $PSScriptRoot -Parent
        $isolated = Join-Path $env:TEMP ('dz23-via02-' + [guid]::NewGuid().ToString('N'))
        try {
            New-Item -ItemType Directory -Path $isolated -Force | Out-Null
            . (Join-Path $root 'claude-contas.ps1') -Versao -DataRoot $isolated -TestMode -Idioma en | Out-Null
            $profileA = Join-Path $isolated 'perfisA'; $profileB = Join-Path $isolated 'perfisB'; $target = Join-Path $isolated 'perfisTarget'
            New-Item -ItemType Directory -Path $profileA,$profileB,$target -Force | Out-Null
            Set-Content -LiteralPath (Join-Path $profileA 'sentinel.txt') -Value 'A' -Encoding UTF8
            Set-Content -LiteralPath (Join-Path $profileB 'sentinel.txt') -Value 'B' -Encoding UTF8
            $before = @($profileA,$profileB) | ForEach-Object { Get-ChildItem -LiteralPath $_ -File -Recurse | Get-FileHash | Select-Object Path,Hash } | ConvertTo-Json -Depth 4
            Start-ClaudeWith $target $null
            $after = @($profileA,$profileB) | ForEach-Object { Get-ChildItem -LiteralPath $_ -File -Recurse | Get-FileHash | Select-Object Path,Hash } | ConvertTo-Json -Depth 4
            if ($before -ne $after) { throw 'A launch with an isolated user-data-dir changed another managed profile.' }
            $ledger = Get-Content -LiteralPath (Join-Path $isolated 'test-launches.json') -Raw | ConvertFrom-Json
            @($ledger).Count | Should -Be 1
            $ledger[0].folder | Should -Be ([IO.Path]::GetFullPath($target))
        } finally {
            if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
}
