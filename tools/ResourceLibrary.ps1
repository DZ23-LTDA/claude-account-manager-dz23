#requires -Version 5.1
[CmdletBinding()]
param()

Set-StrictMode -Version Latest

function Get-ResourceLibraryRoot {
    param([Parameter(Mandatory)][string]$DataRoot)
    return (Join-Path ([IO.Path]::GetFullPath($DataRoot)) 'resource-library')
}

function Get-ResourceLibraryPaths {
    param([Parameter(Mandatory)][string]$DataRoot)
    $root = Get-ResourceLibraryRoot $DataRoot
    return [pscustomobject]@{
        Root = $root
        Catalog = Join-Path $root 'catalog.json'
        Assignments = Join-Path $root 'assignments.json'
        History = Join-Path $root 'history'
        Definitions = Join-Path $root 'definitions'
        Backups = Join-Path $root 'backups'
    }
}

function Initialize-ResourceLibrary {
    param([Parameter(Mandatory)][string]$DataRoot)
    $paths = Get-ResourceLibraryPaths $DataRoot
    foreach ($dir in @($paths.Root,$paths.History,$paths.Definitions,$paths.Backups)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }
    if (-not (Test-Path -LiteralPath $paths.Catalog)) {
        [ordered]@{ schema='dz23-resource-catalog/v1'; resources=@() } |
            ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $paths.Catalog -Encoding UTF8
    }
    if (-not (Test-Path -LiteralPath $paths.Assignments)) {
        [ordered]@{ schema='dz23-resource-assignments/v1'; profiles=@{} } |
            ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $paths.Assignments -Encoding UTF8
    }
    return $paths
}

function ConvertFrom-ResourceJson {
    param([Parameter(Mandatory)][string]$Path)
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { throw "Resource file not found: $Path" }
    return Get-Content -LiteralPath $Path -Raw -Encoding UTF8 | ConvertFrom-Json
}

function Test-ResourceSafePropertyNames {
    param([Parameter(Mandatory)][object]$Value)
    $blocked = '(?i)(token|cookie|password|passwd|secret|credential|refresh.?token|session|oauth|api.?key|private.?key|access.?key)'
    $walk = @($Value)
    while ($walk.Count -gt 0) {
        $item = $walk[0]; $walk = @($walk | Select-Object -Skip 1)
        if ($null -eq $item) { continue }
        if ($item -is [System.Collections.IDictionary]) {
            foreach ($key in $item.Keys) {
                if ([string]$key -match $blocked) { return $false }
                $walk += $item[$key]
            }
        } elseif ($item -is [pscustomobject]) {
            foreach ($p in $item.PSObject.Properties) {
                if ($p.Name -match $blocked) { return $false }
                $walk += $p.Value
            }
        } elseif ($item -is [System.Collections.IEnumerable] -and -not ($item -is [string])) {
            foreach ($child in $item) { $walk += $child }
        }
    }
    return $true
}

function Test-ResourceSafeContent {
    param([Parameter(Mandatory)][AllowEmptyString()][string]$Content)
    $secretValue = '(?i)(?:api[_-]?key|access[_-]?token|refresh[_-]?token|bearer|password|secret)\s*[:=]\s*["'' ]*[A-Za-z0-9_\-.]{8,}'
    if ($Content -match $secretValue) { return $false }
    if ($Content -match '(?i)\b(?:sk-[A-Za-z0-9]{16,}|gh[pousr]_[A-Za-z0-9]{16,}|xox[baprs]-[A-Za-z0-9-]{16,})\b') { return $false }
    return $true
}

function Get-ResourceId {
    param([Parameter(Mandatory)][string]$Name,[Parameter(Mandatory)][string]$Version)
    $safe = (($Name + '-' + $Version) -replace '[^A-Za-z0-9._-]', '-').Trim('-')
    if ([string]::IsNullOrWhiteSpace($safe)) { throw 'Resource name/version produce an empty identifier.' }
    return $safe.ToLowerInvariant()
}

function Get-ResourceCatalog {
    param([Parameter(Mandatory)][string]$DataRoot)
    $paths = Initialize-ResourceLibrary $DataRoot
    return ConvertFrom-ResourceJson $paths.Catalog
}

function Write-ResourceJsonAtomic {
    param([Parameter(Mandatory)][string]$Path,[Parameter(Mandatory)][object]$Value)
    $temporary = $Path + '.tmp-' + [guid]::NewGuid().ToString('N')
    try {
        $Value | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $temporary -Encoding UTF8
        Move-Item -LiteralPath $temporary -Destination $Path -Force
    } finally {
        if (Test-Path -LiteralPath $temporary -PathType Leaf) {
            Remove-Item -LiteralPath $temporary -Force -ErrorAction SilentlyContinue
        }
    }
}

