[CmdletBinding()]
param(
    [string]$OutputPath = (Join-Path $PSScriptRoot '..\artifacts\external-proof\evidence\hyperv-preflight.json'),
    [string]$CandidateVmName = 'DZ23-V4-EV'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = New-Object Security.Principal.WindowsPrincipal($identity)
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'ADMIN_REQUIRED: execute este preflight em PowerShell elevado; nenhum recurso foi alterado.'
}

foreach ($commandName in @('Get-VMHost','Get-VM','Get-VMSwitch')) {
    if (-not (Get-Command $commandName -ErrorAction SilentlyContinue)) {
        throw "MISSING_COMMAND: $commandName"
    }
}

$hostInfo = Get-VMHost | Select-Object ComputerName,VirtualHardDiskPath,VirtualMachinePath,LogicalProcessorCount,MemoryCapacity
$candidate = @(Get-VM -Name $CandidateVmName -ErrorAction SilentlyContinue | Select-Object Name,State,Status,Generation,MemoryAssigned,Path)
$switches = @(Get-VMSwitch | Select-Object Name,SwitchType,NetAdapterName,Status)
$report = [ordered]@{
    schemaVersion = 1
    generatedAtUtc = [DateTime]::UtcNow.ToString('o')
    purpose = 'V4 isolated environment preflight; read-only'
    computer = $env:COMPUTERNAME
    candidateVmName = $CandidateVmName
    vmHost = $hostInfo
    candidateVm = $candidate
    switches = $switches
    destructiveActions = @()
    credentialsRead = $false
    claudeInstallationTouched = $false
    ollamaStarted = $false
}

$fullOutput = [IO.Path]::GetFullPath($OutputPath)
$parent = Split-Path -Path $fullOutput -Parent
if (-not (Test-Path -LiteralPath $parent -PathType Container)) {
    New-Item -ItemType Directory -Path $parent -Force | Out-Null
}
$json = ConvertTo-Json -InputObject $report -Depth 8
[IO.File]::WriteAllText($fullOutput, $json + [Environment]::NewLine, (New-Object Text.UTF8Encoding($false)))
Write-Output "Wrote read-only Hyper-V preflight: $fullOutput"
