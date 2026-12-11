[CmdletBinding()]
param(
    [string]$PlanPath,
    [string]$OutputPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
if ([string]::IsNullOrWhiteSpace($PlanPath)) {
    $PlanPath = Join-Path $scriptRoot '..\planning\PLANO_MASTER_CLAUDE_ACCOUNT_MANAGER_DZ23_V3.md'
}
if ([string]::IsNullOrWhiteSpace($OutputPath)) {
    $OutputPath = Join-Path $scriptRoot '..\planning\REQUIREMENTS.json'
}

function ConvertFrom-MarkdownCell {
    param([Parameter(Mandatory = $true)][string]$Value)

    return (($Value.Trim() -replace '\s+', ' '))
}

if (-not (Test-Path -LiteralPath $PlanPath -PathType Leaf)) {
    throw "Plano nao encontrado: $PlanPath"
}

$lines = [System.IO.File]::ReadAllLines((Resolve-Path -LiteralPath $PlanPath).Path)
$requirements = New-Object System.Collections.Generic.List[object]
$area = $null

foreach ($line in $lines) {
    if ($line -match '^###\s+6\.\d+\s+(?<area>[A-Z]{2,4})\b') {
        $area = $Matches['area']
        continue
    }

    if ($line -notmatch '^\|') {
        continue
    }

    $cells = @($line.Trim().Trim('|').Split('|') | ForEach-Object { ConvertFrom-MarkdownCell $_ })
    if ($cells.Count -ne 5 -or $cells[0] -notmatch '^[A-Z]{2,4}-\d{2}$') {
        continue
    }

    if ([string]::IsNullOrWhiteSpace($area)) {
        throw "Requisito sem secao de area: $($cells[0])"
    }

    $requirements.Add([ordered]@{
        id             = $cells[0]
        description    = $cells[1]
        acceptanceTest = $cells[2]
        level          = $cells[3]
        type           = $cells[4]
        area           = $area
        status         = 'NOT_STARTED'
    })
}

if ($requirements.Count -ne 104) {
    throw "Quantidade inesperada de requisitos extraídos: $($requirements.Count). Esperado: 104."
}

$duplicateIds = @($requirements | ForEach-Object { $_['id'] } | Group-Object | Where-Object { $_.Count -gt 1 })
if ($duplicateIds.Count -gt 0) {
    $duplicateNames = (@($duplicateIds | ForEach-Object { $_.Name }) -join ', ')
    throw "IDs de requisitos duplicados: $duplicateNames"
}

$outputFullPath = [System.IO.Path]::GetFullPath($OutputPath)
$outputDirectory = Split-Path -Parent $outputFullPath
if (-not (Test-Path -LiteralPath $outputDirectory -PathType Container)) {
    New-Item -ItemType Directory -Path $outputDirectory -Force | Out-Null
}

$json = ConvertTo-Json -InputObject ([object[]]$requirements.ToArray()) -Depth 5
$utf8NoBom = New-Object System.Text.UTF8Encoding -ArgumentList $false
[System.IO.File]::WriteAllText($outputFullPath, ($json + [Environment]::NewLine), $utf8NoBom)

Write-Output ("Generated {0} requirements: {1}" -f $requirements.Count, $outputFullPath)
