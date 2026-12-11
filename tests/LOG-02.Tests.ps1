$ErrorActionPreference = 'Stop'

Describe 'LOG-02 cooperative close required by sign-in callback' {
    BeforeAll {
        $script:root = Split-Path $PSScriptRoot -Parent
        $isolated = Join-Path $env:TEMP ('dz23-log02-' + [guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Path $isolated -Force | Out-Null
        . (Join-Path $script:root 'claude-contas.ps1') -Versao -DataRoot $isolated -TestMode -Idioma en | Out-Null
    }

    BeforeEach {
        $script:askCalls = 0
        $script:closedPids = @()
        $script:refusePid = $null
    }

    It 'requests cooperative close only when the callback requires it' {
        $processes = @([pscustomobject]@{ ProcessId = 4101 }, [pscustomobject]@{ ProcessId = 4102 })

        if (-not (Close-OtherInstancesForCallback $processes)) { throw 'Callback was not required but the helper did not complete cleanly.' }
        if ($script:askCalls -ne 0) { throw "Confirmation was requested although callback was not required: $($script:askCalls)" }
        if (@($script:closedPids).Count -ne 0) { throw 'A process was closed although callback was not required.' }

        $confirm = { $script:askCalls++; return $true }
        $close = { param($procId) $script:closedPids += $procId }
        if (-not (Close-OtherInstancesForCallback $processes -CallbackRequired -ConfirmAction $confirm -CloseAction $close)) { throw 'Callback-required close did not complete.' }
        if ($script:askCalls -ne 1) { throw "Expected one confirmation, got $($script:askCalls)." }
        if ((@($script:closedPids) -join ',') -ne '4101,4102') { throw "Unexpected closed PIDs: $(@($script:closedPids) -join ',')" }
    }

    It 'aborts when a phantom refuses cooperative close and never invokes forced termination' {
        $script:refusePid = 4102
        $processes = @([pscustomobject]@{ ProcessId = 4101 }, [pscustomobject]@{ ProcessId = 4102 })
        $forced = $false
        $confirm = { $script:askCalls++; return $true }
        $close = {
            param($procId)
            $script:closedPids += $procId
            if ($script:refusePid -eq $procId) { throw "phantom PID $procId refused cooperative close" }
        }

        $message = $null
        try { Close-OtherInstancesForCallback $processes -CallbackRequired -ConfirmAction $confirm -CloseAction $close } catch { $message = $_.Exception.Message }
        if ($message -notmatch 'refused cooperative close') { throw "Refusing phantom did not abort the operation: $message" }
        if ($script:askCalls -ne 1) { throw "Expected one confirmation, got $($script:askCalls)." }
        if ($forced) { throw 'Forced termination was invoked.' }
    }
}
