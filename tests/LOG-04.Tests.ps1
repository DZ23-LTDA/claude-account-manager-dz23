$ErrorActionPreference = 'Stop'

Describe 'LOG-04 user-confirmed profile identity' {
    BeforeAll {
        $script:root = Split-Path $PSScriptRoot -Parent
        $script:isolated = Join-Path $env:TEMP ('dz23-log04-' + [guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Path $script:isolated -Force | Out-Null
        . (Join-Path $script:root 'claude-contas.ps1') -Versao -DataRoot $script:isolated -TestMode -Idioma en | Out-Null
        $script:profileId = ([guid]::NewGuid()).ToString('D')
        $script:sessionOne = 'fixture-session-one'
        $script:sessionTwo = 'fixture-session-two'
    }

    AfterAll {
        if (Test-Path -LiteralPath $script:isolated) { Remove-Item -LiteralPath $script:isolated -Recurse -Force -ErrorAction SilentlyContinue }
    }

    It 'requires explicit user confirmation, ignores an old log, and invalidates after restart until revalidated' {
        $profileFolder = Join-Path $script:isolated 'perfis\fixture'
        New-Item -ItemType Directory -Path $profileFolder -Force | Out-Null
        Set-Content -LiteralPath (Join-Path $profileFolder 'main.log') -Value 'account active and logged in accountId=00000000-0000-0000-0000-000000000001' -Encoding UTF8

        if ((Get-ProfileIdentityState $script:profileId $script:sessionOne) -ne 'DESCONHECIDA') { throw 'An unconfirmed profile was not DESCONHECIDA.' }
        if ((Confirm-ProfileIdentity $script:profileId $script:sessionOne { param($message) $true }) -ne 'CONFIRMADA') { throw 'Explicit confirmation did not produce CONFIRMADA.' }
        if ((Get-ProfileIdentityState $script:profileId $script:sessionOne) -ne 'CONFIRMADA') { throw 'Confirmed identity was not persisted for the current session.' }

        # A simulated application restart changes the session marker. The old
        # confirmation and the old log must not carry identity across it.
        if ((Get-ProfileIdentityState $script:profileId $script:sessionTwo) -ne 'DESCONHECIDA') { throw 'Identity remained confirmed after a simulated restart.' }
        if ((Confirm-ProfileIdentity $script:profileId $script:sessionTwo { param($message) $false }) -ne 'DESCONHECIDA') { throw 'A declined revalidation was accepted.' }
        if ((Get-ProfileIdentityState $script:profileId $script:sessionTwo) -ne 'DESCONHECIDA') { throw 'Declined revalidation changed identity state.' }
        if ((Confirm-ProfileIdentity $script:profileId $script:sessionTwo { param($message) $true }) -ne 'CONFIRMADA') { throw 'Revalidation did not produce CONFIRMADA.' }
    }
}
