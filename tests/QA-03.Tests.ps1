BeforeAll {
    $projectRoot = Split-Path $PSScriptRoot -Parent
    $gatePath = Join-Path $projectRoot 'tools/Test-Gate.ps1'

    function New-QA03Fixture {
        $fixture = Join-Path $env:TEMP ('dz23-qa03-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $fixture -Force)
        $evidenceDirectory = Join-Path $fixture '.dz23'
        [void](New-Item -ItemType Directory -Path $evidenceDirectory -Force)
        $resultPath = Join-Path $fixture 'result.txt'
        $requirementsPath = Join-Path $fixture 'REQUIREMENTS.json'
        Set-Content -LiteralPath $resultPath -Value 'fixture' -Encoding UTF8
        $requirement = [ordered]@{
            id = 'QA-03'
            description = 'skip must fail the gate'
            acceptanceTest = 'fixture'
            level = 'N1'
            type = 'A'
            area = 'QA'
            status = 'NOT_STARTED'
        }
        Set-Content -LiteralPath $requirementsPath -Value (ConvertTo-Json @($requirement) -Depth 5) -Encoding UTF8
        Set-Content -LiteralPath (Join-Path $fixture '.gitignore') -Value '.dz23/' -Encoding ASCII
        & git init $fixture 2>$null | Out-Null
        & git -C $fixture config user.name 'DZ23 QA Fixture'
        & git -C $fixture config user.email 'qa-fixture@localhost'
        & git -C $fixture add . 2>$null | Out-Null
        & git -C $fixture commit -m 'qa03 fixture' 2>$null | Out-Null
        $commit = (& git -C $fixture rev-parse HEAD).Trim()
        $record = [ordered]@{
            req_id = 'QA-03'
            commit = $commit
            tree_clean = $true
            command = 'fixture'
            environment = [ordered]@{ windows = 'fixture'; build = 'fixture'; powershell = $PSVersionTable.PSVersion.ToString(); claude = 'not-detected' }
            utc = [DateTime]::UtcNow.ToString('o')
            exit_code = 0
            test_count = 1
            failed = 0
            skipped = 1
            result_path = 'result.txt'
            result_sha256 = (Get-FileHash -LiteralPath $resultPath -Algorithm SHA256).Hash
            reviewer = 'self'
        }
        Set-Content -LiteralPath (Join-Path $evidenceDirectory 'evidence.jsonl') -Value (ConvertTo-Json $record -Compress -Depth 6) -Encoding UTF8
        [pscustomobject]@{ Root = $fixture; Requirements = $requirementsPath; Evidence = (Join-Path $evidenceDirectory 'evidence.jsonl') }
    }
}

Describe 'QA-03 skip gate behavior' {
    It 'rejects evidence containing a skipped test' {
        $fixture = New-QA03Fixture
        try {
            $previousErrorActionPreference = $ErrorActionPreference
            try {
                $ErrorActionPreference = 'Continue'
                $output = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $gatePath `
                    -RequirementsPath $fixture.Requirements -EvidencePath $fixture.Evidence `
                    -RepoPath $fixture.Root -RequirementId 'QA-03' 2>&1 | Out-String
                $exitCode = $LASTEXITCODE
            } finally {
                $ErrorActionPreference = $previousErrorActionPreference
            }
            $exitCode | Should -Not -Be 0
            $output | Should -Match 'skipped=0'
            @(Get-Content -LiteralPath $fixture.Requirements -Raw | ConvertFrom-Json)[0].status | Should -Be 'NOT_STARTED'
        } finally {
            if (Test-Path -LiteralPath $fixture.Root) { Remove-Item -LiteralPath $fixture.Root -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
}
