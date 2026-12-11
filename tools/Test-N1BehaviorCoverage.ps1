[CmdletBinding()]
param(
    [string]$RequirementsPath = (Join-Path $PSScriptRoot '..\planning\REQUIREMENTS.json'),
    [string]$TestsPath = (Join-Path $PSScriptRoot '..\tests'),
    [switch]$Json
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Get-Requirements([string]$Path) {
    $value = Get-Content -LiteralPath $Path -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($value -is [System.Array]) { return @($value) }
    if ($value.PSObject.Properties.Name -contains 'requirements') { return @($value.requirements) }
    return @($value)
}

function Get-CommandNames($Ast) {
    return @($Ast.FindAll({ param($node) $node -is [System.Management.Automation.Language.CommandAst] }, $true) |
        ForEach-Object { [string]$_.GetCommandName() } |
        Where-Object { -not [string]::IsNullOrWhiteSpace($_) } |
        ForEach-Object { $_.ToLowerInvariant() } | Sort-Object -Unique)
}

function Test-BehavioralIt($ItAst) {
    $scriptBlocks = @($ItAst.FindAll({ param($node) $node -is [System.Management.Automation.Language.ScriptBlockAst] }, $true))
    $body = if ($scriptBlocks.Count -gt 0) { $scriptBlocks[0] } else { $ItAst }
    $commands = Get-CommandNames $body
    $text = $body.Extent.Text

    # A behavior test must execute an operation, not only read source/docs and match text.
    $operation = @($commands | Where-Object {
        $_ -in @('new-item','set-content','add-content','remove-item','copy-item','move-item','rename-item',
            'start-process','get-process','get-ciminstance','invoke-expression','invoke-command','powershell','pwsh',
            'invoke-webrequest','invoke-restmethod','test-path') -or
        $_ -match '^(invoke|backup|restore|start|stop|open|close|remove|add|set|new)-'
    }).Count -gt 0
    $invocations = @($body.FindAll({ param($node)
        $node -is [System.Management.Automation.Language.CommandAst] -and
        $node.InvocationOperator -ne [System.Management.Automation.Language.TokenKind]::Unknown
    }, $true))
    $externalInvocation = ($text -match '(?m)(?:^|\s)[&.]\s*[^\r\n;]*\.ps1\b') -or ($invocations.Count -gt 0)
    $assertion = ($commands -contains 'should') -or ($text -match '(?m)\bthrow\b') -or ($text -match '(?i)Assert-')
    return ($assertion -and ($operation -or $externalInvocation))
}

function Get-TestAssessment([string]$Path) {
    $tokens = $null
    $errors = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($Path, [ref]$tokens, [ref]$errors)
    if (@($errors).Count -gt 0) {
        return [pscustomobject]@{ Path=$Path; Behavioral=$false; Tests=0; BehavioralTests=0; Reason='parse-error' }
    }
    $itAsts = @($ast.FindAll({ param($node)
        $node -is [System.Management.Automation.Language.CommandAst] -and
        [string]::Equals([string]$node.GetCommandName(), 'It', [StringComparison]::OrdinalIgnoreCase)
    }, $true))
    $behavioral = @($itAsts | Where-Object { Test-BehavioralIt $_ })
    $reason = if ($behavioral.Count -gt 0) { 'runtime-operation-and-assertion' } elseif ($itAsts.Count -gt 0) { 'static-only-or-no-runtime-operation' } else { 'no-pester-it' }
    return [pscustomobject]@{
        Path=$Path; Behavioral=($behavioral.Count -gt 0); Tests=$itAsts.Count; BehavioralTests=$behavioral.Count; Reason=$reason
    }
}

function Get-CandidateFiles([string]$Id, [string]$Root) {
    $exact = Join-Path $Root ($Id + '.Tests.ps1')
    $files = @()
    if (Test-Path -LiteralPath $exact -PathType Leaf) { $files += Get-Item -LiteralPath $exact }
    $files += @(Get-ChildItem -LiteralPath $Root -Filter ($Id + '-*.Tests.ps1') -File -ErrorAction SilentlyContinue)
    return @($files | Sort-Object FullName -Unique)
}

$all = @(Get-Requirements $RequirementsPath)
$n1 = @($all | Where-Object { [string]$_.level -match '(^|/)N1($|/|\+)' })
$results = @($n1 | ForEach-Object {
    $id = [string]$_.id
    $files = @(Get-CandidateFiles $id $TestsPath)
    $assessments = @($files | ForEach-Object { Get-TestAssessment $_.FullName })
    $behavioralTestCount = 0
    foreach ($assessment in $assessments) { $behavioralTestCount += [int]$assessment.BehavioralTests }
    [pscustomobject]@{
        id=$id
        status=[string]$_.status
        covered=(@($assessments | Where-Object Behavioral).Count -gt 0)
        files=@($assessments | ForEach-Object { $_.Path })
        behavioral_tests=$behavioralTestCount
        reasons=@($assessments | ForEach-Object { $_.Reason } | Sort-Object -Unique)
    }
})
$missing = @($results | Where-Object { -not $_.covered } | Select-Object -ExpandProperty id)
$report = [pscustomobject]@{
    requirement='QA-02'; n1_count=$results.Count; covered_count=($results.Count - $missing.Count)
    missing_count=$missing.Count; pass=($missing.Count -eq 0); missing_ids=$missing; results=$results
}
if ($Json) {
    $report | ConvertTo-Json -Depth 8
} else {
    "QA-02 N1 behavioral coverage: $($report.covered_count)/$($report.n1_count); missing=$($report.missing_count)"
    if ($missing.Count -gt 0) { "Missing behavioral coverage: $($missing -join ', ')" }
}
if (-not $report.pass) { exit 1 }
exit 0
