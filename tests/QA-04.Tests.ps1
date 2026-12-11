Describe 'QA-04 evidence environment schema' {
    It 'records Windows build, PowerShell, Claude state and commit metadata' {
        $root = Split-Path $PSScriptRoot -Parent
        $resultPath = Join-Path $root '.dz23\evidence-QA-04-schema.txt'
        $scriptPath = Join-Path $root 'tools\Invoke-Evidence.ps1'
        $arguments = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $scriptPath,
            '-ReqId', 'QA-04', '-Command', 'Write-Output qa04-schema-fixture',
            '-ResultPath', $resultPath, '-TestCount', '1', '-Failed', '0', '-Skipped', '0')
        $output = & powershell.exe @arguments 2>&1 | Out-String
        if ($LASTEXITCODE -ne 0) { throw "Evidence generator failed: $output" }
        $record = $output.Trim() | ConvertFrom-Json
        foreach ($field in @('commit','command','environment','utc','exit_code','test_count','failed','skipped','result_path','result_sha256')) {
            if ($record.PSObject.Properties.Name -notcontains $field) { throw "Evidence field is missing: $field" }
        }
        foreach ($field in @('windows','build','powershell','claude')) {
            if ($record.environment.PSObject.Properties.Name -notcontains $field -or
                [string]::IsNullOrWhiteSpace([string]$record.environment.$field)) {
                throw "Evidence environment field is missing or empty: $field"
            }
        }
        if ([string]::IsNullOrWhiteSpace([string]$record.commit) -or
            $record.exit_code -ne 0 -or $record.test_count -ne 1 -or
            $record.failed -ne 0 -or $record.skipped -ne 0) {
            throw 'Evidence commit or test outcome metadata is invalid.'
        }
    }
}
