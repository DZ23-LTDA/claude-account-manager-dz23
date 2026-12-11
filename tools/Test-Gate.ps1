[CmdletBinding()]
param(
    [string]$RequirementsPath,
    [string]$EvidencePath,
    [string]$RepoPath,
    [string[]]$RequirementId,
    [switch]$Synthetic
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($RequirementsPath)) { $RequirementsPath = Join-Path $PSScriptRoot '..\planning\REQUIREMENTS.json' }
if ([string]::IsNullOrWhiteSpace($EvidencePath)) { $EvidencePath = Join-Path $PSScriptRoot '..\.dz23\evidence.jsonl' }
if ([string]::IsNullOrWhiteSpace($RepoPath)) { $RepoPath = Join-Path $PSScriptRoot '..' }

function Fail-Gate([string]$Message) {
    throw "GATE_FAILED: $Message"
}

function Get-JsonFile([string]$Path, [string]$Label) {
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        Fail-Gate "$Label não existe: $Path"
    }
    try {
        return (Get-Content -LiteralPath $Path -Raw -Encoding UTF8 | ConvertFrom-Json)
    } catch {
        Fail-Gate "$Label não é JSON válido: $Path ($($_.Exception.Message))"
    }
}

function Get-Requirements([string]$Path) {
    $json = Get-JsonFile $Path 'REQUIREMENTS.json'
    if ($json -is [System.Array]) { return @($json) }
    if ($json.PSObject.Properties.Name -contains 'id') { return @($json) }
    if ($json.PSObject.Properties.Name -contains 'requirements' -and $null -ne $json.requirements) {
        return @($json.requirements)
    }
    Fail-Gate 'REQUIREMENTS.json deve ser um array ou conter a propriedade requirements.'
}

function Get-EvidenceRecords([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        Fail-Gate "evidence.jsonl não existe: $Path"
    }
    $records = @()
    $lineNumber = 0
    foreach ($line in (Get-Content -LiteralPath $Path -Encoding UTF8)) {
        $lineNumber++
        if ([string]::IsNullOrWhiteSpace($line)) { continue }
        try {
            $record = $line | ConvertFrom-Json
        } catch {
            Fail-Gate "evidence.jsonl linha $lineNumber não é JSON válido."
        }
        if ($null -eq $record) { Fail-Gate "evidence.jsonl linha $lineNumber está vazia." }
        $records += $record
    }
    return $records
}

function Get-RecordRequirementId($Record) {
    foreach ($name in @('req_id', 'requirement_id', 'requirementId', 'id')) {
        if ($Record.PSObject.Properties.Name -contains $name) {
            $value = [string]$Record.$name
            if (-not [string]::IsNullOrWhiteSpace($value)) { return $value }
        }
    }
    return $null
}

function Get-HashText([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToUpperInvariant()
}

function Resolve-ResultPath([string]$ResultPath, [string]$EvidenceDirectory, [string]$Repository) {
    if ([IO.Path]::IsPathRooted($ResultPath)) { return [IO.Path]::GetFullPath($ResultPath) }
    $fromEvidence = [IO.Path]::GetFullPath((Join-Path $EvidenceDirectory $ResultPath))
    if (Test-Path -LiteralPath $fromEvidence -PathType Leaf) { return $fromEvidence }
    return [IO.Path]::GetFullPath((Join-Path $Repository $ResultPath))
}

function Test-GitCommit([string]$Repository, [string]$Commit) {
    if ([string]::IsNullOrWhiteSpace($Commit)) { return $false }
    & git -C $Repository cat-file -e "$Commit^{commit}" 2>$null
    return ($LASTEXITCODE -eq 0)
}

function Test-GitCommitReachable([string]$Repository, [string]$Commit) {
    if (-not (Test-GitCommit $Repository $Commit)) { return $false }
    & git -C $Repository merge-base --is-ancestor $Commit HEAD 2>$null
    return ($LASTEXITCODE -eq 0)
}

function Test-GitTreeClean([string]$Repository) {
    & git -C $Repository rev-parse --is-inside-work-tree 2>$null | Out-Null
    if ($LASTEXITCODE -ne 0) { return $false }
    $head = & git -C $Repository rev-parse --verify HEAD 2>$null
    if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace(($head -join ''))) { return $false }
    $status = @(& git -C $Repository status --porcelain --untracked-files=all 2>$null)
    return ($LASTEXITCODE -eq 0 -and $status.Count -eq 0)
}

