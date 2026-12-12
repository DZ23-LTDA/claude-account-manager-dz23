#requires -Version 5.1
[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
param(
    [string]$ISOPath,
    [string]$MediaRoot,
    [string]$VMName = 'DZ23-V4-EV',
    [string]$VMRoot = 'E:\DZ23-V4-EV',
    [string]$SwitchName = 'Default Switch',
    [UInt64]$MemoryStartupBytes = 16GB,
    [UInt64]$VHDSizeBytes = 100GB,
    [ValidateRange(2, 6)] [int]$ProcessorCount = 4,
    [ValidateRange(1, 20)] [int]$ImageIndex = 4,
    [switch]$Apply,
    [string]$EvidencePath
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
if ([string]::IsNullOrWhiteSpace($EvidencePath)) {
    $EvidencePath = Join-Path (Split-Path -Parent $PSScriptRoot) 'artifacts\external-proof\evidence\hyperv-provision.json'
}

function Assert-Administrator {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = [Security.Principal.WindowsPrincipal]::new($identity)
    if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        throw 'ADMIN_REQUIRED: execute este script em PowerShell elevado; nenhum bypass de UAC é permitido.'
    }
}

function Write-Result([hashtable]$Result) {
    $parent = Split-Path -Parent $EvidencePath
    New-Item -ItemType Directory -Path $parent -Force | Out-Null
    [IO.File]::WriteAllText($EvidencePath, (($Result | ConvertTo-Json -Depth 10) + [Environment]::NewLine), [Text.UTF8Encoding]::new($false))
    $Result | ConvertTo-Json -Depth 10
}

function Resolve-MediaRoot([string]$InputPath) {
    $resolved = [IO.Path]::GetFullPath($InputPath)
    if ($resolved -match '^[A-Za-z]:$') { $resolved += '\' } else { $resolved = $resolved.TrimEnd('\') + '\' }
    if (-not (Test-Path -LiteralPath $resolved -PathType Container)) { throw "MEDIA_ROOT_NOT_FOUND: $resolved" }
    foreach ($relative in @('sources\boot.wim','sources\install.swm','sources\install2.swm','setup.exe')) {
        $candidate = Join-Path $resolved $relative
        if (-not (Test-Path -LiteralPath $candidate -PathType Leaf)) { throw "MEDIA_FILE_MISSING: $candidate" }
    }
    $resolved
}

function Get-SwmImageInfo([string]$InstallPath) {
    $output = @(& dism.exe /English /Get-ImageInfo "/ImageFile:$InstallPath" 2>&1 | ForEach-Object { [string]$_ })
    $exitCode = $LASTEXITCODE
    if ($exitCode -ne 0) { throw "DISM_WIM_INFO_FAILED: exit=$exitCode" }
    $text = $output -join [Environment]::NewLine
    $indexes = @([regex]::Matches($text, '(?im)^\s*Index\s*:\s*(\d+)\s*$') | ForEach-Object { [int]$_.Groups[1].Value })
    if ($indexes -notcontains $ImageIndex) { throw "IMAGE_INDEX_NOT_FOUND: index=$ImageIndex; available=$($indexes -join ',')" }
    [pscustomobject]@{ Output = $output; Indexes = $indexes }
}

Assert-Administrator
if ($VMName -cne 'DZ23-V4-EV') { throw 'VM_NAME_NOT_ALLOWED: este provisionador só pode operar na VM DZ23-V4-EV.' }
if ([string]::IsNullOrWhiteSpace($ISOPath) -eq [string]::IsNullOrWhiteSpace($MediaRoot)) {
    throw 'MEDIA_INPUT_REQUIRED: informe exatamente uma de -ISOPath ou -MediaRoot.'
}

$resolvedIso = $null
$resolvedMedia = $null
$mediaInfo = $null
if (-not [string]::IsNullOrWhiteSpace($ISOPath)) {
    if (-not (Test-Path -LiteralPath $ISOPath -PathType Leaf)) { throw "ISO_NOT_FOUND: $ISOPath" }
    if ([IO.Path]::GetExtension($ISOPath) -ine '.iso') { throw "ISO_EXTENSION_INVALID: $ISOPath" }
    $resolvedIso = [IO.Path]::GetFullPath((Resolve-Path -LiteralPath $ISOPath).Path)
} else {
    $resolvedMedia = Resolve-MediaRoot $MediaRoot
    $mediaInfo = Get-SwmImageInfo (Join-Path $resolvedMedia 'sources\install.swm')
}

$resolvedRoot = [IO.Path]::GetFullPath($VMRoot).TrimEnd('\')
if ($resolvedRoot -match '(?i)(AnthropicClaude|Claude-3p|AppData[\\/]Local)') { throw 'VM_ROOT_NOT_ALLOWED: raiz potencialmente ligada à instalação/dados reais do Claude.' }

$result = [ordered]@{
    schemaVersion = 2; generatedAtUtc = [DateTime]::UtcNow.ToString('o'); computer = $env:COMPUTERNAME
    vmName = $VMName; inputKind = if ($resolvedIso) { 'ISO' } else { 'WindowsMediaRoot' }
    isoPath = $resolvedIso; isoSha256 = if ($resolvedIso) { (Get-FileHash -LiteralPath $resolvedIso -Algorithm SHA256).Hash } else { $null }
    mediaRoot = $resolvedMedia; imageIndex = if ($resolvedMedia) { $ImageIndex } else { $null }
    imageIndexes = if ($mediaInfo) { @($mediaInfo.Indexes) } else { @() }; switchName = $SwitchName; vmRoot = $resolvedRoot
    memoryStartupBytes = $MemoryStartupBytes; vhdSizeBytes = $VHDSizeBytes; processorCount = $ProcessorCount
    actions = @(); destructiveActions = @(); claudeInstallationTouched = $false; hostRestarted = $false
    mode = if ($Apply) { 'Apply' } else { 'Plan' }
}

$mountedVhd = $false
$vhdPath = $null
try {
    $hostInfo = Get-VMHost
    $switch = Get-VMSwitch -Name $SwitchName -ErrorAction Stop
    $rootDriveName = [IO.Path]::GetPathRoot($resolvedRoot).Substring(0, 1)
    $systemDrive = Get-PSDrive -Name $rootDriveName -PSProvider FileSystem -ErrorAction Stop
    $os = Get-CimInstance Win32_OperatingSystem
    $freeMemoryBytes = [UInt64]$os.FreePhysicalMemory * 1KB
    if ($freeMemoryBytes -lt ($MemoryStartupBytes + 4GB)) { throw "INSUFFICIENT_FREE_MEMORY: disponível=$freeMemoryBytes; necessário mínimo=$($MemoryStartupBytes + 4GB)." }
    if ([UInt64]$systemDrive.Free -lt ($VHDSizeBytes + 10GB)) { throw "INSUFFICIENT_FREE_DISK: disponível=$($systemDrive.Free); necessário mínimo=$($VHDSizeBytes + 10GB)." }
    $pendingReboot = @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending','HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired') | Where-Object { Test-Path -LiteralPath $_ }
    if (@($pendingReboot).Count -gt 0) { throw 'HOST_REBOOT_PENDING: não será alterado enquanto o host exigir reinicialização.' }
    $result.hostClaudeProcessCount = @(Get-Process -Name 'claude' -ErrorAction SilentlyContinue).Count
    $result.hostFreeMemoryBytes = $freeMemoryBytes; $result.hostFreeDiskBytes = [UInt64]$systemDrive.Free
    $result.hostLogicalProcessorCount = [int]$hostInfo.LogicalProcessorCount; $result.switchType = [string]$switch.SwitchType
    $existing = Get-VM -Name $VMName -ErrorAction SilentlyContinue
    if ($null -ne $existing) {
        if ($existing.Path -and ([IO.Path]::GetFullPath($existing.Path).TrimEnd('\') -ine $resolvedRoot)) { throw "VM_EXISTS_DIFFERENT_ROOT: $VMName já existe fora da raiz autorizada." }
        $result.actions += 'existing-authorized-vm-reused'; $result.vmState = [string]$existing.State; $result.vmPath = $existing.Path
        $result.status = 'AlreadyConverged'; Write-Result $result; return
    }
    if ($resolvedMedia) { $result.plannedActions = @('create-vhdx-on-authorized-root','apply-selected-swm-image-offline','create-uefi-boot-files','create-generation-2-vm','configure-cpu-memory-storage','enable-secure-boot-and-tpm','create-baseline-checkpoint') }
    else { $result.plannedActions = @('create-generation-2-vm','configure-cpu-memory-storage','enable-secure-boot-and-tpm','attach-official-iso','create-baseline-checkpoint') }
    if (-not $Apply) { $result.status = 'Planned'; Write-Result $result; return }
    if (-not $PSCmdlet.ShouldProcess($VMName, 'Criar VM dedicada para homologação V4')) { throw 'WHATIF_ONLY: nenhuma alteração foi aplicada.' }

    New-Item -ItemType Directory -Path $resolvedRoot -Force | Out-Null
    $vhdPath = Join-Path $resolvedRoot ($VMName + '.vhdx')
    if ($resolvedMedia) {
        New-VHD -Path $vhdPath -SizeBytes $VHDSizeBytes -Dynamic | Out-Null
        Mount-VHD -Path $vhdPath -Passthru | Out-Null; $mountedVhd = $true
        $diskNumber = (Get-VHD -Path $vhdPath -ErrorAction Stop).DiskNumber
        $disk = Get-Disk -Number $diskNumber -ErrorAction Stop
        if ($null -eq $disk) { throw 'VHD_DISK_NOT_FOUND: o VHDX montado não foi localizado.' }
        Initialize-Disk -Number $disk.Number -PartitionStyle GPT -PassThru | Out-Null
        $efi = New-Partition -DiskNumber $disk.Number -Size 100MB -GptType '{C12A7328-F81F-11D2-BA4B-00A0C93EC93B}' -AssignDriveLetter
        New-Partition -DiskNumber $disk.Number -Size 16MB -GptType '{E3C9E316-0B5C-4DB8-817D-F92DF00215AE}' | Out-Null
        $osPart = New-Partition -DiskNumber $disk.Number -UseMaximumSize -AssignDriveLetter
        Format-Volume -DriveLetter $efi.DriveLetter -FileSystem FAT32 -NewFileSystemLabel 'SYSTEM' -Confirm:$false | Out-Null
        Format-Volume -DriveLetter $osPart.DriveLetter -FileSystem NTFS -NewFileSystemLabel 'Windows' -Confirm:$false | Out-Null
        $osRoot = "$($osPart.DriveLetter):\"; $efiRoot = "$($efi.DriveLetter):\"
        $swmPattern = Join-Path $resolvedMedia 'sources\install*.swm'
        & dism.exe /English /Apply-Image "/ImageFile:$(Join-Path $resolvedMedia 'sources\install.swm')" "/SWMFile:$swmPattern" "/Index:$ImageIndex" "/ApplyDir:$osRoot" /CheckIntegrity
        if ($LASTEXITCODE -ne 0) { throw "DISM_APPLY_FAILED: exit=$LASTEXITCODE" }
        & bcdboot.exe "$osRoot`Windows" /s $efiRoot /f UEFI
        if ($LASTEXITCODE -ne 0) { throw "BCDBOOT_FAILED: exit=$LASTEXITCODE" }
        Dismount-VHD -Path $vhdPath; $mountedVhd = $false
        New-VM -Name $VMName -Generation 2 -MemoryStartupBytes $MemoryStartupBytes -VHDPath $vhdPath -Path $resolvedRoot -SwitchName $SwitchName | Out-Null
        $result.actions += @('created-vhdx-on-authorized-root','applied-selected-swm-image-offline','created-uefi-boot-files')
    } else {
        New-VM -Name $VMName -Generation 2 -MemoryStartupBytes $MemoryStartupBytes -NewVHDPath $vhdPath -NewVHDSizeBytes $VHDSizeBytes -Path $resolvedRoot -SwitchName $SwitchName | Out-Null
        Set-VMDvdDrive -VMName $VMName -Path $resolvedIso; $result.actions += 'attached-official-iso'
    }
    Set-VMProcessor -VMName $VMName -Count $ProcessorCount
    Set-VMFirmware -VMName $VMName -EnableSecureBoot On -SecureBootTemplate 'MicrosoftWindows'
    if (-not (Get-Command Enable-VMTPM -ErrorAction SilentlyContinue)) { throw 'TPM_CMDLET_UNAVAILABLE: Enable-VMTPM não está disponível.' }
    Set-VMKeyProtector -VMName $VMName -NewLocalKeyProtector; Enable-VMTPM -VMName $VMName
    Checkpoint-VM -Name $VMName -SnapshotName ($VMName + '-BASELINE') | Out-Null
    $result.actions += @('created-generation-2-vm','configured-cpu-memory-storage','enabled-secure-boot-and-tpm','created-baseline-checkpoint')
    $result.vmState = 'Off'; $result.vmPath = $resolvedRoot; $result.vhdPath = $vhdPath; $result.status = 'Applied'
    Write-Result $result
} catch {
    if ($mountedVhd -and $vhdPath -and (Test-Path -LiteralPath $vhdPath -PathType Leaf)) { Dismount-VHD -Path $vhdPath -ErrorAction SilentlyContinue }
    $result.status = 'Failed'; $result.error = $_.Exception.Message; Write-Result $result; throw
}
