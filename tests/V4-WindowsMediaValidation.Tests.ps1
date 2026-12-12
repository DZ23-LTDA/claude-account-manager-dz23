$ErrorActionPreference = 'Stop'

function global:Assert-V4 { param([bool]$Condition,[string]$Message) if (-not $Condition) { throw $Message } }

Describe 'V4 Windows media validation safety boundary' {
    BeforeAll {
        $root = Split-Path $PSScriptRoot -Parent
        $path = Join-Path $root 'tools\Invoke-V4WindowsMediaValidation.ps1'
        $text = Get-Content -LiteralPath $path -Raw -Encoding UTF8
    }

    It 'parses and requires elevation' {
        $tokens = $null; $errors = $null
        [System.Management.Automation.Language.Parser]::ParseFile($path,[ref]$tokens,[ref]$errors) | Out-Null
        Assert-V4 (@($errors).Count -eq 0) 'Validation script has parse errors.'
        Assert-V4 ($text -match 'ADMIN_REQUIRED') 'Elevation guard is missing.'
    }

    It 'validates split Windows media and records architecture from DISM' {
        Assert-V4 ($text -match 'sources\\boot\.wim') 'boot.wim validation is missing.'
        Assert-V4 ($text -match 'sources\\install\.swm') 'install.swm validation is missing.'
        Assert-V4 ($text -match 'sources\\install2\.swm') 'install2.swm validation is missing.'
        Assert-V4 ($text -match 'Get-ImageInfo') 'DISM image inventory is missing.'
        Assert-V4 ($text -match 'Architecture') 'Architecture extraction is missing.'
    }

    It 'is read-only regarding the media and records no mutation' {
        Assert-V4 ($text -notmatch '(?i)Mount-DiskImage|Format-Volume|Remove-Item|New-VM|Restart-Computer|Set-VM') 'Media validator contains a mutation command.'
        Assert-V4 ($text -match 'mutationPerformed = \$false') 'Mutation marker is missing.'
    }

    It 'uses the Windows PowerShell 5.1 parameter supported by New-Item' {
        Assert-V4 ($text -notmatch 'New-Item[^\r\n]*-LiteralPath') 'New-Item still uses unsupported LiteralPath.'
        Assert-V4 ((Get-Command New-Item).Parameters.Keys -contains 'Path') 'New-Item Path parameter is missing.'
        Assert-V4 (-not ((Get-Command New-Item).Parameters.Keys -contains 'LiteralPath')) 'Runtime unexpectedly exposes New-Item LiteralPath.'
    }

    It 'reproduces and guards the historical NamedParameterNotFound failure' {
        $probe = Join-Path $TestDrive 'compatibility-probe'
        $failed = $false
        try { New-Item -ItemType Directory -LiteralPath $probe -Force | Out-Null } catch { $failed = $_.Exception.Message -match 'LiteralPath|NamedParameterNotFound|parâmetro' }
        Assert-V4 $failed 'Historical New-Item LiteralPath failure was not reproduced.'
        New-Item -ItemType Directory -Path $probe -Force | Out-Null
        Assert-V4 (Test-Path -LiteralPath $probe -PathType Container) 'Supported New-Item Path invocation failed.'
    }
}
