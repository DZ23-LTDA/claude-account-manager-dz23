$ErrorActionPreference = 'Stop'

function global:Assert-V4 { param([bool]$Condition,[string]$Message) if (-not $Condition) { throw $Message } }

Describe 'V4 administrative script PowerShell compatibility' {
    BeforeAll {
        $root = Split-Path $PSScriptRoot -Parent
        $media = Get-Content -LiteralPath (Join-Path $root 'tools\Invoke-V4WindowsMediaValidation.ps1') -Raw -Encoding UTF8
        $provision = Get-Content -LiteralPath (Join-Path $root 'tools\Invoke-V4HyperVProvision.ps1') -Raw -Encoding UTF8
        $guestDiagnostic = Get-Content -LiteralPath (Join-Path $root 'tools\Invoke-V4GuestOfflineDiagnostic.ps1') -Raw -Encoding UTF8
        $guestRepair = Get-Content -LiteralPath (Join-Path $root 'tools\Invoke-V4GuestOobeRepair.ps1') -Raw -Encoding UTF8
        $all = $media + "`n" + $provision + "`n" + $guestDiagnostic + "`n" + $guestRepair
    }

    It 'does not use LiteralPath with New-Item' {
        Assert-V4 ($all -notmatch '(?im)New-Item[^\r\n]*-LiteralPath') 'Audited scripts contain New-Item LiteralPath.'
    }

    It 'does not evaluate PSScriptRoot in parameter defaults' {
        Assert-V4 ($all -notmatch '(?im)\$EvidencePath\s*=\s*\(.*\$PSScriptRoot') 'PSScriptRoot is used in a parameter default.'
    }

    It 'uses only parameters present in the current runtime for audited cmdlets' {
        foreach ($commandName in @('New-Item','Test-Path','Get-AuthenticodeSignature','Get-FileHash','Resolve-Path')) {
            $command = Get-Command $commandName -ErrorAction Stop
            $expected = if ($commandName -eq 'Get-AuthenticodeSignature') { 'FilePath' } else { 'Path' }
            Assert-V4 ($command.Parameters.Keys -contains $expected) "$commandName must expose $expected"
        }
        Assert-V4 ((Get-Command Get-AuthenticodeSignature).Parameters.Keys -contains 'LiteralPath') 'Get-AuthenticodeSignature LiteralPath is missing.'
        Assert-V4 ((Get-Command Get-FileHash).Parameters.Keys -contains 'LiteralPath') 'Get-FileHash LiteralPath is missing.'
        Assert-V4 ((Get-Command Resolve-Path).Parameters.Keys -contains 'LiteralPath') 'Resolve-Path LiteralPath is missing.'
    }

    It 'parses both administrative scripts' {
        foreach ($name in @('Invoke-V4WindowsMediaValidation.ps1','Invoke-V4HyperVProvision.ps1','Invoke-V4GuestOfflineDiagnostic.ps1','Invoke-V4GuestOobeRepair.ps1')) {
            $path = Join-Path $root "tools\$name"
            $tokens = $null; $errors = $null
            [System.Management.Automation.Language.Parser]::ParseFile($path,[ref]$tokens,[ref]$errors) | Out-Null
            Assert-V4 (@($errors).Count -eq 0) "$name has parse errors."
        }
    }

    It 'finds a guest OS partition without trusting a stale drive letter' {
        Assert-V4 ($guestRepair -match '\$osPartition\s*=\s*Get-Partition') 'Guest repair does not select the OS partition by disk metadata.'
        Assert-V4 ($guestRepair -match 'Add-PartitionAccessPath') 'Guest repair does not assign a temporary access path when needed.'
        Assert-V4 ($guestRepair -match 'NO_FREE_TEMPORARY_DRIVE_LETTER') 'Guest repair lacks the deterministic no-letter failure.'
    }
}
