Describe 'SEG-04 per-user data ACL without elevation' {
    It 'protects every managed disposable data directory for the current user' {
        $root = Split-Path $PSScriptRoot -Parent
        $isolated = Join-Path ([IO.Path]::GetTempPath()) ('dz23-seg04-' + [guid]::NewGuid().ToString('N'))
        try {
            New-Item -ItemType Directory -Path $isolated -Force | Out-Null
            . (Join-Path $root 'claude-contas.ps1') -Versao -DataRoot $isolated -TestMode -Idioma en | Out-Null
            Invoke-TestRootDiagnostics | Out-Null

            $identity = [Security.Principal.WindowsIdentity]::GetCurrent().Name
            $directories = @(
                $Base,
                $PerfisDir,
                $BackupDir,
                $DefaultProfileDir,
                $SkillDir,
                (Join-Path $Base 'locks'),
                (Join-Path $Base 'restore-journals')
            )
            foreach ($directory in $directories) {
                $acl = Get-Acl -LiteralPath $directory -ErrorAction Stop
                $current = @($acl.Access | Where-Object {
                    $_.IdentityReference.Value -eq $identity -and
                    $_.AccessControlType -eq [System.Security.AccessControl.AccessControlType]::Allow -and
                    $_.FileSystemRights -match 'FullControl'
                })
                $others = @($acl.Access | Where-Object { $_.IdentityReference.Value -ne $identity })
                if ($current.Count -eq 0) { throw "Current user lacks FullControl on $directory" }
                if ($others.Count -ne 0) { throw "Unexpected ACL identities on $directory" }
            }
        } finally {
            if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }

    It 'does not request elevation or touch a real profile/process' {
        $root = Split-Path $PSScriptRoot -Parent
        $core = [IO.File]::ReadAllText((Join-Path $root 'claude-contas.ps1'), (New-Object Text.UTF8Encoding($false)))
        if ($core -match '(?i)#requires\s+-runasadministrator|Start-Process\s+.*-Verb\s+RunAs') {
            throw 'Core requests administrator elevation.'
        }
        if ($core -notmatch '(?m)^function Ensure-PrivateDataDirectoryAcl') {
            throw 'Per-user data ACL helper is missing.'
        }
    }
}
