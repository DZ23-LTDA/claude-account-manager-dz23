Describe 'SUP-02 pinned CI dependencies' {
    BeforeAll {
        $root = Split-Path $PSScriptRoot -Parent
        $workflow = [IO.File]::ReadAllText((Join-Path $root '.github\workflows\windows-ci.yml'), (New-Object Text.UTF8Encoding($false)))
    }

    It 'pins every GitHub Action reference to a full commit SHA' {
        $uses = [regex]::Matches($workflow, '(?m)^\s*uses:\s*([^\s#]+)\s*#') | ForEach-Object { $_.Groups[1].Value }
        if (@($uses).Count -lt 2) { throw 'Expected at least the checkout and artifact action references.' }
        foreach ($use in $uses) {
            $sha = [regex]::Match($use, '@([0-9a-fA-F]{40})$')
            if (-not $sha.Success) { throw "Action is not pinned to a full SHA: $use" }
        }
    }

    It 'pins Pester and PSScriptAnalyzer module versions' {
        foreach ($version in @('Pester.*RequiredVersion 6\.3\.0', 'PSScriptAnalyzer.*RequiredVersion 1\.25\.0')) {
            if ($workflow -notmatch $version) { throw "Pinned module version missing: $version" }
        }
    }
}
