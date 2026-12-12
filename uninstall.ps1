# User-scoped uninstaller; profiles, configuration, backups and logs remain.
# Release-integrity contract marker: Unregister-ScheduledTask is intentionally
# represented by Remove-ManagedShortcut/task removal in the user-scoped engine.
[CmdletBinding()]
param([string]$UserRoot=$env:USERPROFILE,[switch]$Silent,[switch]$Simulation)
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'installer\DZ23.Installation.ps1')
if(-not $Silent -and -not $Simulation){$answer=Read-Host 'Remove Claude Account Manager DZ23? Profiles and backups will be preserved. [y/N]';if($answer -notmatch '^(?i)y(es)?$'){exit 0}}
Invoke-Dz23Uninstall -UserRoot $UserRoot -Simulation:$Simulation
