$ErrorActionPreference = 'Stop'

Describe 'V4 SSRF endpoint policy' {
    BeforeAll {
        . (Join-Path (Split-Path $PSScriptRoot -Parent) 'tools\InferenceEndpointPolicy.ps1')
        $script:allow = @(
            [pscustomobject]@{ scheme='http'; host='127.0.0.1'; port=11434 },
            [pscustomobject]@{ scheme='https'; host='api.example.test'; port=443; allowedAddresses=@('203.0.113.10') }
        )
    }

    It 'allows only an exact profile destination' {
        (Test-InferenceEndpointAllowed -Uri 'http://127.0.0.1:11434/api/chat' -AllowList $script:allow).allowed | Should -BeTrue
        (Test-InferenceEndpointAllowed -Uri 'https://api.example.test/v1/messages' -AllowList $script:allow).allowed | Should -BeTrue
    }

    It 'blocks arbitrary, metadata, private and unsafe destinations' {
        foreach ($uri in @(
            'http://127.0.0.1:11435/api/chat',
            'http://169.254.169.254/latest/meta-data',
            'http://192.168.1.10:11434/api/chat',
            'file:///C:/secret',
            'https://user:pass@api.example.test/v1/messages'
        )) {
            (Test-InferenceEndpointAllowed -Uri $uri -AllowList $script:allow).allowed | Should -BeFalse
        }
    }

    It 'revalidates resolved addresses and redirects' {
        (Test-InferenceEndpointAllowed -Uri 'https://api.example.test/v1/messages' -AllowList $script:allow -ResolvedAddresses @('203.0.113.10')).allowed | Should -BeTrue
        (Test-InferenceEndpointAllowed -Uri 'https://api.example.test/v1/messages' -AllowList $script:allow -ResolvedAddresses @('192.168.1.20')).reason | Should -Be 'resolved-private-address-not-allowed'
        (Test-InferenceRedirectAllowed -Location 'https://api.example.test/v1/messages' -AllowList $script:allow -ResolvedAddresses @('203.0.113.10')).allowed | Should -BeTrue
        (Test-InferenceRedirectAllowed -Location 'https://evil.example.test/v1/messages' -AllowList $script:allow).allowed | Should -BeFalse
    }

    It 'blocks IPv6 loopback, unique-local, link-local and mapped loopback resolutions' {
        foreach ($address in @('::1','fc00::1','fe80::1','::ffff:127.0.0.1')) {
            (Test-InferenceEndpointAllowed -Uri 'https://api.example.test/v1/messages' -AllowList $script:allow -ResolvedAddresses @($address)).allowed | Should -BeFalse
        }
    }

    It 'fails closed for an allowlist entry without optional address metadata' {
        $minimal = @([pscustomobject]@{ scheme='https'; host='api.example.test'; port=443 })
        (Test-InferenceEndpointAllowed -Uri 'https://api.example.test/v1/messages' -AllowList $minimal -ResolvedAddresses @('::1')).allowed | Should -BeFalse
    }
}
