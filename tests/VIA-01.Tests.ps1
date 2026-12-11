Describe 'VIA-01 structured installation inventory' {
    BeforeAll {
        $script:InfoPath = Join-Path (Split-Path $PSScriptRoot -Parent) 'tools\Get-InstallationInfo.ps1'
        $script:PowerShellPath = (Get-Command powershell.exe -ErrorAction Stop).Source
    }

    It 'publishes type, version, architecture, executable, alias and effective data root fields' {
        $json = & $script:PowerShellPath -NoProfile -ExecutionPolicy Bypass -File $script:InfoPath -AsJson | Out-String
        $LASTEXITCODE | Should -Be 0
        $info = $json | ConvertFrom-Json
        foreach ($field in @('type','version','architecture','executable','alias','effective_data_directory')) {
            $info.PSObject.Properties.Name | Should -Contain $field
        }
        $info.credential_values_read | Should -BeFalse
        $info.process_started | Should -BeFalse
        @($info.appx_packages) | ForEach-Object {
            $_.PSObject.Properties.Name | Should -Contain 'Version'
            $_.PSObject.Properties.Name | Should -Contain 'Architecture'
        }
    }
}
