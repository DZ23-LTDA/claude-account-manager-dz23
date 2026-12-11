Describe 'QUI-05 process ownership boundary' {
    It 'records owner SID and excludes a process owned by another user' {
        $root = Split-Path $PSScriptRoot -Parent
        $isolated = Join-Path $env:TEMP ('dz23-qui05-' + [guid]::NewGuid().ToString('N'))
        try {
            New-Item -ItemType Directory -Path $isolated -Force | Out-Null
            . (Join-Path $root 'claude-contas.ps1') -Versao -DataRoot $isolated -Idioma en | Out-Null
            $currentSid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
            $base = @{ ProcessId = 1; CreationDate = [DateTime]::Now; ExecutablePath = 'C:\Claude\claude.exe'; CommandLine = 'claude.exe' }
            $same = ConvertTo-DesktopProcessRecord ([pscustomobject]($base + @{ OwnerSid = $currentSid }))
            $other = ConvertTo-DesktopProcessRecord ([pscustomobject]($base + @{ OwnerSid = 'S-1-5-21-OTHER-USER' }))
            if ($same.OwnerSid -ne $currentSid) { throw 'Current-user process owner was not retained.' }
            if ($other.OwnerSid -eq $currentSid) { throw 'Other-user process was not distinguishable.' }
            $core = [IO.File]::ReadAllText((Join-Path $root 'claude-contas.ps1'), (New-Object Text.UTF8Encoding($false)))
            if ($core -notmatch '(?i)Where-Object \{ \$_.OwnerSid -eq \$currentSid \}') { throw 'Desktop process enumeration does not filter by owner SID.' }
        } finally {
            if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
}
