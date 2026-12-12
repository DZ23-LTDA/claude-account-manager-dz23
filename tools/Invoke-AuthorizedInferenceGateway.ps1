#requires -Version 5.1
[CmdletBinding()]
param()

. (Join-Path $PSScriptRoot 'InferenceEndpointPolicy.ps1')

function Invoke-AuthorizedInferenceGateway {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Uri,
        [Parameter(Mandatory)][object[]]$AllowList,
        [ValidateSet('GET','POST','PUT','DELETE')][string]$Method = 'POST',
        [hashtable]$Headers = @{},
        [string]$Body,
        [ValidateRange(0,5)][int]$MaxRedirects = 0,
        [ValidateRange(1,300)][int]$TimeoutSec = 30,
        [string[]]$ResolvedAddresses
    )

    $current = [Uri]$Uri
    for ($redirect = 0; $redirect -le $MaxRedirects; $redirect++) {
        $resolved = if ($ResolvedAddresses) { $ResolvedAddresses } else {
            @([System.Net.Dns]::GetHostAddresses($current.DnsSafeHost) | ForEach-Object { $_.ToString() })
        }
        $decision = Test-InferenceEndpointAllowed -Uri $current.AbsoluteUri -AllowList $AllowList -ResolvedAddresses $resolved
        if (-not $decision.allowed) { throw "Inference destination rejected by profile policy: $($decision.reason)" }
        if ($current.DnsSafeHost -notmatch '^(\d{1,3}\.){3}\d{1,3}$' -and $current.DnsSafeHost -notmatch '^\[[0-9a-fA-F:]+\]$' -and $current.DnsSafeHost -notmatch '^[0-9a-fA-F:]+$') {
            throw 'Hostname transport requires connection-level DNS pinning; unpinned DNS is denied.'
        }
        try {
            $response = Invoke-WebRequest -Uri $current.AbsoluteUri -Method $Method -Headers $Headers -Body $Body -UseBasicParsing -MaximumRedirection 0 -TimeoutSec $TimeoutSec
        } catch {
            $response = $_.Exception.Response
            if ($null -eq $response) { throw }
        }
        $status = [int]$response.StatusCode
        if ($status -ge 300 -and $status -lt 400) {
            if ($redirect -ge $MaxRedirects) { throw 'Inference redirect limit exceeded.' }
            $location = $response.Headers['Location']
            if ([string]::IsNullOrWhiteSpace([string]$location)) { throw 'Inference redirect omitted Location.' }
            $current = [Uri]::new($current, [string]$location)
            continue
        }
        return $response
    }
    throw 'Inference request did not produce a terminal response.'
}
