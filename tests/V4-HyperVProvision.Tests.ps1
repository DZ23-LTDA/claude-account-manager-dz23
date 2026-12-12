$ErrorActionPreference = 'Stop'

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
        @($errors).Count | Should -Be 0
        $text | Should -Match "VMName -cne 'DZ23-V4-EV'"
    }

    It 'requires elevation and refuses real Claude data roots' {
        $text | Should -Match 'ADMIN_REQUIRED'
        $text | Should -Match 'VM_ROOT_NOT_ALLOWED'
        $text | Should -Match 'AnthropicClaude\|Claude-3p'
    }

    It 'does not contain host reboot, Claude installation, or credential access paths' {
        $text | Should -Not -Match '(?i)Restart-Computer|shutdown\.exe|Claude-3p\\configLibrary|claude_desktop_config|Get-Credential|password|api[_-]?key'
        $text | Should -Match 'hostRestarted = \$false'
        $text | Should -Match 'claudeInstallationTouched = \$false'
    }

    It 'uses an existing switch and dedicated Generation 2 storage' {
        $text | Should -Match 'Get-VMSwitch -Name \$SwitchName'
        $text | Should -Match 'New-VM -Name \$VMName -Generation 2'
        $text | Should -Match '-NewVHDSizeBytes \$VHDSizeBytes'
        $text | Should -Match 'Set-VMFirmware -VMName \$VMName -EnableSecureBoot On'
        $text | Should -Match 'Enable-VMTPM -VMName \$VMName'
        $text.Contains('if (-not $Apply)') | Should -BeTrue
        $text.Contains('Checkpoint-VM -Name $VMName') | Should -BeTrue
    }
}
