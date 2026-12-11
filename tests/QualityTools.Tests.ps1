BeforeAll {
    $projectRoot = Split-Path $PSScriptRoot -Parent
    $gatePath = Join-Path $projectRoot 'tools/Test-Gate.ps1'
    $evidenceToolPath = Join-Path $projectRoot 'tools/Invoke-Evidence.ps1'

    function New-GateFixture {
        param(
            [int]$ExitCode = 0,
            [int]$Skipped = 0,
            [switch]$OmitEnvironment
        )

        $fixture = Join-Path $env:TEMP ('dz23-quality-gate-' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $fixture -Force)
        $resultPath = Join-Path $fixture 'result.txt'
        $requirementsPath = Join-Path $fixture 'REQUIREMENTS.json'
        $evidenceDirectory = Join-Path $fixture '.dz23'
        $evidencePath = Join-Path $evidenceDirectory 'evidence.jsonl'
        Set-Content -LiteralPath $resultPath -Value 'quality-tool-pass' -Encoding UTF8
        $requirement = [ordered]@{
            id = 'QA-01'
            description = 'quality tooling fixture'
            acceptanceTest = 'fixture'
            level = 'N1'
            type = 'A'
            area = 'QA'
            status = 'NOT_STARTED'
        }
        $requirementsJson = ConvertTo-Json -InputObject ([object[]]@($requirement)) -Depth 5
        Set-Content -LiteralPath $requirementsPath -Value $requirementsJson -Encoding UTF8
        Set-Content -LiteralPath (Join-Path $fixture '.gitignore') -Value '.dz23/' -Encoding ASCII

        & git init $fixture 2>$null | Out-Null
        & git -C $fixture config user.name 'DZ23 Quality Fixture'
        & git -C $fixture config user.email 'quality-fixture@localhost'
        & git -C $fixture add . 2>$null | Out-Null
        & git -C $fixture commit -m 'quality fixture' 2>$null | Out-Null
        $commit = (& git -C $fixture rev-parse HEAD).Trim()

        [void](New-Item -ItemType Directory -Path $evidenceDirectory -Force)
        $record = [ordered]@{
            req_id = 'QA-01'
            commit = $commit
            tree_clean = $true
            command = 'Write-Output quality-tool-pass'
            utc = [DateTime]::UtcNow.ToString('o')
            exit_code = $ExitCode
            test_count = 1
            failed = 0
            skipped = $Skipped
            result_path = 'result.txt'
            result_sha256 = (Get-FileHash -LiteralPath $resultPath -Algorithm SHA256).Hash
            reviewer = 'self'
        }
        if (-not $OmitEnvironment) {
            $record.environment = [ordered]@{
                windows = 'fixture'
                build = 'fixture'
                powershell = $PSVersionTable.PSVersion.ToString()
                claude = 'not-detected'
            }
        }
        $evidenceJson = ConvertTo-Json -InputObject $record -Compress -Depth 6
        Set-Content -LiteralPath $evidencePath -Value $evidenceJson -Encoding UTF8
        return [pscustomobject]@{
            Root = $fixture
            Requirements = $requirementsPath
            Evidence = $evidencePath
        }
    }

    function Invoke-GateFixture($Fixture) {
        $previousErrorActionPreference = $ErrorActionPreference
        try {
            $ErrorActionPreference = 'Continue'
            $output = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $gatePath `
                -RequirementsPath $Fixture.Requirements `
                -EvidencePath $Fixture.Evidence `
                -RepoPath $Fixture.Root `
                -RequirementId 'QA-01' 2>&1 | Out-String
            return [pscustomobject]@{ ExitCode = $LASTEXITCODE; Output = $output }
        } finally {
            $ErrorActionPreference = $previousErrorActionPreference
        }
    }
}

