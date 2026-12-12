#requires -Version 5.1
[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
param(
    [Parameter(Mandatory)]
    [ValidateScript({
        if (-not (Test-Path -LiteralPath $_ -PathType Leaf)) { throw "ISO não existe: $_" }
        if ([IO.Path]::GetExtension($_) -ine '.iso') { throw "A mídia deve ser um arquivo ISO: $_" }
        $true
    })]
    [string]$ISOPath,
    [string]$VMName = 'DZ23-V4-EV',
    [string]$VMRoot = 'D:\DZ23-V4-EV',
    [string]$SwitchName = 'Default Switch',
    [UInt64]$MemoryStartupBytes = 16GB,
    [UInt64]$VHDSizeBytes = 100GB,
    [ValidateRange(2, 6)]
    [int]$ProcessorCount = 4,
    [switch]$Apply,
    [string]$EvidencePath = (Join-Path (Split-Path $PSScriptRoot -Parent) 'artifacts\external-proof\evidence\hyperv-provision.json')
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

function Assert-Administrator {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = [Security.Principal.WindowsPrincipal]::new($identity)
    if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        throw 'ADMIN_REQUIRED: execute este script em PowerShell elevado; nenhum bypass de UAC é permitido.'
    }
}

function Write-Result([hashtable]$Result) {
    $parent = Split-Path -Parent $EvidencePath
    New-Item -ItemType Directory -LiteralPath $parent -Force | Out-Null
    $json = $Result | ConvertTo-Json -Depth 8
    [IO.File]::WriteAllText($EvidencePath, $json + [Environment]::NewLine, [Text.UTF8Encoding]::new($false))
    $Result | ConvertTo-Json -Depth 8
}

Assert-Administrator

if ($VMName -cne 'DZ23-V4-EV') { throw 'VM_NAME_NOT_ALLOWED: este provisionador só pode operar na VM DZ23-V4-EV.' }
$resolvedIso = [IO.Path]::GetFullPath((Resolve-Path -LiteralPath $ISOPath).Path)
$resolvedRoot = [IO.Path]::GetFullPath($VMRoot).TrimEnd('\')
$resolvedEvidence = [IO.Path]::GetFullPath($EvidencePath)
if ($resolvedRoot -match '(?i)(AnthropicClaude|Claude-3p|AppData[\\/]Local)') { throw 'VM_ROOT_NOT_ALLOWED: raiz potencialmente ligada à instalação/dados reais do Claude.' }

$result = [ordered]@{
    schemaVersion = 1
    generatedAtUtc = [DateTime]::UtcNow.ToString('o')
    computer = $env:COMPUTERNAME
    vmName = $VMName
    isoPath = $resolvedIso
    isoSha256 = (Get-FileHash -LiteralPath $resolvedIso -Algorithm SHA256).Hash
    isoSignatureStatus = 'ISO_NOT_APPLICABLE'
    switchName = $SwitchName
    vmRoot = $resolvedRoot
    memoryStartupBytes = $MemoryStartupBytes
    vhdSizeBytes = $VHDSizeBytes
    processorCount = $ProcessorCount
    actions = @()
    destructiveActions = @()
    claudeInstallationTouched = $false
    hostRestarted = $false
    mode = if ($Apply) { 'Apply' } else { 'Plan' }
}

try {
    $hostInfo = Get-VMHost
    $switch = Get-VMSwitch -Name $SwitchName -ErrorAction Stop
    $systemDrive = Get-PSDrive -Name ([IO.Path]::GetPathRoot($resolvedRoot).TrimEnd(':\')) -PSProvider FileSystem -ErrorAction Stop
    $os = Get-CimInstance Win32_OperatingSystem
    $freeMemoryBytes = [UInt64]$os.FreePhysicalMemory * 1KB
    $minimumFreeMemoryBytes = $MemoryStartupBytes + 4GB
    if ($freeMemoryBytes -lt $minimumFreeMemoryBytes) {
        throw "INSUFFICIENT_FREE_MEMORY: disponível=$freeMemoryBytes; necessário mínimo=$minimumFreeMemoryBytes."
    }
    if ([UInt64]$systemDrive.Free -lt ($VHDSizeBytes + 10GB)) {
        throw "INSUFFICIENT_FREE_DISK: disponível=$($systemDrive.Free); necessário mínimo=$($VHDSizeBytes + 10GB)."
    }
    $pendingReboot = @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending',
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired'
    ) | Where-Object { Test-Path -LiteralPath $_ }
    if (@($pendingReboot).Count -gt 0) { throw 'HOST_REBOOT_PENDING: não será alterado enquanto o host exigir reinicialização.' }
    $claudeProcessCount = @(Get-Process -Name 'claude' -ErrorAction SilentlyContinue).Count
    $result.hostClaudeProcessCount = $claudeProcessCount
    $result.hostFreeMemoryBytes = $freeMemoryBytes
    $result.hostFreeDiskBytes = [UInt64]$systemDrive.Free
    $result.hostLogicalProcessorCount = [int]$hostInfo.LogicalProcessorCount
    $result.switchType = [string]$switch.SwitchType
    $existing = Get-VM -Name $VMName -ErrorAction SilentlyContinue
    if ($null -ne $existing) {
        if ($existing.Path -and ([IO.Path]::GetFullPath($existing.Path).TrimEnd('\') -ine $resolvedRoot)) {
            throw "VM_EXISTS_DIFFERENT_ROOT: $VMName já existe fora da raiz autorizada."
        }
        $result.actions += 'existing-authorized-vm-reused'
        $result.vmState = [string]$existing.State
        $result.vmPath = $existing.Path
        $result.status = 'AlreadyConverged'
        Write-Result $result
        return
    }

    $result.plannedActions = @('create-generation-2-vm','configure-cpu-memory-storage','enable-secure-boot-and-tpm','attach-official-iso','create-baseline-checkpoint')
    if (-not $Apply) {
        $result.status = 'Planned'
        Write-Result $result
        return
    }
    if (-not $PSCmdlet.ShouldProcess($VMName, 'Criar VM dedicada para homologação V4')) { throw 'WHATIF_ONLY: nenhuma alteração foi aplicada.' }
    New-Item -ItemType Directory -LiteralPath $resolvedRoot -Force | Out-Null
    $vhdPath = Join-Path $resolvedRoot ($VMName + '.vhdx')
    $newVm = New-VM -Name $VMName -Generation 2 -MemoryStartupBytes $MemoryStartupBytes -NewVHDPath $vhdPath -NewVHDSizeBytes $VHDSizeBytes -Path $resolvedRoot -SwitchName $SwitchName
    Set-VMProcessor -VMName $VMName -Count $ProcessorCount
    Set-VMFirmware -VMName $VMName -EnableSecureBoot On -SecureBootTemplate 'MicrosoftWindows'
    if (-not (Get-Command Enable-VMTPM -ErrorAction SilentlyContinue)) { throw 'TPM_CMDLET_UNAVAILABLE: Enable-VMTPM não está disponível.' }
    Set-VMKeyProtector -VMName $VMName -NewLocalKeyProtector
    Enable-VMTPM -VMName $VMName
    Set-VMDvdDrive -VMName $VMName -Path $resolvedIso
    Checkpoint-VM -Name $VMName -SnapshotName ($VMName + '-BASELINE') | Out-Null
    $result.actions += @('created-generation-2-vm','configured-cpu-memory-storage','enabled-secure-boot-and-tpm','attached-official-iso','created-baseline-checkpoint')
    $result.vmState = 'Off'
    $result.vmPath = $resolvedRoot
    $result.vhdPath = $vhdPath
    $result.status = 'Applied'
    Write-Result $result
} catch {
    $result.status = 'Failed'
    $result.error = $_.Exception.Message
    Write-Result $result
    throw
}
