Describe 'UPC-02 version change gates multiple profiles through VIA-05' {
    It 'runs the VIA-05 smoke before opening profiles and blocks when it fails' {
        $root = Split-Path $PSScriptRoot -Parent
        $isolated = Join-Path $env:TEMP ('dz23-upc02-' + [guid]::NewGuid().ToString('N'))
        $profileRoot = Join-Path $env:TEMP ('dz23-upc02-profile-' + [guid]::NewGuid().ToString('N'))
        try {
            New-Item -ItemType Directory -Path $isolated -Force | Out-Null
            . (Join-Path $root 'claude-contas.ps1') -Versao -DataRoot $isolated -Idioma en | Out-Null
            $TestMode = $true
            $DefaultProfileDir = Join-Path $isolated 'principal'
            $PerfisDir = Join-Path $isolated 'perfis'
            New-Item -ItemType Directory -Path $DefaultProfileDir,$PerfisDir,$profileRoot -Force | Out-Null
            $cfg = Get-Config
            $cfg.ultimaVersaoClaude = 'fixture-old'
            $profile = Join-Path $profileRoot 'Cliente'
            New-Item -ItemType Directory -Path $profile -Force | Out-Null
            $cfg.contas = @([pscustomobject]@{
                id = ([guid]::NewGuid().ToString()); nome = 'Cliente'; numero = 2; cor = '#111111'; pasta = $profile
            })
            Save-Config $cfg

            function Get-ClaudeVersion { 'fixture-new' }
            function Get-ClaudeLauncher { [pscustomobject]@{ Path = 'fixture.exe'; Kind = 'fixture' } }
            $script:events = [System.Collections.Generic.List[string]]::new()
            function Invoke-Testar { $script:events.Add('smoke'); return $true }
            $script:OriginalStartClaudeWith = ${function:Start-ClaudeWith}
            function Start-ClaudeWith([string]$folder, [string]$url, [string[]]$extra = @()) {
                $script:events.Add('launch:' + [string]$folder)
                & $script:OriginalStartClaudeWith $folder $url $extra
            }
            function Start-Sleep { }

            if (-not (Invoke-AbrirTodas)) { throw 'Version-gated open-all unexpectedly failed after a passing VIA-05 smoke.' }
            if ($script:events[0] -ne 'smoke') { throw 'VIA-05 smoke did not run before the first profile launch.' }
            if (@($script:events | Where-Object { $_ -like 'launch:*' }).Count -lt 2) { throw 'Open-all did not launch both isolated fixture profiles.' }
            if ((Get-Config).ultimaVersaoClaude -ne 'fixture-new') { throw 'Passing VIA-05 smoke did not record the new version.' }

            $script:events.Clear()
            $cfg = Get-Config
            $cfg.ultimaVersaoClaude = 'fixture-old-again'
            Save-Config $cfg
            function Invoke-Testar { $script:events.Add('smoke-failed'); return $false }
            if (Invoke-AbrirTodas) { throw 'Open-all was released after a failed VIA-05 smoke.' }
            if (@($script:events | Where-Object { $_ -like 'launch:*' }).Count -ne 0) { throw 'Profiles launched after the VIA-05 smoke failed.' }
        } finally {
            Remove-Item Function:\Get-ClaudeVersion,Function:\Get-ClaudeLauncher,Function:\Invoke-Testar,Function:\Start-ClaudeWith,Function:\Start-Sleep -ErrorAction SilentlyContinue
            Remove-Variable OriginalStartClaudeWith -Scope Script -ErrorAction SilentlyContinue
            if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue }
            if (Test-Path -LiteralPath $profileRoot) { Remove-Item -LiteralPath $profileRoot -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
}
