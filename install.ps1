# Claude Contas - transactional local installer / instalador local transacional
# Run in Windows PowerShell 5.1. Extract the complete ZIP before running.
# Re-running repairs shortcuts and preserves account data.

& {
    $ErrorActionPreference = 'Stop'
    $base = Join-Path $env:LOCALAPPDATA 'ClaudeContas'
    $dest = Join-Path $base 'claude-contas.ps1'
    $guiDest = Join-Path $base 'claude-contas-gui.ps1'
    $pt = (Get-Culture).Name -like 'pt*'
    function T($a, $b) { if ($pt) { [regex]::Unescape($a) } else { $b } }

    $stageCore = $null
    $stageGui = $null
    $previousCore = Join-Path $base 'claude-contas.ps1.previous'
    $previousGui = Join-Path $base 'claude-contas-gui.ps1.previous'
    $hadCore = Test-Path -LiteralPath $dest
    $hadGui = Test-Path -LiteralPath $guiDest
    $coreReplaced = $false
    $guiReplaced = $false

    try {
        Write-Host ''
        Write-Host 'Claude Contas' -ForegroundColor Cyan
        Write-Host (T 'Validando pacote e instalação...' 'Validating package and installation...')

        $pkg = Get-AppxPackage -ErrorAction SilentlyContinue | Where-Object { $_.Name -like '*Claude*' -and $_.Publisher -like '*Anthropic*' } | Select-Object -First 1
        $alias = Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\claude-desktop.exe'
        if (-not $pkg -and -not (Test-Path $alias) -and -not (Test-Path (Join-Path $env:LOCALAPPDATA 'AnthropicClaude\claude.exe'))) {
            Write-Host (T 'O Claude Desktop não está instalado. Instale em https://claude.com/download, abra uma vez e rode este instalador novamente.' 'Claude Desktop is not installed. Install it from https://claude.com/download, open it once and run this installer again.') -ForegroundColor Yellow
            throw "Claude Desktop ausente."
        }

        $local = if ($PSScriptRoot) { Join-Path $PSScriptRoot 'claude-contas.ps1' } else { $null }
        $localGui = if ($PSScriptRoot) { Join-Path $PSScriptRoot 'claude-contas-gui.ps1' } else { $null }
        if (-not $local -or -not (Test-Path -LiteralPath $local -PathType Leaf) -or
            -not $localGui -or -not (Test-Path -LiteralPath $localGui -PathType Leaf)) {
            throw (T 'Pacote incompleto. Extraia o ZIP inteiro e execute install.ps1 dentro da pasta extraída.' 'Incomplete package. Extract the full ZIP and run install.ps1 from the extracted folder.')
        }

        # Parse source files before touching the currently installed scripts.
        foreach ($candidate in @($local, $localGui)) {
            $tokens = $null; $parseErrors = $null
            [void][System.Management.Automation.Language.Parser]::ParseFile($candidate, [ref]$tokens, [ref]$parseErrors)
            if (@($parseErrors).Count -gt 0) { throw (T "Arquivo PowerShell inválido: $candidate" "Invalid PowerShell file: $candidate") }
        }

        # Do not install through a redirected LocalAppData/ClaudeContas path.
        $probe = [IO.Path]::GetFullPath($base)
        $volumeRoot = [IO.Path]::GetPathRoot($probe)
        while ($probe) {
            if (Test-Path -LiteralPath $probe) {
                $probeItem = Get-Item -LiteralPath $probe -Force -ErrorAction Stop
                if ($probeItem.Attributes -band [IO.FileAttributes]::ReparsePoint) {
                    throw (T 'O caminho de instalação contém junction/link/reparse point. Instalação bloqueada.' 'Install path contains a junction/link/reparse point. Installation blocked.')
                }
            }
            if ($probe.TrimEnd([char]'').Equals($volumeRoot.TrimEnd([char]''), [StringComparison]::OrdinalIgnoreCase)) { break }
            $parent = [IO.Directory]::GetParent($probe)
            if (-not $parent) { break }
            $probe = $parent.FullName
        }
        New-Item -ItemType Directory -Path $base -Force | Out-Null
        $baseItem = Get-Item -LiteralPath $base -Force -ErrorAction Stop
        if ($baseItem.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'O diretório de instalação foi substituído por reparse point.' }
        foreach ($protectedFile in @($dest, $guiDest, $previousCore, $previousGui)) {
            if (Test-Path -LiteralPath $protectedFile) {
                $protectedItem = Get-Item -LiteralPath $protectedFile -Force -ErrorAction Stop
                if ($protectedItem.Attributes -band [IO.FileAttributes]::ReparsePoint) {
                    throw (T 'Um arquivo de instalação/rollback é um link/reparse point. Instalação bloqueada.' 'An install/rollback file is a link/reparse point. Installation blocked.')
                }
            }
        }
        $stageCore = Join-Path $base ('core.stage-' + [guid]::NewGuid().ToString('N') + '.ps1')
        $stageGui = Join-Path $base ('gui.stage-' + [guid]::NewGuid().ToString('N') + '.ps1')
        Copy-Item -LiteralPath $local -Destination $stageCore -ErrorAction Stop
        Copy-Item -LiteralPath $localGui -Destination $stageGui -ErrorAction Stop

        foreach ($candidate in @($stageCore, $stageGui)) {
            $tokens = $null; $parseErrors = $null
            [void][System.Management.Automation.Language.Parser]::ParseFile($candidate, [ref]$tokens, [ref]$parseErrors)
            if (@($parseErrors).Count -gt 0) { throw (T "Arquivo de estágio inválido: $candidate" "Invalid staged file: $candidate") }
        }

        # Preserve last-known-good scripts before replacing either component.
        if ($hadCore) { Copy-Item -LiteralPath $dest -Destination $previousCore -Force -ErrorAction Stop }
        if ($hadGui) { Copy-Item -LiteralPath $guiDest -Destination $previousGui -Force -ErrorAction Stop }

        if ($hadCore) { [IO.File]::Replace($stageCore, $dest, $null, $true) }
        else { Move-Item -LiteralPath $stageCore -Destination $dest -ErrorAction Stop }
        $stageCore = $null
        $coreReplaced = $true

        if ($hadGui) { [IO.File]::Replace($stageGui, $guiDest, $null, $true) }
        else { Move-Item -LiteralPath $stageGui -Destination $guiDest -ErrorAction Stop }
        $stageGui = $null
        $guiReplaced = $true

        Unblock-File -LiteralPath $dest -ErrorAction SilentlyContinue
        Unblock-File -LiteralPath $guiDest -ErrorAction SilentlyContinue

        foreach ($candidate in @($dest, $guiDest)) {
            $tokens = $null; $parseErrors = $null
            [void][System.Management.Automation.Language.Parser]::ParseFile($candidate, [ref]$tokens, [ref]$parseErrors)
            if (@($parseErrors).Count -gt 0) { throw (T "Falha de validação após instalação: $candidate" "Post-install validation failed: $candidate") }
        }

        Write-Host (T 'Arquivos instalados e validados. Configurações e perfis existentes serão preservados.' 'Files installed and validated. Existing settings and profiles will be preserved.') -ForegroundColor Green
        & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $dest -Instalar
        $childExit = $LASTEXITCODE
        if ($childExit -ne 0) {
            throw (T "A configuração do aplicativo falhou (código $childExit)." "Application setup failed (exit code $childExit).")
        }

        Write-Host ''
        Write-Host (T 'Instalação concluída. Como usar:' 'Installation complete. How to use:') -ForegroundColor Green
        Write-Host (T '  - Cada conta tem um atalho "Claude - <nome>" na Área de Trabalho e no menu Iniciar.' '  - Each account has a "Claude - <name>" shortcut on the Desktop and Start menu.')
        Write-Host (T '  - Todas podem ficar abertas ao mesmo tempo, se a versão do Claude aceitar perfis separados.' '  - They can stay open simultaneously if the installed Claude version supports separate profiles.')
        Write-Host (T '  - Para gerenciar: menu Iniciar > "Claude Contas - Painel".' '  - To manage: Start menu > "Claude Contas - Painel".')
    } catch {
        Write-Host ''
        Write-Host (T 'Falha na instalação: ' 'Installation failed: ') -ForegroundColor Red
        Write-Host $_.Exception.Message -ForegroundColor Red
        # Roll back the pair so the launcher and core cannot be left on mismatched versions.
        try {
            if ($coreReplaced) {
                if ($hadCore -and (Test-Path -LiteralPath $previousCore)) { Copy-Item -LiteralPath $previousCore -Destination $dest -Force -ErrorAction Stop }
                elseif (-not $hadCore -and (Test-Path -LiteralPath $dest)) { Remove-Item -LiteralPath $dest -Force -ErrorAction Stop }
            }
            if ($guiReplaced) {
                if ($hadGui -and (Test-Path -LiteralPath $previousGui)) { Copy-Item -LiteralPath $previousGui -Destination $guiDest -Force -ErrorAction Stop }
                elseif (-not $hadGui -and (Test-Path -LiteralPath $guiDest)) { Remove-Item -LiteralPath $guiDest -Force -ErrorAction Stop }
            }
            Write-Host (T 'A versão anterior foi restaurada quando havia uma instalação prévia.' 'The previous version was restored when a prior installation existed.') -ForegroundColor Yellow
        } catch {
            Write-Host (T 'ATENÇÃO: rollback automático incompleto. Preserve os arquivos .previous e o log antes de tentar novamente.' 'WARNING: automatic rollback incomplete. Preserve the .previous files and log before retrying.') -ForegroundColor Red
            Write-Host $_.Exception.Message -ForegroundColor Red
        }
        Write-Host (T 'Consulte BUILD-REPORT.md e docs/WINDOWS-VALIDATION.md.' 'See BUILD-REPORT.md and docs/WINDOWS-VALIDATION.md.')
        exit 1
    } finally {
        if ($stageCore -and (Test-Path -LiteralPath $stageCore)) { Remove-Item -LiteralPath $stageCore -Force -ErrorAction SilentlyContinue }
        if ($stageGui -and (Test-Path -LiteralPath $stageGui)) { Remove-Item -LiteralPath $stageGui -Force -ErrorAction SilentlyContinue }
    }
}
