[CmdletBinding()]
param(
    [string]$PlanPath = (Join-Path $PSScriptRoot '..\planning\PLANO_MASTER_CLAUDE_ACCOUNT_MANAGER_DZ23_V4.2.md'),
    [string]$OutputPath = (Join-Path $PSScriptRoot '..\planning\REQUIREMENTS-V4.json'),
    [string]$ExistingPath = (Join-Path $PSScriptRoot '..\planning\REQUIREMENTS-V4.json')
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Get-Cell([string]$Value) { return ($Value.Trim() -replace '\s+', ' ') }

function Get-Gate([string]$Id, [string]$Area, [int]$Number) {
    switch ($Area) {
        'PRE' {
            if ($Number -in @(1,4,5,6,8,9)) { return 'V4-G0' }
            return 'V4-G2'
        }
        'VIA' { if ($Number -eq 6) { return 'V4-G4' }; return 'V4-G1' }
        'GW'  { return 'V4-G3' }
        'PRF' { return 'V4-G4' }
        'RES' { return 'V4-G5' }
        'TOOL' { return 'V4-G5' }
        'AGT' { return 'V4-G6' }
        'PAR' {
            if ($Number -in @(1,2,3,4,5,13)) { return 'V4-G0' }
            if ($Number -eq 7) { return 'V4-G8' }
            return 'V4-G7'
        }
        'SEG' {
            if ($Number -eq 7) { return 'V4-G0' }
            if ($Number -eq 3) { return 'V4-G4' }
            if ($Number -in @(2,6)) { return 'V4-G5' }
            return 'V4-G7'
        }
        'DOC' { if ($Number -eq 1) { return 'V4-G7' }; return 'V4-G9' }
        'GH' { return 'V4-G7' }
        default { throw "Área V4 não reconhecida para ${Id}: $Area" }
    }
}

if (-not (Test-Path -LiteralPath $PlanPath -PathType Leaf)) { throw "Plano V4.2 não encontrado: $PlanPath" }
$existingStates = @{}
if (Test-Path -LiteralPath $ExistingPath -PathType Leaf) {
    $existingJson = Get-Content -LiteralPath $ExistingPath -Raw -Encoding UTF8
    $existing = @(($existingJson | ConvertFrom-Json))
    foreach ($item in @($existing)) {
        if ($item.PSObject.Properties.Name -contains 'id') { $existingStates[[string]$item.id] = [string]$item.status }
    }
}

$requirements = New-Object System.Collections.Generic.List[object]
$area = $null
foreach ($line in [IO.File]::ReadAllLines((Resolve-Path -LiteralPath $PlanPath).Path)) {
    if ($line -match '^###\s+9\.\d+\s+(?<area>[A-Z]{2,4})\b') { $area = $Matches['area']; continue }
    if ($line -notmatch '^\|') { continue }
    $cells = @($line.Trim().Trim('|').Split('|') | ForEach-Object { Get-Cell $_ })
    if ($cells.Count -ne 5 -or $cells[0] -notmatch '^V4-[A-Z]+-\d{2}$') { continue }
    if ([string]::IsNullOrWhiteSpace($area)) { throw "Requisito sem seção de área: $($cells[0])" }
    $number = [int]($cells[0] -replace '^V4-[A-Z]+-', '')
    $status = if ($existingStates.ContainsKey($cells[0])) { $existingStates[$cells[0]] } else { 'NOT_STARTED' }
    $requirements.Add([ordered]@{
        id = $cells[0]
        description = $cells[1]
        acceptanceTest = $cells[2]
        level = $cells[3]
        type = $cells[4]
        area = $area
        gate = Get-Gate $cells[0] $area $number
        status = $status
    })
}

if ($requirements.Count -ne 123) { throw "Quantidade inesperada de requisitos V4.2: $($requirements.Count). Esperado: 123." }
$duplicates = @($requirements | ForEach-Object id | Group-Object | Where-Object Count -gt 1)
if ($duplicates.Count -gt 0) { throw ('IDs V4.2 duplicados: ' + (($duplicates | ForEach-Object Name) -join ', ')) }
$validStatuses = @('NOT_STARTED','IN_PROGRESS','IMPLEMENTED_UNVERIFIED','VERIFIED','FAILED','BLOCKED_EXTERNAL','NOT_APPLICABLE')
foreach ($item in $requirements) { if ($item.status -notin $validStatuses) { throw "Estado inválido em $($item.id): $($item.status)" } }

$full = [IO.Path]::GetFullPath($OutputPath)
$temp = "$full.$([guid]::NewGuid().ToString('N')).tmp"
try {
    $json = ConvertTo-Json -InputObject ([object[]]$requirements.ToArray()) -Depth 8
    [IO.File]::WriteAllText($temp, $json + [Environment]::NewLine, (New-Object Text.UTF8Encoding($false)))
    Move-Item -LiteralPath $temp -Destination $full -Force
} finally { if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Force -ErrorAction SilentlyContinue } }
Write-Output ("Generated {0} V4.2 requirements: {1}" -f $requirements.Count, $full)
