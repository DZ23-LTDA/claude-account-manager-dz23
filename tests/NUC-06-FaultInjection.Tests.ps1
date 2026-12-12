BeforeAll {
    # Pester 3-compatible fault/restart checks for the real restore journal recovery.
    # This suite creates only persisted journal/artifact states; it does not alter production code.
    $ErrorActionPreference = 'Stop'
    $root = Split-Path $PSScriptRoot -Parent
    $corePath = Join-Path $root 'claude-contas.ps1'

    $tokens = $null
    $errors = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($corePath, [ref]$tokens, [ref]$errors)
    if (@($errors).Count -gt 0) { throw 'Core parse failed' }

    # Extract the production functions used by recovery, without dot-sourcing the entry point.
    foreach ($name in @(
        'Get-NormalizedPath',
        'Test-PathContains',
        'Test-PathChainHasReparsePoint',
        'Get-RestoreJournalPath',
        'Write-RestoreJournal',
        'Recover-RestoreJournals'
    )) {
        $node = $ast.Find({ param($n)
            $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq $name
        }, $true)
        if (-not $node) { throw "Missing production function $name" }
        . ([scriptblock]::Create($node.Extent.Text))
    }

    function New-FaultJournalScenario([string]$state) {
        $base = Join-Path $env:TEMP ('dz23-fault-journal-' + [guid]::NewGuid().ToString('N'))
        $folder = Join-Path $base 'profile'
        $stage = Join-Path $base 'profile.restore-pending'
        $rollback = Join-Path $base 'profile.pre-restore-pending'
        New-Item -ItemType Directory -Path $base -Force | Out-Null

        # These artifact layouts represent the durable filesystem state observed after a crash.
        switch ($state) {
            'PREPARED' {
                New-Item -ItemType Directory -Path $stage -Force | Out-Null
                Set-Content -LiteralPath (Join-Path $stage 'partial.txt') -Value 'partial' -Encoding UTF8
            }
            'STAGED' {
                New-Item -ItemType Directory -Path $folder,$stage -Force | Out-Null
                Set-Content -LiteralPath (Join-Path $folder 'original.txt') -Value 'original' -Encoding UTF8
                Set-Content -LiteralPath (Join-Path $stage 'validated.txt') -Value 'validated' -Encoding UTF8
            }
            'SWAPPING' {
                New-Item -ItemType Directory -Path $stage,$rollback -Force | Out-Null
                Set-Content -LiteralPath (Join-Path $stage 'new.txt') -Value 'new' -Encoding UTF8
                Set-Content -LiteralPath (Join-Path $rollback 'original.txt') -Value 'original' -Encoding UTF8
            }
            'COMMITTED' {
                New-Item -ItemType Directory -Path $folder,$stage,$rollback -Force | Out-Null
                Set-Content -LiteralPath (Join-Path $folder 'new.txt') -Value 'new' -Encoding UTF8
                Set-Content -LiteralPath (Join-Path $rollback 'original.txt') -Value 'original' -Encoding UTF8
                Set-Content -LiteralPath (Join-Path $stage 'leftover.txt') -Value 'leftover' -Encoding UTF8
            }
            default { throw "Unsupported synthetic state: $state" }
        }

        $script:Base = $base
        $journal = [pscustomobject]@{
            version = 1
            state = $state
            folder = [IO.Path]::GetFullPath($folder)
            stage = [IO.Path]::GetFullPath($stage)
            rollback = [IO.Path]::GetFullPath($rollback)
            account = 'Synthetic'
            updatedAtUtc = [DateTime]::UtcNow.ToString('o')
        }
        Write-RestoreJournal $journal
        return [pscustomobject]@{
            Base = $base
            Folder = $folder
            Stage = $stage
            Rollback = $rollback
        }
    }

    function Assert-JournalCleaned($scenario, [string]$expectedState) {
        $journalPath = Get-RestoreJournalPath $scenario.Folder
        Test-Path -LiteralPath $journalPath -PathType Leaf | Should -Be $true
        $saved = Get-Content -LiteralPath $journalPath -Raw -Encoding UTF8 | ConvertFrom-Json
        $saved.state | Should -Be 'CLEANED'
        $saved.state | Should -Not -Be $expectedState
    }
}

