#requires -Version 5.1
[CmdletBinding()]
param(
    [string]$VhdPath = 'E:\DZ23-V4-EV\DZ23-V4-EV.vhdx',
    [string]$EvidencePath
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
if ([string]::IsNullOrWhiteSpace($EvidencePath)) {
    $EvidencePath = Join-Path (Split-Path -Parent $PSScriptRoot) 'artifacts\external-proof\evidence\guest-offline-diagnostic.json'
}
$mounted = $false
$efiAccessPath = 'S:\'
$efiMounted = $false
$efiPartition = $null
try {
    Mount-VHD -Path $VhdPath -ReadOnly
    $mounted = $true
    $diskNumber = (Get-VHD -Path $VhdPath).DiskNumber
    $drive = Get-Partition -DiskNumber $diskNumber | Where-Object DriveLetter | Select-Object -First 1 -ExpandProperty DriveLetter
    if (-not $drive) { throw 'GUEST_OS_PARTITION_HAS_NO_DRIVE_LETTER' }
    $root = "$drive`:\"
    $efiPartition = Get-Partition -DiskNumber $diskNumber | Where-Object { $_.Type -eq 'System' -and $_.Size -lt 500MB } | Select-Object -First 1
    if ($efiPartition) {
        Add-PartitionAccessPath -DiskNumber $diskNumber -PartitionNumber $efiPartition.PartitionNumber -AccessPath $efiAccessPath -ErrorAction Stop
        $efiMounted = $true
    }
    $windows = Join-Path $root 'Windows'
    $paths = @(
        (Join-Path $windows 'Panther'),
        (Join-Path $windows 'Panther\UnattendGC'),
        (Join-Path $windows 'System32\Sysprep\Panther'),
        (Join-Path $windows 'Logs\MoSetup'),
        (Join-Path $windows 'Logs\CBS')
    )
    $files = @()
    foreach ($path in $paths) {
        if (Test-Path -LiteralPath $path -PathType Container) {
            $files += @(Get-ChildItem -LiteralPath $path -File -Force -ErrorAction SilentlyContinue | Select-Object FullName,Length,LastWriteTime)
        }
    }
    $result = [ordered]@{
        schemaVersion = 1
        generatedAtUtc = [DateTime]::UtcNow.ToString('o')
        vhdPath = $VhdPath
        diskNumber = $diskNumber
        osDrive = $root
        windowsDirectoryPresent = Test-Path -LiteralPath $windows -PathType Container
        winloadEfiPresent = Test-Path -LiteralPath (Join-Path $windows 'System32\winload.efi') -PathType Leaf
        efiPartitionNumber = if ($efiPartition) { $efiPartition.PartitionNumber } else { $null }
        efiBcdPresent = Test-Path -LiteralPath (Join-Path $efiAccessPath 'EFI\Microsoft\Boot\BCD') -PathType Leaf
        oobePresent = Test-Path -LiteralPath (Join-Path $windows 'System32\oobe') -PathType Container
        logFiles = @($files)
        mutationPerformed = $false
    }
    $parent = Split-Path -Parent $EvidencePath
    New-Item -ItemType Directory -Path $parent -Force | Out-Null
    [IO.File]::WriteAllText($EvidencePath, (($result | ConvertTo-Json -Depth 8) + [Environment]::NewLine), [Text.UTF8Encoding]::new($false))
    $result | ConvertTo-Json -Depth 8
} catch {
    $result = [ordered]@{ schemaVersion = 1; generatedAtUtc = [DateTime]::UtcNow.ToString('o'); status = 'Failed'; error = $_.Exception.Message; mutationPerformed = $false }
    $parent = Split-Path -Parent $EvidencePath
    New-Item -ItemType Directory -Path $parent -Force | Out-Null
    [IO.File]::WriteAllText($EvidencePath, (($result | ConvertTo-Json -Depth 8) + [Environment]::NewLine), [Text.UTF8Encoding]::new($false))
    throw
} finally {
    if ($efiMounted) { Remove-PartitionAccessPath -DiskNumber $diskNumber -PartitionNumber $efiPartition.PartitionNumber -AccessPath $efiAccessPath -ErrorAction SilentlyContinue }
    if ($mounted) { Dismount-VHD -Path $VhdPath -ErrorAction SilentlyContinue }
}
