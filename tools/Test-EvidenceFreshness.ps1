Set-StrictMode -Version Latest

function Test-EvidenceRecordFreshness {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][object]$Record,
        [Parameter(Mandatory)][ValidatePattern('^[0-9a-fA-F]{40}$')][string]$CurrentCommit,
        [Parameter(Mandatory)][string]$EvidenceRoot,
        [Parameter(Mandatory)][string]$RepositoryPath
    )

    $actualCommit = (& git -C $RepositoryPath rev-parse HEAD 2>$null | Out-String).Trim()
    if ($actualCommit -notmatch '^[0-9a-fA-F]{40}$') {
        return [pscustomobject]@{ fresh=$false; reason='repository-head-unavailable' }
    }
    if ($actualCommit.ToLowerInvariant() -ne $CurrentCommit.ToLowerInvariant()) {
        return [pscustomobject]@{ fresh=$false; reason='repository-head-mismatch' }
    }
    $status = (& git -C $RepositoryPath status --porcelain 2>$null | Out-String).Trim()
    if (-not [string]::IsNullOrWhiteSpace($status)) {
        return [pscustomobject]@{ fresh=$false; reason='repository-tree-dirty' }
    }
    $commit = [string]$Record.commit
    if ($commit -notmatch '^[0-9a-fA-F]{40}$') {
        return [pscustomobject]@{ fresh=$false; reason='invalid-commit' }
    }
    if ($commit.ToLowerInvariant() -ne $actualCommit.ToLowerInvariant()) {
        return [pscustomobject]@{ fresh=$false; reason='commit-mismatch' }
    }
    if ($Record.tree_clean -ne $true) {
        return [pscustomobject]@{ fresh=$false; reason='tree-not-clean' }
    }
    $path = [string]$Record.result_path
    if ([string]::IsNullOrWhiteSpace($path)) {
        return [pscustomobject]@{ fresh=$false; reason='missing-result-path' }
    }
    $full = [IO.Path]::GetFullPath($path)
    $root = [IO.Path]::GetFullPath($EvidenceRoot)
    $rootPrefix = $root.TrimEnd([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar) + [IO.Path]::DirectorySeparatorChar
    if (-not $full.StartsWith($rootPrefix, [StringComparison]::OrdinalIgnoreCase)) {
        return [pscustomobject]@{ fresh=$false; reason='result-outside-evidence-root' }
    }
    if (-not (Test-Path -LiteralPath $full -PathType Leaf)) {
        return [pscustomobject]@{ fresh=$false; reason='result-missing' }
    }
    $expected = [string]$Record.result_sha256
    if ($expected -notmatch '^[0-9a-fA-F]{64}$') {
        return [pscustomobject]@{ fresh=$false; reason='invalid-result-hash' }
    }
    $actual = (Get-FileHash -LiteralPath $full -Algorithm SHA256).Hash
    if ($actual -ine $expected) {
        return [pscustomobject]@{ fresh=$false; reason='result-hash-mismatch' }
    }
    [pscustomobject]@{ fresh=$true; reason='current-commit-and-artifact-match' }
}