Describe 'NUC-06 restore journal fault injection and restart recovery' {
    It 'recovers a crash in PREPARED by removing a partial stage' {
        $scenario = New-FaultJournalScenario 'PREPARED'
        try {
            Recover-RestoreJournals
            Test-Path -LiteralPath $scenario.Stage | Should -Be $false
            Test-Path -LiteralPath $scenario.Folder | Should -Be $false
            Assert-JournalCleaned $scenario 'PREPARED'
            # A restart after recovery must be a no-op and remain CLEANED.
            Recover-RestoreJournals
            Assert-JournalCleaned $scenario 'PREPARED'
        } finally {
            if (Test-Path -LiteralPath $scenario.Base) {
                Remove-Item -LiteralPath $scenario.Base -Recurse -Force -ErrorAction SilentlyContinue
            }
        }
    }

    It 'recovers a crash in STAGED by discarding the staged replacement and retaining the original' {
        $scenario = New-FaultJournalScenario 'STAGED'
        try {
            Recover-RestoreJournals
            Test-Path -LiteralPath $scenario.Stage | Should -Be $false
            Test-Path -LiteralPath $scenario.Folder -PathType Container | Should -Be $true
            Get-Content -LiteralPath (Join-Path $scenario.Folder 'original.txt') -Raw | Should -Be "original`r`n"
            Assert-JournalCleaned $scenario 'STAGED'
            Recover-RestoreJournals
            Assert-JournalCleaned $scenario 'STAGED'
        } finally {
            if (Test-Path -LiteralPath $scenario.Base) {
                Remove-Item -LiteralPath $scenario.Base -Recurse -Force -ErrorAction SilentlyContinue
            }
        }
    }

    It 'recovers a crash in SWAPPING by moving the rollback back into the profile path' {
        $scenario = New-FaultJournalScenario 'SWAPPING'
        try {
            Recover-RestoreJournals
            Test-Path -LiteralPath $scenario.Folder -PathType Container | Should -Be $true
            Test-Path -LiteralPath (Join-Path $scenario.Folder 'original.txt') -PathType Leaf | Should -Be $true
            Test-Path -LiteralPath $scenario.Rollback | Should -Be $false
            Test-Path -LiteralPath $scenario.Stage | Should -Be $false
            Get-Content -LiteralPath (Join-Path $scenario.Folder 'original.txt') -Raw | Should -Be "original`r`n"
            Assert-JournalCleaned $scenario 'SWAPPING'
            Recover-RestoreJournals
            Assert-JournalCleaned $scenario 'SWAPPING'
        } finally {
            if (Test-Path -LiteralPath $scenario.Base) {
                Remove-Item -LiteralPath $scenario.Base -Recurse -Force -ErrorAction SilentlyContinue
            }
        }
    }

    It 'recovers a crash in COMMITTED by cleaning the leftover stage and preserving both outcomes' {
        $scenario = New-FaultJournalScenario 'COMMITTED'
        try {
            Recover-RestoreJournals
            Test-Path -LiteralPath $scenario.Folder -PathType Container | Should -Be $true
            Test-Path -LiteralPath $scenario.Stage | Should -Be $false
            Test-Path -LiteralPath $scenario.Rollback -PathType Container | Should -Be $true
            Get-Content -LiteralPath (Join-Path $scenario.Folder 'new.txt') -Raw | Should -Be "new`r`n"
            Get-Content -LiteralPath (Join-Path $scenario.Rollback 'original.txt') -Raw | Should -Be "original`r`n"
            Assert-JournalCleaned $scenario 'COMMITTED'
            Recover-RestoreJournals
            Assert-JournalCleaned $scenario 'COMMITTED'
        } finally {
            if (Test-Path -LiteralPath $scenario.Base) {
                Remove-Item -LiteralPath $scenario.Base -Recurse -Force -ErrorAction SilentlyContinue
            }
        }
    }
}
