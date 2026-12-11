#requires -Version 5.1
[CmdletBinding()]
param(
    [ValidateSet('hold', 'try', 'profile-hold', 'profile-try')]
    [string]$Action,
    [Parameter(Mandatory = $true)]
    [string]$MainScriptPath,
    [Parameter(Mandatory = $true)]
    [string]$DataRoot,
    [Parameter(Mandatory = $true)]
    [string]$LockPath,
    [Parameter(Mandatory = $true)]
    [string]$SignalPath,
    [string]$ProfilePath,
    [int]$HoldMilliseconds = 3000
)

$ErrorActionPreference = 'Stop'

function Write-ProbeSignal([string]$Value) {
    $parent = Split-Path -Parent $SignalPath
    if (-not (Test-Path -LiteralPath $parent -PathType Container)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }
    [IO.File]::WriteAllText($SignalPath, $Value, [Text.Encoding]::UTF8)
}

function Get-FunctionDefinition([System.Management.Automation.Language.Ast]$Ast, [string]$Name) {
    $node = $Ast.FindAll({
        param($candidate)
        $candidate -is [System.Management.Automation.Language.FunctionDefinitionAst] -and
            $candidate.Name -eq $Name
    }, $true) | Select-Object -First 1
    if (-not $node) { throw "Function not found in main script: $Name" }
    return $node
}

$tempRoot = [IO.Path]::GetFullPath($env:TEMP).TrimEnd([char]'\') + '\'
$candidateRoot = [IO.Path]::GetFullPath($DataRoot).TrimEnd([char]'\') + '\'
if (-not $candidateRoot.StartsWith($tempRoot, [StringComparison]::OrdinalIgnoreCase)) {
    throw 'Lock probe DataRoot must be inside the current user TEMP directory.'
}

$tokens = $null
$parseErrors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile(
    [IO.Path]::GetFullPath($MainScriptPath),
    [ref]$tokens,
    [ref]$parseErrors
)
if ($parseErrors.Count -gt 0) { throw "Main script parse failed: $($parseErrors.Count)" }

# Load the production lock implementation without dot-sourcing the application's
# entry point. The probe never invokes Claude, shortcuts, tasks, or user profiles.
foreach ($functionName in @(
    'Get-NormalizedPath',
    'Test-PathChainHasReparsePoint',
    'Enter-ExclusiveFileLock',
    'Enter-ProfileOperationLock'
)) {
    . ([scriptblock]::Create((Get-FunctionDefinition $ast $functionName).Extent.Text))
}

function T([string]$textPt, [string]$textEn) { return $textEn }
$Base = [IO.Path]::GetFullPath($DataRoot)
$stream = $null
$acquired = $false

try {
    $stream = if ($Action -like 'profile-*') {
        if ([string]::IsNullOrWhiteSpace($ProfilePath)) { throw 'ProfilePath is required for a profile probe.' }
        Enter-ProfileOperationLock $ProfilePath
    } else {
        Enter-ExclusiveFileLock $LockPath 'NUC-05 probe'
    }
    $acquired = $true

    if ($Action -in @('hold', 'profile-hold')) {
        Write-ProbeSignal 'acquired'
        Start-Sleep -Milliseconds ([Math]::Max(1, $HoldMilliseconds))
        exit 0
    }

    Write-ProbeSignal 'acquired'
    exit 0
} catch {
    if ($Action -in @('try', 'profile-try')) {
        Write-ProbeSignal 'busy'
        [Console]::Error.WriteLine($_.Exception.Message)
        exit 2
    }
    [Console]::Error.WriteLine($_.Exception.ToString())
    exit 1
} finally {
    if ($stream) {
        $stream.Dispose()
        if ($acquired -and $Action -in @('hold', 'profile-hold')) {
            Write-ProbeSignal 'released'
        }
    }
}

