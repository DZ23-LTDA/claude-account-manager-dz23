BeforeAll {
    $tokens = $null; $errors = $null
        $ast = [System.Management.Automation.Language.Parser]::ParseFile((Join-Path (Split-Path $PSScriptRoot -Parent) 'claude-contas.ps1'), [ref]$tokens, [ref]$errors)
        if ($errors.Count) { throw 'Core parse failed' }
        foreach ($name in @('Get-NormalizedPath','Test-PathContains','Test-PathOverlap','Get-NextNumero','T')) {
            $node = $ast.Find({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq $name}, $true)
            if (-not $node) { throw "Missing function $name" }
            . ([scriptblock]::Create($node.Extent.Text))
        }
        $UsePT = $false
}

Describe 'Profile path behavior' {
    It 'detects nested paths in both directions' {
        Test-PathOverlap 'C:\Profiles\A' 'C:\Profiles\A\Child' | Should -Be $true
        Test-PathOverlap 'C:\Profiles\A\Child' 'C:\Profiles\A' | Should -Be $true
    }
    It 'does not confuse sibling prefixes' {
        Test-PathOverlap 'C:\Profiles\A' 'C:\Profiles\AB' | Should -Be $false
    }
    It 'compares paths without case sensitivity' {
        Test-PathOverlap 'C:\Profiles\A' 'c:\profiles\a' | Should -Be $true
    }
}
Describe 'Profile capacity' {
    It 'allocates the first free slot after twelve existing profiles' {
        $cfg = [pscustomobject]@{contas = @(2..13 | ForEach-Object { [pscustomobject]@{numero=$_} })}
        Get-NextNumero $cfg | Should -Be 14
    }
}
