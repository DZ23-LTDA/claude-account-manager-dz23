$ErrorActionPreference = 'Stop'

Describe 'V4.2 requirements generation' {
    It 'derives exactly the 123 unique requirements from the V4.2 plan' {
        $root = Split-Path $PSScriptRoot -Parent
        $script = Join-Path $root 'tools\Generate-V4Requirements.ps1'
        $output = Join-Path ([IO.Path]::GetTempPath()) ('requirements-v4-' + [guid]::NewGuid().ToString('N') + '.json')
        try {
            & pwsh -NoProfile -File $script -OutputPath $output | Out-Null
            $json = Get-Content -LiteralPath $output -Raw -Encoding UTF8
            $items = @(($json | ConvertFrom-Json))
            $items.Count | Should -Be 123
            (@($items | ForEach-Object id | Sort-Object -Unique)).Count | Should -Be 123
            (@($items | Where-Object { $_.gate -notmatch '^V4-G[0-9]+$' })).Count | Should -Be 0
            (@($items | Where-Object { $_.status -ne 'NOT_STARTED' })).Count | Should -Be 0
        } finally { if (Test-Path -LiteralPath $output) { Remove-Item -LiteralPath $output -Force -ErrorAction SilentlyContinue } }
    }
}
