#requires -Version 5.1
param([Parameter(Mandatory)][uri]$Uri,[Parameter(Mandatory)][ValidatePattern('^[A-Fa-f0-9]{64}$')][string]$SignerSha256,[Parameter(Mandatory)][string]$Destination)
$ErrorActionPreference='Stop'
if ($Uri.Scheme -ne 'https' -or $Uri.UserInfo) { throw 'HTTPS required.' }
$target=[IO.Path]::GetFullPath($Destination)
if ([IO.Path]::GetExtension($target) -ne '.exe' -or (Test-Path -LiteralPath $target)) { throw 'Choose a new EXE destination.' }
$temp=$target+'.partial-'+[guid]::NewGuid().ToString('N')
try {
    Invoke-WebRequest -Uri $Uri -UseBasicParsing -MaximumRedirection 0 -TimeoutSec 120 -OutFile $temp
    $sig=Get-AuthenticodeSignature -LiteralPath $temp
    if ($sig.Status -ne 'Valid' -or -not $sig.SignerCertificate) { throw 'Invalid Authenticode signature.' }
    $sha=[Security.Cryptography.SHA256]::Create()
    try { $pin=[BitConverter]::ToString($sha.ComputeHash($sig.SignerCertificate.RawData)).Replace('-','') } finally { $sha.Dispose() }
    if ($pin -ne $SignerSha256) { throw 'Unexpected signing certificate.' }
    Move-Item -LiteralPath $temp -Destination $target -ErrorAction Stop
    Write-Output $target
} finally { if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Force } }
