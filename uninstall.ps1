#requires -Version 5.1
<##
.SYNOPSIS
    Removes the DZ23 manager and its shortcuts without deleting Claude profiles or backups.
##>
[CmdletBinding()]
param([switch]$Silent)

$ErrorActionPreference = 'Stop'
$base = Join-Path $env:LOCALAPPDATA 'ClaudeContas'
$installedCore = Join-Path $base 'claude-contas.ps1'
$taskName = 'Claude Contas - Manutencao'
$skillDir = Join-Path $env:USERPROFILE '.claude\skills\claude-contas'

function Remove-ManagedShortcut([string]$path, [string]$corePath) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return }
    try {
        $shell = New-Object -ComObject WScript.Shell
        $shortcut = $shell.CreateShortcut($path)
        $target = [IO.Path]::GetFullPath([string]$shortcut.TargetPath)
        $expected = [IO.Path]::GetFullPath($corePath)
        if ($target.Equals($expected, [StringComparison]::OrdinalIgnoreCase) -or
            $shortcut.Arguments -like "*`"$expected`"*") {
            Remove-Item -LiteralPath $path -Force -ErrorAction Stop
        }
    } catch {
        if (-not $Silent) { Write-Warning ("Could not inspect shortcut '{0}': {1}" -f $path, $_.Exception.Message) }
    }
}

try {
    if (-not $Silent) {
        $answer = Read-Host 'Remove Claude Account Manager DZ23? Profiles and backups will be preserved. [y/N]'
        if ($answer -notmatch '^(?i)y(es)?$') { exit 0 }
    }

    $desktop = [Environment]::GetFolderPath('Desktop')
    if (-not $desktop) { $desktop = Join-Path $env:USERPROFILE 'Desktop' }
    $programs = [Environment]::GetFolderPath('Programs')
    if (-not $programs) { $programs = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs' }
    $shortcutDirs = @($desktop, (Join-Path $programs 'Claude Contas')) | Where-Object { $_ }
    foreach ($dir in $shortcutDirs) {
        if (Test-Path -LiteralPath $dir -PathType Container) {
            Get-ChildItem -LiteralPath $dir -Filter '*.lnk' -File -ErrorAction SilentlyContinue |
                ForEach-Object { Remove-ManagedShortcut $_.FullName $installedCore }
        }
    }

    if (Get-Command Get-ScheduledTask -ErrorAction SilentlyContinue) {
        $task = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
        if ($task) { Unregister-ScheduledTask -TaskName $taskName -Confirm:$false -ErrorAction Stop }
    }

    foreach ($file in @('claude-contas.ps1','claude-contas-gui.ps1','claude-contas.ps1.previous','claude-contas-gui.ps1.previous')) {
        $path = Join-Path $base $file
        if (Test-Path -LiteralPath $path -PathType Leaf) { Remove-Item -LiteralPath $path -Force -ErrorAction Stop }
    }

    # Keep contas.json, profile directories, backups and logs. The Claude Code skill
    # may be shared with another checkout, so it is intentionally preserved.
    if (-not $Silent) {
        Write-Host 'DZ23 removed. Profiles, configuration, backups and logs were preserved.' -ForegroundColor Green
        Write-Host ("Preserved data: {0}" -f $base)
        Write-Host ("Claude Code skill was preserved: {0}" -f $skillDir)
    }
    exit 0
} catch {
    if (-not $Silent) { Write-Error $_.Exception.Message }
    exit 1
}
