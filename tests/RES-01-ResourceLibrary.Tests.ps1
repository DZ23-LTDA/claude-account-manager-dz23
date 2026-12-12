BeforeAll {
    $tool = Join-Path (Split-Path $PSScriptRoot -Parent) 'tools/ResourceLibrary.ps1'
    . $tool
    $script:Root = Join-Path $env:TEMP ('dz23-resource-library-' + [guid]::NewGuid().ToString('N'))
    Initialize-ResourceLibrary $script:Root | Out-Null
}

AfterAll { if (Test-Path -LiteralPath $script:Root) { Remove-Item -LiteralPath $script:Root -Recurse -Force -ErrorAction SilentlyContinue } }

Describe 'RES-01/02/03/04/05/06 central Skills and MCP library' {
    It 'imports a skill, assigns it selectively, and creates a restorable backup' {
        $skill = Join-Path $script:Root 'sample.SKILL.md'
        Set-Content -LiteralPath $skill -Value '# fixture skill`nname: safe-skill' -Encoding UTF8
        $entry = Import-ResourceDefinition -DataRoot $script:Root -Type Skill -SourcePath $skill -Name 'Safe Skill' -Version '1.0.0'
        Set-ResourceAssignment -DataRoot $script:Root -ProfileId 'profile-1' -ResourceId $entry.id | Out-Null
        $archive = Backup-ResourceLibrary $script:Root
        $entry.id | Should -Be 'safe-skill-1.0.0'
        (Get-ResourceCatalog $script:Root).resources.id | Should -Contain $entry.id
        Test-Path -LiteralPath $archive -PathType Leaf | Should -BeTrue
    }

    It 'imports an MCP definition without executing it and rejects secret-bearing fields' {
        $safe = Join-Path $script:Root 'safe-mcp.json'
        Set-Content -LiteralPath $safe -Value '{"name":"fixture","transport":"stdio","command":"fixture.exe","args":["--safe"]}' -Encoding UTF8
        $entry = Import-ResourceDefinition -DataRoot $script:Root -Type MCP -SourcePath $safe -Name 'Fixture MCP' -Version '1.0.0'
        $entry.executable | Should -BeFalse
        $bad = Join-Path $script:Root 'bad-mcp.json'
        Set-Content -LiteralPath $bad -Value '{"name":"bad","apiKey":"must-not-import"}' -Encoding UTF8
        { Import-ResourceDefinition -DataRoot $script:Root -Type MCP -SourcePath $bad -Name 'Bad MCP' -Version '1.0.0' } | Should -Throw '*secret-bearing*'
    }

    It 'detects same-id conflicts and supports rollback restore' {
        $one = Join-Path $script:Root 'one.SKILL.md'; Set-Content -LiteralPath $one -Value 'one' -Encoding UTF8
        $two = Join-Path $script:Root 'two.SKILL.md'; Set-Content -LiteralPath $two -Value 'two' -Encoding UTF8
        Import-ResourceDefinition -DataRoot $script:Root -Type Skill -SourcePath $one -Name 'Conflict' -Version '1.0.0' | Out-Null
        { Import-ResourceDefinition -DataRoot $script:Root -Type Skill -SourcePath $two -Name 'Conflict' -Version '1.0.0' } | Should -Throw '*conflict*'
        $archive = Backup-ResourceLibrary $script:Root
        Set-ResourceAssignment -DataRoot $script:Root -ProfileId 'profile-2' -ResourceId 'conflict-1.0.0' | Out-Null
        Restore-ResourceLibrary -DataRoot $script:Root -ArchivePath $archive | Select-Object -ExpandProperty restored | Should -BeTrue
        $restoredAssignments = ConvertFrom-ResourceJson (Get-ResourceLibraryPaths $script:Root).Assignments
        $restoredAssignments.profiles.PSObject.Properties.Name | Should -Not -Contain 'profile-2'
    }
}
