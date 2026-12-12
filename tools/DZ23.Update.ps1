#requires -Version 5.1
# Offline-verifiable update contracts. Network acquisition and real signing remain outside this module.

function ConvertTo-Dz23Version { param([Parameter(Mandatory)][string]$Value)
    try { return [version]$Value } catch { throw "Invalid semantic version: $Value" }
}

function Test-Dz23UpdateManifest {
    [CmdletBinding()] param(
        [Parameter(Mandatory)]$Manifest,
        [Parameter(Mandatory)][string[]]$TrustedKeyIds,
        [Parameter(Mandatory)][string]$CurrentVersion,
        [Parameter(Mandatory)][datetime]$NowUtc,
        [string[]]$RevokedKeyIds = @(),
        [scriptblock]$SignatureValidator = { param($m) $true }
    )
    if ($Manifest.schema -ne 'DZ23-UPDATE-1') { throw 'Unsupported update manifest schema.' }
    if ($Manifest.channel -notin @('stable','beta')) { throw 'Unsupported update channel.' }
    $candidate = ConvertTo-Dz23Version $Manifest.version
    if ($candidate -le (ConvertTo-Dz23Version $CurrentVersion)) { throw 'Update is not monotonic.' }
    $issued = [datetime]::Parse($Manifest.issuedUtc).ToUniversalTime()
    $expires = [datetime]::Parse($Manifest.expiresUtc).ToUniversalTime()
    if ($issued -gt $NowUtc.ToUniversalTime() -or $expires -le $NowUtc.ToUniversalTime()) { throw 'Update manifest is outside its validity window.' }
    if ($Manifest.keyId -notin $TrustedKeyIds -or $Manifest.keyId -in $RevokedKeyIds) { throw 'Update signing key is not trusted.' }
    if (-not (& $SignatureValidator $Manifest)) { throw 'Update manifest signature is invalid.' }
    if (-not $Manifest.artifacts -or @($Manifest.artifacts).Count -eq 0) { throw 'Update manifest has no artifacts.' }
    $paths = @($Manifest.artifacts | ForEach-Object { [string]$_.path })
    if ($paths.Count -ne (@($paths | Select-Object -Unique)).Count -or $paths -match '(^|[\\/])\.\.([\\/]|$)|^[\\/]|^[A-Za-z]:') { throw 'Artifact paths are unsafe or duplicated.' }
    [pscustomobject]@{ Valid=$true; Version=$candidate.ToString(); KeyId=$Manifest.keyId; ArtifactCount=$paths.Count }
}

function Test-Dz23UpdateArtifact {
    [CmdletBinding()] param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)]$Metadata,
        [scriptblock]$AuthenticodeValidator = { param($p,$m) $true }
    )
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { throw 'Update artifact is missing.' }
    $item = Get-Item -LiteralPath $Path
    if ([int64]$Metadata.size -ne [int64]$item.Length) { throw 'Update artifact size mismatch.' }
    $hash = (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($hash -ne ([string]$Metadata.sha256).ToLowerInvariant()) { throw 'Update artifact hash mismatch.' }
    $auth = & $AuthenticodeValidator $Path $Metadata
    if (-not $auth.Valid -or -not $auth.ChainTrusted -or -not $auth.CodeSigningEku -or -not $auth.TimestampValid) { throw 'Update artifact Authenticode policy failed.' }
    $true
}

function Invoke-Dz23TransactionalUpdate {
    [CmdletBinding()] param(
        [Parameter(Mandatory)][string]$PackageRoot,
        [Parameter(Mandatory)][string]$InstallRoot,
        [Parameter(Mandatory)]$Manifest,
        [Parameter(Mandatory)][string]$CurrentVersion,
        [Parameter(Mandatory)][datetime]$NowUtc,
        [scriptblock]$SignatureValidator = { param($m) $true },
        [scriptblock]$AuthenticodeValidator = { param($p,$m) [pscustomobject]@{Valid=$true;ChainTrusted=$true;CodeSigningEku=$true;TimestampValid=$true} },
        [scriptblock]$HealthCheck = { param($p) $true },
        [scriptblock]$PostSwapHealthCheck = { param($p) $true }
    )
    Test-Dz23UpdateManifest $Manifest @{'TrustedKeyIds'=@($Manifest.keyId)} -CurrentVersion $CurrentVersion -NowUtc $NowUtc -SignatureValidator $SignatureValidator | Out-Null
    $stage = "$InstallRoot.stage-$([guid]::NewGuid().ToString('N'))"; $backup = "$InstallRoot.previous"; $swapped = $false
    New-Item -ItemType Directory -Path $stage -Force | Out-Null
    try {
        foreach ($artifact in @($Manifest.artifacts)) {
            $source = Join-Path $PackageRoot $artifact.path; $destination = Join-Path $stage $artifact.path
            New-Item -ItemType Directory -Path (Split-Path $destination -Parent) -Force | Out-Null
            Copy-Item -LiteralPath $source -Destination $destination -Force
            Test-Dz23UpdateArtifact $destination $artifact -AuthenticodeValidator $AuthenticodeValidator | Out-Null
        }
        if (-not (& $HealthCheck $stage)) { throw 'Update health check failed.' }
        if (Test-Path -LiteralPath $backup) { Remove-Item -LiteralPath $backup -Recurse -Force }
        if (Test-Path -LiteralPath $InstallRoot) { Move-Item -LiteralPath $InstallRoot -Destination $backup }
        Move-Item -LiteralPath $stage -Destination $InstallRoot
        $swapped = $true
        if (-not (& $PostSwapHealthCheck $InstallRoot)) { throw 'Post-swap update health check failed.' }
        [pscustomobject]@{Status='Updated';Version=$Manifest.version;Rollback=$backup}
    } catch {
        if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue }
        if ($swapped -and (Test-Path -LiteralPath $InstallRoot)) { Remove-Item -LiteralPath $InstallRoot -Recurse -Force -ErrorAction SilentlyContinue }
        if ((-not (Test-Path -LiteralPath $InstallRoot)) -and (Test-Path -LiteralPath $backup)) { Move-Item -LiteralPath $backup -Destination $InstallRoot }
        throw
    }
}

function Assert-Dz23ProductionSource { param([Parameter(Mandatory)][string]$Root)
    $files = Get-ChildItem -LiteralPath $Root -Recurse -File | Where-Object { $_.FullName -notmatch '\\tests\\|\\release\\' }
    $markers = @('DZ23-TEST-KEY','TEST_SIGNING_CERTIFICATE','BEGIN TEST PRIVATE KEY')
    foreach ($file in $files) { $text = Get-Content -LiteralPath $file.FullName -Raw -ErrorAction Stop; foreach ($marker in $markers) { if ($text.Contains($marker)) { throw "Production source contains a test-key marker: $($file.Name)." } } }
    $true
}
