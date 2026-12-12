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
    foreach ($required in @('Provider','Model','ModelVersion','ClaudeVersion','Environment','Feature')) {
        if ([string]::IsNullOrWhiteSpace([string](Get-Variable -Name $required -ValueOnly))) { throw "$required cannot be empty." }
    }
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
    $keys = @{}
    foreach ($entry in @($Matrix.entries)) {
        foreach ($requiredProperty in @('provider','model','modelVersion','claudeVersion','environment','feature','classification')) {
            if ($entry.PSObject.Properties.Name -notcontains $requiredProperty -or [string]::IsNullOrWhiteSpace([string]$entry.$requiredProperty)) { [void]$errors.Add("required:$requiredProperty") }
        }
        $feature = if ($entry.PSObject.Properties.Name -contains 'feature') { [string]$entry.feature } else { '<missing>' }
        $classification = if ($entry.PSObject.Properties.Name -contains 'classification') { [string]$entry.classification } else { '' }
        $providerKey = if ($entry.PSObject.Properties.Name -contains 'provider') { [string]$entry.provider } else { '<missing>' }
        $modelKey = if ($entry.PSObject.Properties.Name -contains 'model') { [string]$entry.model } else { '<missing>' }
        $modelVersionKey = if ($entry.PSObject.Properties.Name -contains 'modelVersion') { [string]$entry.modelVersion } else { '<missing>' }
        $environmentKey = if ($entry.PSObject.Properties.Name -contains 'environment') { [string]$entry.environment } else { '<missing>' }
        $key = '{0}|{1}|{2}|{3}|{4}' -f $providerKey,$modelKey,$modelVersionKey,$environmentKey,$feature
        if ($keys.ContainsKey($key)) { [void]$errors.Add("duplicate:$key") } else { $keys[$key] = $true }
        if ($script:InferenceCapabilityStates -notcontains $classification) { [void]$errors.Add("classification:$feature") }
        $evidence = if ($entry.PSObject.Properties.Name -contains 'evidence') { [string]$entry.evidence } else { '' }
        if ($classification -ne 'NOT_TESTED' -and $classification -ne 'BLOCKED_BY_EXTERNAL_DEPENDENCY' -and [string]::IsNullOrWhiteSpace($evidence)) { [void]$errors.Add("evidence:$feature") }
        if ($entry.PSObject.Properties.Name -contains 'parityPercent' -and $null -ne $entry.parityPercent) {
            if ($classification -eq 'NOT_TESTED' -or $classification -eq 'BLOCKED_BY_EXTERNAL_DEPENDENCY') { [void]$errors.Add("parity-unverified:$feature") }
            try { $parity = [double]$entry.parityPercent; if ($parity -lt 0 -or $parity -gt 100) { [void]$errors.Add("parity:$feature") } } catch { [void]$errors.Add("parity:$feature") }
        }
        $runs = 0; $successes = 0
        try { if ($entry.PSObject.Properties.Name -contains 'runs') { $runs = [int]$entry.runs }; if ($entry.PSObject.Properties.Name -contains 'successes') { $successes = [int]$entry.successes } } catch { [void]$errors.Add("sample:$feature") }
        if ($runs -lt 0 -or $successes -lt 0 -or $successes -gt $runs) { [void]$errors.Add("sample:$feature") }
        if ($runs -gt 0 -and ($entry.PSObject.Properties.Name -notcontains 'baselineRef' -or [string]::IsNullOrWhiteSpace([string]$entry.baselineRef))) { [void]$errors.Add("baseline:$feature") }
        if ($entry.PSObject.Properties.Name -contains 'parityPercent' -and $null -ne $entry.parityPercent -and $runs -eq 0) { [void]$errors.Add("sample-required:$feature") }
        if ($entry.PSObject.Properties.Name -contains 'evidenceSha256' -and -not [string]::IsNullOrWhiteSpace([string]$entry.evidenceSha256) -and [string]$entry.evidenceSha256 -notmatch '^[0-9a-fA-F]{64}$') { [void]$errors.Add("evidence-hash:$feature") }
        if ($entry.PSObject.Properties.Name -contains 'cause' -and -not [string]::IsNullOrWhiteSpace([string]$entry.cause) -and $script:InferenceCapabilityCauses -notcontains [string]$entry.cause) { [void]$errors.Add("cause:$feature") }
        if ($entry.PSObject.Properties.Name -contains 'requirementType' -and [string]$entry.requirementType -notin @('','A','M','X')) { [void]$errors.Add("requirement-type:$feature") }
    }
    return [pscustomobject]@{ valid=($errors.Count -eq 0); errors=@($errors); entryCount=@($Matrix.entries).Count }
}