Describe 'V3 evidence and requirement promotion gates' {
    It 'promotes a requirement only after valid evidence passes the full schema' {
        $fixture = New-GateFixture
        try {
            $run = Invoke-GateFixture $fixture
            $run.ExitCode | Should -Be 0
            $requirement = @(Get-Content -LiteralPath $fixture.Requirements -Raw | ConvertFrom-Json)[0]
            $requirement.status | Should -Be 'VERIFIED'
            $run.Output | Should -Match 'promovidos: QA-01'
        } finally {
            if (Test-Path -LiteralPath $fixture.Root) { Remove-Item -LiteralPath $fixture.Root -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }

    It 'rejects non-zero command exit even when failed and skipped are zero' {
        $fixture = New-GateFixture -ExitCode 7
        try {
            $run = Invoke-GateFixture $fixture
            $run.ExitCode | Should -Not -Be 0
            $requirement = @(Get-Content -LiteralPath $fixture.Requirements -Raw | ConvertFrom-Json)[0]
            $requirement.status | Should -Be 'NOT_STARTED'
        } finally {
            if (Test-Path -LiteralPath $fixture.Root) { Remove-Item -LiteralPath $fixture.Root -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }

    It 'rejects evidence with skipped tests even when the command exit is zero' {
        $fixture = New-GateFixture -Skipped 1
        try {
            $run = Invoke-GateFixture $fixture
            $run.ExitCode | Should -Not -Be 0
            $run.Output | Should -Match 'skipped=0'
            $requirement = @(Get-Content -LiteralPath $fixture.Requirements -Raw | ConvertFrom-Json)[0]
            $requirement.status | Should -Be 'NOT_STARTED'
        } finally {
            if (Test-Path -LiteralPath $fixture.Root) { Remove-Item -LiteralPath $fixture.Root -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }

    It 'rejects evidence that omits a required environment field' {
        $fixture = New-GateFixture -OmitEnvironment
        try {
            $run = Invoke-GateFixture $fixture
            $run.ExitCode | Should -Not -Be 0
        } finally {
            if (Test-Path -LiteralPath $fixture.Root) { Remove-Item -LiteralPath $fixture.Root -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }

    It 'does not create a manual claim without an owner-confirmed roteiro' {
        $fixture = Join-Path $env:TEMP ('dz23-quality-evidence-' + [guid]::NewGuid().ToString('N'))
        try {
            [void](New-Item -ItemType Directory -Path (Join-Path $fixture 'tools') -Force)
            Copy-Item -LiteralPath $evidenceToolPath -Destination (Join-Path $fixture 'tools/Invoke-Evidence.ps1')
            $roteiro = Join-Path $fixture 'roteiro.txt'
            Set-Content -LiteralPath $roteiro -Value 'roteiro preenchido pelo proprietário' -Encoding UTF8
            Set-Content -LiteralPath (Join-Path $fixture '.gitignore') -Value '.dz23/' -Encoding ASCII
            & git init $fixture 2>$null | Out-Null
            & git -C $fixture config user.name 'DZ23 Evidence Fixture'
            & git -C $fixture config user.email 'evidence-fixture@localhost'
            & git -C $fixture add .
            & git -C $fixture commit -m 'evidence fixture' 2>$null | Out-Null

            $previousErrorActionPreference = $ErrorActionPreference
            try {
                $ErrorActionPreference = 'Continue'
                $pendingOutput = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $fixture 'tools/Invoke-Evidence.ps1') `
                    -ReqId 'VIA-03' -Command 'manual roteiro' -Manual -ManualRoteiroPath $roteiro 2>&1
                $pendingExit = $LASTEXITCODE
                $pendingOutput | Out-Null
                $confirmedOutput = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $fixture 'tools/Invoke-Evidence.ps1') `
                    -ReqId 'VIA-03' -Command 'manual roteiro' -Manual -OwnerConfirmed -ManualRoteiroPath $roteiro 2>&1
                $confirmedExit = $LASTEXITCODE
                $confirmedOutput | Out-Null
            } finally {
                $ErrorActionPreference = $previousErrorActionPreference
            }
            $pendingExit | Should -Not -Be 0
            $confirmedExit | Should -Be 0
            $record = Get-Content -LiteralPath (Join-Path $fixture '.dz23/evidence.jsonl') -Raw | ConvertFrom-Json
            $record.manual | Should -Be $true
            $record.owner_confirmed | Should -Be $true
        } finally {
            if (Test-Path -LiteralPath $fixture) { Remove-Item -LiteralPath $fixture -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
}

