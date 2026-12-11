Describe 'SUP-01 repository, license, SemVer and changelog reconciliation' {
    BeforeAll {
        $root = Split-Path $PSScriptRoot -Parent
        $utf8 = New-Object Text.UTF8Encoding($false)
        $core = [IO.File]::ReadAllText((Join-Path $root 'claude-contas.ps1'), $utf8)
        $changelog = [IO.File]::ReadAllText((Join-Path $root 'CHANGELOG.md'), $utf8)
        $license = [IO.File]::ReadAllText((Join-Path $root 'LICENSE'), $utf8)
        $status = [IO.File]::ReadAllText((Join-Path $root 'planning\STATUS.md'), $utf8)
        $readmePt = [IO.File]::ReadAllText((Join-Path $root 'README.pt-BR.md'), $utf8)
        $readmeEn = [IO.File]::ReadAllText((Join-Path $root 'README.md'), $utf8)
        $review = [IO.File]::ReadAllText((Join-Path $root 'planning\reviews\SUP-01-repository-review.md'), $utf8)
    }

    It 'has a SemVer core version, MIT license and current changelog entry' {
        if (-not $core.Contains('$ToolVersion = ''2.5.0''')) { throw 'Core version is not SemVer 2.5.0.' }
        if ($changelog -notmatch '(?m)^## 2\.5\.0') { throw 'Changelog has no current 2.5.0 entry.' }
        if ($license -notmatch '(?i)MIT License') { throw 'MIT license text is missing.' }
        if (-not (Test-Path -LiteralPath (Join-Path $root '.git'))) { throw 'Git repository metadata is missing.' }
    }

    It 'labels inherited 2.4.x notes as historical and reconciles V2 planning docs' {
        foreach ($text in @($readmePt, $readmeEn)) {
            if ($text -notmatch '(?i)hist') { throw 'A README does not label inherited notes as historical.' }
        }
        if ($status -notmatch '(?i)V3.*fonte de verdade|V3.*source of truth') { throw 'V3 source-of-truth boundary is missing.' }
        if ($review -notmatch 'DOCUMENTO_RECONCILIADO_COM_LIMITACOES') { throw 'SUP-01 review marker is missing.' }
    }
}
