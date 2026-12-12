#requires -Version 5.1
[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
param(
    [string]$VhdPath = 'E:\DZ23-V4-EV\DZ23-V4-EV.vhdx',
    [string]$EvidencePath
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
if ([string]::IsNullOrWhiteSpace($EvidencePath)) {
    $EvidencePath = Join-Path (Split-Path -Parent $PSScriptRoot) 'artifacts\external-proof\evidence\guest-oobe-repair.json'
}
$mounted = $false
$hiveLoaded = $false
$hiveName = 'DZ23GuestSystem'
$drive = $null
$before = $null
$after = $null
$changed = $false
try {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = [Security.Principal.WindowsPrincipal]::new($identity)
    if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { throw 'ADMIN_REQUIRED' }
    Mount-VHD -Path $VhdPath -ErrorAction Stop
    $mounted = $true
    $diskNumber = (Get-VHD -Path $VhdPath).DiskNumber
    $osPartition = Get-Partition -DiskNumber $diskNumber | Where-Object { $_.Type -eq 'Basic' -and $_.Size -gt 10GB } | Select-Object -First 1
    if (-not $osPartition) { throw 'GUEST_OS_PARTITION_NOT_FOUND' }
    $drive = $osPartition.DriveLetter
    if (-not $drive) {
        $used = @(Get-Volume | Where-Object DriveLetter | Select-Object -ExpandProperty DriveLetter)
        $candidate = [char[]]'QRSTUVWXYZPONMLKJIHGFEDCBA' | Where-Object { $used -notcontains [string]$_ } | Select-Object -First 1
        if (-not $candidate) { throw 'NO_FREE_TEMPORARY_DRIVE_LETTER' }
        Add-PartitionAccessPath -DiskNumber $diskNumber -PartitionNumber $osPartition.PartitionNumber -AccessPath "$candidate`:\"
        $drive = [string]$candidate
    }
    $hivePath = "$drive`:\Windows\System32\Config\SYSTEM"
    & reg.exe LOAD "HKLM\$hiveName" $hivePath | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "REGISTRY_HIVE_LOAD_FAILED: exit=$LASTEXITCODE" }
    $hiveLoaded = $true
    $key = "HKLM:\$hiveName\Setup\Status\ChildCompletion"
    if (-not (Test-Path -LiteralPath $key)) {
        New-Item -Path $key -Force | Out-Null
        $changed = $true
    }
    $beforeProperty = Get-ItemProperty -Path $key -Name 'setup.exe' -ErrorAction SilentlyContinue
    $before = if ($beforeProperty) { [int]$beforeProperty.'setup.exe' } else { $null }
    if ($before -ne 3) {
        if (-not $PSCmdlet.ShouldProcess($key, 'Definir setup.exe=3 para concluir OOBE')) { throw 'WHATIF_ONLY' }
        New-ItemProperty -Path $key -Name 'setup.exe' -PropertyType DWord -Value 3 -Force | Out-Null
        $changed = $true
    }
    $after = [int](Get-ItemProperty -Path $key -Name 'setup.exe').'setup.exe'
    $result = [ordered]@{ schemaVersion = 1; generatedAtUtc = [DateTime]::UtcNow.ToString('o'); vhdPath = $VhdPath; registryKey = $key; before = $before; after = $after; changed = $changed; mutationPerformed = $changed }
    $parent = Split-Path -Parent $EvidencePath
    New-Item -ItemType Directory -Path $parent -Force | Out-Null
    [IO.File]::WriteAllText($EvidencePath, (($result | ConvertTo-Json -Depth 8) + [Environment]::NewLine), [Text.UTF8Encoding]::new($false))
    $result | ConvertTo-Json -Depth 8
} catch {
    $result = [ordered]@{ schemaVersion = 1; generatedAtUtc = [DateTime]::UtcNow.ToString('o'); status = 'Failed'; error = $_.Exception.Message; mutationPerformed = $changed }
    $parent = Split-Path -Parent $EvidencePath
    New-Item -ItemType Directory -Path $parent -Force | Out-Null
    [IO.File]::WriteAllText($EvidencePath, (($result | ConvertTo-Json -Depth 8) + [Environment]::NewLine), [Text.UTF8Encoding]::new($false))
    throw
} finally {
    if ($hiveLoaded) { & reg.exe UNLOAD "HKLM\$hiveName" | Out-Null }
    if ($mounted) { Dismount-VHD -Path $VhdPath -ErrorAction SilentlyContinue }
}
