Describe 'SEG-06 deterministic secret scan' {
    It 'scans repository and package without recording sensitive values' {
        $root = Split-Path $PSScriptRoot -Parent
        $isolated = Join-Path ([IO.Path]::GetTempPath()) ('dz23-seg06-' + [guid]::NewGuid().ToString('N'))
        $repo = Join-Path $isolated 'repo'
        $packageRoot = Join-Path $isolated 'package'
        $package = Join-Path $isolated 'package.zip'
        $reportPath = Join-Path $isolated 'report.json'
        $repeatReportPath = Join-Path $isolated 'report-repeat.json'
        $repositorySecret = 'seg06-repository-secret-value-123456789'
        $packageSecret = 'seg06-package-secret-value-987654321'
        try {
            New-Item -ItemType Directory -Path $repo, $packageRoot -Force | Out-Null
            Set-Content -LiteralPath (Join-Path $repo 'source.ps1') -Value ('secret=' + $repositorySecret) -Encoding UTF8
            Set-Content -LiteralPath (Join-Path $packageRoot 'config.txt') -Value ("client_secret=$packageSecret") -Encoding UTF8
            Add-Type -AssemblyName System.IO.Compression.FileSystem
            [IO.Compression.ZipFile]::CreateFromDirectory($packageRoot, $package)

            & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $root 'tools/Test-Secrets.ps1') -RepositoryRoot $repo -PackagePath $package -OutputPath $reportPath
            if ($LASTEXITCODE -ne 1) { throw "Expected findings exit code 1, got $LASTEXITCODE." }
            $reportText = Get-Content -LiteralPath $reportPath -Raw -Encoding UTF8
            if ($reportText.IndexOf($repositorySecret, [StringComparison]::Ordinal) -ge 0 -or
                $reportText.IndexOf($packageSecret, [StringComparison]::Ordinal) -ge 0) {
                throw 'Secret value leaked into scan report.'
            }
            $report = $reportText | ConvertFrom-Json
            if ($report.findingCount -ne 2) { throw "Expected two findings, got $($report.findingCount)." }
            if (@($report.findings.scope) -notcontains 'repository' -or @($report.findings.scope) -notcontains 'package') { throw 'Both scan scopes were not reported.' }
            if ($report.sensitiveValuesIncluded -ne $false) { throw 'Report must explicitly exclude sensitive values.' }

            & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $root 'tools/Test-Secrets.ps1') -RepositoryRoot $repo -PackagePath $package -OutputPath $repeatReportPath
            if ($LASTEXITCODE -ne 1) { throw "Repeated scan returned unexpected exit code $LASTEXITCODE." }
            $repeatText = Get-Content -LiteralPath $repeatReportPath -Raw -Encoding UTF8
            if ($reportText -cne $repeatText) { throw 'Repeated scan produced a different report.' }
        }
        finally {
            if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }

    It 'returns zero findings for safe repository and package fixtures' {
        $root = Split-Path $PSScriptRoot -Parent
        $isolated = Join-Path ([IO.Path]::GetTempPath()) ('dz23-seg06-safe-' + [guid]::NewGuid().ToString('N'))
        $repo = Join-Path $isolated 'repo'
        $packageRoot = Join-Path $isolated 'package'
        $package = Join-Path $isolated 'package.zip'
        $reportPath = Join-Path $isolated 'report.json'
        try {
            New-Item -ItemType Directory -Path $repo, $packageRoot -Force | Out-Null
            Set-Content -LiteralPath (Join-Path $repo 'source.ps1') -Value '$env:SEG06_TEST_KEY = $env:SEG06_TEST_KEY' -Encoding UTF8
            Set-Content -LiteralPath (Join-Path $packageRoot 'config.txt') -Value 'secret=<environment-variable>' -Encoding UTF8
            Add-Type -AssemblyName System.IO.Compression.FileSystem
            [IO.Compression.ZipFile]::CreateFromDirectory($packageRoot, $package)

            & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $root 'tools/Test-Secrets.ps1') -RepositoryRoot $repo -PackagePath $package -OutputPath $reportPath
            if ($LASTEXITCODE -ne 0) { throw "Expected clean exit code 0, got $LASTEXITCODE." }
            $report = (Get-Content -LiteralPath $reportPath -Raw -Encoding UTF8) | ConvertFrom-Json
            if ($report.findingCount -ne 0) { throw 'Safe fixture produced a finding.' }
        }
        finally {
            if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
}
