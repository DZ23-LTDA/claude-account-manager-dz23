[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateScript({ Test-Path -LiteralPath $_ -PathType Container })]
    [string]$RepositoryRoot,

    [Parameter(Mandatory = $true)]
    [ValidateScript({ Test-Path -LiteralPath $_ -PathType Leaf })]
    [string]$PackagePath,

    [string]$OutputPath
)

$ErrorActionPreference = 'Stop'

function Get-RelativeName {
    param([string]$Root, [string]$Path)
    $rootFull = [IO.Path]::GetFullPath($Root).TrimEnd([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)
    $pathFull = [IO.Path]::GetFullPath($Path)
    if ($pathFull.StartsWith($rootFull + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
        return $pathFull.Substring($rootFull.Length + 1).Replace('\', '/')
    }
    return $pathFull.Substring($rootFull.Length).TrimStart([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar).Replace('\', '/')
}

function Test-ScannableFile {
    param([IO.FileInfo]$File)
    if ($File.Length -gt 4MB) { return $false }
    $binaryExtensions = @('.zip', '.7z', '.exe', '.dll', '.pdb', '.png', '.ico', '.jpg', '.jpeg', '.gif', '.bmp', '.pdf', '.db', '.sqlite', '.bak')
    return ($binaryExtensions -notcontains $File.Extension.ToLowerInvariant())
}

function Get-SecretFindings {
    param(
        [Parameter(Mandatory = $true)][string]$Root,
        [Parameter(Mandatory = $true)][ValidateSet('repository', 'package')][string]$Scope
    )

    $rules = @(
        [pscustomobject]@{ Id = 'private-key'; Pattern = '-----BEGIN (?:RSA |EC |OPENSSH |DSA )?PRIVATE KEY-----' },
        [pscustomobject]@{ Id = 'github-token'; Pattern = '(?i)\bgh[pousr]_[A-Za-z0-9_]{20,}\b' },
        [pscustomobject]@{ Id = 'aws-access-key'; Pattern = '\bAKIA[0-9A-Z]{16}\b' },
        [pscustomobject]@{ Id = 'secret-assignment'; Pattern = '(?i)\b(?:api[_-]?key|access[_-]?token|auth[_-]?token|client[_-]?secret|webhook[_-]?secret|private[_-]?key|password|passwd|secret)\s*[:=]\s*["'']?(?!\$\{?[A-Za-z_][A-Za-z0-9_]*\}?|<[^>]+>|\*{3,}|REDACTED\b|PLACEHOLDER\b|EXAMPLE\b|CHANGE[_-]?ME\b|NOT[_-]?SET\b|NONE\b|NULL\b|TRUE\b|FALSE\b|""|''''|$)[^\s"'']{8,}' }
    )

    $skipDirectories = @('.git', 'TestResults', 'TestResults-local', 'bin', 'obj', '.vs')
    $files = Get-ChildItem -LiteralPath $Root -File -Recurse -Force | Where-Object {
        $relative = Get-RelativeName -Root $Root -Path $_.FullName
        $parts = $relative.Split('/')
        (Test-ScannableFile $_) -and ($skipDirectories | Where-Object { $parts -contains $_ }).Count -eq 0
    } | Sort-Object { Get-RelativeName -Root $Root -Path $_.FullName }

    $findings = [System.Collections.Generic.List[object]]::new()
    foreach ($file in $files) {
        try { $lines = [IO.File]::ReadAllLines($file.FullName, [Text.UTF8Encoding]::new($false, $true)) }
        catch [Text.DecoderFallbackException] { continue }
        $relative = Get-RelativeName -Root $Root -Path $file.FullName
        for ($index = 0; $index -lt $lines.Count; $index++) {
            foreach ($rule in $rules) {
                if ([regex]::IsMatch($lines[$index], $rule.Pattern)) {
                    $findings.Add([pscustomobject]@{
                        scope = $Scope
                        rule = $rule.Id
                        path = $relative
                        line = $index + 1
                    })
                }
            }
        }
    }
    return $findings
}

$tempPackage = Join-Path ([IO.Path]::GetTempPath()) ('dz23-secret-scan-' + [guid]::NewGuid().ToString('N'))
$allFindings = [System.Collections.Generic.List[object]]::new()
try {
    $repoRoot = [IO.Path]::GetFullPath($RepositoryRoot)
    $packageFull = [IO.Path]::GetFullPath($PackagePath)
    $allFindings.AddRange(@(Get-SecretFindings -Root $repoRoot -Scope repository))

    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [IO.Compression.ZipFile]::ExtractToDirectory($packageFull, $tempPackage)
    $allFindings.AddRange(@(Get-SecretFindings -Root $tempPackage -Scope package))

    $ordered = @($allFindings | Sort-Object scope, path, line, rule)
    $report = [ordered]@{
        schema = 'dz23-secret-scan/v1'
        repository = (Get-RelativeName -Root (Split-Path $repoRoot -Parent) -Path $repoRoot)
        package = [IO.Path]::GetFileName($packageFull)
        findings = $ordered
        findingCount = $ordered.Count
        sensitiveValuesIncluded = $false
    }
    $json = $report | ConvertTo-Json -Depth 5
    if ($OutputPath) {
        $outputFull = [IO.Path]::GetFullPath($OutputPath)
        $parent = Split-Path $outputFull -Parent
        if ($parent) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }
        $json | Set-Content -LiteralPath $outputFull -Encoding UTF8
    }
    else { $json }
    if ($ordered.Count -gt 0) { exit 1 }
    exit 0
}
finally {
    if (Test-Path -LiteralPath $tempPackage) {
        Remove-Item -LiteralPath $tempPackage -Recurse -Force -ErrorAction SilentlyContinue
    }
}
