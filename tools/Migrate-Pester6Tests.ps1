#requires -Version 5.1
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$testRoot = Split-Path $PSScriptRoot -Parent
$testFiles = Get-ChildItem -LiteralPath (Join-Path $testRoot 'tests') -Filter '*.Tests.ps1' -File
$newline = [Environment]::NewLine

$replacements = @(
    @('\bShould\s+Not\s+BeLessThan\b', 'Should -Not -BeLessThan'),
    @('\bShould\s+Not\s+BeGreaterThan\b', 'Should -Not -BeGreaterThan'),
    @('\bShould\s+Not\s+Match\b', 'Should -Not -Match'),
    @('\bShould\s+Not\s+Be\b', 'Should -Not -Be'),
    @('\bShould\s+BeLessThan\b', 'Should -BeLessThan'),
    @('\bShould\s+BeGreaterThan\b', 'Should -BeGreaterThan'),
    @('\bShould\s+Match\b', 'Should -Match'),
    @('\bShould\s+Throw\b', 'Should -Throw'),
    @('\bShould\s+Be\b', 'Should -Be')
)

foreach ($file in $testFiles) {
    $raw = [IO.File]::ReadAllText($file.FullName)
    $raw = $raw.TrimStart([char]0xFEFF)
    $describeMatch = [regex]::Match($raw, '(?m)^Describe\b')
    if (-not $describeMatch.Success) {
        throw "No top-level Describe found in $($file.Name)"
    }

    $prefix = $raw.Substring(0, $describeMatch.Index).Trim()
    $body = $raw.Substring($describeMatch.Index)
    if ($prefix -and $prefix -notmatch '(?m)^\s*BeforeAll\s*\{') {
        $indented = ($prefix -split '\r?\n' | ForEach-Object { if ($_ -ne '') { '    ' + $_ } else { '' } }) -join $newline
        $raw = "BeforeAll {$newline$indented$newline}$newline$newline$body"
    }

    foreach ($replacement in $replacements) {
        $raw = [regex]::Replace($raw, $replacement[0], $replacement[1])
    }

    [IO.File]::WriteAllText($file.FullName, $raw, [Text.UTF8Encoding]::new($false))
    Write-Output "Migrated $($file.Name)"
}

$remaining = @()
foreach ($file in $testFiles) {
    $matches = Select-String -LiteralPath $file.FullName -Pattern '\bShould\s+(Be|Match|Throw|Not|BeLessThan|BeGreaterThan)\b'
    if ($matches) { $remaining += $matches }
}
if ($remaining.Count -gt 0) {
    $remaining | ForEach-Object { '{0}:{1}: {2}' -f $_.Path,$_.LineNumber,$_.Line.Trim() }
    throw "Legacy Should syntax remains in $($remaining.Count) location(s)."
}
