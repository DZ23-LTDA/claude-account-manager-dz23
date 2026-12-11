Describe 'NUC-07 profile path syntax and reparse safety' {
    BeforeAll {
        $script:CorePath = Join-Path (Split-Path $PSScriptRoot -Parent) 'claude-contas.ps1'
        $script:PowerShellPath = (Get-Command powershell.exe -ErrorAction Stop).Source
        function New-TestWorkspace {
            $parent = Join-Path ([IO.Path]::GetTempPath()) ('dz23-nuc07-' + [guid]::NewGuid().ToString('N'))
            $root = Join-Path $parent 'data'
            New-Item -ItemType Directory -Path $root -Force | Out-Null
            [pscustomobject]@{ Parent = $parent; Root = $root }
        }
        function Invoke-Core([string[]]$Arguments) {
            $all = @('-NoProfile','-ExecutionPolicy','Bypass','-File',$script:CorePath,
                '-TestMode','-Silencioso','-DataRoot',$script:Workspace.Root) + $Arguments
            & $script:PowerShellPath @all 2>&1 | Out-Null
            $LASTEXITCODE
        }
    }
    BeforeEach { $script:Workspace = New-TestWorkspace }
    AfterEach {
        if ($script:Workspace -and (Test-Path -LiteralPath $script:Workspace.Parent)) {
            Remove-Item -LiteralPath $script:Workspace.Parent -Recurse -Force -ErrorAction Stop
        }
    }
    It 'rejects UNC, ADS, 8.3 and reserved Windows path syntax before mutation' {
        $unc = Invoke-Core @('-Adicionar','UNC','-Pasta','\\server\share\perfil')
        $ads = Invoke-Core @('-Adicionar','ADS','-Pasta',(Join-Path $script:Workspace.Root 'perfil:stream'))
        $short = Invoke-Core @('-Adicionar','Curto','-Pasta',(Join-Path $script:Workspace.Root 'PERFIL~1'))
        $reserved = Invoke-Core @('-Adicionar','Reservado','-Pasta',(Join-Path $script:Workspace.Root 'CON'))
        $unc | Should -Be 1
        $ads | Should -Be 1
        $short | Should -Be 1
        $reserved | Should -Be 1
        Test-Path -LiteralPath (Join-Path $script:Workspace.Root 'contas.json') | Should -BeFalse
    }
    It 'keeps reparse-point ancestry blocked by the existing safety gate' {
        $core = Get-Content -LiteralPath $script:CorePath -Raw -Encoding UTF8
        $core | Should -Match '(?i)function Assert-SafeWindowsPathSyntax'
        $core | Should -Match '(?i)Caminhos UNC'
        $core | Should -Match '(?i)ADS'
        $core | Should -Match '(?i)8\.3'
        $core | Should -Match '(?i)Nome reservado'
        $core | Should -Match '(?i)function Test-PathChainHasReparsePoint'
        $core | Should -Match '(?i)function Assert-NoProfileReparsePoints'
    }
}
