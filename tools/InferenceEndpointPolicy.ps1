Set-StrictMode -Version Latest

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
    if ($parsed.Host -in @('169.254.169.254', 'metadata.google.internal', 'metadata.azure.internal')) {
        return [pscustomobject]@{ allowed = $false; reason = 'metadata-endpoint-forbidden' }
    }
    if ($parsed.Host -match '^(10\.|127\.|169\.254\.|192\.168\.|172\.(1[6-9]|2[0-9]|3[0-1])\.)' -and $parsed.Host -ne '127.0.0.1') {
        return [pscustomobject]@{ allowed = $false; reason = 'private-address-not-explicitly-allowed' }
    }

    foreach ($entry in $AllowList) {
        if ([string]$entry.scheme -eq $parsed.Scheme -and
            [string]$entry.host -eq $parsed.Host -and
            [int]$entry.port -eq $parsed.Port) {
            if ($ResolvedAddresses -and $parsed.Host -notmatch '^(\d{1,3}\.){3}\d{1,3}$') {
                foreach ($address in $ResolvedAddresses) {
                    if ($address -match '^(10\.|127\.|169\.254\.|192\.168\.|172\.(1[6-9]|2[0-9]|3[0-1])\.)') {
                        $explicit = @($entry.allowedAddresses) -contains $address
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
