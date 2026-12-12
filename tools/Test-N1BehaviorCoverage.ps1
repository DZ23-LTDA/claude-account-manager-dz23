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
    # A behavior test may exercise an in-process product function instead of a
    # filesystem/process command.  Do not count the Pester assertion or source
    # inspection helpers as behavior; count only a non-framework command that
    # is actually invoked by the It block.
    $inspectionOnly = @(
        'should','get-content','get-childitem','select-string','join-path','split-path',
        'test-path','get-filehash','convertfrom-json','convertto-json','write-output',
        'write-host','foreach-object','where-object','sort-object','measure-object',
        'get-command','get-member','out-string','out-null','set-variable','new-object'
    )
    $customInvocation = @($commands | Where-Object {
        $_ -notin $inspectionOnly -and
        $_ -notmatch '^(describe|context|beforeall|afterall|beforeeach|aftereach|it)$' -and
        $_ -notmatch '^(assert|mock|inmodule|invoke-pester)$' -and
        $_ -notmatch '^(add-type|import-module|remove-module|set-location|push-location|pop-location)$'
    }).Count -gt 0
    $invocations = @($body.FindAll({ param($node)
        $node -is [System.Management.Automation.Language.CommandAst] -and
        $node.InvocationOperator -ne [System.Management.Automation.Language.TokenKind]::Unknown
    }, $true))
    $externalInvocation = ($text -match '(?m)(?:^|\s)[&.]\s*[^\r\n;]*\.ps1\b') -or ($invocations.Count -gt 0)
    $assertion = ($commands -contains 'should') -or ($text -match '(?m)\bthrow\b') -or ($text -match '(?i)Assert-')
    return ($assertion -and ($operation -or $customInvocation -or $externalInvocation))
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
    # Composite test files are allowed only when the filename explicitly lists
    # the requirement number in the same area, e.g. BKP-02-03-08 or
    # INS-01-03.  This maps an existing executable test to each named ID; it
    # does not infer coverage from prose or from a neighboring file.
    $parts = $Id -split '-'
    if ($parts.Count -eq 2 -and $parts[1] -match '^\d+$') {
        $area = [regex]::Escape($parts[0])
        $number = [regex]::Escape($parts[1])
        $compositePattern = "^$area-(?:\d{2}-)*$number(?:-\d{2})*\.Tests\.ps1$"
        $files += @(Get-ChildItem -LiteralPath $Root -Filter '*.Tests.ps1' -File -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match $compositePattern })

        # Some suites use an explicit range/list in the Describe title,
        # e.g. INS-01/02/03.  Expand only that declared list for file
        # association; behavioral coverage is still decided by the AST above.
        $target = [int]$parts[1]
        foreach ($file in @(Get-ChildItem -LiteralPath $Root -Filter '*.Tests.ps1' -File -ErrorAction SilentlyContinue)) {
            $content = Get-Content -LiteralPath $file.FullName -Raw -Encoding UTF8
            $describes = [regex]::Matches($content, "(?im)^\s*Describe\s+(?:\x27|\x22)([^\x27\x22]+)(?:\x27|\x22)")
            foreach ($describe in $describes) {
                $title = $describe.Groups[1].Value
                $matches = [regex]::Matches($title, "$area-([0-9]{2}(?:/[0-9]{2})+)")
                foreach ($match in $matches) {
                    $numbers = @($match.Groups[1].Value -split '/' | ForEach-Object { [int]$_ })
                    if ($numbers -contains $target) { $files += $file; break }
                }
            }
        }
    }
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
