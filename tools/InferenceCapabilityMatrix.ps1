#requires -Version 5.1
[CmdletBinding()]
param()

Set-StrictMode -Version Latest

$script:InferenceCapabilityStates = @(
    'NATIVE','ADAPTED','DZ23_EQUIVALENT','PARTIAL','UNSUPPORTED','NOT_TESTED',
    'BLOCKED_BY_EXTERNAL_DEPENDENCY'
)

function New-InferenceCapabilityMatrix {
    return [pscustomobject]@{
        schema = 'dz23-inference-capability/v1'
        generatedAtUtc = [DateTime]::UtcNow.ToString('o')
        entries = @()
    }
}

function Add-InferenceCapability {
    param(
        [Parameter(Mandatory)][object]$Matrix,
        [Parameter(Mandatory)][string]$Provider,
        [Parameter(Mandatory)][string]$Model,
        [Parameter(Mandatory)][string]$ModelVersion,
        [Parameter(Mandatory)][string]$ClaudeVersion,
        [Parameter(Mandatory)][string]$Environment,
        [Parameter(Mandatory)][string]$Feature,
        [Parameter(Mandatory)][ValidateSet('NATIVE','ADAPTED','DZ23_EQUIVALENT','PARTIAL','UNSUPPORTED','NOT_TESTED','BLOCKED_BY_EXTERNAL_DEPENDENCY')][string]$Classification,
        [string]$Evidence = '',
        [string]$Limitation = '',
        [string]$Result = '',
        [Nullable[double]]$ParityPercent
    )
    if ($Classification -ne 'NOT_TESTED' -and $Classification -ne 'BLOCKED_BY_EXTERNAL_DEPENDENCY' -and [string]::IsNullOrWhiteSpace($Evidence)) {
        throw 'A promoted capability requires reproducible evidence.'
    }
    $hasParity = $null -ne $ParityPercent
    if (($Classification -eq 'NOT_TESTED' -or $Classification -eq 'BLOCKED_BY_EXTERNAL_DEPENDENCY') -and $hasParity) {
        throw 'Untested or externally blocked capabilities cannot have a parity percentage.'
    }
    if ($hasParity -and ([double]$ParityPercent -lt 0 -or [double]$ParityPercent -gt 100)) { throw 'ParityPercent must be between 0 and 100.' }
    $entry = [pscustomobject]@{
        provider=$Provider; model=$Model; modelVersion=$ModelVersion; claudeVersion=$ClaudeVersion
        environment=$Environment; feature=$Feature; classification=$Classification
        limitation=$Limitation; evidence=$Evidence; result=$Result
        parityPercent=if ($hasParity) { [double]$ParityPercent } else { $null }
        testedAtUtc=if ($Classification -eq 'NOT_TESTED') { $null } else { [DateTime]::UtcNow.ToString('o') }
    }
    $Matrix.entries = @($Matrix.entries) + $entry
    return $entry
}

function Test-InferenceCapabilityMatrix {
    param([Parameter(Mandatory)][object]$Matrix)
    $errors = New-Object System.Collections.Generic.List[string]
    if ($Matrix.schema -ne 'dz23-inference-capability/v1') { [void]$errors.Add('schema') }
    foreach ($entry in @($Matrix.entries)) {
        if ($script:InferenceCapabilityStates -notcontains [string]$entry.classification) { [void]$errors.Add("classification:$($entry.feature)") }
        if ([string]$entry.classification -ne 'NOT_TESTED' -and [string]$entry.classification -ne 'BLOCKED_BY_EXTERNAL_DEPENDENCY' -and [string]::IsNullOrWhiteSpace([string]$entry.evidence)) { [void]$errors.Add("evidence:$($entry.feature)") }
    }
    return [pscustomobject]@{ valid=($errors.Count -eq 0); errors=@($errors); entryCount=@($Matrix.entries).Count }
}

