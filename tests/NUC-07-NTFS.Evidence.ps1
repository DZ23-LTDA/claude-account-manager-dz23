Describe 'NUC-07 real NTFS reparse fixture' {
    It 'rejects a junction, symbolic-link ancestor and real 8.3 short name' {
        $parent = Join-Path $env:TEMP ('dz23-nuc07-ntfs-' + [guid]::NewGuid().ToString('N'))
        $root = Join-Path $parent 'manager'
        $target = Join-Path $parent 'target'
        $junction = Join-Path $parent 'junction'
        $symlink = Join-Path $parent 'symlink'
        $longName = Join-Path $parent 'long-profile-name-for-83-fixture'
        try {
            New-Item -ItemType Directory -Path $root,$target,$longName -Force | Out-Null
            New-Item -ItemType Junction -Path $junction -Target $target -ErrorAction Stop | Out-Null
            try { New-Item -ItemType SymbolicLink -Path $symlink -Target $target -ErrorAction Stop | Out-Null }
            catch { throw "NTFS symbolic-link fixture unavailable: $($_.Exception.Message)" }
            $core = Join-Path (Split-Path $PSScriptRoot -Parent) 'claude-contas.ps1'
            $ps = (Get-Command powershell.exe -ErrorAction Stop).Source
            $args = @('-NoProfile','-ExecutionPolicy','Bypass','-File',$core,'-TestMode','-Silencioso','-DataRoot',$root)
            & $ps @args '-Adicionar' 'Junction' '-Pasta' (Join-Path $junction 'profile') 2>&1 | Out-Null
            $junctionExit = $LASTEXITCODE
            & $ps @args '-Adicionar' 'Symlink' '-Pasta' (Join-Path $symlink 'profile') 2>&1 | Out-Null
            $symlinkExit = $LASTEXITCODE
            $shortPath = ((cmd.exe /c ('for %I in ("{0}") do @echo %~sI' -f $longName)) | Select-Object -First 1).Trim()
            if ([string]::IsNullOrWhiteSpace($shortPath) -or $shortPath -eq $longName) {
                throw 'NTFS 8.3 short-name fixture unavailable on this volume.'
            }
            & $ps @args '-Adicionar' 'Short83' '-Pasta' $shortPath 2>&1 | Out-Null
            $shortExit = $LASTEXITCODE
            $junctionExit | Should -Be 1
            $symlinkExit | Should -Be 1
            $shortExit | Should -Be 1
        } finally {
            if (Test-Path -LiteralPath $parent) { Remove-Item -LiteralPath $parent -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
}
