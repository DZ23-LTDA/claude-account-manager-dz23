BeforeAll {
    $projectRoot = Split-Path $PSScriptRoot -Parent
    $script:sources = @(Get-ChildItem -Path $projectRoot -Recurse -File -Include '*.ps1', '*.psm1', '*.psd1' |
        Where-Object { $_.FullName -notmatch '[\\/](?:\.git|TestResults[^\\/]*|bin|obj)[\\/]' })
}

Describe 'QA-01 executable quality contract' {
    It 'parses every shipped PowerShell source and has no analyzer errors' {
        $parseErrors = @()
        foreach ($source in $script:sources) {
            $tokens = $null
            $errors = $null
            [System.Management.Automation.Language.Parser]::ParseFile(
                $source.FullName,
                [ref]$tokens,
                [ref]$errors
            ) | Out-Null
            $parseErrors += @($errors)
        }

        $analyzerErrors = @($script:sources | ForEach-Object {
            Invoke-ScriptAnalyzer -Path $_.FullName -Severity Error
        })

        $script:sources.Count | Should -BeGreaterThan 0
        $parseErrors.Count | Should -Be 0
        $analyzerErrors.Count | Should -Be 0
    }
}
