Describe 'SUP-03 release artifact provenance' {
    It 'has a build script that emits package, SBOM, provenance and checksums' {
        $script = Get-Content -LiteralPath (Join-Path $PSScriptRoot '..\tools\New-ReleaseArtifacts.ps1') -Raw
        foreach ($needle in @('Compress-Archive', 'CycloneDX', 'source_commit', 'Get-FileHash', 'SHA256SUMS')) {
            if ($script.IndexOf($needle, [StringComparison]::OrdinalIgnoreCase) -lt 0) {
                throw "Build script is missing required capability: $needle"
            }
        }
    }

    It 'has current release artifacts with matching SHA-256 entries' {
        $release = Join-Path $PSScriptRoot '..\release'
        $sumsPath = Join-Path $release 'SHA256SUMS'
        $sbomPath = Join-Path $release 'SBOM.cdx.json'
        $provenancePath = Join-Path $release 'PROVENANCE.json'
        if (-not (Test-Path -LiteralPath $sumsPath)) { throw 'SHA256SUMS is missing.' }
        if (-not (Test-Path -LiteralPath $sbomPath)) { throw 'SBOM is missing.' }
        if (-not (Test-Path -LiteralPath $provenancePath)) { throw 'Provenance is missing.' }
        $sbom = Get-Content -LiteralPath $sbomPath -Raw | ConvertFrom-Json
        if ($sbom.bomFormat -ne 'CycloneDX') { throw 'SBOM is not CycloneDX.' }
        $provenance = Get-Content -LiteralPath $provenancePath -Raw | ConvertFrom-Json
        if (-not $provenance.source_commit) { throw 'Provenance has no source commit.' }
        foreach ($line in (Get-Content -LiteralPath $sumsPath)) {
            if ($line -notmatch '^([0-9A-Fa-f]{64}) \*(.+)$') { throw "Invalid checksum line: $line" }
            $expected = $matches[1].ToUpperInvariant()
            $path = Join-Path $release $matches[2]
            if (-not (Test-Path -LiteralPath $path)) { throw "Missing checksummed artifact: $path" }
            $actual = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToUpperInvariant()
            if ($actual -ne $expected) { throw "Checksum mismatch: $path" }
        }
    }
}
