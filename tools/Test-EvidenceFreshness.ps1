Set-StrictMode -Version Latest

function Test-NoEvidenceReparsePoint {
    param([Parameter(Mandatory)][string]$Path, [Parameter(Mandatory)][string]$Root)
    $cursor = [IO.Path]::GetFullPath($Path)
    $rootFull = [IO.Path]::GetFullPath($Root).TrimEnd([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)
    while ($cursor -and ($cursor.Equals($rootFull, [StringComparison]::OrdinalIgnoreCase) -or $cursor.StartsWith($rootFull + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase))) {
        $item = Get-Item -LiteralPath $cursor -Force -ErrorAction Stop
        if (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) { return $false }
        if ($cursor.Equals($rootFull, [StringComparison]::OrdinalIgnoreCase)) { break }
        $cursor = Split-Path -Path $cursor -Parent
    }
    return $true
}

function Get-EvidenceSha256 {
    param([Parameter(Mandatory)][string]$Path)
    $stream = [IO.File]::Open($Path, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::Read)
    try {
        $sha = [Security.Cryptography.SHA256]::Create()
        try { return ([BitConverter]::ToString($sha.ComputeHash($stream))).Replace('-', '') }
        finally { $sha.Dispose() }
    } finally { $stream.Dispose() }
}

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
    try {
        if (-not (Test-NoEvidenceReparsePoint -Path $full -Root $root)) { return [pscustomobject]@{ fresh=$false; reason='reparse-point-forbidden' } }
    } catch { return [pscustomobject]@{ fresh=$false; reason='evidence-path-inspection-failed' } }
    $expected = [string]$Record.result_sha256
    if ($expected -notmatch '^[0-9a-fA-F]{64}$') {
        return [pscustomobject]@{ fresh=$false; reason='invalid-result-hash' }
    }
    try { $actual = Get-EvidenceSha256 -Path $full } catch { return [pscustomobject]@{ fresh=$false; reason='result-read-failed' } }
    if ($actual -ine $expected) {
        return [pscustomobject]@{ fresh=$false; reason='result-hash-mismatch' }
    }
    [pscustomobject]@{ fresh=$true; reason='current-commit-and-artifact-match' }
}
