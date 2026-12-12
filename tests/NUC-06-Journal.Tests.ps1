BeforeAll {
    $ErrorActionPreference = 'Stop'
    $root = Split-Path $PSScriptRoot -Parent
    $tokens = $null; $errors = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile((Join-Path $root 'claude-contas.ps1'), [ref]$tokens, [ref]$errors)
    if ($errors.Count) { throw 'Core parse failed' }
    foreach ($name in @('Get-NormalizedPath','Test-PathContains','Test-PathChainHasReparsePoint','Get-RestoreJournalPath','Write-RestoreJournal','Recover-RestoreJournals')) {
        $node = $ast.Find({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq $name }, $true)
        if (-not $node) { throw "Missing function $name" }
        . ([scriptblock]::Create($node.Extent.Text))
    }
}

Describe 'NUC-06 restore journal recovery' {
    It 'restores the rollback after a crash during swapping' {
        $base = Join-Path $env:TEMP ('dz23-journal-test-' + [guid]::NewGuid().ToString('N'))
        $script:Base = $base
        $folder = Join-Path $base 'profile'
        $stage = Join-Path $base 'profile.restore-pending'
        $rollback = Join-Path $base 'profile.pre-restore-pending'
        try {
            New-Item -ItemType Directory -Path $stage,$rollback -Force | Out-Null
            Set-Content -LiteralPath (Join-Path $rollback 'sentinel.txt') -Value 'original' -Encoding UTF8
            $journal = [pscustomobject]@{
                version = 1; state = 'SWAPPING'; folder = $folder; stage = $stage; rollback = $rollback
                account = 'Synthetic'; updatedAtUtc = [DateTime]::UtcNow.ToString('o')
            }
            Write-RestoreJournal $journal
            Recover-RestoreJournals
            Test-Path -LiteralPath $folder -PathType Container | Should -Be $true
            Test-Path -LiteralPath (Join-Path $folder 'sentinel.txt') -PathType Leaf | Should -Be $true
            Test-Path -LiteralPath $stage | Should -Be $false
            $journalPath = Get-RestoreJournalPath $folder
            $saved = Get-Content -LiteralPath $journalPath -Raw -Encoding UTF8 | ConvertFrom-Json
            $saved.state | Should -Be 'CLEANED'
        } finally {
            if (Test-Path -LiteralPath $base) { Remove-Item -LiteralPath $base -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
}
