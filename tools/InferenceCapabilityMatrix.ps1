#requires -Version 5.1
[CmdletBinding()]
param()

Set-StrictMode -Version Latest

$script:InferenceCapabilityStates = @(
    'NATIVE','ADAPTED','DZ23_EQUIVALENT','PARTIAL','UNSUPPORTED','NOT_TESTED',
    'BLOCKED_BY_EXTERNAL_DEPENDENCY'
)
$script:InferenceCapabilityCauses = @(
    'technical-incompatibility','app-limitation','provider-limitation','model-quality',
    'infrastructure','missing-credential','missing-authorization','not-investigated'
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
        [Nullable[double]]$ParityPercent,
        [ValidateSet('technical-incompatibility','app-limitation','provider-limitation','model-quality','infrastructure','missing-credential','missing-authorization','not-investigated')][string]$Cause = '',
        [ValidateRange(0,2147483647)][int]$Runs = 0,
        [ValidateRange(0,2147483647)][int]$Successes = 0,
        [ValidateRange(0,2147483647)][int]$HumanInterventions = 0,
        [string]$BaselineRef = '',
        [string]$EvidenceSha256 = '',
        [ValidateSet('A','M','X','')][string]$RequirementType = ''
    )
    if ($Classification -ne 'NOT_TESTED' -and $Classification -ne 'BLOCKED_BY_EXTERNAL_DEPENDENCY' -and [string]::IsNullOrWhiteSpace($Evidence)) {
        throw 'A promoted capability requires reproducible evidence.'
    }
    $hasParity = $null -ne $ParityPercent
    if (($Classification -eq 'NOT_TESTED' -or $Classification -eq 'BLOCKED_BY_EXTERNAL_DEPENDENCY') -and $hasParity) {
        throw 'Untested or externally blocked capabilities cannot have a parity percentage.'
    }
    if ($hasParity -and ([double]$ParityPercent -lt 0 -or [double]$ParityPercent -gt 100)) { throw 'ParityPercent must be between 0 and 100.' }
    if ($Successes -gt $Runs) { throw 'Successes cannot exceed Runs.' }
    if ($Runs -gt 0 -and [string]::IsNullOrWhiteSpace($BaselineRef)) { throw 'Measured runs require a baseline reference.' }
    if ($EvidenceSha256 -and $EvidenceSha256 -notmatch '^[0-9a-fA-F]{64}$') { throw 'EvidenceSha256 must be a SHA-256 hex string.' }
    $entry = [pscustomobject]@{
        provider=$Provider; model=$Model; modelVersion=$ModelVersion; claudeVersion=$ClaudeVersion
        environment=$Environment; feature=$Feature; classification=$Classification
        limitation=$Limitation; evidence=$Evidence; result=$Result
        parityPercent=if ($hasParity) { [double]$ParityPercent } else { $null }
        cause=$Cause; runs=$Runs; successes=$Successes; humanInterventions=$HumanInterventions
        baselineRef=$BaselineRef; evidenceSha256=$EvidenceSha256; requirementType=$RequirementType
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