function Enter-ResourceLibraryLock {
    param([Parameter(Mandatory)][object]$Paths)
    $lockPath = Join-Path $Paths.Root 'resource-library.lock'
    try {
        return [IO.File]::Open($lockPath, [IO.FileMode]::OpenOrCreate, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
    } catch {
        throw 'Resource library is busy; retry the operation.'
    }
}

function Save-ResourceCatalog {
    param([Parameter(Mandatory)][string]$DataRoot,[Parameter(Mandatory)][object]$Catalog)
    $paths = Initialize-ResourceLibrary $DataRoot
    Write-ResourceJsonAtomic -Path $paths.Catalog -Value $Catalog
}

function Import-ResourceDefinition {
    param(
        [Parameter(Mandatory)][string]$DataRoot,
        [Parameter(Mandatory)][ValidateSet('Skill','MCP')][string]$Type,
        [Parameter(Mandatory)][string]$SourcePath,
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][string]$Version
    )
    $paths = Initialize-ResourceLibrary $DataRoot
    $lock = Enter-ResourceLibraryLock $paths
    try {
    if (-not (Test-Path -LiteralPath $SourcePath -PathType Leaf)) { throw "Source not found: $SourcePath" }
    $id = Get-ResourceId $Name $Version
    if ($Type -eq 'MCP') {
        $definition = ConvertFrom-ResourceJson $SourcePath
        if (-not (Test-ResourceSafePropertyNames $definition)) { throw 'MCP definition contains a secret-bearing property name; import refused.' }
        $content = $definition | ConvertTo-Json -Depth 12
    } else {
        $content = Get-Content -LiteralPath $SourcePath -Raw -Encoding UTF8
        if ([string]::IsNullOrWhiteSpace($content)) { throw 'Skill definition is empty.' }
    }
    if (-not (Test-ResourceSafeContent $content)) { throw 'Resource definition contains a secret-like value; import refused.' }
    $hash = ([Security.Cryptography.SHA256]::Create()).ComputeHash([Text.Encoding]::UTF8.GetBytes($content))
    $sha = ([BitConverter]::ToString($hash) -replace '-','').ToLowerInvariant()
    $definitionPath = Join-Path $paths.Definitions ($id + $(if ($Type -eq 'MCP') { '.json' } else { '.md' }))
    $catalog = Get-ResourceCatalog $DataRoot
    $existing = @($catalog.resources | Where-Object { $_.id -eq $id })
    if ($existing.Count -gt 0 -and $existing[0].sha256 -ne $sha) { throw "Resource conflict: $id already has different content." }
    Set-Content -LiteralPath $definitionPath -Value $content -Encoding UTF8
    $entry = [pscustomobject]@{ id=$id; name=$Name; version=$Version; type=$Type; sha256=$sha; definition=(Split-Path $definitionPath -Leaf); executable=$false; importedAtUtc=[DateTime]::UtcNow.ToString('o') }
    $catalog.resources = @($catalog.resources | Where-Object { $_.id -ne $id }) + $entry
    Save-ResourceCatalog $DataRoot $catalog
    return $entry
    } finally {
        if ($null -ne $lock) { $lock.Dispose() }
    }
}

function Set-ResourceAssignment {
    param([Parameter(Mandatory)][string]$DataRoot,[Parameter(Mandatory)][string]$ProfileId,[Parameter(Mandatory)][string]$ResourceId,[bool]$Enabled=$true)
    $paths = Initialize-ResourceLibrary $DataRoot
    $lock = Enter-ResourceLibraryLock $paths
    try {
    $catalog = Get-ResourceCatalog $DataRoot
    if (-not @($catalog.resources | Where-Object id -eq $ResourceId)) { throw "Unknown resource: $ResourceId" }
    $assignments = ConvertFrom-ResourceJson $paths.Assignments
    if (-not $assignments.profiles.PSObject.Properties[$ProfileId]) { $assignments.profiles | Add-Member -NotePropertyName $ProfileId -NotePropertyValue @() }
    $current = @($assignments.profiles.$ProfileId | Where-Object { $_ -ne $ResourceId })
    if ($Enabled) { $current += $ResourceId }
    $assignments.profiles.$ProfileId = @($current | Sort-Object -Unique)
    Write-ResourceJsonAtomic -Path $paths.Assignments -Value $assignments
    return [pscustomobject]@{ profileId=$ProfileId; resourceId=$ResourceId; enabled=$Enabled }
    } finally {
        if ($null -ne $lock) { $lock.Dispose() }
    }
}

function Backup-ResourceLibrary {
    param([Parameter(Mandatory)][string]$DataRoot)
    $paths = Initialize-ResourceLibrary $DataRoot
    $name = 'resource-library-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + [guid]::NewGuid().ToString('N') + '.zip'
    $target = Join-Path $paths.Backups $name
    $inputs = @($paths.Catalog, $paths.Assignments, $paths.Definitions)
    Compress-Archive -Path $inputs -DestinationPath $target -CompressionLevel Optimal -Force
    return $target
}

function Restore-ResourceLibrary {
    param([Parameter(Mandatory)][string]$DataRoot,[Parameter(Mandatory)][string]$ArchivePath)
    if (-not (Test-Path -LiteralPath $ArchivePath -PathType Leaf)) { throw 'Resource library backup not found.' }
    $paths = Initialize-ResourceLibrary $DataRoot
    Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction SilentlyContinue
    $archive = $null
    try {
        $archive = [IO.Compression.ZipFile]::OpenRead($ArchivePath)
        foreach ($entry in $archive.Entries) {
            $parts = @($entry.FullName -split '[\\/]')
            if ([IO.Path]::IsPathRooted($entry.FullName) -or $parts -contains '..' -or $entry.FullName -match '^[\\/]') {
                throw "Unsafe resource library archive entry: $($entry.FullName)"
            }
        }
    } finally {
        if ($null -ne $archive) { $archive.Dispose() }
    }
    $rollback = Join-Path ([IO.Path]::GetFullPath($DataRoot)) ('resource-library-rollback-' + [guid]::NewGuid().ToString('N'))
    Copy-Item -LiteralPath $paths.Root -Destination $rollback -Recurse -Force
    Expand-Archive -LiteralPath $ArchivePath -DestinationPath $paths.Root -Force
    return [pscustomobject]@{ restored=$true; rollback=$rollback }
}
