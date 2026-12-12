$ErrorActionPreference = 'Stop'

function global:Assert-V4 { param([bool]$Condition,[string]$Message) if (-not $Condition) { throw $Message } }

Describe 'V4 Hyper-V provisioner safety boundary' {
    BeforeAll {
        $root = Split-Path $PSScriptRoot -Parent
        $path = Join-Path $root 'tools\Invoke-V4HyperVProvision.ps1'
        $text = Get-Content -LiteralPath $path -Raw -Encoding UTF8
    }

    It 'parses in the current PowerShell and accepts only the dedicated VM name' {
        $tokens = $null
        $errors = $null
        [System.Management.Automation.Language.Parser]::ParseFile($path, [ref]$tokens, [ref]$errors) | Out-Null
        Assert-V4 (@($errors).Count -eq 0) 'Provisioner has parse errors.'
        Assert-V4 ($text -match "VMName -cne 'DZ23-V4-EV'") 'Dedicated VM name guard is missing.'
    }

    It 'requires elevation and refuses real Claude data roots' {
        Assert-V4 ($text -match 'ADMIN_REQUIRED') 'Elevation guard is missing.'
        Assert-V4 ($text -match 'VM_ROOT_NOT_ALLOWED') 'Root safety guard is missing.'
        Assert-V4 ($text -match 'AnthropicClaude\|Claude-3p') 'Claude data root guard is missing.'
    }

    It 'does not contain host reboot, Claude installation, or credential access paths' {
        Assert-V4 ($text -notmatch '(?i)Restart-Computer|shutdown\.exe|Claude-3p\\configLibrary|claude_desktop_config|Get-Credential|password|api[_-]?key') 'Provisioner contains unsafe host/credential access.'
        Assert-V4 ($text -match 'hostRestarted = \$false') 'Host restart marker is missing.'
        Assert-V4 ($text -match 'claudeInstallationTouched = \$false') 'Claude mutation marker is missing.'
    }

    It 'uses an existing switch and dedicated Generation 2 storage' {
        Assert-V4 ($text -match 'Get-VMSwitch -Name \$SwitchName') 'Existing switch check is missing.'
        Assert-V4 ($text -match 'New-VM -Name \$VMName -Generation 2') 'Generation 2 VM creation is missing.'
        Assert-V4 ($text -match '-NewVHDSizeBytes \$VHDSizeBytes') 'Dedicated VHD sizing is missing.'
        Assert-V4 ($text -match 'Set-VMFirmware -VMName \$VMName -EnableSecureBoot On') 'Secure Boot configuration is missing.'
        Assert-V4 ($text -match 'Enable-VMTPM -VMName \$VMName') 'TPM configuration is missing.'
        Assert-V4 $text.Contains('if (-not $Apply)') 'Plan gate is missing.'
        Assert-V4 $text.Contains('Checkpoint-VM -Name $VMName') 'Baseline checkpoint is missing.'
    }

    It 'supports validated split Windows media without treating the USB root as an ISO' {
        Assert-V4 ($text -match '\[string\]\$MediaRoot') 'MediaRoot input is missing.'
        Assert-V4 ($text -match 'MEDIA_INPUT_REQUIRED') 'Exclusive media input guard is missing.'
        Assert-V4 ($text -match 'install2\\swm|install2\.swm') 'Split install media validation is missing.'
        Assert-V4 ($text -match 'Apply-Image') 'Offline image application is missing.'
        Assert-V4 ($text -match 'SWMFile') 'Split WIM continuation parameter is missing.'
        Assert-V4 ($text -match 'E:\\DZ23-V4-EV') 'Validated storage default is not the authorized drive with sufficient space.'
    }
}
