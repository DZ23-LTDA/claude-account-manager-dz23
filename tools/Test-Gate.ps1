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
        return (Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json)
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
    foreach ($line in (Get-Content -LiteralPath $Path)) {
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

function Test-GitTreeClean([string]$Repository) {
    & git -C $Repository rev-parse --is-inside-work-tree 2>$null | Out-Null
    if ($LASTEXITCODE -ne 0) { return $false }
    $head = & git -C $Repository rev-parse --verify HEAD 2>$null
    if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace(($head -join ''))) { return $false }
    $status = @(& git -C $Repository status --porcelain --untracked-files=all 2>$null)
    return ($LASTEXITCODE -eq 0 -and $status.Count -eq 0)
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
        if ([string]$ids[$id].status -cne 'VERIFIED') {
            Fail-Gate "Requisito $id não está VERIFIED (status atual: $($ids[$id].status))."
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
        if (-not ($record.PSObject.Properties.Name -contains 'failed')) { Fail-Gate "Evidência de $id não informa failed=0." }
        if (-not ($record.PSObject.Properties.Name -contains 'skipped')) { Fail-Gate "Evidência de $id não informa skipped=0." }
        if ([int]$record.failed -ne 0) { Fail-Gate "Evidência de $id tem failed diferente de zero." }
        if ([int]$record.skipped -ne 0) { Fail-Gate "Evidência de $id tem skipped diferente de zero." }
        if ([string]::IsNullOrWhiteSpace([string]$record.result_path)) { Fail-Gate "Evidência de $id não informa result_path." }
        $result = Resolve-ResultPath ([string]$record.result_path) $evidenceDirectory $Repository
        if (-not (Test-Path -LiteralPath $result -PathType Leaf)) { Fail-Gate "result_path de $id não existe: $result" }
        $expected = [string]$record.result_sha256
        if ([string]::IsNullOrWhiteSpace($expected)) { $expected = [string]$record.sha256 }
        if ([string]::IsNullOrWhiteSpace($expected)) { $expected = [string]$record.hash }
        if ([string]::IsNullOrWhiteSpace($expected)) { Fail-Gate "Evidência de $id não informa sha256/hash." }
        if ($expected.ToUpperInvariant() -ne (Get-HashText $result)) { Fail-Gate "Hash de result_path não confere para $id." }
        if ([string]::IsNullOrWhiteSpace([string]$record.commit)) { Fail-Gate "Evidência de $id não informa commit." }
        if (-not (Test-GitCommit $Repository ([string]$record.commit))) { Fail-Gate "Commit da evidência de $id não existe no repositório." }
        if ($record.tree_clean -ne $true) { Fail-Gate "Evidência de $id não comprova tree_clean=true." }
    }
    if (-not (Test-GitTreeClean $Repository)) { Fail-Gate 'A árvore Git atual não está limpa ou não há commit.' }
    return $true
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
        Write-Utf8 $req '[{"id":"SYNTHETIC-1","status":"VERIFIED"}]'
        & git init $root 2>$null | Out-Null
        & git -C $root config user.name 'DZ23 Gate Synthetic'
        & git -C $root config user.email 'gate-synthetic@localhost'
        & git -C $root add REQUIREMENTS.json result.txt
        & git -C $root commit -m 'synthetic gate result' 2>$null | Out-Null
        $commit = (& git -C $root rev-parse HEAD).Trim()
        $hash = Get-HashText $result
        Write-Utf8 $ev ('{"req_id":"SYNTHETIC-1","failed":0,"skipped":0,"result_path":"result.txt","result_sha256":"' + $hash + '","commit":"' + $commit + '","tree_clean":true}' + [Environment]::NewLine)
        & git -C $root add evidence.jsonl
        & git -C $root commit -m 'synthetic gate evidence' 2>$null | Out-Null
        Invoke-Gate $req $ev $root @('SYNTHETIC-1') | Out-Null
        $positive = $true
        Write-Utf8 $req '[{"id":"SYNTHETIC-1","status":"NOT_STARTED"}]'
        try { Invoke-Gate $req $ev $root @('SYNTHETIC-1') | Out-Null; $negativeRejected = $false } catch { $negativeRejected = $true }
        if (-not $negativeRejected) { Fail-Gate 'Validação sintética negativa não foi rejeitada.' }
        Write-Output 'SYNTHETIC_PASS: aprovacao e rejeicao verificadas; nenhum requisito do projeto foi promovido.'
    } finally {
        if (Test-Path -LiteralPath $root) { Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue }
    }
}

try {
    if ($Synthetic) { Invoke-SyntheticValidation; exit 0 }
    Invoke-Gate $RequirementsPath $EvidencePath $RepoPath $RequirementId | Out-Null
    Write-Output 'GATE_PASS: requisitos pedidos comprovados, hashes conferidos, commit válido e árvore limpa.'
    exit 0
} catch {
    Write-Error $_.Exception.Message
    exit 1
}
