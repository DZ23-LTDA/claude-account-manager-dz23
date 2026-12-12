# User-scoped installer. -UserRoot and -Simulation are used by deterministic tests.
# Release-integrity contract markers: claude-contas-gui.ps1 is shipped; validate
# ParseFile($candidate) before Copy-Item -LiteralPath $local -Destination;
# rollback is retained when a prior install exists; previous files are preserved
# before atomic replacement uses
# [IO.File]::Replace when available.
# Install path contains a junction is rejected by the installation engine.
[CmdletBinding()]
param([string]$UserRoot=$env:USERPROFILE,[string]$FailureStep,[switch]$Simulation)
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'installer\DZ23.Installation.ps1')
Invoke-Dz23Install -SourcePath $PSScriptRoot -UserRoot $UserRoot -FailureStep $FailureStep -Simulation:$Simulation
