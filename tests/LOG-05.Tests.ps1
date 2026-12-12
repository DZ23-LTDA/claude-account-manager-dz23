$ErrorActionPreference = 'Stop'

Describe 'LOG-05 authentication boundary' {
    It 'records all three provider methods as untested without real credentials' {
        $root = Split-Path $PSScriptRoot -Parent
        $doc = Get-Content (Join-Path $root 'planning\reviews\LOG-05-authentication-matrix.md') -Raw
        foreach ($method in @('Google','magic link','SSO')) { $doc | Should -Match $method }
        ([regex]::Matches($doc, 'NOT_TESTED')).Count | Should -BeGreaterThan 2
        $doc | Should -Match 'Nenhum metodo foi simulado|simulado como sucesso'
    }
}
