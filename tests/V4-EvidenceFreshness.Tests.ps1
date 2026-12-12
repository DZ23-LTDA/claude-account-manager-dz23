$ErrorActionPreference = 'Stop'

Describe 'V4 evidence freshness' {
    BeforeAll {
        . (Join-Path (Split-Path $PSScriptRoot -Parent) 'tools\Test-EvidenceFreshness.ps1')
        $script:root = Join-Path ([IO.Path]::GetTempPath()) ('dz23-evidence-' + [guid]::NewGuid().ToString('N'))
        $script:repo = Join-Path $script:root 'repo'
        New-Item -ItemType Directory -Path $script:repo -Force | Out-Null
        & git -C $script:repo init --quiet
        & git -C $script:repo -c user.name='DZ23 Test' -c user.email='dz23-test@example.invalid' config commit.gpgsign false
        $script:result = Join-Path $script:repo 'result.txt'
        [IO.File]::WriteAllText($script:result, 'fresh-result', (New-Object Text.UTF8Encoding($false)))
        $script:hash = (Get-FileHash -LiteralPath $script:result -Algorithm SHA256).Hash
        & git -C $script:repo add result.txt
        & git -C $script:repo -c user.name='DZ23 Test' -c user.email='dz23-test@example.invalid' commit --quiet -m initial
        $script:commit = (& git -C $script:repo rev-parse HEAD).Trim()
    }
    AfterAll { if (Test-Path -LiteralPath $script:root) { Remove-Item -LiteralPath $script:root -Recurse -Force -ErrorAction SilentlyContinue } }

    It 'accepts a clean result tied to the current commit' {
        $record = [pscustomobject]@{ commit=$script:commit; tree_clean=$true; result_path=$script:result; result_sha256=$script:hash }
        (Test-EvidenceRecordFreshness -Record $record -CurrentCommit $script:commit -EvidenceRoot $script:repo -RepositoryPath $script:repo).fresh | Should -BeTrue
    }

    It 'invalidates an ancestor commit or changed artifact' {
        $record = [pscustomobject]@{ commit=('f' * 40); tree_clean=$true; result_path=$script:result; result_sha256=$script:hash }
        (Test-EvidenceRecordFreshness -Record $record -CurrentCommit $script:commit -EvidenceRoot $script:repo -RepositoryPath $script:repo).reason | Should -Be 'commit-mismatch'
        $record.commit = $script:commit
        $record.result_sha256 = ('0' * 64)
        Set-Content -LiteralPath $script:result -Value 'changed-result' -Encoding UTF8
        & git -C $script:repo add result.txt
        & git -C $script:repo -c user.name='DZ23 Test' -c user.email='dz23-test@example.invalid' commit --quiet -m changed
        $record.commit = (& git -C $script:repo rev-parse HEAD).Trim()
        (Test-EvidenceRecordFreshness -Record $record -CurrentCommit $record.commit -EvidenceRoot $script:repo -RepositoryPath $script:repo).reason | Should -Be 'result-hash-mismatch'
    }

    It 'does not treat an ordinary evidence path as a reparse point' {
        (Test-NoEvidenceReparsePoint -Path $script:result -Root $script:repo) | Should -BeTrue
    }
}
