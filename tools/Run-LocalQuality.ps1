#requires -Version 5.1
[CmdletBinding()]
param(
    [string]$OutputDirectory = 'TestResults'
)

$ErrorActionPreference = 'Stop'
$project = Split-Path $PSScriptRoot -Parent
Set-Location -LiteralPath $project

Import-Module Pester -RequiredVersion 6.3.0 -Force -ErrorAction Stop
Import-Module PSScriptAnalyzer -RequiredVersion 1.25.0 -Force -ErrorAction Stop

$outputRoot = Join-Path $project $OutputDirectory
$null = New-Item -ItemType Directory -Path $outputRoot -Force
$shell = if ($PSVersionTable.PSEdition -eq 'Core') { 'pwsh-' + $PSVersionTable.PSVersion } else { 'powershell-5.1' }

$sourceFiles = @(Get-ChildItem -Path $project -Recurse -File -Include *.ps1,*.psm1,*.psd1 |
    Where-Object { $_.FullName -notmatch '[\\/](\.git|TestResults|bin|obj)[\\/]' })

$parseErrors = @()
foreach ($file in $sourceFiles) {
    $tokens = $null
    $errors = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile($file.FullName, [ref]$tokens, [ref]$errors)
    foreach ($errorItem in $errors) {
        $parseErrors += [pscustomobject]@{
            File = $file.FullName
            Line = $errorItem.Extent.StartLineNumber
            Message = $errorItem.Message
        }
    }
}
$parserPath = Join-Path $outputRoot ("parser-{0}.json" -f $shell)
$parseErrors | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $parserPath -Encoding UTF8
if ($parseErrors.Count -gt 0) {
    $parseErrors | Format-Table -AutoSize
    throw "Parser failed: $($parseErrors.Count) syntax errors."
}

$config = New-PesterConfiguration
$config.Run.Path = Join-Path $project 'tests'
$config.Output.Verbosity = 'Detailed'
$config.TestResult.Enabled = $true
$config.TestResult.OutputFormat = 'NUnitXml'
$config.TestResult.OutputPath = Join-Path $outputRoot ("pester-{0}.xml" -f $shell)
$config.Run.PassThru = $true
$result = Invoke-Pester -Configuration $config
if ($null -eq $result) { throw 'Pester did not return a result object; refusing to report a pass.' }
$passedCount = [int]$result.PassedCount
$failedCount = [int]$result.FailedCount
$skippedCount = [int]$result.SkippedCount
if ($failedCount -gt 0 -or $skippedCount -gt 0) {
    throw "Pester failed or skipped tests. Passed=$passedCount; Failed=$failedCount; Skipped=$skippedCount"
}

$issues = @()
foreach ($sourceFile in $sourceFiles) {
    $issues += @(Invoke-ScriptAnalyzer -Path $sourceFile.FullName -Severity Error,Warning)
}
$analyzerPath = Join-Path $outputRoot ("psscriptanalyzer-{0}.json" -f $shell)
$issues | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $analyzerPath -Encoding UTF8
$analyzerErrors = @($issues | Where-Object { $_.Severity -eq 'Error' })
$analyzerWarnings = @($issues | Where-Object { $_.Severity -eq 'Warning' })
if ($analyzerWarnings.Count -gt 0) {
    $analyzerWarnings | Format-Table RuleName,Severity,ScriptName,Line,Message -AutoSize
}
if ($analyzerErrors.Count -gt 0) {
    $analyzerErrors | Format-Table RuleName,Severity,ScriptName,Line,Message -AutoSize
    throw "PSScriptAnalyzer errors: $($analyzerErrors.Count)"
}

[pscustomobject]@{
    Shell = $shell
    PowerShell = $PSVersionTable.PSVersion.ToString()
    Pester = (Get-Module Pester).Version.ToString()
    PSScriptAnalyzer = (Get-Module PSScriptAnalyzer).Version.ToString()
    ParsedFiles = $sourceFiles.Count
    ParserErrors = $parseErrors.Count
    PesterPassed = $passedCount
    PesterFailed = $failedCount
    PesterSkipped = $skippedCount
    AnalyzerErrors = $analyzerErrors.Count
    AnalyzerWarnings = $analyzerWarnings.Count
    Artifacts = @($parserPath, $config.TestResult.OutputPath, $analyzerPath)
} | Format-List