function Test-PathWithin([string]$Path, [string]$Root) {
    $candidate = [IO.Path]::GetFullPath($Path).TrimEnd([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)
    $base = [IO.Path]::GetFullPath($Root).TrimEnd([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)
    if ([string]::Equals($candidate, $base, [StringComparison]::OrdinalIgnoreCase)) { return $true }
    $prefix = $base + [IO.Path]::DirectorySeparatorChar
    return $candidate.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)
}

function Require-Property($Object, [string]$Name, [string]$RequirementId) {
    if ($null -eq $Object -or $Object.PSObject.Properties.Name -notcontains $Name) {
        Fail-Gate "Evidência de $RequirementId não informa o campo obrigatório '$Name'."
    }
    return $Object.$Name
}

function ConvertTo-NonNegativeInt($Value, [string]$Field, [string]$RequirementId) {
    $parsed = 0
    if (-not [int]::TryParse([string]$Value, [ref]$parsed) -or $parsed -lt 0) {
        Fail-Gate "Evidência de $RequirementId contém $Field inválido."
    }
    return $parsed
}

function Test-EvidenceSchema($Record, $Requirement, [string]$RequirementId, [string]$EvidenceDirectory, [string]$Repository) {
    $recordId = Get-RecordRequirementId $Record
    if ($recordId -ne $RequirementId) { Fail-Gate "Evidência de $RequirementId tem req_id incompatível." }

    $command = [string](Require-Property $Record 'command' $RequirementId)
    if ([string]::IsNullOrWhiteSpace($command)) { Fail-Gate "Evidência de $RequirementId tem command vazio." }

    $environment = Require-Property $Record 'environment' $RequirementId
    foreach ($field in @('windows','build','powershell','claude')) {
        $value = Require-Property $environment $field $RequirementId
        if ([string]::IsNullOrWhiteSpace([string]$value)) {
            Fail-Gate "Evidência de $RequirementId tem environment.$field vazio."
        }
    }

    $utc = [string](Require-Property $Record 'utc' $RequirementId)
    try { [DateTime]::Parse($utc, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::RoundtripKind) | Out-Null }
    catch { Fail-Gate "Evidência de $RequirementId tem utc inválido." }

    $exitCode = ConvertTo-NonNegativeInt (Require-Property $Record 'exit_code' $RequirementId) 'exit_code' $RequirementId
    if ($exitCode -ne 0) { Fail-Gate "Evidência de $RequirementId tem exit_code diferente de zero." }
    [void](ConvertTo-NonNegativeInt (Require-Property $Record 'test_count' $RequirementId) 'test_count' $RequirementId)
    [void](ConvertTo-NonNegativeInt (Require-Property $Record 'failed' $RequirementId) 'failed' $RequirementId)
    $skipped = ConvertTo-NonNegativeInt (Require-Property $Record 'skipped' $RequirementId) 'skipped' $RequirementId
    if ($skipped -ne 0) {
        Fail-Gate "Evidência de $RequirementId contém testes skipped; o gate exige skipped=0."
    }

    $reviewer = [string](Require-Property $Record 'reviewer' $RequirementId)
    if ($reviewer -notin @('self','independent')) {
        Fail-Gate "Evidência de $RequirementId tem reviewer inválido."
    }
    if ($RequirementId -eq 'QA-08' -and $reviewer -ne 'independent') {
        Fail-Gate 'QA-08 exige reviewer=independent.'
    }

    $resultPathValue = [string](Require-Property $Record 'result_path' $RequirementId)
    if ([string]::IsNullOrWhiteSpace($resultPathValue)) { Fail-Gate "Evidência de $RequirementId não informa result_path." }
    $result = Resolve-ResultPath $resultPathValue $EvidenceDirectory $Repository
    if (-not (Test-Path -LiteralPath $result -PathType Leaf)) { Fail-Gate "result_path de $RequirementId não existe: $result" }
    if (-not (Test-PathWithin $result $Repository)) {
        Fail-Gate "result_path de $RequirementId está fora do repositório."
    }

    $expected = [string](Require-Property $Record 'result_sha256' $RequirementId)
    if ($expected -notmatch '^[0-9A-Fa-f]{64}$') {
        Fail-Gate "Evidência de $RequirementId tem result_sha256 inválido."
    }
    if ($expected.ToUpperInvariant() -ne (Get-HashText $result)) { Fail-Gate "Hash de result_path não confere para $RequirementId." }

    $commit = [string](Require-Property $Record 'commit' $RequirementId)
    if (-not (Test-GitCommitReachable $Repository $commit)) {
        Fail-Gate "Commit da evidência de $RequirementId não é o HEAD nem ancestral alcançável."
    }
    if ((Require-Property $Record 'tree_clean' $RequirementId) -ne $true) {
        Fail-Gate "Evidência de $RequirementId não comprova tree_clean=true."
    }

    if ([string]$Requirement.type -eq 'M') {
        $manual = Require-Property $Record 'manual' $RequirementId
        $ownerConfirmed = Require-Property $Record 'owner_confirmed' $RequirementId
        if ($manual -ne $true -or $ownerConfirmed -ne $true) {
            Fail-Gate "Requisito manual $RequirementId exige roteiro registrado com confirmação do proprietário."
        }
    }
}

function Write-RequirementsAtomically([string]$Path, [object[]]$Requirements) {
    $fullPath = [IO.Path]::GetFullPath($Path)
    $temporary = "$fullPath.$([Guid]::NewGuid().ToString('N')).tmp"
    try {
        $json = ConvertTo-Json -InputObject ([object[]]$Requirements) -Depth 10
        $utf8 = New-Object System.Text.UTF8Encoding($false)
        [IO.File]::WriteAllText($temporary, ($json + [Environment]::NewLine), $utf8)
        Move-Item -LiteralPath $temporary -Destination $fullPath -Force
    } finally {
        if (Test-Path -LiteralPath $temporary) { Remove-Item -LiteralPath $temporary -Force -ErrorAction SilentlyContinue }
    }
}

function Invoke-Gate([string]$ReqPath, [string]$EvPath, [string]$Repository, [string[]]$Requested) {
    $requirements = @(Get-Requirements $ReqPath)
    if ($requirements.Count -eq 0) { Fail-Gate 'REQUIREMENTS.json não contém requisitos.' }

    $ids = @{}
    foreach ($requirement in $requirements) {
        $id = [string]$requirement.id
        if ([string]::IsNullOrWhiteSpace($id)) { Fail-Gate 'Há requisito sem id.' }
        if ($ids.ContainsKey($id)) { Fail-Gate "Id de requisito duplicado: $id" }
        $ids[$id] = $requirement
    }

    $wanted = if ($Requested -and $Requested.Count -gt 0) { @($Requested) } else { @($ids.Keys) }
    foreach ($id in $wanted) {
        if (-not $ids.ContainsKey($id)) { Fail-Gate "Requisito solicitado não existe: $id" }
        if ([string]$ids[$id].status -eq 'NOT_APPLICABLE') {
            Fail-Gate "Requisito $id está NOT_APPLICABLE e não pode ser promovido automaticamente."
        }
    }

    $evidence = @(Get-EvidenceRecords $EvPath)
    $evidenceDirectory = Split-Path -Parent ([IO.Path]::GetFullPath($EvPath))
    $seen = @{}
    foreach ($id in $wanted) {
        $matches = @($evidence | Where-Object { (Get-RecordRequirementId $_) -eq $id })
        if ($matches.Count -ne 1) { Fail-Gate "Deve existir exatamente uma evidência para $id; encontradas: $($matches.Count)." }
        $record = $matches[0]
        if ($seen.ContainsKey($id)) { Fail-Gate "Evidência duplicada para $id." }
        $seen[$id] = $true
        Test-EvidenceSchema $record $ids[$id] $id $evidenceDirectory $Repository
    }
    if (-not (Test-GitTreeClean $Repository)) { Fail-Gate 'A árvore Git atual não está limpa ou não há commit.' }

    $promoted = @()
    foreach ($id in $wanted) {
        $currentStatus = [string]$ids[$id].status
        if ($currentStatus -cne 'VERIFIED') {
            $ids[$id].status = 'VERIFIED'
            $promoted += $id
        }
    }
    if ($promoted.Count -gt 0) {
        Write-RequirementsAtomically $ReqPath ([object[]]$requirements)
    }
    return [pscustomobject]@{ Promoted = @($promoted); Requested = @($wanted) }
}

function Write-Utf8([string]$Path, [string]$Content) {
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    [IO.File]::WriteAllText($Path, $Content, $utf8)
}

function Invoke-SyntheticValidation {
    $root = Join-Path ([IO.Path]::GetTempPath()) ('dz23-gate-' + [Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $root -Force | Out-Null
    try {
        $result = Join-Path $root 'result.txt'
        $req = Join-Path $root 'REQUIREMENTS.json'
        $ev = Join-Path $root 'evidence.jsonl'
        Write-Utf8 $result "synthetic-pass`n"
        Write-Utf8 $req '[{"id":"SYNTHETIC-1","status":"NOT_STARTED","type":"A"}]'
        & git init $root 2>$null | Out-Null
        & git -C $root config user.name 'DZ23 Gate Synthetic'
        & git -C $root config user.email 'gate-synthetic@localhost'
        & git -C $root add REQUIREMENTS.json result.txt
        & git -C $root commit -m 'synthetic gate result' 2>$null | Out-Null
        $commit = (& git -C $root rev-parse HEAD).Trim()
        $hash = Get-HashText $result
        $record = [ordered]@{
            req_id='SYNTHETIC-1'; commit=$commit; tree_clean=$true; command='Write-Output synthetic-pass'
            environment=[ordered]@{ windows='synthetic'; build='synthetic'; powershell=$PSVersionTable.PSVersion.ToString(); claude='not-detected' }
            utc=[DateTime]::UtcNow.ToString('o'); exit_code=0; test_count=1; failed=0; skipped=0
            result_path='result.txt'; result_sha256=$hash; reviewer='self'; manual=$false; owner_confirmed=$false
        }
        Write-Utf8 $ev (($record | ConvertTo-Json -Compress -Depth 6) + [Environment]::NewLine)
        & git -C $root add evidence.jsonl
        & git -C $root commit -m 'synthetic gate evidence' 2>$null | Out-Null
        $promotion = Invoke-Gate $req $ev $root @('SYNTHETIC-1')
        $promoted = (Get-Content -LiteralPath $req -Raw | ConvertFrom-Json).status
        if ($promoted -cne 'VERIFIED' -or @($promotion.Promoted).Count -ne 1) { Fail-Gate 'Promoção sintética não foi aplicada.' }
        Write-Output 'SYNTHETIC_PASS: validação e promoção verificadas em fixture isolada.'
    } finally {
        if (Test-Path -LiteralPath $root) { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
    }
}

try {
    if ($Synthetic) { Invoke-SyntheticValidation; exit 0 }
    $result = Invoke-Gate $RequirementsPath $EvidencePath $RepoPath $RequirementId
    $promotedText = if (@($result.Promoted).Count -gt 0) { "; promovidos: $(@($result.Promoted) -join ', ')" } else { '' }
    Write-Output "GATE_PASS: requisitos pedidos comprovados, esquema/hashes/commit válidos e árvore limpa antes da promoção$promotedText."
    exit 0
} catch {
    Write-Error $_.Exception.Message
    exit 1
}

