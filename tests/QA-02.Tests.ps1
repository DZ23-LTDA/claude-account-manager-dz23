$ErrorActionPreference = 'Stop'

Describe 'QA-02 N1 behavioral coverage verifier' {
    It 'counts a runtime operation with an assertion and rejects a source-text-only test' {
        $root = Join-Path $env:TEMP ('dz23-qa02-' + [guid]::NewGuid().ToString('N'))
        $requirements = Join-Path $root 'REQUIREMENTS.json'
        $tests = Join-Path $root 'tests'
        $tool = Join-Path (Split-Path $PSScriptRoot -Parent) 'tools\Test-N1BehaviorCoverage.ps1'
        try {
            New-Item -ItemType Directory -Path $tests -Force | Out-Null
            @(
                [pscustomobject]@{ id='GOOD-01'; level='N1'; status='NOT_STARTED' },
                [pscustomobject]@{ id='BAD-01'; level='N1'; status='NOT_STARTED' },
                [pscustomobject]@{ id='N2-01'; level='N2'; status='NOT_STARTED' }
            ) | ConvertTo-Json | Set-Content -LiteralPath $requirements -Encoding UTF8
            @'
Describe 'runtime fixture' {
    It 'executes a filesystem operation and asserts the result' {
        $path = Join-Path $env:TEMP ('qa02-' + [guid]::NewGuid().ToString('N'))
        try { New-Item -ItemType File -Path $path -Force | Out-Null; Test-Path $path | Should -BeTrue }
        finally { if (Test-Path $path) { Remove-Item $path -Force } }
    }
}
'@ | Set-Content -LiteralPath (Join-Path $tests 'GOOD-01.Tests.ps1') -Encoding UTF8
            @'
Describe 'text fixture' {
    It 'only inspects source text' {
        (Get-Content -Raw $PSCommandPath) | Should -Match 'Describe'
    }
}
'@ | Set-Content -LiteralPath (Join-Path $tests 'BAD-01.Tests.ps1') -Encoding UTF8

            $json = & pwsh -NoProfile -File $tool -RequirementsPath $requirements -TestsPath $tests -Json 2>$null | Out-String
            $LASTEXITCODE | Should -Be 1
            $report = $json | ConvertFrom-Json
            $report.n1_count | Should -Be 2
            $report.covered_count | Should -Be 1
            @($report.missing_ids) | Should -Contain 'BAD-01'
            @($report.missing_ids) | Should -Not -Contain 'GOOD-01'
        } finally {
            if (Test-Path -LiteralPath $root) { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }

    It 'maps explicit composite test filenames and in-process product calls' {
        $root = Join-Path $env:TEMP ('dz23-qa02-composite-' + [guid]::NewGuid().ToString('N'))
        $requirements = Join-Path $root 'REQUIREMENTS.json'
        $tests = Join-Path $root 'tests'
        $tool = Join-Path (Split-Path $PSScriptRoot -Parent) 'tools\Test-N1BehaviorCoverage.ps1'
        try {
            New-Item -ItemType Directory -Path $tests -Force | Out-Null
            @([pscustomobject]@{ id='BKP-03'; level='N1'; status='NOT_STARTED' }) |
                ConvertTo-Json | Set-Content -LiteralPath $requirements -Encoding UTF8
            @'
function Invoke-FixtureOperation { return 'done' }
Describe 'composite runtime fixture' {
    It 'executes an in-process operation and asserts the result' {
        Invoke-FixtureOperation | Should -Be 'done'
    }
}
'@ | Set-Content -LiteralPath (Join-Path $tests 'BKP-02-03-08.Tests.ps1') -Encoding UTF8

            $json = & pwsh -NoProfile -File $tool -RequirementsPath $requirements -TestsPath $tests -Json 2>$null | Out-String
            $LASTEXITCODE | Should -Be 0
            $report = $json | ConvertFrom-Json
            $report.covered_count | Should -Be 1
            @($report.missing_ids) | Should -Not -Contain 'BKP-03'
        } finally {
            if (Test-Path -LiteralPath $root) { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }

}
