Describe 'UPD-01 no raw remote script distribution path' {
    It 'keeps source, shortcuts and documentation free of raw script URLs' {
        $root = Split-Path $PSScriptRoot -Parent
        $files = @(
            Get-ChildItem -LiteralPath $root -File -Include '*.ps1','*.psm1','*.psd1','*.md','*.txt' -Recurse |
                Where-Object { $_.FullName -notmatch '\\release\\|\\planning\\|\\.git\\' }
        )
        $forbidden = '(?i)raw\.githubusercontent\.com|github\.com\/[^ \r\n]+\/raw\/|curl\s+https?://[^ \r\n]+\.ps1|irm\s+https?://[^ \r\n]+\.ps1'
        foreach ($file in $files) {
            $text = Get-Content -LiteralPath $file.FullName -Raw -Encoding UTF8
            if ($text -match $forbidden) { throw "Raw remote script path found in $($file.FullName)." }
        }
        $core = Get-Content -LiteralPath (Join-Path $root 'claude-contas.ps1') -Raw -Encoding UTF8
        if ($core -notmatch '(?m)^\s*\$REPO_RAW\s*=\s*''''\s*$') { throw 'Remote raw repository variable is not fail-closed.' }
        if ($core -notmatch '(?i)Update-Tool.*indispon|Atualiza.{0,20}remota.{0,20}indispon|remote update unavailable') { throw 'Disabled update state is not documented in the core.' }
    }
}
