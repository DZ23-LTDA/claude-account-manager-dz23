$ErrorActionPreference = 'Stop'

Describe 'V4 evidence freshness' {
    BeforeAll {
        . (Join-Path (Split-Path $PSScriptRoot -Parent) 'tools\Test-EvidenceFreshness.ps1')
        $script:root = Join-Path ([IO.Path]::GetTempPath()) ('dz23-evidence-' + [guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Path $script:root -Force | Out-Null
        $script:result = Join-Path $script:root 'result.txt'
        [IO.File]::WriteAllText($script:result, 'fresh-result', (New-Object Text.UTF8Encoding($false)))
        $script:hash = (Get-FileHash -LiteralPath $script:result -Algorithm SHA256).Hash
        $script:commit = '0123456789abcdef0123456789abcdef01234567'
    }
    AfterAll { if (Test-Path -LiteralPath $script:root) { Remove-Item -LiteralPath $script:root -Recurse -Force -ErrorAction SilentlyContinue } }

    It 'accepts a clean result tied to the current commit' {
        $record = [pscustomobject]@{ commit=$script:commit; tree_clean=$true; result_path=$script:result; result_sha256=$script:hash }
        (Test-EvidenceRecordFreshness -Record $record -CurrentCommit $script:commit -EvidenceRoot $script:root).fresh | Should -BeTrue
    }

    It 'invalidates an ancestor commit or changed artifact' {
        $record = [pscustomobject]@{ commit=('f' * 40); tree_clean=$true; result_path=$script:result; result_sha256=$script:hash }
        (Test-EvidenceRecordFreshness -Record $record -CurrentCommit $script:commit -EvidenceRoot $script:root).reason | Should -Be 'commit-mismatch'
        $record.commit = $script:commit
        $record.result_sha256 = ('0' * 64)
        (Test-EvidenceRecordFreshness -Record $record -CurrentCommit $script:commit -EvidenceRoot $script:root).reason | Should -Be 'result-hash-mismatch'
    }
}
