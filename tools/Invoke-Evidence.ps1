#requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidatePattern('^(?:[A-Z]{2,8}|G[0-7])-[0-9]{2}$')][string]$ReqId,
    [Parameter(Mandatory)][string]$Command,
    [string]$ResultPath,
    [ValidateSet('self','independent')][string]$Reviewer = 'self',
    [ValidateRange(0,2147483647)][int]$TestCount = 0,
    [ValidateRange(0,2147483647)][int]$Failed = 0,
    [ValidateRange(0,2147483647)][int]$Skipped = 0,
    [switch]$Manual,
    [switch]$OwnerConfirmed,
    [string]$ManualRoteiroPath
)

$ErrorActionPreference = 'Stop'
$project = Split-Path $PSScriptRoot -Parent
$evidenceDir = Join-Path $project '.dz23'
$null = New-Item -ItemType Directory -Path $evidenceDir -Force
$jsonl = Join-Path $evidenceDir 'evidence.jsonl'
if ($Manual) {
    if ([string]::IsNullOrWhiteSpace($ManualRoteiroPath)) {
        throw 'Evidência manual exige -ManualRoteiroPath apontando para o roteiro preenchido pelo proprietário.'
    }
    if (-not $OwnerConfirmed) {
        throw 'Evidência manual exige -OwnerConfirmed após o proprietário preencher e conferir o roteiro.'
    }
    if (-not (Test-Path -LiteralPath $ManualRoteiroPath -PathType Leaf)) {
        throw "Roteiro manual não existe: $ManualRoteiroPath"
    }
}
if (-not $ResultPath) { $ResultPath = Join-Path $evidenceDir ("evidence-{0}-{1}.txt" -f $ReqId, [guid]::NewGuid().ToString('N')) }
$resultFull = [IO.Path]::GetFullPath($ResultPath)
$resultParent = Split-Path $resultFull -Parent
$null = New-Item -ItemType Directory -Path $resultParent -Force

function Redact([string]$text) {
    if ($null -eq $text) { return '' }
    return ($text -replace '(?im)(api[_-]?key|access[_-]?token|password|private[_-]?key|client[_-]?secret|webhook[_-]?secret)\s*[:=]\s*[^\r\n\s]+', '$1=[REDACTED]')
}

$started = [DateTime]::UtcNow
$exitCode = 0
$output = ''
if ($Manual) {
    $output = Get-Content -LiteralPath $ManualRoteiroPath -Raw -Encoding UTF8
} else {
    $previousErrorActionPreference = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue'
        $output = & powershell.exe -NoProfile -ExecutionPolicy Bypass -Command $Command 2>&1 | Out-String
        $exitCode = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $previousErrorActionPreference
    }
}
[IO.File]::WriteAllText($resultFull, (Redact $output), (New-Object Text.UTF8Encoding($false)))
$resultHash = (Get-FileHash -LiteralPath $resultFull -Algorithm SHA256).Hash
$commit = (git -C $project rev-parse HEAD 2>$null | Out-String).Trim()
if (-not $commit) { $commit = $null }
$tree = (git -C $project status --porcelain 2>$null | Out-String).Trim()
$treeClean = [string]::IsNullOrWhiteSpace($tree)
$os = Get-CimInstance Win32_OperatingSystem
$legacyClaude = Test-Path -LiteralPath (Join-Path $env:LOCALAPPDATA 'AnthropicClaude\claude.exe')
$claudeProcesses = @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { $_.Name -ieq 'claude.exe' }).Count
$claudeState = if ($legacyClaude -and $claudeProcesses -gt 0) { 'legacy-installed-and-running' } elseif ($legacyClaude) { 'legacy-installed-not-running' } else { 'not-detected' }
$record = [ordered]@{
    req_id=$ReqId; commit=$commit; tree_clean=$treeClean; command=$Command
    environment=[ordered]@{ windows=$os.Caption; build=$os.BuildNumber; powershell=$PSVersionTable.PSVersion.ToString(); claude=$claudeState; claude_process_count=$claudeProcesses }
    utc=$started.ToString('o'); exit_code=$exitCode; test_count=$TestCount; failed=$Failed; skipped=$Skipped
    result_path=$resultFull; result_sha256=$resultHash; reviewer=$Reviewer
    manual=[bool]$Manual; owner_confirmed=[bool]($Manual -and $OwnerConfirmed)
}
$line = $record | ConvertTo-Json -Compress -Depth 6
Add-Content -LiteralPath $jsonl -Value $line -Encoding UTF8
Write-Output $line
if ($exitCode -ne 0) { exit $exitCode }

