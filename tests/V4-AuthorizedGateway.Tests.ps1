$ErrorActionPreference = 'Stop'

Describe 'V4 authorized gateway consumer' {
    BeforeAll {
        . (Join-Path (Split-Path $PSScriptRoot -Parent) 'tools\Invoke-AuthorizedInferenceGateway.ps1')
        $script:allow = @([pscustomobject]@{ scheme='https'; host='api.example.test'; port=443; allowedAddresses=@('203.0.113.10') })
    }

    It 'validates the destination before making the request' {
        Mock -CommandName Invoke-WebRequest -MockWith { throw 'request should not be reached' }
        { Invoke-AuthorizedInferenceGateway -Uri 'https://api.example.test/v1/messages' -AllowList $script:allow -ResolvedAddresses @('192.168.1.20') } | Should -Throw '*resolved-private-address-not-allowed*'
        Should -Invoke -CommandName Invoke-WebRequest -Times 0 -Scope It
    }

    It 'does not follow a redirect unless the caller allows one' {
        $localAllow = @([pscustomobject]@{ scheme='http'; host='127.0.0.1'; port=11434 })
        $headers = @{ Location='http://127.0.0.1:11435/v1/messages' }
        Mock -CommandName Invoke-WebRequest -MockWith { [pscustomobject]@{ StatusCode=302; Headers=$headers } }
        { Invoke-AuthorizedInferenceGateway -Uri 'http://127.0.0.1:11434/v1/messages' -AllowList $localAllow -ResolvedAddresses @('127.0.0.1') } | Should -Throw '*redirect limit exceeded*'
        Should -Invoke -CommandName Invoke-WebRequest -Times 1 -Scope It
    }

    It 'denies hostname transport when connection-level pinning is unavailable' {
        Mock -CommandName Invoke-WebRequest -MockWith { throw 'request should not be reached' }
        { Invoke-AuthorizedInferenceGateway -Uri 'https://api.example.test/v1/messages' -AllowList $script:allow -ResolvedAddresses @('203.0.113.10') } | Should -Throw '*connection-level DNS pinning*'
        Should -Invoke -CommandName Invoke-WebRequest -Times 0 -Scope It
    }
}
