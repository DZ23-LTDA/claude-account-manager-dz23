# User-scoped installer. -UserRoot and -Simulation are used by deterministic tests.
[CmdletBinding()]
param([string]$UserRoot=$env:USERPROFILE,[string]$FailureStep,[switch]$Simulation)
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'installer\DZ23.Installation.ps1')
Invoke-Dz23Install -SourcePath $PSScriptRoot -UserRoot $UserRoot -FailureStep $FailureStep -Simulation:$Simulation
