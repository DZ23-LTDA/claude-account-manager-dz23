#requires -Version 5.1
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$repo = Get-PSRepository -Name PSGallery -ErrorAction Stop
$previousPolicy = $repo.InstallationPolicy
try {
    Set-PSRepository -Name PSGallery -InstallationPolicy Trusted
    Install-Module -Name Pester -RequiredVersion 6.3.0 -Scope CurrentUser -Force -Repository PSGallery -ErrorAction Stop
    Install-Module -Name PSScriptAnalyzer -RequiredVersion 1.25.0 -Scope CurrentUser -Force -Repository PSGallery -ErrorAction Stop
}
finally {
    Set-PSRepository -Name PSGallery -InstallationPolicy $previousPolicy
}

$expected = @(
    @{ Name = 'Pester'; Version = '6.3.0' },
    @{ Name = 'PSScriptAnalyzer'; Version = '1.25.0' }
)
foreach ($item in $expected) {
    $module = Get-Module -ListAvailable -Name $item.Name |
        Where-Object { $_.Version.ToString() -eq $item.Version } |
        Select-Object -First 1
    if (-not $module) { throw "Required module missing after install: $($item.Name) $($item.Version)" }
    $signature = Get-AuthenticodeSignature -FilePath $module.Path
    [pscustomobject]@{
        Name = $module.Name
        Version = $module.Version.ToString()
        Path = $module.Path
        SignatureStatus = $signature.Status.ToString()
        Signer = if ($signature.SignerCertificate) { $signature.SignerCertificate.Subject } else { 'unsigned' }
    } | Format-List
    if ($signature.Status -notin @('Valid','NotSigned')) {
        throw "Invalid Authenticode status for $($item.Name): $($signature.Status)"
    }
}
