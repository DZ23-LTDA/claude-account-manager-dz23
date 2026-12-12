$ErrorActionPreference = 'Stop'

Describe 'V4.2.1 addendum requirements' {
    It 'keeps the approved addendum requirements explicit and unique' {
        $root = Split-Path $PSScriptRoot -Parent
        $path = Join-Path $root 'planning\REQUIREMENTS-V4.2.1-ADENDO.json'
        $json = Get-Content -LiteralPath $path -Raw -Encoding UTF8
        $items = @(($json | ConvertFrom-Json))
        $items.Count | Should -Be 21
        (@($items | Where-Object { $_.id -notmatch '^V421-[A-Z0-9]+-\d{2}$' })).Count | Should -Be 0
        (@($items | ForEach-Object id | Sort-Object -Unique)).Count | Should -Be 21
        (@($items | Where-Object { $_.status -ne 'NOT_STARTED' })).Count | Should -Be 0
        (@($items | Where-Object { $_.gate -notmatch '^V4-G[0-9]+$' })).Count | Should -Be 0
    }
}
