Set-StrictMode -Version Latest

function Test-SpecialInferenceAddress {
    param([Parameter(Mandatory)][string]$Address)
    try { $ip = [System.Net.IPAddress]::Parse($Address.Trim('[', ']')) } catch { return $true }
    if ($ip.IsIPv4MappedToIPv6) { $ip = $ip.MapToIPv4() }
    if ($ip.AddressFamily -eq [System.Net.Sockets.AddressFamily]::InterNetwork) {
        $b = $ip.GetAddressBytes()
        return ($b[0] -eq 0 -or $b[0] -eq 10 -or $b[0] -eq 127 -or
            ($b[0] -eq 169 -and $b[1] -eq 254) -or
            ($b[0] -eq 172 -and $b[1] -ge 16 -and $b[1] -le 31) -or
            ($b[0] -eq 192 -and $b[1] -eq 168))
    }
    $bytes = $ip.GetAddressBytes()
    return ($ip.Equals([System.Net.IPAddress]::IPv6Loopback) -or
        $ip.Equals([System.Net.IPAddress]::IPv6Any) -or
        (($bytes[0] -band 0xfe) -eq 0xfc) -or
        ($bytes[0] -eq 0xfe -and (($bytes[1] -band 0xc0) -eq 0x80)))
}

function Test-InferenceEndpointAllowed {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Uri,
        [Parameter(Mandatory)][object[]]$AllowList,
        [string[]]$ResolvedAddresses
    )

    $parsed = $null
    try { $parsed = [Uri]$Uri } catch { return [pscustomobject]@{ allowed = $false; reason = 'invalid-uri' } }
    if (-not $parsed.IsAbsoluteUri) { return [pscustomobject]@{ allowed = $false; reason = 'absolute-uri-required' } }
    if ($parsed.UserInfo) { return [pscustomobject]@{ allowed = $false; reason = 'userinfo-forbidden' } }
    if ($parsed.Scheme -notin @('http', 'https')) { return [pscustomobject]@{ allowed = $false; reason = 'scheme-forbidden' } }
    $normalizedHost = $parsed.Host.Trim('[', ']')
    if ($normalizedHost -in @('169.254.169.254', 'metadata.google.internal', 'metadata.azure.internal')) {
        return [pscustomobject]@{ allowed = $false; reason = 'metadata-endpoint-forbidden' }
    }
    $hostIsIpLiteral = $normalizedHost -match '^[0-9a-fA-F:.]+$'
    if ($hostIsIpLiteral -and (Test-SpecialInferenceAddress -Address $normalizedHost) -and $normalizedHost -notin @('127.0.0.1','::1')) {
        return [pscustomobject]@{ allowed = $false; reason = 'private-address-not-explicitly-allowed' }
    }

    foreach ($entry in $AllowList) {
        if ([string]$entry.scheme -eq $parsed.Scheme -and
            [string]$entry.host -eq $parsed.Host -and
            [int]$entry.port -eq $parsed.Port) {
            if ($ResolvedAddresses -and $normalizedHost -notmatch '^(\d{1,3}\.){3}\d{1,3}$' -and $normalizedHost -notmatch ':') {
                foreach ($address in $ResolvedAddresses) {
                    if (Test-SpecialInferenceAddress -Address $address) {
                        $allowedAddresses = @()
                        if ($entry.PSObject.Properties.Name -contains 'allowedAddresses') { $allowedAddresses = @($entry.allowedAddresses) }
                        $explicit = $allowedAddresses -contains $address
                        if (-not $explicit) {
                            return [pscustomobject]@{ allowed = $false; reason = 'resolved-private-address-not-allowed' }
                        }
                    }
                }
            }
            return [pscustomobject]@{ allowed = $true; reason = 'explicit-profile-allowlist' }
        }
    }
    [pscustomobject]@{ allowed = $false; reason = 'destination-not-in-profile-allowlist' }
}

function Test-InferenceRedirectAllowed {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Location,
        [Parameter(Mandatory)][object[]]$AllowList,
        [string[]]$ResolvedAddresses
    )

    Test-InferenceEndpointAllowed -Uri $Location -AllowList $AllowList -ResolvedAddresses $ResolvedAddresses
}
