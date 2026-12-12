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

    It 'rejects secret-like values in MCP arguments and Skill content before persistence' {
        $badMcp = Join-Path $script:Root 'bad-value-mcp.json'
        Set-Content -LiteralPath $badMcp -Value '{"name":"bad-value","command":"fixture.exe","args":["--api-key=fixture-secret-value"]}' -Encoding UTF8
        { Import-ResourceDefinition -DataRoot $script:Root -Type MCP -SourcePath $badMcp -Name 'Bad Value MCP' -Version '1.0.0' } | Should -Throw '*secret-like*'

        $badSkill = Join-Path $script:Root 'bad-value.SKILL.md'
        Set-Content -LiteralPath $badSkill -Value 'provider_api_key=fixture-secret-value' -Encoding UTF8
        { Import-ResourceDefinition -DataRoot $script:Root -Type Skill -SourcePath $badSkill -Name 'Bad Value Skill' -Version '1.0.0' } | Should -Throw '*secret-like*'
        (Get-ResourceCatalog $script:Root).resources.id | Should -Not -Contain 'bad-value-mcp-1.0.0'
        (Get-ResourceCatalog $script:Root).resources.id | Should -Not -Contain 'bad-value-skill-1.0.0'
    }

    It 'detects same-id conflicts and supports rollback restore' {
        $one = Join-Path $script:Root 'one.SKILL.md'; Set-Content -LiteralPath $one -Value 'one' -Encoding UTF8
        $two = Join-Path $script:Root 'two.SKILL.md'; Set-Content -LiteralPath $two -Value 'two' -Encoding UTF8
        $entry = Import-ResourceDefinition -DataRoot $script:Root -Type Skill -SourcePath $one -Name 'Conflict' -Version '1.0.0'
        $definitionPath = Join-Path (Get-ResourceLibraryPaths $script:Root).Definitions $entry.definition
        $before = (Get-FileHash -LiteralPath $definitionPath -Algorithm SHA256).Hash
        { Import-ResourceDefinition -DataRoot $script:Root -Type Skill -SourcePath $two -Name 'Conflict' -Version '1.0.0' } | Should -Throw '*conflict*'
        (Get-FileHash -LiteralPath $definitionPath -Algorithm SHA256).Hash | Should -Be $before
        $archive = Backup-ResourceLibrary $script:Root
        Set-ResourceAssignment -DataRoot $script:Root -ProfileId 'profile-2' -ResourceId 'conflict-1.0.0' | Out-Null
        Restore-ResourceLibrary -DataRoot $script:Root -ArchivePath $archive | Select-Object -ExpandProperty restored | Should -BeTrue
        $restoredAssignments = ConvertFrom-ResourceJson (Get-ResourceLibraryPaths $script:Root).Assignments
        $restoredAssignments.profiles.PSObject.Properties.Name | Should -Not -Contain 'profile-2'
    }

    It 'publishes assignment JSON atomically without leaving temporary state' {
        Set-ResourceAssignment -DataRoot $script:Root -ProfileId 'atomic-profile' -ResourceId 'safe-skill-1.0.0' | Out-Null
        $paths = Get-ResourceLibraryPaths $script:Root
        $assignments = ConvertFrom-ResourceJson $paths.Assignments
        @($assignments.profiles.'atomic-profile') | Should -Contain 'safe-skill-1.0.0'
        @(Get-ChildItem -LiteralPath $paths.Root -Filter 'assignments.json.tmp-*' -File -ErrorAction SilentlyContinue).Count | Should -Be 0
    }

    It 'rejects archive traversal before extraction' {
        $archive = Join-Path $script:Root 'unsafe-resource-library.zip'
        $stream = [IO.File]::Open($archive, [IO.FileMode]::Create)
        $zip = [IO.Compression.ZipArchive]::new($stream, [IO.Compression.ZipArchiveMode]::Create, $false)
        try {
            $entry = $zip.CreateEntry('../outside-resource-library.txt')
            $writer = [IO.StreamWriter]::new($entry.Open())
            try { $writer.Write('must not extract') } finally { $writer.Dispose() }
        } finally {
            $zip.Dispose(); $stream.Dispose()
        }
        { Restore-ResourceLibrary -DataRoot $script:Root -ArchivePath $archive } | Should -Throw '*Unsafe resource library archive entry*'
        Test-Path -LiteralPath (Join-Path (Split-Path $script:Root -Parent) 'outside-resource-library.txt') | Should -BeFalse
    }

    It 'fails closed when another library operation holds the exclusive lock' {
        $paths = Get-ResourceLibraryPaths $script:Root
        $lockPath = Join-Path $paths.Root 'resource-library.lock'
        $stream = [IO.File]::Open($lockPath, [IO.FileMode]::OpenOrCreate, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
        try {
            { Set-ResourceAssignment -DataRoot $script:Root -ProfileId 'busy-profile' -ResourceId 'safe-skill-1.0.0' } | Should -Throw '*busy*'
        } finally { $stream.Dispose() }
    }
}
