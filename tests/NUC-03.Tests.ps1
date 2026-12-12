$ErrorActionPreference = 'Stop'

Describe 'NUC-03 profile capacity behavior' {
    BeforeAll {
        $tokens = $null; $errors = $null
        $corePath = Join-Path (Split-Path $PSScriptRoot -Parent) 'claude-contas.ps1'
        $ast = [System.Management.Automation.Language.Parser]::ParseFile($corePath, [ref]$tokens, [ref]$errors)
        if ($errors.Count) { throw 'Core parse failed' }
        foreach ($name in @('Get-NextNumero','Get-CorNumero')) {
            $node = $ast.Find({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq $name }, $true)
            if (-not $node) { throw "Missing function $name" }
            . ([scriptblock]::Create($node.Extent.Text))
        }
        $script:CorNumero = @{ 1 = '#D97757'; 2 = '#2F6FED'; 3 = '#1E9E5A'; 4 = '#8E44CF'; 5 = '#C0392B'; 6 = '#0E8C8C'; 7 = '#B7950B'; 8 = '#5D6D7E'; 9 = '#D63384' }
    }

    It 'allocates the first free slot after twelve existing profiles' {
        $cfg = [pscustomobject]@{ contas = @(2..13 | ForEach-Object { [pscustomobject]@{ numero = $_ } }) }
        Get-NextNumero $cfg | Should -Be 14
    }

    It 'assigns a deterministic color beyond the original palette' {
        $first = Get-CorNumero 14
        $second = Get-CorNumero 14
        $first | Should -Not -BeNullOrEmpty
        $second | Should -Be $first
    }
}
