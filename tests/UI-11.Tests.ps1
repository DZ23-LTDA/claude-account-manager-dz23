Describe 'UI-11 sanitized diagnostic export' {
    BeforeAll {
        $script:Root = Split-Path $PSScriptRoot -Parent
        $script:Core = Join-Path $script:Root 'claude-contas.ps1'
        $script:Gui = Join-Path $script:Root 'claude-contas-gui.ps1'
        $script:PowerShell = (Get-Command powershell.exe -ErrorAction Stop).Source
    }

    It 'exports a preview-safe structured report without sensitive fixture data' {
        $parent = Join-Path ([IO.Path]::GetTempPath()) ('dz23-ui11-' + [guid]::NewGuid().ToString('N'))
        $data = Join-Path $parent 'data'
        $export = Join-Path $parent 'diagnostico.json'
        try {
            New-Item -ItemType Directory -Path $data -Force | Out-Null
            & $script:PowerShell -NoProfile -ExecutionPolicy Bypass -File $script:Core -TestMode -Diagnostico -Silencioso -DataRoot $data *> $null
            $log = Join-Path $data 'claude-contas.log'
            Add-Content -LiteralPath $log -Value 'token=FIXTURE_TOKEN cookie=FIXTURE_COOKIE callback=https://fixture.invalid/callback?code=FIXTURE_CODE' -Encoding UTF8
            $fixture = Join-Path $data 'sensitive-fixture.txt'
            Set-Content -LiteralPath $fixture -Value 'FIXTURE_TOKEN FIXTURE_COOKIE FIXTURE_CODE' -Encoding UTF8

            & $script:PowerShell -NoProfile -ExecutionPolicy Bypass -File $script:Core -TestMode -ExportarDiagnostico -SaidaDiagnostico $export -DataRoot $data *> $null
            if ($LASTEXITCODE -ne 0) { throw "Export command failed with exit code $LASTEXITCODE." }
            $text = Get-Content -LiteralPath $export -Raw -Encoding UTF8
            foreach ($secret in @('FIXTURE_TOKEN', 'FIXTURE_COOKIE', 'FIXTURE_CODE', 'fixture.invalid', 'sensitive-fixture.txt')) {
                if ($text.IndexOf($secret, [StringComparison]::Ordinal) -ge 0) { throw "Sensitive fixture leaked into export: $secret" }
            }
            $report = $text | ConvertFrom-Json
            if ($report.schema -ne 'dz23-diagnostic-export/v1') { throw 'Unexpected diagnostic export schema.' }
            if (-not ($report.sanitization.excluded -contains 'logs')) { throw 'Log exclusion is not declared.' }
            if (-not ($report.sanitization.excluded -contains 'filesystem paths')) { throw 'Path exclusion is not declared.' }
        } finally {
            if (Test-Path -LiteralPath $parent) { Remove-Item -LiteralPath $parent -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }

    It 'keeps the GUI flow preview-only until explicit consent and save' {
        $gui = Get-Content -LiteralPath $script:Gui -Raw -Encoding UTF8
        foreach ($pattern in @(
            '(?i)ExportDiagnosticButton',
            '(?i)Show-DiagnosticExportDialog',
            '(?i)\$preview',
            '(?i)CheckBox',
            '(?i)Confirmo que desejo exportar',
            '(?i)SaveFileDialog',
            '(?i)ExportarDiagnostico',
            '(?i)Copy-Item.*\$temporary'
        )) {
            if ($gui -notmatch $pattern) { throw "GUI UI-11 contract missing: $pattern" }
        }
    }
}
