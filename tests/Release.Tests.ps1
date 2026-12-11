BeforeAll {
    # Static release checks. Runtime behavior must additionally be tested on Windows with Claude Desktop installed.
    $root = Split-Path $PSScriptRoot -Parent
            $core = Join-Path $root 'claude-contas.ps1'
            $gui = Join-Path $root 'claude-contas-gui.ps1'
            $installer = Join-Path $root 'install.ps1'
            $uninstaller = Join-Path $root 'uninstall.ps1'
            $files = @($core,$gui,$installer,$uninstaller,(Join-Path $root 'tools/investigar.ps1'),(Join-Path $root 'tools/gerar-icones.ps1'))
            $coreText = Get-Content $core -Raw -Encoding UTF8
            $guiText = Get-Content $gui -Raw -Encoding UTF8
            $installerText = Get-Content $installer -Raw -Encoding UTF8
            $uninstallerText = Get-Content $uninstaller -Raw -Encoding UTF8
            $issText = Get-Content (Join-Path $root 'installer/DZ23.iss') -Raw -Encoding UTF8
}

Describe 'Claude Contas release integrity' {
    It 'parses every shipped PowerShell entry point' {
        foreach ($file in $files) {
            $tokens = $null; $errors = $null
            [void][System.Management.Automation.Language.Parser]::ParseFile($file,[ref]$tokens,[ref]$errors)
            @($errors).Count | Should -Be 0
        }
    }

    It 'uses the expected release version' {
        $coreText | Should -Match "(?i)\`$ToolVersion\s*=\s*'2\.5\.0'"
        $guiText | Should -Match '(?i)2\.5\.0'
    }

    It 'allocates profile numbers without an arbitrary maximum' {
        $body = [regex]::Match($coreText,'function Get-NextNumero\(\$cfg\) \{(?<body>[\s\S]*?)\n\}').Groups['body'].Value
        $body | Should -Match '(?i)for\s*\(\$n\s*=\s*2;\s*;\s*\$n\+\+\)'
        $body | Should -Not -Match '(?i)MaxNumero|limite de 8|até 8'
    }

    It 'writes configuration through a validated temporary file and keeps a backup' {
        $body = [regex]::Match($coreText,'function Save-Config\(\$cfg\) \{(?<body>[\s\S]*?)\n\}').Groups['body'].Value
        $body | Should -Match '(?i)ConvertFrom-Json'
        $body | Should -Match '(?i)contas\.json\.bak'
        $body | Should -Match '(?i)Move-Item'
    }

    It 'does not materialize a readable backup ZIP on disk before protection' {
        $body = [regex]::Match($coreText,'function Backup-Profile\(\[string\]\$nome\) \{(?<body>[\s\S]*?)\n\}').Groups['body'].Value
        $coreText | Should -Match '(?i)function Protect-BackupBytes'
        $body | Should -Match '(?i)MemoryStream'
        $body | Should -Match '(?i)Protect-BackupBytes \$zipBytes'
        $body | Should -Not -Match '(?i)Protect-BackupFile \$tmp'
        $body | Should -Not -Match '(?i)File\]::Open\(\$tmp'
        $body | Should -Match '(?i)zipMemory\.Length -gt 67108864'
    }

    It 'journals restore transitions and recovers them on next launch' {
        $coreText | Should -Match '(?i)function Write-RestoreJournal'
        $coreText | Should -Match '(?i)function Recover-RestoreJournals'
        $coreText | Should -Match '(?i)PREPARED'
        $coreText | Should -Match '(?i)STAGED'
        $coreText | Should -Match '(?i)SWAPPING'
        $coreText | Should -Match '(?i)COMMITTED'
        $coreText | Should -Match '(?i)CLEANED'
        $coreText | Should -Match '(?i)Recover-RestoreJournals'
        $coreText | Should -Match '(?i)restore-journals'
        $coreText | Should -Match '(?i)Test-PathContains \$_ \$candidate'
        $coreText | Should -Match '(?i)Journal de restauração aponta para cadeia com reparse point'
        $coreText | Should -Match '(?i)maior que 32 MiB'
        $coreText | Should -Match '(?i)AvailableFreeSpace'
        $coreText | Should -Match '(?i)espaço livre insuficiente'
    }

    It 'serializes config writes and rejects stale read-modify-write snapshots' {
        $coreText | Should -Match '(?i)function Enter-ExclusiveFileLock'
        $coreText | Should -Match '(?i)\[IO\.FileShare\]::None'
        $coreText | Should -Match '(?i)contas\.lock'
        $coreText | Should -Match '(?i)ConfigSnapshotHash'
        $coreText | Should -Match '(?i)A configura\u00e7\u00e3o foi alterada por outro processo'
    }

    It 'protects configuration storage from reparse-point redirection' {
        $coreText | Should -Match '(?i)Armazenamento de configuração contém link'
        $coreText | Should -Match '(?i)Arquivo de configuração é um link'
    }

    It 'validates account names loaded from configuration' {
        $coreText | Should -Match '(?i)nome válido e pasta'
        $coreText | Should -Match '(?i)nome da conta principal fora do formato permitido'
        $coreText | Should -Match '(?i)nome reservado'
    }

    It 'normalizes Windows drive roots and detects ancestor/descendant path overlap' {
        $coreText | Should -Match '(?i)function Get-NormalizedPath'
        $coreText | Should -Match '(?i)function Test-PathOverlap'
        $coreText | Should -Match '(?i)function Test-PathContains'
        $coreText | Should -Match '(?i)DirectorySeparatorChar'
        $coreText | Should -Match '(?i)rootPath'
        $coreText | Should -Match '(?i)namespace estendido'
        $coreText | Should -Match '(?i)Test-PathOverlap \$candidate \$existing'
        $coreText | Should -Match '(?i)Test-PathOverlap \$pasta \$existingPath'
        $coreText | Should -Match '(?i)diretório reservado do Claude/Claude Code/Claude Contas'
    }

    It 'rejects profile paths that traverse reparse-point ancestors' {
        $coreText | Should -Match '(?i)function Test-PathChainHasReparsePoint'
        $coreText | Should -Match '(?i)Test-PathChainHasReparsePoint \$candidate'
        $coreText | Should -Match '(?i)Test-PathChainHasReparsePoint \$pasta'
    }

    It 'confirms process termination before destructive operations continue' {
        $body = [regex]::Match($coreText,'function Stop-Tree\(\[int\]\$procId\) \{(?<body>[\s\S]*?)\n\}').Groups['body'].Value
        $body | Should -Match '(?i)Get-CimInstance Win32_Process'
        $body | Should -Match '(?i)CloseMainWindow'
        $body | Should -Match '(?i)Could not confirm cooperative termination'
        $coreText | Should -Not -Match '(?i)taskkill\.exe /PID'
        $coreText | Should -Match '(?i)The instance is still active'
    }

    It 'fails closed when Windows cannot provide Claude process command lines' {
        $body = [regex]::Match($coreText,'function Get-DesktopProcesses \{(?<body>[\s\S]*?)\n\}').Groups['body'].Value
        $body | Should -Match '(?i)Get-CimInstance Win32_Process'
        $body | Should -Match '(?i)ErrorAction Stop'
        $body | Should -Not -Match '(?i)SilentlyContinue'
        $coreText | Should -Match '(?i)não forneceu a linha de comando'
    }

    It 'guards recursive profile deletion to managed locations' {
        $body = [regex]::Match($coreText,'function Invoke-Remover\(\[string\]\$nome\) \{(?<body>[\s\S]*?)\n\}').Groups['body'].Value
        $body | Should -Match '(?i)GetFullPath'
        $body | Should -Match '(?i)ReparsePoint'
        $body | Should -Match '(?i)isManaged'
        $body | Should -Match '(?i)AskYes'
        $body | Should -Match '(?i)Enter-ProfileOperationLock'
        $body | Should -Match '(?i)operationLock\.Dispose'
        $body | Should -Match '(?i)The account was reopened'
    }

    It 'creates SHA-256 manifests and verifies restored profile files before swapping' {
        $coreText | Should -Match '(?i)formatVersion = 3'
        $coreText | Should -Match '(?i)accountId = \$accountId'
        $coreText | Should -Match '(?i)sha256 = \$after'
        $coreText | Should -Match '(?i)SHA-256 divergente após extração'
        $coreText | Should -Match '(?i)SHA-256 divergente no ZIP criado'
        $coreText | Should -Match '(?i)A estrutura do perfil mudou durante o backup'
        $coreText | Should -Match '(?i)formatVersion -notin @\(1,2,3\)'
        $coreText | Should -Match '(?i)deve conter exatamente um manifesto DZ23'
    }

    It 'migrates stable GUID identities for principal and extra profiles' {
        $coreText | Should -Match '(?i)principalGuid'
        $coreText | Should -Match '(?i)accountGuid'
        $coreText | Should -Match '(?i)needsMigration'
        $coreText | Should -Match '(?i)id = \(\[guid\]::NewGuid'
    }

    It 'serializes backup and restore operations with a per-profile exclusive lock' {
        $coreText | Should -Match '(?i)function Enter-ProfileOperationLock'
        $coreText | Should -Match '(?i)Enter-ProfileOperationLock \$folder'
        $coreText | Should -Match '(?i)profile\.lock'
        $coreText | Should -Match '(?i)Outra operação está usando este recurso'
    }

    It 'bounds archive extraction and rejects Windows reserved names and collisions' {
        $coreText | Should -Match '(?i)5368709120'
        $coreText | Should -Match '(?i)10737418240'
        $coreText | Should -Match '(?i)COM\[1-9\]'
        $coreText | Should -Match '(?i)50000'
        $coreText | Should -Match '(?i)50001'
        $coreText | Should -Match '(?i)33554432'
        $coreText | Should -Match '(?i)case-colliding paths'
    }

    It 'preserves legacy v1 restore compatibility' {
        $coreText | Should -Match '(?i)formatVersion -notin @\(1,2,3\)'
        $coreText | Should -Match '(?i)if \(\$formatVersion -ge 2\)'
        $coreText | Should -Match '(?i)if \(\$formatVersion -eq 3\)'
    }

    It 'validates installer sources before replacement and preserves rollback copies' {
        $installerText.IndexOf('ParseFile($candidate') | Should -BeLessThan $installerText.IndexOf('Copy-Item -LiteralPath $local -Destination')
        $installerText | Should -Match '(?i)\[IO\.File\]::Replace'
        $installerText | Should -Match '(?i)rollback'
        $installerText | Should -Match '(?i)previous'
        $installerText | Should -Match '(?i)Install path contains a junction'
    }

    It 'ships a per-user uninstaller that preserves profiles and backups' {
        $uninstallerText | Should -Match '(?i)contas\.json|profiles|backups|preserved'
        $uninstallerText | Should -Match '(?i)Unregister-ScheduledTask'
        $uninstallerText | Should -Match '(?i)Remove-ManagedShortcut'
        $uninstallerText | Should -Not -Match '(?i)Remove-Item.*\$base.*-Recurse'
        $issText | Should -Match '(?is)claude-contas\.ps1.*?DestDir'
    }

    It 'does not present log-derived authentication as live verified status' {
        $guiText | Should -Match '(?i)Login no log'
        $guiText | Should -Match '(?i)Logout no log'
        $guiText | Should -Match '(?i)Não verificado'
        $guiText | Should -Match '(?i)não validado ao vivo'
    }

    It 'reports non-zero GUI operation exit codes instead of displaying success' {
        $guiText | Should -Match '(?i)exitCode -eq 0'
        $guiText | Should -Match '(?i)A operação falhou'
    }


    It 'opens all registered profiles with per-profile process confirmation' {
        $coreText | Should -Match '(?i)function Invoke-AbrirTodas'
        $coreText | Should -Match '(?i)AbrirTodas'
        $coreText | Should -Match '(?i)não confirmado em 10s'
        $coreText | Should -Match '(?i)open-all\.lock'
        $guiText | Should -Match '(?i)OpenAllButton'
        $guiText | Should -Match '(?i)Abrir todos os perfis'
    }
    It 'ships a visual dashboard and installer wiring' {
        Test-Path $gui | Should -Be $true
        $coreText | Should -Match '(?i)claude-contas-gui\.ps1'
        $coreText | Should -Match '(?i)sourceFull.Equals'
        $installerText | Should -Match '(?i)claude-contas-gui\.ps1'
    }

    It 'keeps remote self-update disabled until a trusted DZ23 release channel exists' {
        $coreText | Should -Match '(?i)\$REPO\s*=\s*'''
        $coreText | Should -Match '(?i)Atualiza\u00e7\u00e3o remota (indispon\u00edvel|desabilitada)'
    }
}
