Describe 'SEG-05 security findings register' {
    BeforeAll {
        $root = Split-Path $PSScriptRoot -Parent
        $corePath = Join-Path $root 'claude-contas.ps1'
        $coreText = [IO.File]::ReadAllText($corePath, (New-Object Text.UTF8Encoding($false)))
    }

    It 'contains no open critical or high finding in the deterministic register' {
        # This register is deliberately synthetic: it describes controls and residual
        # limits without reading credentials, real profiles, or Claude processes.
        $findings = @(
            [pscustomobject]@{
                id = 'SEG05-001'; severity = 'high'; status = 'closed'
                title = 'Untrusted profile path could redirect managed I/O'
                mitigation = 'Canonical path, overlap, ancestor reparse-point and reserved-path checks'
                evidence = 'Get-Config / Invoke-Adicionar / Invoke-Importar'
                ownerAcceptance = $true
            }
            [pscustomobject]@{
                id = 'SEG05-002'; severity = 'high'; status = 'closed'
                title = 'Process identity could target another user or Claude Code'
                mitigation = 'Executable classification, owner SID, creation time, command-line checks and fail-closed discovery'
                evidence = 'Get-DesktopProcesses / ConvertTo-DesktopProcessRecord'
                ownerAcceptance = $true
            }
            [pscustomobject]@{
                id = 'SEG05-003'; severity = 'medium'; status = 'mitigated'
                title = 'A non-cooperating external process can race a local operation'
                mitigation = 'Lifecycle/profile locks, revalidation, cooperative close only, abort on uncertainty, original preservation'
                evidence = 'Enter-ExclusiveFileLock / Assert-ProfileClosed / Restore-Profile'
                ownerAcceptance = $false; ownerAcceptanceState = 'pending'
            }
            [pscustomobject]@{
                id = 'SEG05-004'; severity = 'medium'; status = 'mitigated'
                title = 'Remote update trust is unavailable until a signed channel exists'
                mitigation = 'Update entry points fail closed instead of downloading or executing remote code'
                evidence = 'Get-RemoteScript / Update-Tool'
                ownerAcceptance = $false; ownerAcceptanceState = 'pending'
            }
        )

        $invalid = @($findings | Where-Object {
            $_.severity -in @('critical', 'high') -and $_.status -notin @('closed', 'accepted')
        })
        if ($invalid.Count -gt 0) { throw "Open critical/high findings: $($invalid.id -join ', ')" }

        $unacceptedMedium = @($findings | Where-Object {
            $_.severity -eq 'medium' -and ($_.status -ne 'mitigated' -or -not $_.mitigation -or $_.ownerAcceptance -ne $true)
        })
        if ($unacceptedMedium.Count -eq 0) { throw 'Synthetic register unexpectedly has no owner-acceptance blocker.' }
        $promotionEligible = ($invalid.Count -eq 0 -and $unacceptedMedium.Count -eq 0)
        if ($promotionEligible) { throw 'SEG-05 promotion was incorrectly considered eligible.' }

        foreach ($finding in $findings) {
            if ([string]::IsNullOrWhiteSpace($finding.evidence)) { throw "Finding $($finding.id) lacks evidence." }
        }
    }

    It 'keeps dangerous operations fail-closed and does not request elevation or remote execution' {
        if ($coreText -match '(?im)^\s*#requires\s+-runasadministrator|Start-Process\s+[^\r\n]*-Verb\s+RunAs') {
            throw 'The core requests administrator elevation.'
        }
        if ($coreText -match '(?im)\bInvoke-Expression\b|\biex\s+') {
            throw 'The core evaluates dynamic PowerShell code.'
        }
        if ($coreText -notmatch '(?m)^function Get-RemoteScript \{\s*throw ') {
            throw 'Remote script retrieval is not fail-closed.'
        }
        if ($coreText -notmatch '(?m)^function Update-Tool\([^)]*\) \{\s*throw ') {
            throw 'Remote update is not fail-closed.'
        }
        foreach ($name in @(
            'Test-PathChainHasReparsePoint', 'Enter-ExclusiveFileLock',
            'Get-DesktopProcesses', 'ConvertTo-DesktopProcessRecord',
            'Assert-ProfileClosed', 'Assert-NoProfileReparsePoints',
            'Ensure-PrivateDataDirectoryAcl'
        )) {
            if ($coreText -notmatch ('(?m)^function ' + [regex]::Escape($name) + '\b')) {
                throw "Required security control is missing: $name"
            }
        }
    }

    It 'exercises hostile synthetic configuration and process fixtures without touching Claude' {
        $isolated = Join-Path ([IO.Path]::GetTempPath()) ('dz23-seg05-' + [guid]::NewGuid().ToString('N'))
        try {
            New-Item -ItemType Directory -Path $isolated -Force | Out-Null
            . $corePath -Versao -DataRoot $isolated -TestMode -Idioma en | Out-Null

            $config = [ordered]@{
                principal = [ordered]@{ id = ([guid]::NewGuid().ToString('D')); nome = 'Principal'; numero = 1; cor = '#D97757' }
                contas = @([ordered]@{
                    id = ([guid]::NewGuid().ToString('D')); nome = 'Synthetic'; numero = 2
                    cor = '#2F6FED'; pasta = [IO.Path]::GetFullPath((Join-Path $isolated 'principal'))
                })
                estiloIcone = 'logo'; autoAtualizar = $false; ultimaChecagem = ''
                agendador = [ordered]@{ ativo = $false; horarios = @() }
                ultimaVersaoClaude = ''; ultimoTeste = ''
                backup = [ordered]@{ retentionCount = 10 }
            }
            $config | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $ConfigFile -Encoding UTF8
            $rejected = $false
            try { $null = Get-Config } catch { $rejected = $true }
            if (-not $rejected) { throw 'Synthetic profile path outside the managed root was accepted.' }

            $fixturePath = Join-Path $Base 'test-launches.json'
            @([ordered]@{ folder = 'C:\synthetic\profile'; startedAtUtc = '2026-01-01T00:00:00Z' }) |
                ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $fixturePath -Encoding UTF8
            $launches = @(Get-TestLaunches)
            if ($launches.Count -ne 1 -or $launches[0].folder -ne 'C:\synthetic\profile') {
                throw 'Synthetic process ledger fixture was not parsed deterministically.'
            }
        } finally {
            if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
}
