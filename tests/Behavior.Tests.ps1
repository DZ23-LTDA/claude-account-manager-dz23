BeforeAll {
    $tokens = $null; $errors = $null
        $ast = [System.Management.Automation.Language.Parser]::ParseFile((Join-Path (Split-Path $PSScriptRoot -Parent) 'claude-contas.ps1'), [ref]$tokens, [ref]$errors)
        if ($errors.Count) { throw 'Core parse failed' }
        foreach ($name in @('Get-NormalizedPath','Test-PathContains','Test-PathOverlap','Get-NextNumero','Get-CorNumero','T')) {
            $node = $ast.Find({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq $name}, $true)
            if (-not $node) { throw "Missing function $name" }
            . ([scriptblock]::Create($node.Extent.Text))
        }
        $UsePT = $false
        $CorNumero = @{ 1 = '#D97757'; 2 = '#2F6FED'; 3 = '#1E9E5A'; 4 = '#8E44CF'; 5 = '#C0392B'; 6 = '#0E8C8C'; 7 = '#B7950B'; 8 = '#5D6D7E'; 9 = '#D63384' }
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
    It 'assigns a deterministic color beyond the original palette' {
        Get-CorNumero 14 | Should -Not -BeNullOrEmpty
    }
}
