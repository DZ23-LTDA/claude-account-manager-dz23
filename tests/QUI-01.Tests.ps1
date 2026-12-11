Describe 'QUI-01 process identity record' {
    It 'retains PID, creation time, executable and parsed launch arguments' {
        $root = Split-Path $PSScriptRoot -Parent
        $isolated = Join-Path $env:TEMP ('dz23-qui01-' + [guid]::NewGuid().ToString('N'))
        try {
            New-Item -ItemType Directory -Path $isolated -Force | Out-Null
            . (Join-Path $root 'claude-contas.ps1') -Versao -DataRoot $isolated -Idioma en | Out-Null
            $fixture = [pscustomobject]@{
                ProcessId = 4242
                OwnerSid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
                CreationDate = [DateTime]::Parse('2026-12-11T20:00:00Z').ToLocalTime()
                ExecutablePath = 'C:\Program Files\Claude\claude.exe'
                CommandLine = '"C:\Program Files\Claude\claude.exe" --user-data-dir="C:\Temp\Profile A" --type=browser'
            }
            $record = ConvertTo-DesktopProcessRecord $fixture
            if ($record.ProcessId -ne 4242) { throw 'PID was not retained.' }
            if ([string]::IsNullOrWhiteSpace($record.CreationTimeUtc)) { throw 'Creation time was not normalized.' }
            if ($record.ExecutablePath -notmatch 'claude\.exe$') { throw 'Executable path was not retained.' }
            if ($record.UserDataDir -ne 'C:\Temp\Profile A') { throw 'User-data-dir argument was not parsed.' }
            if (@($record.Arguments).Count -lt 3) { throw 'Launch arguments were not parsed.' }
        } finally {
            if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
}
