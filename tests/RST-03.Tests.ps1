Describe 'RST-03 private staging' {
    It 'applies and verifies a user-only ACL on a same-volume staging directory' {
        $root = Split-Path $PSScriptRoot -Parent
        $isolated = Join-Path $env:TEMP ('dz23-rst03-' + [guid]::NewGuid().ToString('N'))
        try {
            New-Item -ItemType Directory -Path $isolated -Force | Out-Null
            . (Join-Path $root 'claude-contas.ps1') -Versao -DataRoot $isolated -Idioma en | Out-Null
            $stage = Join-Path $isolated 'profile.restore-stage'
            New-Item -ItemType Directory -Path $stage -Force | Out-Null
            Set-PrivateStagingAcl $stage
            $identity = [Security.Principal.WindowsIdentity]::GetCurrent().Name
            $acl = Get-Acl -LiteralPath $stage
            if (@($acl.Access | Where-Object { $_.IdentityReference.Value -eq $identity -and $_.FileSystemRights -match 'FullControl' }).Count -eq 0) {
                throw 'Current user does not have verified full control on staging.'
            }
            $core = [IO.File]::ReadAllText((Join-Path $root 'claude-contas.ps1'), (New-Object Text.UTF8Encoding($false)))
            if ($core -notmatch '(?i)Set-PrivateStagingAcl \$stage') { throw 'Restore does not protect its staging directory.' }
        } finally {
            if (Test-Path -LiteralPath $isolated) { Remove-Item -LiteralPath $isolated -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
}
