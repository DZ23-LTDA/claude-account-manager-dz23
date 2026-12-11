[CmdletBinding()]
param(
    [string]$Version = '2.5.0',
    [string]$OutputDirectory
)

$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$git = (Get-Command git -ErrorAction Stop).Source
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) { $OutputDirectory = Join-Path $PSScriptRoot '..\release' }
$output = if ([IO.Path]::IsPathRooted($OutputDirectory)) { [IO.Path]::GetFullPath($OutputDirectory) } else { [IO.Path]::GetFullPath((Join-Path $repo $OutputDirectory)) }

$status = & $git -C $repo status --porcelain --untracked-files=all
if ($LASTEXITCODE -ne 0) { throw 'Não foi possível consultar o estado Git.' }
if (@($status).Count -gt 0) { throw 'O build de release exige uma árvore Git limpa antes de gerar artefatos.' }

$commit = (& $git -C $repo rev-parse HEAD).Trim()
$tree = (& $git -C $repo rev-parse 'HEAD^{tree}').Trim()
$generatedUtc = [DateTime]::UtcNow.ToString('o')
$packageName = "Claude-Account-Manager-DZ23-$Version-source.zip"
$packagePath = Join-Path $output $packageName
$sbomPath = Join-Path $output 'SBOM.cdx.json'
$provenancePath = Join-Path $output 'PROVENANCE.json'
$sumsPath = Join-Path $output 'SHA256SUMS'
$tempRoot = Join-Path ([IO.Path]::GetTempPath()) ('dz23-release-' + [Guid]::NewGuid().ToString('N'))
$staging = Join-Path $tempRoot 'source'

try {
    New-Item -ItemType Directory -Path $staging -Force | Out-Null
    New-Item -ItemType Directory -Path $output -Force | Out-Null

    $excluded = @('\.git\', '\release\', '\TestResults', '\TestResults-local', '\TestResults-nuc07', '\TestResults-nuc09', '\TestResults-nuc09-final')
    Get-ChildItem -LiteralPath $repo -Recurse -File -Force |
        Where-Object {
            $relative = $_.FullName.Substring($repo.Length).TrimStart('\')
            -not ($excluded | Where-Object { $relative -match ('^' + $_.TrimStart('\').Replace('\', '\\')) })
        } |
        ForEach-Object {
            $relative = $_.FullName.Substring($repo.Length).TrimStart('\')
            $destination = Join-Path $staging $relative
            $parent = Split-Path -Parent $destination
            New-Item -ItemType Directory -Path $parent -Force | Out-Null
            Copy-Item -LiteralPath $_.FullName -Destination $destination -Force
        }

    if (Test-Path -LiteralPath $packagePath) { Remove-Item -LiteralPath $packagePath -Force }
    Compress-Archive -Path (Join-Path $staging '*') -DestinationPath $packagePath -CompressionLevel Optimal

    $sbom = [ordered]@{
        bomFormat = 'CycloneDX'
        specVersion = '1.5'
        serialNumber = ('urn:uuid:' + [Guid]::NewGuid().ToString())
        version = 1
        metadata = [ordered]@{
            timestamp = $generatedUtc
            component = [ordered]@{
                type = 'application'
                name = 'Claude Account Manager DZ23'
                version = $Version
                bomRef = 'pkg:github/DZ23-LTDA/claude-account-manager-dz23@' + $Version
                licenses = @([ordered]@{ license = [ordered]@{ id = 'MIT' } })
            }
        }
        components = @()
        properties = @(
            [ordered]@{ name = 'dz23.package.kind'; value = 'source-only' },
            [ordered]@{ name = 'dz23.package.signed'; value = 'false' },
            [ordered]@{ name = 'dz23.source.commit'; value = $commit },
            [ordered]@{ name = 'dz23.source.tree'; value = $tree },
            [ordered]@{ name = 'dz23.dependencies'; value = 'Windows PowerShell 5.1; Pester 6.3.0 in CI; PSScriptAnalyzer 1.25.0 in CI' }
        )
    }
    $sbom | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $sbomPath -Encoding UTF8

    [ordered]@{
        schema = 'dz23/provenance/v1'
        generated_utc = $generatedUtc
        source_commit = $commit
        source_tree = $tree
        version = $Version
        package = $packageName
        builder = 'tools/New-ReleaseArtifacts.ps1'
        signed = $false
    } | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $provenancePath -Encoding UTF8

    $entries = @($packagePath, $sbomPath, $provenancePath) | ForEach-Object {
        $hash = (Get-FileHash -LiteralPath $_ -Algorithm SHA256).Hash.ToUpperInvariant()
        "$hash *$([IO.Path]::GetFileName($_))"
    }
    $entries | Set-Content -LiteralPath $sumsPath -Encoding ASCII

    Write-Output "PACKAGE=$packagePath"
    Write-Output "SBOM=$sbomPath"
    Write-Output "PROVENANCE=$provenancePath"
    Write-Output "SHA256SUMS=$sumsPath"
}
finally {
    if (Test-Path -LiteralPath $tempRoot) { Remove-Item -LiteralPath $tempRoot -Recurse -Force -ErrorAction SilentlyContinue }
}
