#requires -Version 5.1
[CmdletBinding()]
param(
    [string]$MediaRoot = 'D:\',
    [string]$EvidencePath
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
if ([string]::IsNullOrWhiteSpace($EvidencePath)) {
    $EvidencePath = Join-Path (Split-Path -Parent $PSScriptRoot) 'artifacts\external-proof\evidence\windows-media-validation.json'
}

$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = [Security.Principal.WindowsPrincipal]::new($identity)
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'ADMIN_REQUIRED: execute em PowerShell elevado; nenhum bypass de UAC é permitido.'
}

$root = [IO.Path]::GetFullPath($MediaRoot)
if ($root -match '^[A-Za-z]:$') { $root += '\' } else { $root = $root.TrimEnd('\') + '\' }
if (-not (Test-Path -LiteralPath $root -PathType Container)) { throw "MEDIA_ROOT_NOT_FOUND: $root" }
$drive = Get-Volume -DriveLetter $root.Substring(0,1)
$boot = Join-Path $root 'sources\boot.wim'
$install = Join-Path $root 'sources\install.swm'
$install2 = Join-Path $root 'sources\install2.swm'
foreach ($path in @($boot,$install,$install2)) { if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "MEDIA_FILE_MISSING: $path" } }

$dismOutput = @(& dism.exe /English /Get-ImageInfo "/ImageFile:$install" 2>&1 | ForEach-Object { [string]$_ })
$dismExitCode = $LASTEXITCODE
if ($dismExitCode -ne 0) {
    $diagnostic = ($dismOutput | Select-Object -Last 8) -join ' | '
    throw "DISM_WIM_INFO_FAILED: exit=$dismExitCode; output=$diagnostic"
}
$text = $dismOutput -join [Environment]::NewLine
$architectures = @([regex]::Matches($text, '(?im)^\s*Architecture\s*:\s*(.+?)\s*$') | ForEach-Object { $_.Groups[1].Value.Trim() } | Select-Object -Unique)
$indexes = @([regex]::Matches($text, '(?im)^\s*Index\s*:\s*(\d+)\s*$') | ForEach-Object { [int]$_.Groups[1].Value })
$signature = Get-AuthenticodeSignature -LiteralPath (Join-Path $root 'setup.exe')
$result = [ordered]@{
    schemaVersion = 1
    generatedAtUtc = [DateTime]::UtcNow.ToString('o')
    mediaRoot = $root
    driveType = [string]$drive.DriveType
    fileSystem = [string]$drive.FileSystem
    volumeLabel = [string]$drive.FileSystemLabel
    sizeBytes = [UInt64]$drive.Size
    freeBytes = [UInt64]$drive.SizeRemaining
    mediaKind = 'Windows installation media; mounted/USB content, not ISO file'
    architecture = @($architectures)
    indexes = @($indexes)
    setupSignatureStatus = [string]$signature.Status
    setupSigner = if ($signature.SignerCertificate) { [string]$signature.SignerCertificate.Subject } else { $null }
    bootSha256 = (Get-FileHash -LiteralPath $boot -Algorithm SHA256).Hash
    installSha256 = (Get-FileHash -LiteralPath $install -Algorithm SHA256).Hash
    install2Sha256 = (Get-FileHash -LiteralPath $install2 -Algorithm SHA256).Hash
    dismWimInfo = $dismOutput
    mutationPerformed = $false
}
$parent = Split-Path -Parent $EvidencePath
New-Item -ItemType Directory -Path $parent -Force | Out-Null
[IO.File]::WriteAllText($EvidencePath, ($result | ConvertTo-Json -Depth 8) + [Environment]::NewLine, [Text.UTF8Encoding]::new($false))
$result | ConvertTo-Json -Depth 8
