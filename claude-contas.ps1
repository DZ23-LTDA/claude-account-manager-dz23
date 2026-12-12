#Requires -Version 5.1
<#
.SYNOPSIS
    Claude Contas - several Claude Desktop accounts side by side on Windows.
    Claude Contas - várias contas do Claude Desktop lado a lado no Windows.

.DESCRIPTION
    Each extra account is a separate data folder opened with --user-data-dir.
    The app is started through the version-independent alias claude-desktop.exe
    that the Claude MSIX package registers, so app updates do not break the
    shortcuts. Run without parameters for the interactive menu.

.EXAMPLE
    claude-contas.ps1                                  # interactive menu
    claude-contas.ps1 -Instalar                        # guided install (asks everything)
    claude-contas.ps1 -Instalar -Sim -Contas "Trabalho,Cliente" -Icones logo -Agendar "12:00" -ComSkill -SemEntrar
                                                       # install without questions (used by PROMPT.md)
    claude-contas.ps1 -Abrir Trabalho                  # open an account (what the shortcuts do)
    claude-contas.ps1 -AbrirTodas                     # open all registered profiles
    claude-contas.ps1 -Backup Trabalho                 # create a protected local profile archive
    claude-contas.ps1 -Restaurar Trabalho -De <zip>    # restore a profile archive (Claude must be closed)
    claude-contas.ps1 -Entrar Trabalho                 # guided sign-in for an account
    claude-contas.ps1 -Diagnostico                     # health report
    claude-contas.ps1 -Backup Trabalho                 # backup a closed profile
    claude-contas.ps1 -Restaurar Trabalho -De <zip>    # restore from managed backup directory
    claude-contas.ps1 -Testar                          # live self-test with a throwaway folder
    claude-contas.ps1 -Reparar                         # rebuild shortcuts and icons
    claude-contas.ps1 -Atualizar                       # update this tool from GitHub
    claude-contas.ps1 -Agendar "12:00,18:30"           # automatic maintenance at logon + these times
    claude-contas.ps1 -Desagendar                      # remove the scheduled task
    claude-contas.ps1 -Renomear Work -Para Trabalho    # rename an account (sign-in is kept)
    claude-contas.ps1 -Idioma en                       # force English (or pt); also CLAUDE_CONTAS_IDIOMA
    claude-contas.ps1 -Manutencao                      # what the scheduled task runs
#>
[CmdletBinding()]
param(
    [string]$Abrir,
    [switch]$AbrirTodas,
    [string]$Fechar,
    [string]$Entrar,
    [string]$Adicionar,
    [string]$Importar,
    [string]$Remover,
    [string]$Renomear,
    [string]$Reordenar,
    [string]$Para,
    [int]$Posicao,
    [string]$Pasta,
    [string]$Backup,
    [string]$Restaurar,
    [string]$De,
    [switch]$Diagnostico,
    [switch]$ExportarDiagnostico,
    [string]$SaidaDiagnostico,
    [switch]$Testar,
    [switch]$Reparar,
    [switch]$Atualizar,
    [switch]$Instalar,
    [switch]$Manutencao,
    [string]$Agendar,
    [switch]$Desagendar,
    [string]$Contas,
    [ValidateSet('', 'logo', 'numerado')][string]$Icones = '',
    [string]$NomePrincipal,
    [switch]$ComSkill,
    [switch]$SemSkill,
    [switch]$SemAgendador,
    [switch]$SemEntrar,
    [switch]$Sim,
    [switch]$ExcluirDados,
    [switch]$ConfirmarExclusao,
    [switch]$Silencioso,
    # Optional isolated root for tests and disposable installations. When omitted,
    # the historical per-user locations below remain unchanged for compatibility.
    [string]$DataRoot,
    [switch]$TestMode,
    [ValidateSet('', 'pt', 'en')][string]$Idioma = '',
    [switch]$Versao
)

$ErrorActionPreference = 'Stop'
$ToolVersion = '2.5.0'
# Intentionally disabled until a DZ23-owned release repository and signed release process exist.
$REPO     = ''
$REPO_RAW = ''

$UsingDataRoot = -not [string]::IsNullOrWhiteSpace($DataRoot)
if ($TestMode -and -not $UsingDataRoot) { throw 'TestMode requires an explicit DataRoot.' }
if ($TestMode) {
    $tempRoot = [IO.Path]::GetFullPath($env:TEMP).TrimEnd('\') + '\'
    $candidateRoot = [IO.Path]::GetFullPath($DataRoot).TrimEnd('\') + '\'
    if (-not $candidateRoot.StartsWith($tempRoot, [StringComparison]::OrdinalIgnoreCase)) {
        throw 'TestMode DataRoot must be inside the current user TEMP directory.'
    }
    if ($Entrar -or $Backup -or $Restaurar -or $Reparar -or $Atualizar -or $Instalar -or $Agendar -or $Desagendar -or $Manutencao -or $Testar) {
        throw 'TestMode blocks operations that interact with the real Claude app, Windows tasks, backups, or sign-in.'
    }
}
$Base        = if ($UsingDataRoot) { [IO.Path]::GetFullPath($DataRoot) } else { Join-Path $env:LOCALAPPDATA 'ClaudeContas' }
$Via01DataRoot = $null
$Via01DataRootSource = 'not-detected'

function Get-Via01DataRoot {
    $candidates = New-Object System.Collections.Generic.List[object]
    $fixture = [string]$env:CLAUDE_CONTAS_VIA_DATA_ROOT
    if ($TestMode -and -not [string]::IsNullOrWhiteSpace($fixture)) {
        $fixtureFull = [IO.Path]::GetFullPath($fixture)
        $tempRoot = [IO.Path]::GetFullPath($env:TEMP).TrimEnd('\') + '\'
        if (-not $fixtureFull.StartsWith($tempRoot, [StringComparison]::OrdinalIgnoreCase)) {
            throw 'CLAUDE_CONTAS_VIA_DATA_ROOT em TestMode deve estar dentro de TEMP.'
        }
        $candidates.Add([pscustomobject]@{ Path = $fixtureFull; Source = 'test-fixture'; Priority = 100 })
    }

    if (-not $TestMode) {
        # A running instance can explicitly identify its data root. This is read-only
        # inspection; no Claude process is started, stopped, or modified.
        try {
            $processes = @(Get-CimInstance Win32_Process -Filter "Name='claude.exe'" -ErrorAction Stop)
            foreach ($process in $processes) {
                $commandLine = [string]$process.CommandLine
                if ($commandLine -match '(?i)--user-data-dir=(?:"([^"]+)"|(\S+))') {
                    $explicit = if ($Matches[1]) { $Matches[1] } else { $Matches[2] }
                    if ($explicit) { $candidates.Add([pscustomobject]@{ Path = [IO.Path]::GetFullPath($explicit); Source = 'process-argument'; Priority = 90 }) }
                }
            }
        } catch {
            # Discovery remains possible from filesystem markers; diagnostics reports
            # the absence rather than treating process inspection as proof.
        }

        $local = [Environment]::GetFolderPath('LocalApplicationData')
        $roaming = [Environment]::GetFolderPath('ApplicationData')
        foreach ($item in @(
                [pscustomobject]@{ Path = (Join-Path $roaming 'Claude'); Source = 'appdata-roaming'; Priority = 20 },
                [pscustomobject]@{ Path = (Join-Path $local 'Claude'); Source = 'localappdata'; Priority = 10 }
            )) { $candidates.Add($item) }
    }

    $scored = foreach ($candidate in $candidates) {
        $path = [IO.Path]::GetFullPath([string]$candidate.Path).TrimEnd('\')
        if (-not (Test-Path -LiteralPath $path -PathType Container)) { continue }
        $markers = @('Preferences', 'Local State', 'Local Storage', 'Network', 'logs')
        $hits = @($markers | Where-Object { Test-Path -LiteralPath (Join-Path $path $_) })
        if ($candidate.Source -eq 'test-fixture' -and $hits.Count -eq 0) { throw 'A fixture VIA-01 precisa conter pelo menos um marcador do Claude.' }
        if ($hits.Count -gt 0 -or $candidate.Priority -ge 90) {
            [pscustomobject]@{ Path = $path; Source = [string]$candidate.Source; Score = ([int]$candidate.Priority + $hits.Count); Markers = $hits }
        }
    }
    $best = @($scored | Sort-Object Score -Descending)
    if ($best.Count -eq 0) { return $null }
    $top = $best | Select-Object -First 1
    $ties = @($best | Where-Object { $_.Score -eq $top.Score -and $_.Path -ne $top.Path })
    if ($ties.Count -gt 0) { throw 'VIA-01 encontrou mais de um diretório de dados efetivo com a mesma evidência.' }
    return $top
}

$via = Get-Via01DataRoot
if ($via) {
    $Via01DataRoot = $via.Path
    $Via01DataRootSource = $via.Source
}
$ScriptPath  = Join-Path $Base 'claude-contas.ps1'
$ConfigFile  = Join-Path $Base 'contas.json'
$LogFile     = Join-Path $Base 'claude-contas.log'
$IconDir     = Join-Path $Base 'icones'
$PerfisDir   = if ($UsingDataRoot) { Join-Path $Base 'perfis' } else { Join-Path $env:USERPROFILE 'ClaudeContas' }
$BackupDir   = Join-Path $Base 'backups'
$DefaultProfileDir = if ($TestMode -and -not $Via01DataRoot) { Join-Path $Base 'principal' } else { $Via01DataRoot }
$AliasPath   = if ($TestMode) { Join-Path $Base 'bin\claude-desktop.exe' } else { Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\claude-desktop.exe' }
$TaskName    = 'Claude Contas - Manutencao'
$SkillDir    = if ($UsingDataRoot) { Join-Path $Base 'skill' } else { Join-Path $env:USERPROFILE '.claude\skills\claude-contas' }
# Account colors by number. 1 = main account (Claude orange).
$CorNumero   = @{ 1 = '#D97757'; 2 = '#2F6FED'; 3 = '#1E9E5A'; 4 = '#8E44CF'; 5 = '#C0392B'
                  6 = '#0E8C8C'; 7 = '#B7950B'; 8 = '#5D6D7E'; 9 = '#D63384' }
function Get-CorNumero([int]$numero) {
    if ($CorNumero.ContainsKey($numero)) { return $CorNumero[$numero] }
    $palette = @('#2F6FED','#1E9E5A','#8E44CF','#C0392B','#0E8C8C','#B7950B','#5D6D7E','#D63384')
    return $palette[(($numero - 2) % $palette.Count)]
}
$NoQuestions = [bool]($Sim -or $Silencioso)

# ---------------------------------------------------------------- text / log
# Language: -Idioma, then CLAUDE_CONTAS_IDIOMA, then the Windows language.
$lang = if ($Idioma) { $Idioma } elseif ($env:CLAUDE_CONTAS_IDIOMA) { $env:CLAUDE_CONTAS_IDIOMA } else { '' }
$UsePT = if ($lang) { $lang -like 'pt*' } else { ((Get-UICulture).Name -like 'pt*') -or ((Get-Culture).Name -like 'pt*') }
function T([string]$textPt, [string]$textEn) { if ($UsePT) { $textPt } else { $textEn } }

function ConvertTo-SafeLogMessage([string]$text) {
    if ($null -eq $text) { return '' }
    $safe = [string]$text
    $safe = [regex]::Replace($safe, '(?i)(authorization\s*:\s*bearer\s+|access[_-]?token\s*[=:]\s*|refresh[_-]?token\s*[=:]\s*|token\s*[=:]\s*|cookie\s*[=:]\s*|set-cookie\s*:\s*)[^\s;,]+', '$1[REDACTED]')
    $safe = [regex]::Replace($safe, '(?i)\bhttps?://[^\s<>"'']+', '[URL_REDACTED]')
    return $safe
}

function Write-Log([string]$msg) {
    try {
        if (-not (Test-Path $Base)) { New-Item -ItemType Directory -Path $Base -Force | Out-Null }
        $line = '{0} [v{1}] {2}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $ToolVersion, (ConvertTo-SafeLogMessage $msg)
        Add-Content -Path $LogFile -Value $line -Encoding UTF8
        if ((Get-Item $LogFile).Length -gt 1MB) {
            $keep = Get-Content $LogFile -Tail 2000
            Set-Content -Path $LogFile -Value $keep -Encoding UTF8
        }
    } catch { }
}

function Say([string]$msg, [string]$color = 'Gray') { if (-not $Silencioso) { Write-Host $msg -ForegroundColor $color } }
function Ok([string]$msg)   { Say ('  [OK]   ' + $msg) 'Green' }
function Warn([string]$msg) { Say ('  [!]    ' + $msg) 'Yellow' }
function Bad([string]$msg)  { Say ('  [ERRO] ' + $msg) 'Red' }

# Question with a default. Without a console (-Sim/-Silencioso) the default wins.
function Ask([string]$question, [string]$default = '') {
    if ($NoQuestions) { return $default }
    $suffix = if ($default) { " [$default]" } else { '' }
    $a = Read-Host ($question + $suffix)
    if ([string]::IsNullOrWhiteSpace($a)) { return $default }
    return $a.Trim()
}
function AskYes([string]$question, [bool]$default = $true) {
    $d = if ($default) { T 'S' 'Y' } else { 'N' }
    $a = Ask ($question + (T ' (S/N)' ' (Y/N)')) $d
    return ($a -match '^[sSyY]')
}

function Show-Popup([string]$msg, [string]$title = 'Claude Contas', [string]$kind = 'Information') {
    try {
        Add-Type -AssemblyName System.Windows.Forms
        [void][System.Windows.Forms.MessageBox]::Show($msg, $title, 'OK', $kind)
    } catch { Write-Host $msg }
}

# Small tray balloon, used by the scheduled maintenance (no window, no focus steal).
function Show-Balloon([string]$msg, [string]$kind = 'Info') {
    try {
        Add-Type -AssemblyName System.Windows.Forms, System.Drawing
        $n = New-Object System.Windows.Forms.NotifyIcon
        $ico = Join-Path $IconDir 'menu.ico'
        $n.Icon = if (Test-Path $ico) { New-Object System.Drawing.Icon $ico } else { [System.Drawing.SystemIcons]::Information }
        $n.BalloonTipTitle = 'Claude Contas'
        $n.BalloonTipText = $msg
        $n.BalloonTipIcon = $kind
        $n.Visible = $true
        $n.ShowBalloonTip(8000)
        Start-Sleep -Seconds 9
        $n.Dispose()
    } catch { Write-Log "balao falhou: $($_.Exception.Message)" }
}

function Get-Sha256File([string]$Path) {
    $sha = [Security.Cryptography.SHA256]::Create()
    $stream = $null
    try {
        $stream = [IO.File]::OpenRead($Path)
        return [BitConverter]::ToString($sha.ComputeHash($stream)).Replace('-', '')
    } finally {
        if ($stream) { $stream.Dispose() }
        $sha.Dispose()
    }
}

# ---------------------------------------------------------------- path and operation safety
function Assert-SafeWindowsPathSyntax([string]$Path, [switch]$RejectShortName) {
    if ($Path.StartsWith('\\', [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Caminhos UNC não são aceitos para perfis.'
    }
    $normalizedSeparators = $Path.Replace('/','\')
    $segments = @($normalizedSeparators -split '\\')
    for ($i = 0; $i -lt $segments.Count; $i++) {
        $segment = [string]$segments[$i]
        if (-not $segment -or ($i -eq 0 -and $segment -match '^[A-Za-z]:$')) { continue }
        if ($segment.Contains(':')) { throw 'Fluxos ADS não são aceitos em caminhos de perfil.' }
        if ($RejectShortName -and $segment -match '(?i)~[0-9]+(?:\..*)?$') { throw 'Aliases curtos 8.3 não são aceitos em caminhos de perfil.' }
        $trimmed = $segment.TrimEnd([char]'.',[char]' ')
        if ($trimmed -match '^(?i:CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(?:\..*)?$') {
            throw "Nome reservado do Windows não é aceito em caminho de perfil ('$segment')."
        }
        if ($segment.EndsWith('.') -or $segment.EndsWith(' ')) {
            throw 'Segmentos terminados em ponto ou espaço não são aceitos em caminhos de perfil.'
        }
    }
}

function Get-NormalizedPath([string]$Path) {
    if ([string]::IsNullOrWhiteSpace($Path)) { throw 'Caminho vazio.' }
    if ($Path.StartsWith('\\?\', [StringComparison]::OrdinalIgnoreCase) -or
        $Path.StartsWith('\\.\', [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Caminhos de dispositivo/namespace estendido não são aceitos para perfis.'
    }
    # Some characterization tests extract this function in isolation. The full
    # entry point always defines the syntax guard before this function is used.
    if (Get-Command Assert-SafeWindowsPathSyntax -CommandType Function -ErrorAction SilentlyContinue) {
        Assert-SafeWindowsPathSyntax $Path
    }
    $full = [IO.Path]::GetFullPath($Path)
    $rootPath = [IO.Path]::GetPathRoot($full)
    if ($full.TrimEnd([char]'\').Equals($rootPath.TrimEnd([char]'\'), [StringComparison]::OrdinalIgnoreCase)) {
        return $rootPath
    }
    return $full.TrimEnd([char]'\')
}

function Test-PathContains([string]$ParentPath, [string]$ChildPath) {
    $parent = Get-NormalizedPath $ParentPath
    $child = Get-NormalizedPath $ChildPath
    if ($parent.Equals($child, [StringComparison]::OrdinalIgnoreCase)) { return $true }
    $separator = [string][IO.Path]::DirectorySeparatorChar
    $prefix = if ($parent.EndsWith($separator)) { $parent } else { $parent + $separator }
    return $child.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)
}

function Test-PathOverlap([string]$PathA, [string]$PathB) {
    $a = Get-NormalizedPath $PathA
    $b = Get-NormalizedPath $PathB
    if ($a.Equals($b, [StringComparison]::OrdinalIgnoreCase)) { return $true }
    $separator = [string][IO.Path]::DirectorySeparatorChar
    $aPrefix = if ($a.EndsWith($separator)) { $a } else { $a + $separator }
    $bPrefix = if ($b.EndsWith($separator)) { $b } else { $b + $separator }
    return ($a.StartsWith($bPrefix, [StringComparison]::OrdinalIgnoreCase) -or
            $b.StartsWith($aPrefix, [StringComparison]::OrdinalIgnoreCase))
}

function Test-PathChainHasReparsePoint([string]$Path) {
    $probe = [IO.Path]::GetFullPath($Path)
    $rootPath = [IO.Path]::GetPathRoot($probe)
    while ($probe) {
        if (Test-Path -LiteralPath $probe) {
            $item = Get-Item -LiteralPath $probe -Force -ErrorAction Stop
            if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { return $true }
        }
        if ($probe.TrimEnd([char]'\').Equals($rootPath.TrimEnd([char]'\'), [StringComparison]::OrdinalIgnoreCase)) { break }
        $parent = [IO.Directory]::GetParent($probe)
        if (-not $parent) { break }
        $probe = $parent.FullName
    }
    return $false
}

function Enter-ExclusiveFileLock([string]$LockPath, [string]$Purpose) {
    $lockDir = Split-Path -Parent $LockPath
    New-Item -ItemType Directory -Path $lockDir -Force | Out-Null
    if (Test-PathChainHasReparsePoint $lockDir) { throw "Bloqueio de segurança: diretório de lock contém reparse point ($Purpose)." }
    if (Test-PathChainHasReparsePoint $LockPath) { throw 'Arquivo de lock redirecionado.' }
    try {
        return [IO.File]::Open($LockPath, [IO.FileMode]::OpenOrCreate, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
    } catch [System.IO.IOException] {
        throw (T "Outra operação está usando este recurso ($Purpose). Aguarde terminar e tente novamente." "Another operation is using this resource ($Purpose). Wait for it to finish and try again.")
    }
}

function Enter-ProfileOperationLock([string]$Folder) {
    $canonical = Get-NormalizedPath $Folder
    $sha = [Security.Cryptography.SHA256]::Create()
    try {
        $bytes = [Text.Encoding]::UTF8.GetBytes($canonical.ToUpperInvariant())
        $hash = [BitConverter]::ToString($sha.ComputeHash($bytes)).Replace('-', '')
    } finally { $sha.Dispose() }
    $lockPath = Join-Path (Join-Path $Base 'locks') ($hash + '.profile.lock')
    return Enter-ExclusiveFileLock $lockPath 'perfil'
}

# ---------------------------------------------------------------- config
function Get-Config {
    # Every managed data operation starts by enforcing the current user's ACL on
    # the application root. Child directories inherit this rule; explicit profile
    # imports are protected again at their own boundary below.
    Ensure-PrivateDataDirectoryAcl $Base
    if (Test-PathChainHasReparsePoint $Base) {
        throw 'Armazenamento de configuração contém link/junction/reparse point. Operação bloqueada.'
    }
    if (Test-Path -LiteralPath $ConfigFile) {
        $configItem = Get-Item -LiteralPath $ConfigFile -Force -ErrorAction Stop
        if ($configItem.Attributes -band [IO.FileAttributes]::ReparsePoint) {
            throw 'Arquivo de configuração é um link/reparse point. Operação bloqueada.'
        }
    }
    $cfg = [pscustomobject]@{
        principal = [pscustomobject]@{ nome = 'Principal'; numero = 1; cor = $CorNumero[1] }
        contas = @(); estiloIcone = 'logo'; autoAtualizar = $false; ultimaChecagem = ''
        verificarAtualizacaoNaInicializacao = $false; perfisInterrompidosPorAtualizacao = @()
        agendador = [pscustomobject]@{ ativo = $false; horarios = @() }
        ultimaVersaoClaude = ''; ultimoTeste = ''
        backup = [pscustomobject]@{ retentionCount = 10 }
    }
    $script:ConfigSnapshotHash = $null
    if (Test-Path $ConfigFile) {
        try {
            $configBytes = [IO.File]::ReadAllBytes($ConfigFile)
            $sha = [Security.Cryptography.SHA256]::Create()
            try { $script:ConfigSnapshotHash = [BitConverter]::ToString($sha.ComputeHash($configBytes)).Replace('-', '') } finally { $sha.Dispose() }
            $configText = [Text.Encoding]::UTF8.GetString($configBytes).TrimStart([char]0xFEFF)
            $raw = $configText | ConvertFrom-Json -ErrorAction Stop
            if ($null -eq $raw -or -not ($raw -is [pscustomobject]) -or -not $raw.principal -or -not ($raw.PSObject.Properties.Name -contains 'contas')) { throw 'Estrutura de configuração inválida.' }
            if ($raw.principal)                  { $cfg.principal = $raw.principal }
            if ($raw.contas)                     { $cfg.contas = @($raw.contas) }
            if ($raw.estiloIcone)                { $cfg.estiloIcone = [string]$raw.estiloIcone }
            if ($null -ne $raw.autoAtualizar)    { $cfg.autoAtualizar = [bool]$raw.autoAtualizar }
            if ($null -ne $raw.verificarAtualizacaoNaInicializacao) { $cfg.verificarAtualizacaoNaInicializacao = [bool]$raw.verificarAtualizacaoNaInicializacao }
            if ($null -ne $raw.perfisInterrompidosPorAtualizacao) { $cfg.perfisInterrompidosPorAtualizacao = @($raw.perfisInterrompidosPorAtualizacao) }
            if ($raw.ultimaChecagem)             { $cfg.ultimaChecagem = [string]$raw.ultimaChecagem }
            if ($raw.agendador)                  { $cfg.agendador = $raw.agendador }
            if ($raw.ultimaVersaoClaude)         { $cfg.ultimaVersaoClaude = [string]$raw.ultimaVersaoClaude }
            if ($raw.ultimoTeste)                { $cfg.ultimoTeste = [string]$raw.ultimoTeste }
            if ($raw.backup)                     { $cfg.backup = $raw.backup }
        } catch {
            $backup = "$ConfigFile.corrompido-$(Get-Date -Format 'yyyyMMdd-HHmmss').bak"
            try { Copy-Item $ConfigFile $backup -ErrorAction Stop } catch { }
            throw (T "A configuração está inválida. Uma cópia foi preservada em '$backup'. Não vou sobrescrever seus perfis automaticamente. Detalhe: $($_.Exception.Message)" "Configuration is invalid. A copy was preserved at '$backup'. I will not overwrite your profiles automatically. Detail: $($_.Exception.Message)")
        }
    }
    # Migrate old configs and validate identity/paths before any operation.
    if (-not $cfg.principal -or [string]$cfg.principal.nome -notmatch '^[\p{L}\p{N} _.-]{1,40}$') {
        throw 'Configuração inválida: nome da conta principal fora do formato permitido.'
    }
    if (-not $cfg.backup -or $null -eq $cfg.backup.retentionCount) {
        $cfg.backup = [pscustomobject]@{ retentionCount = 10 }
    }
    $retentionCount = 0
    if (-not [int]::TryParse([string]$cfg.backup.retentionCount, [ref]$retentionCount) -or $retentionCount -lt 1 -or $retentionCount -gt 100) {
        throw 'Configuração inválida: backup.retentionCount deve ser um inteiro entre 1 e 100.'
    }
    $cfg.backup.retentionCount = $retentionCount
    $used = @(1)
    $names = @{}
    $ids = @{}
    $needsMigration = $false
    if (-not ($cfg.principal.PSObject.Properties.Name -contains 'id') -or [string]::IsNullOrWhiteSpace([string]$cfg.principal.id)) {
        $cfg.principal | Add-Member -NotePropertyName id -NotePropertyValue ([guid]::NewGuid().ToString('D')) -Force
        $needsMigration = $true
    }
    $principalGuid = [guid]::Empty
    if (-not [guid]::TryParse([string]$cfg.principal.id, [ref]$principalGuid)) { throw 'Configuração inválida: ID da conta principal não é um GUID.' }
    $principalId = $principalGuid.ToString('D')
    if ([string]$cfg.principal.id -cne $principalId) { $cfg.principal.id = $principalId; $needsMigration = $true }
    $ids[$principalId] = $true
    foreach ($c in $cfg.contas) {
        if (-not $c.nome -or [string]$c.nome -notmatch '^[\p{L}\p{N} _.-]{1,40}$' -or -not $c.pasta) { throw 'Configuração inválida: cada perfil precisa de nome válido e pasta.' }
        if ([string]::Equals([string]$c.nome, 'Principal', [StringComparison]::OrdinalIgnoreCase) -or
            [string]::Equals([string]$c.nome, 'Main', [StringComparison]::OrdinalIgnoreCase)) {
            throw "Configuração inválida: '$($c.nome)' é um nome reservado."
        }
        $key = ([string]$c.nome).ToLowerInvariant()
        $principalKey = ([string]$cfg.principal.nome).ToLowerInvariant()
        if ($key -eq $principalKey) { throw "Configuração inválida: o perfil extra '$($c.nome)' repete o nome da conta principal." }
        if ($names.ContainsKey($key)) { throw "Configuração inválida: nome de perfil duplicado '$($c.nome)'." }
        $names[$key] = $true
        if (-not ($c.PSObject.Properties.Name -contains 'id') -or [string]::IsNullOrWhiteSpace([string]$c.id)) {
            $c | Add-Member -NotePropertyName id -NotePropertyValue ([guid]::NewGuid().ToString('D')) -Force
            $needsMigration = $true
        }
        $accountGuid = [guid]::Empty
        if (-not [guid]::TryParse([string]$c.id, [ref]$accountGuid)) { throw "Configuração inválida: ID inválido no perfil '$($c.nome)'." }
        $accountId = $accountGuid.ToString('D')
        if ([string]$c.id -cne $accountId) { $c.id = $accountId; $needsMigration = $true }
        if ($ids.ContainsKey($accountId)) { throw "Configuração inválida: ID duplicado no perfil '$($c.nome)'." }
        $ids[$accountId] = $true
        if (-not ($c.PSObject.Properties.Name -contains 'numero') -or -not $c.numero) {
            $n = 2; while ($used -contains $n) { $n++ }
            $c | Add-Member -NotePropertyName numero -NotePropertyValue $n -Force
            $c | Add-Member -NotePropertyName cor -NotePropertyValue (Get-CorNumero $n) -Force
        }
        if ($used -contains [int]$c.numero) { throw "Configuração inválida: número de perfil duplicado ($($c.numero))." }
        if ([int]$c.numero -lt 2) { throw "Configuração inválida: número de perfil fora do intervalo ($($c.numero))." }
        $used += [int]$c.numero
    }

    # Canonical paths must be distinct, non-overlapping and free of reparse-point
    # ancestors. A junction in a parent can redirect profile I/O outside its intended root.
    $profilePaths = @()
    $defaultPath = Get-NormalizedPath $DefaultProfileDir
    $managedRoot = Get-NormalizedPath $PerfisDir
    $protectedPaths = @(
        $defaultPath,
        (Get-NormalizedPath (Join-Path $env:USERPROFILE '.claude'))
    )
    if (-not $TestMode) { $protectedPaths += (Get-NormalizedPath $Base) }
    foreach ($c in $cfg.contas) {
        if (-not [IO.Path]::IsPathRooted([string]$c.pasta)) {
            throw "Configuração inválida: caminho de perfil não absoluto ('$($c.nome)')."
        }
        $candidate = Get-NormalizedPath ([string]$c.pasta)
        $rootPath = Get-NormalizedPath ([IO.Path]::GetPathRoot($candidate))
        if (-not $candidate -or $candidate.Equals($rootPath, [StringComparison]::OrdinalIgnoreCase) -or
            (Test-PathContains $candidate $managedRoot)) {
            throw "Configuração inválida: caminho de perfil inseguro ('$($c.nome)')."
        }
        foreach ($protectedPath in $protectedPaths) {
            if (Test-PathOverlap $candidate $protectedPath) {
                throw "Configuração inválida: o perfil '$($c.nome)' se sobrepõe a um diretório reservado do Claude/Claude Code/Claude Contas."
            }
        }
        if (Test-Path -LiteralPath $candidate -PathType Leaf) {
            throw "Configuração inválida: o caminho do perfil '$($c.nome)' aponta para um arquivo, não para uma pasta."
        }
        if (Test-PathChainHasReparsePoint $candidate) {
            throw "Configuração inválida: o caminho do perfil '$($c.nome)' contém um link/junction/reparse point."
        }
        foreach ($existing in $profilePaths) {
            if (Test-PathOverlap $candidate $existing) {
                throw "Configuração inválida: os diretórios dos perfis se sobrepõem ('$($c.nome)')."
            }
        }
        $profilePaths += $candidate
    }
    if ($needsMigration) { Save-Config $cfg }
    return $cfg
}

function Save-Config($cfg) {
    if (-not (Test-Path $Base)) { New-Item -ItemType Directory -Path $Base -Force | Out-Null }
    if (Test-PathChainHasReparsePoint $Base) { throw 'Armazenamento de configuração contém link/junction/reparse point.' }
    if (Test-Path -LiteralPath $ConfigFile) {
        $configItem = Get-Item -LiteralPath $ConfigFile -Force -ErrorAction Stop
        if ($configItem.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Arquivo de configuração é um link/reparse point.' }
    }
    $tmp = Join-Path $Base ('contas.json.tmp-' + [guid]::NewGuid().ToString('N'))
    $bak = Join-Path $Base 'contas.json.bak'
    if (Test-PathChainHasReparsePoint $bak) { throw 'Backup de configuração redirecionado.' }
    $lock = Enter-ExclusiveFileLock (Join-Path $Base 'contas.lock') 'configuração'
    try {
        $currentHash = if (Test-Path -LiteralPath $ConfigFile) { Get-Sha256File $ConfigFile } else { $null }
        if ($currentHash -ne $script:ConfigSnapshotHash) {
            throw (T 'A configuração foi alterada por outro processo. Nenhuma alteração foi gravada; recarregue e tente novamente.' 'Configuration was changed by another process. No changes were written; reload and retry.')
        }
        $json = $cfg | ConvertTo-Json -Depth 8
        Set-Content -LiteralPath $tmp -Value $json -Encoding UTF8
        # Validate the serialized file before replacing the last known-good config.
        [void](Get-Content -LiteralPath $tmp -Raw -Encoding UTF8 | ConvertFrom-Json -ErrorAction Stop)
        if (Test-Path -LiteralPath $ConfigFile) {
            Copy-Item -LiteralPath $ConfigFile -Destination $bak -Force
            [IO.File]::Replace($tmp, $ConfigFile, $bak, $true)
        } else { Move-Item -LiteralPath $tmp -Destination $ConfigFile -Force -ErrorAction Stop }
        $script:ConfigSnapshotHash = Get-Sha256File $ConfigFile
    } finally {
        if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
        if ($lock) { $lock.Dispose() }
    }
}

function Find-Conta($cfg, [string]$nome) {
    $cfg.contas | Where-Object { [string]::Equals([string]$_.nome, $nome, [StringComparison]::OrdinalIgnoreCase) } | Select-Object -First 1
}

function Test-IsPrincipal($cfg, [string]$nome) {
    return ([string]::Equals([string]$nome, [string]$cfg.principal.nome, [StringComparison]::OrdinalIgnoreCase) -or
            [string]::Equals([string]$nome, 'Principal', [StringComparison]::OrdinalIgnoreCase) -or
            [string]::Equals([string]$nome, 'Main', [StringComparison]::OrdinalIgnoreCase))
}

function Get-NextNumero($cfg) {
    $used = @(1) + @($cfg.contas | ForEach-Object { [int]$_.numero })
    for ($n = 2; ; $n++) { if ($used -notcontains $n) { return $n } }
}

function Get-Slug([string]$nome) {
    $n = $nome.Normalize([Text.NormalizationForm]::FormD)
    $n = -join ($n.ToCharArray() | Where-Object { [Globalization.CharUnicodeInfo]::GetUnicodeCategory($_) -ne 'NonSpacingMark' })
    $n = ($n -replace '[^A-Za-z0-9]+', '-').Trim('-')
    if (-not $n) { $n = 'conta' }
    return $n
}

# ---------------------------------------------------------------- Claude install
function Get-ClaudePackage {
    $p = Get-AppxPackage -Name 'Claude' -ErrorAction SilentlyContinue |
         Where-Object { $_.Publisher -like '*Anthropic*' } | Select-Object -First 1
    if (-not $p) {
        $p = Get-AppxPackage -ErrorAction SilentlyContinue |
             Where-Object { $_.Name -like '*Claude*' -and $_.Publisher -like '*Anthropic*' } |
             Select-Object -First 1
    }
    return $p
}

# How to start Claude Desktop. Order: alias (survives updates) -> exe inside the
# current package version -> legacy (non-MSIX) install.
function Get-ClaudeLauncher {
    if (Test-Path $AliasPath) { return [pscustomobject]@{ Path = $AliasPath; Kind = 'alias' } }
    $pkg = Get-ClaudePackage
    if ($pkg) {
        foreach ($rel in 'app\claude.exe', 'app\Claude.exe') {
            $exe = Join-Path $pkg.InstallLocation $rel
            if (Test-Path $exe) { return [pscustomobject]@{ Path = $exe; Kind = 'package' } }
        }
    }
    $legacy = Join-Path $env:LOCALAPPDATA 'AnthropicClaude\claude.exe'
    if (Test-Path $legacy) { return [pscustomobject]@{ Path = $legacy; Kind = 'legacy' } }
    return $null
}

function Get-ClaudeVersion {
    if ($TestMode) {
        $fixtureVersionPath = Join-Path $Base 'test-claude-version.txt'
        if (Test-Path -LiteralPath $fixtureVersionPath -PathType Leaf) {
            $fixtureVersion = (Get-Content -LiteralPath $fixtureVersionPath -Raw -Encoding UTF8).Trim()
            if ($fixtureVersion) { return $fixtureVersion }
        }
    }
    $p = Get-ClaudePackage
    if ($p) { return [string]$p.Version }
    $legacy = Get-ChildItem (Join-Path $env:LOCALAPPDATA 'AnthropicClaude') -Directory -Filter 'app-*' -ErrorAction SilentlyContinue |
              Sort-Object Name -Descending | Select-Object -First 1
    if ($legacy) { return $legacy.Name -replace '^app-', '' }
    return ''
}

# Claude Desktop processes only (the Claude Code CLI is also claude.exe).
function Get-DesktopProcesses {
    # Do not suppress CIM failures here: backup, restore and account removal rely
    # on this query to avoid modifying an active profile. Fail closed if Windows
    # cannot provide a trustworthy process list or command line.
    $package = Get-ClaudePackage
    $packageRoot = if ($package -and $package.InstallLocation) { [IO.Path]::GetFullPath($package.InstallLocation).TrimEnd('\') + '\' } else { $null }
    $all = @(Get-CimInstance Win32_Process -Filter "Name='claude.exe'" -ErrorAction Stop)
    if (@($all | Where-Object { [string]::IsNullOrWhiteSpace([string]$_.ExecutablePath) }).Count -gt 0) {
        throw (T 'O Windows não forneceu o caminho executável de um processo claude.exe. Operação bloqueada até ser possível identificar o processo.' 'Windows did not provide the executable path for a claude.exe process. Operation blocked until the process can be identified.')
    }
    $desktop = @($all | Where-Object {
        $_.ExecutablePath -and (
            $_.ExecutablePath -like '*\WindowsApps\Claude_*' -or
            $_.ExecutablePath -like '*\WindowsApps\claude-desktop.exe' -or
            $_.ExecutablePath -like '*\AnthropicClaude\*' -or
            ($packageRoot -and $_.ExecutablePath.StartsWith($packageRoot, [StringComparison]::OrdinalIgnoreCase))
        )
    })
    foreach ($process in $desktop) {
        if ([string]::IsNullOrWhiteSpace([string]$process.CommandLine)) {
            throw (T 'O Windows não forneceu a linha de comando de um processo Claude Desktop. Operação bloqueada para proteger os perfis.' 'Windows did not provide the command line for a Claude Desktop process. Operation blocked to protect profiles.')
        }
    }
    $currentSid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    $records = @($desktop | ForEach-Object { ConvertTo-DesktopProcessRecord $_ })
    return @($records | Where-Object { $_.OwnerSid -eq $currentSid })
}

function ConvertTo-DesktopProcessRecord($process) {
    $ownerSid = [string]$process.OwnerSid
    if ([string]::IsNullOrWhiteSpace($ownerSid)) {
        try {
            $ownerResult = Invoke-CimMethod -InputObject $process -MethodName GetOwnerSid -ErrorAction Stop
            if ($ownerResult.ReturnValue -ne 0 -or [string]::IsNullOrWhiteSpace([string]$ownerResult.Sid)) { throw 'owner lookup failed' }
            $ownerSid = [string]$ownerResult.Sid
        } catch {
            throw (T 'O Windows não forneceu o proprietário do processo Claude Desktop. Operação bloqueada.' 'Windows did not provide the Claude Desktop process owner. Operation blocked.')
        }
    }
    $creationRaw = $process.CreationDate
    if ($null -eq $creationRaw -or [string]::IsNullOrWhiteSpace([string]$creationRaw)) {
        throw (T 'O Windows não forneceu a hora de criação do processo Claude Desktop. Operação bloqueada.' 'Windows did not provide the Claude Desktop process creation time. Operation blocked.')
    }
    try {
        $creation = if ($creationRaw -is [DateTime]) { [DateTime]$creationRaw } else { [DateTime]::Parse([string]$creationRaw, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::AssumeLocal) }
        $creationUtc = $creation.ToUniversalTime().ToString('o')
    } catch {
        throw (T 'A hora de criação do processo Claude Desktop é inválida. Operação bloqueada.' 'The Claude Desktop process creation time is invalid. Operation blocked.')
    }
    $commandLine = [string]$process.CommandLine
    $arguments = @([regex]::Matches($commandLine, '"(?:[^"]|"")*"|\S+') | ForEach-Object { $_.Value.Trim('"') })
    $userDataDir = $null
    if ($commandLine -match '(?i)--user-data-dir=(?:"([^"]+)"|(\S+))') {
        $userDataDir = if ($Matches[1]) { $Matches[1] } else { $Matches[2] }
    }
    return [pscustomobject]@{
        ProcessId = [int]$process.ProcessId
        OwnerSid = $ownerSid
        CreationTimeUtc = $creationUtc
        ExecutablePath = [string]$process.ExecutablePath
        CommandLine = $commandLine
        Arguments = $arguments
        UserDataDir = $userDataDir
    }
}

function Get-MainProcesses { Get-DesktopProcesses | Where-Object { $_.CommandLine -notmatch '--type=' } }

function Test-SameFolder([string]$cmd, [string]$folder) {
    if (-not $cmd) { return $false }
    $f = [regex]::Escape($folder.TrimEnd('\'))
    return $cmd -match ('--user-data-dir="?' + $f + '\\?("|\s|$)')
}

function Get-InstanceOf([string]$folder) {
    if ($TestMode) {
        $ledger = Get-TestLaunches
        $target = [IO.Path]::GetFullPath($folder).TrimEnd('\')
        return @($ledger | Where-Object { $_.folder -and [IO.Path]::GetFullPath([string]$_.folder).TrimEnd('\').Equals($target, [StringComparison]::OrdinalIgnoreCase) } | ForEach-Object {
            [pscustomobject]@{ ProcessId = 1; Path = $target; TestFixture = $true }
        })
    }
    Get-MainProcesses | Where-Object { Test-SameFolder $_.CommandLine $folder }
}

function Get-DefaultInstance {
    if ($TestMode) { return @(Get-TestLaunches | Where-Object { -not $_.folder } | ForEach-Object { [pscustomobject]@{ ProcessId = 1; TestFixture = $true } }) }
    Get-MainProcesses | Where-Object { $_.CommandLine -notmatch '--user-data-dir' }
}

function Ensure-RestartManagerNativeType {
    if ('DZ23.RestartManagerNative' -as [type]) { return }
    Add-Type -TypeDefinition @'
using System;
using System.Text;
using System.Runtime.InteropServices;

namespace DZ23 {
    public static class RestartManagerNative {
        public const int ERROR_MORE_DATA = 234;

        [StructLayout(LayoutKind.Sequential)]
        public struct RM_UNIQUE_PROCESS {
            public int dwProcessId;
            public System.Runtime.InteropServices.ComTypes.FILETIME ProcessStartTime;
        }

        public enum RM_APP_TYPE : uint {
            RmUnknownApp = 0,
            RmMainWindow = 1,
            RmOtherWindow = 2,
            RmService = 3,
            RmExplorer = 4,
            RmConsole = 5,
            RmCritical = 1000
        }

        [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
        public struct RM_PROCESS_INFO {
            public RM_UNIQUE_PROCESS Process;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 256)] public string strAppName;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 64)] public string strServiceShortName;
            public RM_APP_TYPE ApplicationType;
            public uint AppStatus;
            public uint TSSessionId;
            [MarshalAs(UnmanagedType.Bool)] public bool bRestartable;
        }

        [DllImport("rstrtmgr.dll", CharSet = CharSet.Unicode)]
        public static extern int RmStartSession(out uint pSessionHandle, int dwSessionFlags, StringBuilder strSessionKey);

        [DllImport("rstrtmgr.dll")]
        public static extern int RmEndSession(uint dwSessionHandle);

        [DllImport("rstrtmgr.dll", CharSet = CharSet.Unicode)]
        public static extern int RmRegisterResources(
            uint dwSessionHandle,
            uint nFiles,
            [MarshalAs(UnmanagedType.LPArray, ArraySubType = UnmanagedType.LPWStr)] string[] rgsFileNames,
            uint nApplications,
            RM_UNIQUE_PROCESS[] rgApplications,
            uint nServices,
            [MarshalAs(UnmanagedType.LPArray, ArraySubType = UnmanagedType.LPWStr)] string[] rgsServiceNames);

        [DllImport("rstrtmgr.dll")]
        public static extern int RmGetList(
            uint dwSessionHandle,
            out uint pnProcInfoNeeded,
            ref uint pnProcInfo,
            [In, Out] RM_PROCESS_INFO[] rgAffectedApps,
            out uint lpdwRebootReasons);
    }
}
'@ -ErrorAction Stop
}

function Get-RestartManagerOwners([string[]]$Paths) {
    if ([Environment]::OSVersion.Platform -ne [PlatformID]::Win32NT) { return @() }
    $files = @($Paths | Where-Object { -not [string]::IsNullOrWhiteSpace([string]$_) } | ForEach-Object {
        $full = [IO.Path]::GetFullPath([string]$_)
        if (Test-Path -LiteralPath $full -PathType Leaf) { $full }
    } | Select-Object -Unique)
    if ($files.Count -eq 0) { return @() }

    Ensure-RestartManagerNativeType
    $session = [uint32]0
    $key = New-Object Text.StringBuilder 33
    $status = [DZ23.RestartManagerNative]::RmStartSession([ref]$session, 0, $key)
    if ($status -ne 0) { throw "Restart Manager RmStartSession failed with code $status." }
    try {
        $status = [DZ23.RestartManagerNative]::RmRegisterResources($session, [uint32]$files.Count, [string[]]$files, 0, $null, 0, $null)
        if ($status -ne 0) { throw "Restart Manager RmRegisterResources failed with code $status." }

        [uint32]$needed = 0
        [uint32]$count = 0
        [uint32]$reasons = 0
        $status = [DZ23.RestartManagerNative]::RmGetList($session, [ref]$needed, [ref]$count, $null, [ref]$reasons)
        if ($status -eq 0 -and $needed -eq 0) { return @() }
        if ($status -ne [DZ23.RestartManagerNative]::ERROR_MORE_DATA) { throw "Restart Manager RmGetList failed with code $status." }

        $count = $needed
        $records = New-Object 'DZ23.RestartManagerNative+RM_PROCESS_INFO[]' $count
        $status = [DZ23.RestartManagerNative]::RmGetList($session, [ref]$needed, [ref]$count, $records, [ref]$reasons)
        if ($status -ne 0) { throw "Restart Manager RmGetList failed with code $status." }
        return @($records | ForEach-Object {
            [pscustomobject]@{
                ProcessId = [int]$_.Process.dwProcessId
                ApplicationName = [string]$_.strAppName
                ServiceName = [string]$_.strServiceShortName
                ApplicationType = [string]$_.ApplicationType
                Restartable = [bool]$_.bRestartable
                RebootReasons = [uint32]$reasons
            }
        })
    } finally {
        [void][DZ23.RestartManagerNative]::RmEndSession($session)
    }
}

function Get-TestLaunches {
    $path = Join-Path $Base 'test-launches.json'
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return @() }
    try {
        $parsed = Get-Content -LiteralPath $path -Raw -Encoding UTF8 | ConvertFrom-Json -ErrorAction Stop
        if ($parsed -is [Array] -and $parsed.Count -eq 1 -and $parsed[0].folder -is [Array]) {
            $folders = @($parsed[0].folder)
            $times = @($parsed[0].startedAtUtc)
            return @(for ($i = 0; $i -lt $folders.Count; $i++) {
                [pscustomobject]@{
                    folder = $folders[$i]
                    startedAtUtc = if ($i -lt $times.Count) { $times[$i] } else { $null }
                }
            })
        }
        if ($parsed -is [Array]) { return @($parsed) }
        if ($parsed.PSObject.Properties['value'] -and $parsed.PSObject.Properties['Count'] -and $parsed.value -is [Array]) {
            return @($parsed.value)
        }
        return @($parsed)
    }
    catch { throw 'Ledger de lançamentos de teste inválido; operação bloqueada.' }
}

function Save-TestLaunches($items) {
    $path = Join-Path $Base 'test-launches.json'
    @($items) | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $path -Encoding UTF8
}

function Start-ClaudeWith([string]$folder, [string]$url, [string[]]$extra = @()) {
    if ($TestMode) {
        $ledger = @(Get-TestLaunches)
        $ledger += [pscustomobject]@{ folder = if ($folder) { [IO.Path]::GetFullPath($folder) } else { $null }; startedAtUtc = [DateTime]::UtcNow.ToString('o') }
        Save-TestLaunches $ledger
        Write-Log "test launch folder=$folder"
        return
    }
    $l = Get-ClaudeLauncher
    if (-not $l) { throw (T 'O Claude Desktop não está instalado.' 'Claude Desktop is not installed.') }
    $argList = @()
    if ($folder) { $argList += ('--user-data-dir="{0}"' -f $folder) }
    $argList += $extra
    if ($url)    { $argList += '--'; $argList += ('"{0}"' -f $url) }
    # Claude writes Node/Chromium warnings to the console it inherits. Send them to
    # files so they do not flood the menu window. Old files are removed when free.
    $outDir = Join-Path $Base 'saida'
    New-Item -ItemType Directory -Path $outDir -Force | Out-Null
    Get-ChildItem $outDir -Filter '*.log' -ErrorAction SilentlyContinue |
        Where-Object { $_.LastWriteTime -lt (Get-Date).AddMinutes(-10) } |
        ForEach-Object { Remove-Item $_.FullName -Force -ErrorAction SilentlyContinue }
    $tag = (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + (Get-Random -Maximum 99999)
    $redir = @{ RedirectStandardOutput = (Join-Path $outDir "$tag-out.log"); RedirectStandardError = (Join-Path $outDir "$tag-err.log") }
    if ($argList.Count -gt 0) { Start-Process -FilePath $l.Path -ArgumentList $argList @redir }
    else                      { Start-Process -FilePath $l.Path @redir }
    Write-Log ("start kind={0} folder={1} url={2}" -f $l.Kind, $folder, [bool]$url)
}

function Stop-Tree([int]$procId) {
    if ($procId -le 0) { throw 'PID inválido para encerramento de processo.' }
    $existing = Get-CimInstance Win32_Process -Filter "ProcessId=$procId" -ErrorAction Stop
    if (-not $existing) { return }
    # Only request a cooperative close. Never force-terminate Claude or its
    # children: an external process may be writing session state or cookies.
    $process = Get-Process -Id $procId -ErrorAction Stop
    if ($process.MainWindowHandle -eq 0) {
        throw (T "Não posso fechar cooperativamente o processo PID $procId porque ele não expõe uma janela. Nenhuma operação destrutiva continuará." "Cannot cooperatively close process PID $procId because it exposes no window. No destructive operation will continue.")
    }
    if (-not $process.CloseMainWindow()) {
        throw (T "O Claude recusou o pedido de encerramento cooperativo para o PID $procId. Nenhuma operação destrutiva continuará." "Claude rejected the cooperative close request for PID $procId. No destructive operation will continue.")
    }
    for ($attempt = 0; $attempt -lt 20; $attempt++) {
        $stillRunning = Get-CimInstance Win32_Process -Filter "ProcessId=$procId" -ErrorAction Stop
        if (-not $stillRunning) {
            Write-Log "processo encerrado cooperativamente PID=$procId"
            return
        }
        Start-Sleep -Milliseconds 250
    }
    throw (T "Não consegui confirmar o encerramento cooperativo do processo PID $procId. Nenhuma operação destrutiva continuará." "Could not confirm cooperative termination of process PID $procId. No destructive operation will continue.")
}

function Close-OtherInstancesForCallback([object[]]$processes, [switch]$CallbackRequired, [scriptblock]$ConfirmAction, [scriptblock]$CloseAction) {
    if (-not $CallbackRequired -or @($processes).Count -eq 0) { return $true }
    if (-not $ConfirmAction) { $ConfirmAction = ${function:AskYes} }
    if (-not $CloseAction) { $CloseAction = ${function:Stop-Tree} }
    if (-not (& $ConfirmAction (T 'Vou fechar cooperativamente as outras janelas do Claude porque o callback de login exige isso. Continuar?' 'The sign-in callback requires the other Claude windows to close cooperatively. Continue?'))) { return $false }
    foreach ($process in @($processes)) {
        & $CloseAction ([int]$process.ProcessId)
    }
    return $true
}

# ---------------------------------------------------------------- logs of a profile
function Get-ProfileLog([string]$folder) {
    foreach ($c in 'logs\main.log', 'Logs\main.log') {
        $p = Join-Path $folder $c
        if (Test-Path $p) { return $p }
    }
    return $null
}

function Get-ProfileState([string]$folder) {
    $st = [pscustomobject]@{ Exists = (Test-Path $folder); LastStart = $null; Chosen = $null
                             LoggedIn = $null; AccountId = $null; LastSeen = $null
                             CookieAtStart = $null; SignedInAtExit = $null }
    $log = Get-ProfileLog $folder
    if (-not $log) { return $st }
    $st.LastSeen = (Get-Item $log).LastWriteTime
    $lines = @(Get-Content $log -Tail 4000 -ErrorAction SilentlyContinue)
    for ($i = $lines.Count - 1; $i -ge 0; $i--) {
        $ln = $lines[$i]
        if ($null -eq $st.LoggedIn) {
            if ($ln -match 'account active and logged in') { $st.LoggedIn = $true }
            elseif ($ln -match 'User is logged out|User logged out') { $st.LoggedIn = $false }
        }
        if (-not $st.AccountId -and $ln -match 'accountId[=:] ?''?([0-9a-f-]{36})') { $st.AccountId = $Matches[1] }
        if ($null -eq $st.Chosen -and $ln -match '\[user-data-move\] (\w+)') { $st.Chosen = $Matches[1] }
        if (-not $st.LastStart -and $ln -match '^(\S+ \S+) \[info\] Starting app') { $st.LastStart = $Matches[1] }
        if ($null -eq $st.CookieAtStart -and $ln -match 'sign_in_cookie_present: (true|false)') { $st.CookieAtStart = ($Matches[1] -eq 'true') }
        if ($null -eq $st.SignedInAtExit -and $ln -match 'signed_in_at_last_exit: (true|false)') { $st.SignedInAtExit = ($Matches[1] -eq 'true') }
        if ($st.LastStart -and $null -ne $st.LoggedIn -and $st.AccountId -and $st.Chosen) { break }
    }
    return $st
}

# ---------------------------------------------------------------- user-confirmed profile identity
# This state is deliberately independent from Claude logs. A log line can be
# stale or copied; only an explicit user confirmation in the current session
# can make identity known. A new session marker therefore invalidates the
# previous confirmation until the user revalidates it.
function Get-ProfileIdentityState([string]$ProfileId, [string]$SessionMarker) {
    if ([string]::IsNullOrWhiteSpace($ProfileId) -or [string]::IsNullOrWhiteSpace($SessionMarker)) {
        return 'DESCONHECIDA'
    }
    $statePath = Join-Path $Base 'identity-confirmations.json'
    if (-not (Test-Path -LiteralPath $statePath -PathType Leaf)) { return 'DESCONHECIDA' }
    try {
        $records = @(Get-Content -LiteralPath $statePath -Raw -Encoding UTF8 | ConvertFrom-Json -ErrorAction Stop)
        $record = @($records | Where-Object { [string]$_.profileId -eq $ProfileId } | Select-Object -First 1)
        if ($record.Count -ne 1) { return 'DESCONHECIDA' }
        if ([string]$record[0].sessionMarker -ne $SessionMarker -or $record[0].userConfirmed -ne $true) {
            return 'DESCONHECIDA'
        }
        return 'CONFIRMADA'
    } catch {
        return 'DESCONHECIDA'
    }
}

function Confirm-ProfileIdentity([string]$ProfileId, [string]$SessionMarker, [scriptblock]$ConfirmAction) {
    if ([string]::IsNullOrWhiteSpace($ProfileId) -or [string]::IsNullOrWhiteSpace($SessionMarker)) {
        throw 'Não é possível confirmar identidade sem perfil e sessão.'
    }
    if (-not $ConfirmAction) { $ConfirmAction = { param($message) AskYes $message $false } }
    $question = T 'Confirme que a conta exibida pertence a este perfil. Nenhum log antigo será usado como confirmação.' 'Confirm that the displayed account belongs to this profile. Old logs are not used as confirmation.'
    if (-not (& $ConfirmAction $question)) { return 'DESCONHECIDA' }

    $statePath = Join-Path $Base 'identity-confirmations.json'
    $records = @()
    if (Test-Path -LiteralPath $statePath -PathType Leaf) {
        try { $records = @(Get-Content -LiteralPath $statePath -Raw -Encoding UTF8 | ConvertFrom-Json -ErrorAction Stop) } catch { $records = @() }
    }
    $records = @($records | Where-Object { [string]$_.profileId -ne $ProfileId })
    $records += [pscustomobject]@{
        profileId = $ProfileId
        sessionMarker = $SessionMarker
        userConfirmed = $true
        confirmedAtUtc = [DateTime]::UtcNow.ToString('o')
    }
    $temporary = $statePath + '.partial-' + [guid]::NewGuid().ToString('N')
    try {
        [IO.File]::WriteAllText($temporary, (@($records) | ConvertTo-Json -Depth 5) + [Environment]::NewLine, (New-Object Text.UTF8Encoding($false)))
        Move-Item -LiteralPath $temporary -Destination $statePath -Force
    } finally {
        if (Test-Path -LiteralPath $temporary) { Remove-Item -LiteralPath $temporary -Force -ErrorAction SilentlyContinue }
    }
    return Get-ProfileIdentityState $ProfileId $SessionMarker
}

function Get-DefaultAccountId {
    $log = Join-Path $env:LOCALAPPDATA 'Claude\logs\main.log'
    if (-not (Test-Path $log)) { return $null }
    $hit = Get-Content $log -Tail 4000 -ErrorAction SilentlyContinue |
           Select-String 'accountId[=:] ?''?([0-9a-f-]{36})' | Select-Object -Last 1
    if ($hit) { return $hit.Matches[0].Groups[1].Value }
    return $null
}

# ---------------------------------------------------------------- icons
# Two styles:
#   logo     - the installed Claude logo with a colored badge and the account initial
#              (built locally from the app's own asset; never redistributed).
#   numerado - the project's own numbered icons (icons/conta-N.ico in the repo).
function Get-BaseIconPng {
    $cached = Join-Path $IconDir 'claude-base.png'
    if (Test-Path $cached) { return $cached }
    $pkg = Get-ClaudePackage
    if ($pkg) {
        foreach ($n in 'Square44x44Logo.targetsize-256_altform-unplated.png',
                       'Square44x44Logo.targetsize-256.png', 'Square150x150Logo.scale-200.png') {
            $src = Join-Path $pkg.InstallLocation "assets\$n"
            if (Test-Path $src) {
                New-Item -ItemType Directory -Path $IconDir -Force | Out-Null
                Copy-Item $src $cached -Force
                return $cached
            }
        }
    }
    return $null
}

function Write-Ico([string]$path, $pngs) {
    $fs = [System.IO.File]::Create($path)
    $bw = New-Object System.IO.BinaryWriter $fs
    $bw.Write([UInt16]0); $bw.Write([UInt16]1); $bw.Write([UInt16]$pngs.Count)
    $offset = 6 + 16 * $pngs.Count
    foreach ($p in $pngs) {
        $s = $p[0]; $data = $p[1]; $b = if ($s -ge 256) { 0 } else { $s }
        $bw.Write([byte]$b); $bw.Write([byte]$b)
        $bw.Write([byte]0); $bw.Write([byte]0); $bw.Write([UInt16]1); $bw.Write([UInt16]32)
        $bw.Write([UInt32]$data.Length); $bw.Write([UInt32]$offset)
        $offset += $data.Length
    }
    foreach ($p in $pngs) { $bw.Write([byte[]]$p[1]) }
    $bw.Close(); $fs.Close()
}

function New-BadgeIcon([string]$file, [string]$cor, [string]$letter) {
    Add-Type -AssemblyName System.Drawing
    New-Item -ItemType Directory -Path $IconDir -Force | Out-Null
    $ico = Join-Path $IconDir ($file + '.ico')
    $basePng = Get-BaseIconPng
    $color = [System.Drawing.ColorTranslator]::FromHtml($cor)
    $pngs = @()
    foreach ($size in 256, 48, 32, 16) {
        $bmp = New-Object System.Drawing.Bitmap $size, $size
        $g = [System.Drawing.Graphics]::FromImage($bmp)
        $g.SmoothingMode = 'AntiAlias'; $g.InterpolationMode = 'HighQualityBicubic'; $g.TextRenderingHint = 'AntiAliasGridFit'
        if ($basePng) {
            $img = [System.Drawing.Image]::FromFile($basePng)
            $g.DrawImage($img, 0, 0, $size, $size); $img.Dispose()
            $d = [int]($size * 0.56); $x = $size - $d; $y = $size - $d
        } else { $d = $size; $x = 0; $y = 0 }
        $brush = New-Object System.Drawing.SolidBrush $color
        $g.FillEllipse($brush, $x, $y, $d - 1, $d - 1)
        if ($basePng -and $size -ge 32) {
            $pen = New-Object System.Drawing.Pen ([System.Drawing.Color]::White), ([Math]::Max(1, $size / 40))
            $g.DrawEllipse($pen, $x, $y, $d - 1, $d - 1); $pen.Dispose()
        }
        $font = New-Object System.Drawing.Font 'Segoe UI', ([float]($d * 0.52)), ([System.Drawing.FontStyle]::Bold), ([System.Drawing.GraphicsUnit]::Pixel)
        $fmt = New-Object System.Drawing.StringFormat
        $fmt.Alignment = 'Center'; $fmt.LineAlignment = 'Center'
        $rect = New-Object System.Drawing.RectangleF $x, ($y + $d * 0.03), $d, $d
        $g.DrawString($letter, $font, [System.Drawing.Brushes]::White, $rect, $fmt)
        $g.Dispose()
        $ms = New-Object System.IO.MemoryStream
        $bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
        $pngs += , @($size, $ms.ToArray())
    }
    Write-Ico $ico $pngs
    return $ico
}

# Numbered icon from the repo: local clone first, then GitHub, then a badge fallback.
function Get-NumberedIcon([int]$numero) {
    New-Item -ItemType Directory -Path $IconDir -Force | Out-Null
    $dest = Join-Path $IconDir "numerado-$numero.ico"
    $name = "conta-$numero.ico"
    $local = if ($PSScriptRoot) { Join-Path $PSScriptRoot "icons\$name" } else { $null }
    if ($local -and (Test-Path $local)) { Copy-Item $local $dest -Force; return $dest }
    if (Test-Path $dest) { return $dest }
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -UseBasicParsing -Uri "$REPO_RAW/icons/$name" -OutFile $dest -TimeoutSec 20
        return $dest
    } catch {
        Write-Log "icone numerado $numero indisponivel: $($_.Exception.Message)"
        return (New-BadgeIcon "numerado-$numero" (Get-CorNumero $numero) ([string]$numero))
    }
}

function Get-AccountIcon($cfg, [string]$nome, [int]$numero, [string]$cor) {
    if ($cfg.estiloIcone -eq 'numerado') { return (Get-NumberedIcon $numero) }
    return (New-BadgeIcon ('conta-' + (Get-Slug $nome)) $cor $nome.Trim().Substring(0, 1).ToUpper())
}

# ---------------------------------------------------------------- shortcuts
# Desktop / Start menu folders. Windows can return an empty path (redirected or
# broken profile folders); fall back to the standard locations then.
function Get-SpecialFolder([string]$which) {
    $p = [Environment]::GetFolderPath($which)
    if ($p) { return $p }
    switch ($which) {
        'Desktop'  { foreach ($c in @((Join-Path $env:USERPROFILE 'OneDrive\Desktop'), (Join-Path $env:USERPROFILE 'Desktop'))) { if (Test-Path $c) { return $c } }; return (Join-Path $env:USERPROFILE 'Desktop') }
        'Programs' { return (Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs') }
    }
    return $env:USERPROFILE
}

function Get-ShortcutPaths([string]$nome) {
    $file = "Claude - $nome.lnk"
    $desktop = (Get-SpecialFolder 'Desktop')
    $start   = Join-Path ((Get-SpecialFolder 'Programs')) 'Claude Contas'
    return @((Join-Path $desktop $file), (Join-Path $start $file))
}

function New-Shortcut([string]$lnk, [string]$scriptArgs, [string]$icon, [string]$desc, [switch]$Visible) {
    New-Item -ItemType Directory -Path (Split-Path $lnk) -Force | Out-Null
    $ws = New-Object -ComObject WScript.Shell
    $sc = $ws.CreateShortcut($lnk)
    $ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $psArgs = "-NoProfile -ExecutionPolicy Bypass -File `"$ScriptPath`" $scriptArgs"
    $conhost = Join-Path $env:SystemRoot 'System32\conhost.exe'
    if (-not $Visible -and [Environment]::OSVersion.Version.Build -ge 17763 -and (Test-Path $conhost)) {
        $sc.TargetPath = $conhost
        $sc.Arguments  = "--headless `"$ps`" $psArgs"
    } else {
        $sc.TargetPath = $ps
        $sc.Arguments  = $(if ($Visible) { $psArgs } else { "-WindowStyle Hidden $psArgs" })
        if (-not $Visible) { $sc.WindowStyle = 7 }
    }
    $sc.WorkingDirectory = $Base
    if ($icon -and (Test-Path $icon)) { $sc.IconLocation = "$icon,0" }
    $sc.Description = $desc
    $sc.Save()
}

function Set-AccountShortcuts($cfg, $conta) {
    $ico = Get-AccountIcon $cfg $conta.nome ([int]$conta.numero) $conta.cor
    foreach ($lnk in Get-ShortcutPaths $conta.nome) {
        New-Shortcut $lnk ("-Abrir `"{0}`"" -f $conta.nome) $ico (T "Abre o Claude na conta $($conta.nome)" "Opens Claude with the $($conta.nome) account")
    }
}

function Set-PrincipalShortcuts($cfg) {
    $p = $cfg.principal
    # On the orange Claude logo an orange badge would disappear: use graphite there.
    $ico = Get-AccountIcon $cfg $p.nome 1 $(if ($cfg.estiloIcone -eq 'logo') { '#262624' } else { $p.cor })
    foreach ($lnk in Get-ShortcutPaths $p.nome) {
        New-Shortcut $lnk ("-Abrir `"{0}`"" -f $p.nome) $ico (T 'Abre o Claude na conta principal' 'Opens Claude with the main account')
    }
}

function Set-MenuShortcut {
    $folder = Join-Path ((Get-SpecialFolder 'Programs')) 'Claude Contas'
    $lnk = Join-Path $folder 'Claude Contas (menu).lnk'
    $ico = New-BadgeIcon 'menu' '#555555' '+'
    New-Shortcut $lnk '' $ico (T 'Menu avançado do Claude Contas' 'Claude Contas advanced menu') -Visible
    $gui = Join-Path $Base 'claude-contas-gui.ps1'
    if (Test-Path -LiteralPath $gui) {
        $panel = Join-Path $folder 'Claude Contas - Painel.lnk'
        New-Item -ItemType Directory -Path $folder -Force | Out-Null
        $ws = New-Object -ComObject WScript.Shell
        $sc = $ws.CreateShortcut($panel)
        $sc.TargetPath = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
        $sc.Arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$gui`""
        $sc.WorkingDirectory = $Base
        $sc.IconLocation = "$ico,0"
        $sc.Description = T 'Painel visual para gerenciar perfis do Claude' 'Visual dashboard to manage Claude profiles'
        $sc.Save()
    }
}

function Remove-AccountShortcuts([string]$nome) {
    foreach ($lnk in Get-ShortcutPaths $nome) { Remove-Item $lnk -Force -ErrorAction SilentlyContinue }
    Remove-Item (Join-Path $IconDir ('conta-' + (Get-Slug $nome) + '.ico')) -Force -ErrorAction SilentlyContinue
}

# Shortcuts made with version 1 (.bat with a fixed version path).
function Get-LegacyShortcuts {
    $found = @()
    $ws = New-Object -ComObject WScript.Shell
    foreach ($dir in @((Get-SpecialFolder 'Desktop'), (Get-SpecialFolder 'Programs'))) {
        Get-ChildItem $dir -Filter '*.lnk' -Recurse -ErrorAction SilentlyContinue | ForEach-Object {
            try {
                $t = $ws.CreateShortcut($_.FullName).TargetPath
                if ($t -like '*.bat' -and (Test-Path $t) -and ((Get-Content $t -Raw) -match 'user-data-dir')) { $found += $_.FullName }
                elseif ($t -like '*\WindowsApps\Claude_*\claude.exe') { $found += $_.FullName }
                # v1 shortcut whose .bat was deleted or moved: a dead "Claude ..." icon.
                elseif ($t -like '*.bat' -and -not (Test-Path $t) -and $_.Name -like 'Claude*') { $found += $_.FullName }
            } catch { }
        }
    }
    # v1 .bat saved straight on the Desktop (its version path dies with every Claude update).
    Get-ChildItem (Get-SpecialFolder 'Desktop') -Filter '*.bat' -ErrorAction SilentlyContinue | ForEach-Object {
        try { if ((Get-Content $_.FullName -Raw) -match 'user-data-dir' -and (Get-Content $_.FullName -Raw) -match 'claude\.exe') { $found += $_.FullName } } catch { }
    }
    return $found
}


# ---------------------------------------------------------------- profile backup / restore
function Get-ProfileFolderByName([string]$nome) {
    $cfg = Get-Config
    if (Test-IsPrincipal $cfg $nome) { return [IO.Path]::GetFullPath($DefaultProfileDir) }
    $conta = Find-Conta $cfg $nome
    if (-not $conta) { throw (T "Conta '$nome' não encontrada." "Account '$nome' was not found.") }
    return [IO.Path]::GetFullPath([string]$conta.pasta)
}

function Assert-ProfileClosed([string]$folder) {
    if ($TestMode) { return }
    if (-not (Test-Path -LiteralPath $folder -PathType Container)) { return }
    $running = @(Get-DesktopProcesses)
    if ($running.Count -gt 0) {
        throw (T 'Feche esta instância do Claude antes de fazer backup ou restauração. Use Sair no ícone perto do relógio.' 'Close this Claude instance before backup or restore. Use Quit from the tray icon.')
    }
    $resourceFiles = @(Get-ChildItem -LiteralPath $folder -File -Force -Recurse -ErrorAction Stop | ForEach-Object FullName)
    $restartOwners = @(Get-RestartManagerOwners $resourceFiles)
    if ($restartOwners.Count -gt 0) {
        $owners = ($restartOwners | ForEach-Object { "#$($_.ProcessId) $($_.ApplicationName)" }) -join '; '
        throw (T "Operação bloqueada: o Restart Manager detectou recursos em uso ($owners). Feche os aplicativos envolvidos e tente novamente." "Operation blocked: Restart Manager detected resources in use ($owners). Close the affected applications and retry.")
    }
}

function Assert-NoProfileReparsePoints([string]$folder) {
    $rootItem = Get-Item -LiteralPath $folder -Force -ErrorAction Stop
    if ($rootItem.Attributes -band [IO.FileAttributes]::ReparsePoint) {
        throw (T 'Operação bloqueada: a pasta do perfil é um link/reparse point.' 'Operation blocked: the profile directory is a link/reparse point.')
    }
    $links = @(Get-ChildItem -LiteralPath $folder -Force -Recurse -ErrorAction Stop | Where-Object { $_.Attributes -band [IO.FileAttributes]::ReparsePoint })
    if ($links.Count -gt 0) {
        throw (T 'Operação bloqueada: o perfil contém links/reparse points. Remova-os ou faça backup manual após avaliar os destinos.' 'Operation blocked: the profile contains links/reparse points. Remove them or perform a manual backup after reviewing their targets.')
    }
}

$BackupExcludedDirectoryNames = @('Cache', 'Code Cache', 'GPUCache', 'DawnCache', 'Crashpad', 'logs', 'blob_storage', 'CacheStorage')
function Test-BackupExcludedItem([string]$fullPath, [string]$basePath) {
    $relative = $fullPath.Substring($basePath.Length).Replace('\','/')
    $segments = @($relative -split '/')
    foreach ($segment in $segments) {
        if ($BackupExcludedDirectoryNames -contains $segment) { return $true }
    }
    return $false
}

function Protect-BackupFile([string]$source, [string]$destination) {
    if ((Get-Item -LiteralPath $source -ErrorAction Stop).Length -gt 67108864) { throw 'Backup criptografado limitado a 64 MiB compactados nesta versão.' }
    $plain = [IO.File]::ReadAllBytes($source)
    try { Protect-BackupBytes $plain $destination } finally { [Array]::Clear($plain,0,$plain.Length) }
}
function Protect-BackupBytes([byte[]]$plain, [string]$destination) {
    Add-Type -AssemblyName System.Security
    if ($plain.Length -gt 67108864) { throw 'Backup criptografado limitado a 64 MiB compactados nesta versão.' }
    $headerEntropy = [Text.Encoding]::UTF8.GetBytes('DZ23.Backup.Envelope.Header.v2')
    $key = New-Object byte[] 32
    $rng = [Security.Cryptography.RandomNumberGenerator]::Create()
    $out = $null
    try {
        $rng.GetBytes($key)
        $header = [pscustomobject]@{
            format = 'dz23-backup-envelope'; version = 2; blockSize = 1048576
            key = [Convert]::ToBase64String($key); backupId = ([guid]::NewGuid()).ToString('D')
        } | ConvertTo-Json -Compress
        $protectedHeader = [Security.Cryptography.ProtectedData]::Protect(
            [Text.Encoding]::UTF8.GetBytes($header), $headerEntropy,
            [Security.Cryptography.DataProtectionScope]::CurrentUser)
        $magic = [Text.Encoding]::ASCII.GetBytes("DZ23-ENVELOPE-2`n")
        $out = [IO.File]::Open($destination, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write, [IO.FileShare]::None)
        $out.Write($magic, 0, $magic.Length)
        $out.Write([BitConverter]::GetBytes([int]$protectedHeader.Length), 0, 4)
        $out.Write($protectedHeader, 0, $protectedHeader.Length)
        $offset = 0; $index = 0
        while ($offset -lt $plain.Length) {
            $count = [Math]::Min(1048576, $plain.Length - $offset)
            $chunk = New-Object byte[] $count
            [Array]::Copy($plain, $offset, $chunk, 0, $count)
            $entropy = [Text.Encoding]::UTF8.GetBytes("DZ23.Backup.Envelope.Block.v2:${index}:" + [Convert]::ToBase64String($key))
            $cipher = [Security.Cryptography.ProtectedData]::Protect($chunk, $entropy, [Security.Cryptography.DataProtectionScope]::CurrentUser)
            $out.Write([BitConverter]::GetBytes([int]$index), 0, 4)
            $out.Write([BitConverter]::GetBytes([int]$cipher.Length), 0, 4)
            $out.Write($cipher, 0, $cipher.Length)
            [Array]::Clear($chunk, 0, $chunk.Length); [Array]::Clear($cipher, 0, $cipher.Length)
            $offset += $count; $index++
        }
        $final = [Text.Encoding]::ASCII.GetBytes('DZ23-BACKUP-FINAL-2')
        $finalEntropy = [Text.Encoding]::UTF8.GetBytes("DZ23.Backup.Envelope.Block.v2:-1:" + [Convert]::ToBase64String($key))
        $finalCipher = [Security.Cryptography.ProtectedData]::Protect($final, $finalEntropy, [Security.Cryptography.DataProtectionScope]::CurrentUser)
        $out.Write([BitConverter]::GetBytes(-1), 0, 4)
        $out.Write([BitConverter]::GetBytes([int]$finalCipher.Length), 0, 4)
        $out.Write($finalCipher, 0, $finalCipher.Length)
        $out.Flush($true)
        [Array]::Clear($final, 0, $final.Length); [Array]::Clear($finalCipher, 0, $finalCipher.Length)
    } finally {
        if ($out) { $out.Dispose() }
        if ($rng) { $rng.Dispose() }
        [Array]::Clear($key, 0, $key.Length)
        [Array]::Clear($plain,0,$plain.Length)
    }
}

function Ensure-ChunkedBackupStreamType {
    if ('DZ23.ChunkedProtectedWriteStream' -as [type]) { return }
    Add-Type -AssemblyName System.Security
    $protectedDataAssembly = $null
    try { $protectedDataAssembly = [Security.Cryptography.ProtectedData].Assembly.Location } catch { }
    $csharpReferences = if ($protectedDataAssembly) { @($protectedDataAssembly) } else { @() }
    Add-Type -TypeDefinition @'
using System;
using System.IO;
using System.Security.Cryptography;

namespace DZ23 {
    public sealed class ChunkedProtectedWriteStream : Stream {
        private readonly FileStream output;
        private readonly byte[] buffer = new byte[1024 * 1024];
        private int buffered;
        private bool disposed;
        private static readonly byte[] Entropy = System.Text.Encoding.UTF8.GetBytes("DZ23.Backup.v1");
        private static readonly byte[] Magic = System.Text.Encoding.ASCII.GetBytes("DZ23-STREAM-1\n");

        public ChunkedProtectedWriteStream(string path) {
            output = new FileStream(path, FileMode.CreateNew, FileAccess.Write, FileShare.None, 1024 * 1024, FileOptions.SequentialScan);
            output.Write(Magic, 0, Magic.Length);
        }
        private void FlushChunk() {
            if (buffered == 0) return;
            byte[] plain = new byte[buffered];
            Buffer.BlockCopy(buffer, 0, plain, 0, buffered);
            byte[] cipher = System.Security.Cryptography.ProtectedData.Protect(plain, Entropy, System.Security.Cryptography.DataProtectionScope.CurrentUser);
            output.Write(BitConverter.GetBytes(cipher.Length), 0, 4);
            output.Write(cipher, 0, cipher.Length);
            Array.Clear(plain, 0, plain.Length);
            Array.Clear(cipher, 0, cipher.Length);
            buffered = 0;
        }
        public override void Write(byte[] source, int offset, int count) {
            if (disposed) throw new ObjectDisposedException("ChunkedProtectedWriteStream");
            while (count > 0) {
                int copy = Math.Min(count, buffer.Length - buffered);
                Buffer.BlockCopy(source, offset, buffer, buffered, copy);
                buffered += copy; offset += copy; count -= copy;
                if (buffered == buffer.Length) FlushChunk();
            }
        }
        public override void Flush() { }
        protected override void Dispose(bool disposing) {
            if (!disposed) {
                if (disposing) { FlushChunk(); output.Flush(true); output.Dispose(); }
                disposed = true;
            }
            base.Dispose(disposing);
        }
        public override bool CanRead { get { return false; } }
        public override bool CanSeek { get { return false; } }
        public override bool CanWrite { get { return !disposed; } }
        public override long Length { get { throw new NotSupportedException(); } }
        public override long Position { get { throw new NotSupportedException(); } set { throw new NotSupportedException(); } }
        public override int Read(byte[] buffer, int offset, int count) { throw new NotSupportedException(); }
        public override long Seek(long offset, SeekOrigin origin) { throw new NotSupportedException(); }
        public override void SetLength(long value) { throw new NotSupportedException(); }
    }
}
'@ -ReferencedAssemblies $csharpReferences
}
function Open-ProtectedBackup([string]$path) {
    Add-Type -AssemblyName System.Security
    $script:LastProtectedBackupTempPath = $null
    if ((Get-Item -LiteralPath $path -ErrorAction Stop).Length -gt 5368709120) { throw 'Backup criptografado excede o limite de 5 GB.' }
    $envelopeMagic = [Text.Encoding]::ASCII.GetBytes("DZ23-ENVELOPE-2`n")
    $envelopeProbe = [IO.File]::OpenRead($path)
    try {
        $envelopeHeader = New-Object byte[] $envelopeMagic.Length
        $envelopeRead = $envelopeProbe.Read($envelopeHeader, 0, $envelopeHeader.Length)
    } finally { $envelopeProbe.Dispose() }
    if ($envelopeRead -eq $envelopeMagic.Length -and [Linq.Enumerable]::SequenceEqual($envelopeHeader, $envelopeMagic)) {
        $input = [IO.File]::OpenRead($path)
        $plainStream = [IO.MemoryStream]::new()
        try {
            [void]$input.Seek($envelopeMagic.Length, [IO.SeekOrigin]::Begin)
            $lengthBytes = New-Object byte[] 4
            if ($input.Read($lengthBytes, 0, 4) -ne 4) { throw 'Envelope de backup truncado antes do cabeçalho.' }
            $headerLength = [BitConverter]::ToInt32($lengthBytes, 0)
            if ($headerLength -lt 1 -or $headerLength -gt 1048576) { throw 'Envelope de backup contém cabeçalho inválido.' }
            $protectedHeader = New-Object byte[] $headerLength
            if ($input.Read($protectedHeader, 0, $headerLength) -ne $headerLength) { throw 'Envelope de backup contém cabeçalho truncado.' }
            $headerBytes = [Security.Cryptography.ProtectedData]::Unprotect($protectedHeader, [Text.Encoding]::UTF8.GetBytes('DZ23.Backup.Envelope.Header.v2'), [Security.Cryptography.DataProtectionScope]::CurrentUser)
            $header = ([Text.Encoding]::UTF8.GetString($headerBytes) | ConvertFrom-Json -ErrorAction Stop)
            if ($header.format -ne 'dz23-backup-envelope' -or [int]$header.version -ne 2 -or [int]$header.blockSize -ne 1048576) { throw 'Envelope de backup incompatível.' }
            $key = [Convert]::FromBase64String([string]$header.key)
            if ($key.Length -ne 32) { throw 'Envelope de backup contém chave inválida.' }
            $expectedIndex = 0; $sawFinal = $false
            while ($input.Position -lt $input.Length) {
                if ($input.Read($lengthBytes, 0, 4) -ne 4) { throw 'Envelope de backup truncado no índice.' }
                $index = [BitConverter]::ToInt32($lengthBytes, 0)
                if ($input.Read($lengthBytes, 0, 4) -ne 4) { throw 'Envelope de backup truncado no tamanho do bloco.' }
                $cipherLength = [BitConverter]::ToInt32($lengthBytes, 0)
                if ($cipherLength -lt 1 -or $cipherLength -gt 20971520) { throw 'Envelope de backup contém bloco inválido.' }
                $cipher = New-Object byte[] $cipherLength
                if ($input.Read($cipher, 0, $cipherLength) -ne $cipherLength) { throw 'Envelope de backup truncado no bloco.' }
                $entropy = [Text.Encoding]::UTF8.GetBytes("DZ23.Backup.Envelope.Block.v2:${index}:" + [Convert]::ToBase64String($key))
                $chunk = [Security.Cryptography.ProtectedData]::Unprotect($cipher, $entropy, [Security.Cryptography.DataProtectionScope]::CurrentUser)
                if ($index -eq -1) {
                    if ($sawFinal -or $expectedIndex -lt 0 -or [Text.Encoding]::ASCII.GetString($chunk) -cne 'DZ23-BACKUP-FINAL-2') { throw 'Envelope de backup sem marcador final válido.' }
                    $sawFinal = $true
                } else {
                    if ($sawFinal -or $index -ne $expectedIndex -or $chunk.Length -gt 1048576) { throw 'Envelope de backup contém bloco fora de ordem.' }
                    $plainStream.Write($chunk, 0, $chunk.Length); $expectedIndex++
                }
                [Array]::Clear($cipher, 0, $cipher.Length); [Array]::Clear($chunk, 0, $chunk.Length)
            }
            if (-not $sawFinal) { throw 'Envelope de backup truncado: marcador final ausente.' }
            $plainStream.Position = 0
            return $plainStream
        } catch { $plainStream.Dispose(); throw } finally { $input.Dispose() }
    }
    $magic = [Text.Encoding]::ASCII.GetBytes('DZ23-STREAM-1' + [char]10)
    $probe = [IO.File]::OpenRead($path)
    try {
        $header = New-Object byte[] $magic.Length
        $read = $probe.Read($header, 0, $header.Length)
    } finally { $probe.Dispose() }
    if ($read -eq $magic.Length -and [Linq.Enumerable]::SequenceEqual($header, $magic)) {
        $temp = Join-Path ([IO.Path]::GetDirectoryName($path)) ('.restore-input-' + [guid]::NewGuid().ToString('N') + '.tmp')
        $input = $null; $output = $null
        try {
            $input = [IO.File]::OpenRead($path)
            [void]$input.Seek($magic.Length, [IO.SeekOrigin]::Begin)
            $output = [IO.File]::Open($temp, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write, [IO.FileShare]::None)
            $entropy = [Text.Encoding]::UTF8.GetBytes('DZ23.Backup.v1')
            while ($input.Position -lt $input.Length) {
                $lengthBytes = New-Object byte[] 4
                if ($input.Read($lengthBytes, 0, 4) -ne 4) { throw 'Backup streaming truncado no cabeçalho do bloco.' }
                $length = [BitConverter]::ToInt32($lengthBytes, 0)
                if ($length -lt 1 -or $length -gt 20971520) { throw 'Backup streaming contém bloco inválido.' }
                $cipher = New-Object byte[] $length
                $offset = 0
                while ($offset -lt $length) {
                    $n = $input.Read($cipher, $offset, $length - $offset)
                    if ($n -le 0) { throw 'Backup streaming truncado no bloco.' }
                    $offset += $n
                }
                $plain = [Security.Cryptography.ProtectedData]::Unprotect($cipher, $entropy, [Security.Cryptography.DataProtectionScope]::CurrentUser)
                $output.Write($plain, 0, $plain.Length)
                [Array]::Clear($cipher, 0, $cipher.Length)
                [Array]::Clear($plain, 0, $plain.Length)
            }
            $output.Flush($true)
        } catch {
            if ($output) { $output.Dispose() }
            if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Force -ErrorAction SilentlyContinue }
            throw
        } finally { if ($input) { $input.Dispose() }; if ($output) { $output.Dispose() } }
        $script:LastProtectedBackupTempPath = $temp
        return [IO.File]::Open($temp, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::Read)
    }
    $cipherBytes = [IO.File]::ReadAllBytes($path)
    try {
        $plain = [Security.Cryptography.ProtectedData]::Unprotect($cipherBytes, [Text.Encoding]::UTF8.GetBytes('DZ23.Backup.v1'), [Security.Cryptography.DataProtectionScope]::CurrentUser)
        return [IO.MemoryStream]::new($plain,$false)
    } finally { [Array]::Clear($cipherBytes, 0, $cipherBytes.Length) }
}

function Get-RestoreJournalPath([string]$folder) {
    $canonical = Get-NormalizedPath $folder
    $sha = [Security.Cryptography.SHA256]::Create()
    try {
        $bytes = [Text.Encoding]::UTF8.GetBytes($canonical.ToUpperInvariant())
        $hash = [BitConverter]::ToString($sha.ComputeHash($bytes)).Replace('-', '')
    } finally { $sha.Dispose() }
    return Join-Path (Join-Path $Base 'restore-journals') ($hash + '.json')
}

function Write-RestoreJournal($journal) {
    $path = Get-RestoreJournalPath ([string]$journal.folder)
    $dir = Split-Path -Parent $path
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    if (Test-PathChainHasReparsePoint $dir) { throw 'Diretório de journal de restauração contém reparse point.' }
    $tmp = $path + '.' + [guid]::NewGuid().ToString('N') + '.tmp'
    try {
        $json = $journal | ConvertTo-Json -Depth 8
        Set-Content -LiteralPath $tmp -Value $json -Encoding UTF8
        [void](Get-Content -LiteralPath $tmp -Raw -Encoding UTF8 | ConvertFrom-Json -ErrorAction Stop)
        if (Test-Path -LiteralPath $path) {
            $journalBackup = $path + '.bak'
            try { [IO.File]::Replace($tmp, $path, $journalBackup, $true) }
            finally { if (Test-Path -LiteralPath $journalBackup) { Remove-Item -LiteralPath $journalBackup -Force -ErrorAction SilentlyContinue } }
        } else { Move-Item -LiteralPath $tmp -Destination $path -Force -ErrorAction Stop }
    } finally { if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue } }
}

function Recover-RestoreJournals {
    $dir = Join-Path $Base 'restore-journals'
    if (-not (Test-Path -LiteralPath $dir -PathType Container)) { return }
    if (Test-PathChainHasReparsePoint $dir) { throw 'Diretório de journal de restauração inseguro.' }
    foreach ($file in @(Get-ChildItem -LiteralPath $dir -Filter '*.json' -File -Force)) {
        $journal = Get-Content -LiteralPath $file.FullName -Raw -Encoding UTF8 | ConvertFrom-Json -ErrorAction Stop
        if ($journal.state -eq 'CLEANED') { continue }
        $folder = [IO.Path]::GetFullPath([string]$journal.folder)
        $stage = [IO.Path]::GetFullPath([string]$journal.stage)
        $rollback = [IO.Path]::GetFullPath([string]$journal.rollback)
        $allowedRoots = @([string]$env:LOCALAPPDATA, [string]$env:USERPROFILE) | Where-Object { $_ }
        foreach ($candidate in @($folder,$stage,$rollback)) {
            if (-not (@($allowedRoots | Where-Object { Test-PathContains $_ $candidate }).Count -gt 0)) {
                throw 'Journal de restauração aponta para caminho fora da área local permitida.'
            }
            if (Test-PathChainHasReparsePoint $candidate) {
                throw 'Journal de restauração aponta para cadeia com reparse point.'
            }
        }
        switch ([string]$journal.state) {
            'PREPARED' { if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction Stop }; $journal.state = 'CLEANED' }
            'STAGED' { if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction Stop }; $journal.state = 'CLEANED' }
            'SWAPPING' {
                if (-not (Test-Path -LiteralPath $folder) -and (Test-Path -LiteralPath $rollback)) {
                    Move-Item -LiteralPath $rollback -Destination $folder -ErrorAction Stop
                }
                if (-not (Test-Path -LiteralPath $folder)) { throw "Recuperação de restauração requer intervenção: $rollback" }
                if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction Stop }
                $journal.state = 'CLEANED'
            }
            'COMMITTED' { if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction Stop }; $journal.state = 'CLEANED' }
            default { throw "Estado de journal de restauração desconhecido: $($journal.state)" }
        }
        $journal.updatedAtUtc = [DateTime]::UtcNow.ToString('o')
        Write-RestoreJournal $journal
    }
}

function Ensure-PrivateDataDirectoryAcl([string]$path) {
    if (-not (Test-Path -LiteralPath $path -PathType Container)) { throw 'Data directory does not exist.' }
    if (Test-PathChainHasReparsePoint $path) { throw 'Data directory contains a reparse point.' }
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent().Name
    $acl = Get-Acl -LiteralPath $path -ErrorAction Stop
    $existingCurrent = @($acl.Access | Where-Object {
        $_.IdentityReference.Value -eq $identity -and
        $_.AccessControlType -eq [System.Security.AccessControl.AccessControlType]::Allow -and
        $_.FileSystemRights -match 'FullControl'
    })
    $existingOther = @($acl.Access | Where-Object { $_.IdentityReference.Value -ne $identity })
    if ($existingCurrent.Count -gt 0 -and $existingOther.Count -eq 0) { return }
    $acl.SetAccessRuleProtection($true, $false)
    foreach ($rule in @($acl.Access)) { [void]$acl.RemoveAccessRule($rule) }
    $inheritance = [System.Security.AccessControl.InheritanceFlags]([int][System.Security.AccessControl.InheritanceFlags]::ContainerInherit -bor [int][System.Security.AccessControl.InheritanceFlags]::ObjectInherit)
    $rule = New-Object System.Security.AccessControl.FileSystemAccessRule -ArgumentList @(
        $identity,
        [System.Security.AccessControl.FileSystemRights]::FullControl,
        $inheritance,
        [System.Security.AccessControl.PropagationFlags]::None,
        [System.Security.AccessControl.AccessControlType]::Allow
    )
    $acl.AddAccessRule($rule)
    Set-Acl -LiteralPath $path -AclObject $acl -ErrorAction Stop
    $verified = Get-Acl -LiteralPath $path -ErrorAction Stop
    $currentRules = @($verified.Access | Where-Object {
        $_.IdentityReference.Value -eq $identity -and
        $_.AccessControlType -eq [System.Security.AccessControl.AccessControlType]::Allow -and
        $_.FileSystemRights -match 'FullControl'
    })
    $otherRules = @($verified.Access | Where-Object { $_.IdentityReference.Value -ne $identity })
    if ($currentRules.Count -eq 0 -or $otherRules.Count -gt 0) {
        throw 'Data directory ACL could not be verified as current-user-only.'
    }
}

function Set-PrivateStagingAcl([string]$path) {
    Ensure-PrivateDataDirectoryAcl $path
}

function Set-PrivateBackupFileAcl([string]$path) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw 'Backup artifact does not exist.' }
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent().Name
    $verified = Get-Acl -LiteralPath $path -ErrorAction Stop
    if (@($verified.Access | Where-Object { $_.IdentityReference.Value -eq $identity -and $_.FileSystemRights -match 'FullControl' }).Count -eq 0) {
        throw 'Backup artifact did not inherit a verified private ACL.'
    }
}

function Ensure-PrivateBackupDirectoryAcl([string]$path) {
    if (-not (Test-Path -LiteralPath $path -PathType Container)) { throw 'Backup directory does not exist.' }
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent().Name
    $acl = Get-Acl -LiteralPath $path -ErrorAction Stop
    $hasCurrent = @($acl.Access | Where-Object { $_.IdentityReference.Value -eq $identity -and $_.FileSystemRights -match 'FullControl' }).Count -gt 0
    $hasOther = @($acl.Access | Where-Object { $_.IdentityReference.Value -ne $identity }).Count -gt 0
    if ($hasCurrent -and -not $hasOther) { return }
    Set-PrivateStagingAcl $path
}

function Test-BackupCancellation([string]$phase) {
    if ($script:BackupCancellationRequested) { throw "Backup cancelled during $phase." }
    if ($script:BackupCancellationProbe) {
        $cancel = & $script:BackupCancellationProbe $phase
        if ($cancel) { throw "Backup cancelled during $phase." }
    }
}

function Test-RestoreFault([string]$phase) {
    if ($script:RestoreFaultProbe) { & $script:RestoreFaultProbe $phase }
}

function Get-BackupRetentionCount($cfg) {
    $value = if ($cfg -and $cfg.backup) { $cfg.backup.retentionCount } else { 10 }
    $count = 0
    if (-not [int]::TryParse([string]$value, [ref]$count) -or $count -lt 1 -or $count -gt 100) {
        throw 'Backup retention must be an integer between 1 and 100.'
    }
    return $count
}

function Get-BackupInventory([string]$directory = $BackupDir) {
    if (-not (Test-Path -LiteralPath $directory -PathType Container)) { return @() }
    foreach ($file in @(Get-ChildItem -LiteralPath $directory -Filter '*.dzbackup' -File -Force | Sort-Object LastWriteTimeUtc -Descending)) {
        [pscustomobject]@{
            name = $file.Name
            length = [long]$file.Length
            sha256 = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256 -ErrorAction Stop).Hash
            lastWriteTimeUtc = $file.LastWriteTimeUtc.ToString('o')
        }
    }
}

function Write-BackupInventory([string]$directory, [int]$retentionCount) {
    $inventoryPath = Join-Path $directory 'inventory.json'
    $tmp = $inventoryPath + '.partial-' + [guid]::NewGuid().ToString('N')
    try {
        $payload = [pscustomobject]@{
            format = 'dz23-backup-inventory'
            formatVersion = 1
            generatedAtUtc = [DateTime]::UtcNow.ToString('o')
            retentionCount = $retentionCount
            backups = @(Get-BackupInventory $directory)
        } | ConvertTo-Json -Depth 8
        Set-Content -LiteralPath $tmp -Value $payload -Encoding UTF8
        [void](Get-Content -LiteralPath $tmp -Raw -Encoding UTF8 | ConvertFrom-Json -ErrorAction Stop)
        Set-PrivateBackupFileAcl $tmp
        if (Test-Path -LiteralPath $inventoryPath) {
            $old = $inventoryPath + '.bak'
            try { [IO.File]::Replace($tmp, $inventoryPath, $old, $true) }
            finally { if (Test-Path -LiteralPath $old) { Remove-Item -LiteralPath $old -Force -ErrorAction SilentlyContinue } }
        } else { Move-Item -LiteralPath $tmp -Destination $inventoryPath -Force -ErrorAction Stop }
        Set-PrivateBackupFileAcl $inventoryPath
    } finally {
        if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
    }
    return $inventoryPath
}

function Invoke-BackupRetention([string]$directory, [string]$slug, [int]$retentionCount, [string]$currentPath) {
    $pattern = $slug + '-*.dzbackup'
    $candidates = @(Get-ChildItem -LiteralPath $directory -Filter $pattern -File -Force | Sort-Object LastWriteTimeUtc -Descending)
    $kept = 0
    foreach ($candidate in $candidates) {
        if ([string]::Equals($candidate.FullName, $currentPath, [StringComparison]::OrdinalIgnoreCase)) { $kept++; continue }
        if ($kept -lt $retentionCount) { $kept++; continue }
        Remove-Item -LiteralPath $candidate.FullName -Force -ErrorAction Stop
    }
}

function Assert-RestoredManifest([string]$stage, [object[]]$manifestFiles) {
    foreach ($record in @($manifestFiles)) {
        $relative = ([string]$record.path).Replace('/','\')
        $restored = Join-Path $stage $relative
        $file = Get-Item -LiteralPath $restored -Force -ErrorAction Stop
        if ($file.Length -ne [long]$record.length) { throw "Tamanho divergente após extração: $relative" }
        $actualHash = (Get-FileHash -LiteralPath $restored -Algorithm SHA256 -ErrorAction Stop).Hash
        if (-not [string]::Equals($actualHash, [string]$record.sha256, [StringComparison]::OrdinalIgnoreCase)) {
            throw "SHA-256 divergente após extração: $relative"
        }
    }
}

function Assert-RestoreCommitTargetAvailable([string]$folder, [string]$stage) {
    if (Test-Path -LiteralPath $folder) {
        throw "Diretório de restauração recriado externamente; preserve ambos os perfis e recupere manualmente: $folder"
    }
    if (-not (Test-Path -LiteralPath $stage -PathType Container)) {
        throw "Staging de restauração desapareceu antes do commit: $stage"
    }
}

function Backup-Profile([string]$nome) {
    $lifecycleLock = Enter-ExclusiveFileLock (Join-Path (Join-Path $Base 'locks') 'lifecycle.lock') 'operação de perfil'
    try {
    $folder = Get-ProfileFolderByName $nome
    $operationLock = Enter-ProfileOperationLock $folder
    $zipMemory = $null
    $archive = $null
    $fs = $null
    $decryptedTempPath = $null
    try {
        Assert-ProfileClosed $folder
        if (-not (Test-Path -LiteralPath $folder -PathType Container)) {
            throw (T 'A pasta do perfil não existe.' 'The profile folder does not exist.')
        }
        if (Test-PathChainHasReparsePoint $folder) {
            throw (T 'Backup bloqueado: o caminho do perfil contém link/junction/reparse point.' 'Backup blocked: the profile path contains a link/junction/reparse point.')
        }
        Assert-NoProfileReparsePoints $folder
        New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null
        if (Test-PathChainHasReparsePoint $BackupDir) {
            throw (T 'Pasta de backups contém link/junction/reparse point.' 'Backup directory contains a link/junction/reparse point.')
        }
        Ensure-PrivateBackupDirectoryAcl $BackupDir
        $cfg = Get-Config
        $retentionCount = Get-BackupRetentionCount $cfg
        $accountRecord = if (Test-IsPrincipal $cfg $nome) { $cfg.principal } else { Find-Conta $cfg $nome }
        if (-not $accountRecord -or -not $accountRecord.id) { throw 'ID estável do perfil ausente; recarregue a configuração antes do backup.' }
        $accountId = [string]$accountRecord.id
        $slug = Get-Slug $nome
        $stamp = Get-Date -Format 'yyyyMMdd-HHmmss-fff'
        $dest = Join-Path $BackupDir ($slug + '-' + $stamp + '-' + [guid]::NewGuid().ToString('N') + '.dzbackup')
        Add-Type -AssemblyName System.IO.Compression
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $fileRecords = [System.Collections.Generic.List[object]]::new()
        $seen = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
        $basePath = [IO.Path]::GetFullPath($folder).TrimEnd([char]'\') + '\'
        $allItems = @(Get-ChildItem -LiteralPath $folder -Force -Recurse -ErrorAction Stop)
        $items = @($allItems | Where-Object { -not (Test-BackupExcludedItem $_.FullName $basePath) })
        if ($items.Count -gt 50000) { throw 'Backup bloqueado: o perfil contém mais de 50.000 entradas.' }
        $totalBytes = [long]0
        foreach ($candidateItem in $items) { if (-not $candidateItem.PSIsContainer) { $totalBytes += [long]$candidateItem.Length } }
        if ($totalBytes -gt 10737418240) { throw 'Backup bloqueado: o perfil excede o limite de 10 GB.' }

        if ($totalBytes -gt 67108864) {
            # Large profiles use a non-seekable encrypted stream. Each 1 MiB
            # frame is DPAPI-authenticated independently; file contents never
            # become one in-memory byte array.
            Ensure-ChunkedBackupStreamType
            $encrypted = $dest + '.partial-' + [guid]::NewGuid().ToString('N')
            $streaming = $null
            $plainZipPath = $null
            $plainZipStream = $null
            try {
                Test-BackupCancellation 'streaming archive construction'
                if ($PSEdition -eq 'Desktop') {
                    # .NET Framework ZipArchive requires a seekable output;
                    # keep the compatibility spool bounded by streaming it into
                    # the protected frames immediately after finalization.
                    $plainZipPath = $dest + '.zip-tmp-' + [guid]::NewGuid().ToString('N')
                    $plainZipStream = [IO.FileStream]::new($plainZipPath, [IO.FileMode]::CreateNew, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None, 1048576, [IO.FileOptions]::SequentialScan)
                    $archiveStream = $plainZipStream
                } else {
                    $streaming = [DZ23.ChunkedProtectedWriteStream]::new($encrypted)
                    $archiveStream = $streaming
                }
                $archive = [IO.Compression.ZipArchive]::new($archiveStream, [IO.Compression.ZipArchiveMode]::Create, $true)
                foreach ($item in $items) {
                    Test-BackupCancellation 'streaming archive construction'
                    if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Reparse point detected: $($item.FullName)" }
                    $relative = $item.FullName.Substring($basePath.Length).Replace('\','/')
                    if (@($relative -split '/').Count -gt 64) { throw 'Backup bloqueado: profundidade de diretórios excede 64 níveis.' }
                    if ([string]::Equals($relative, '__DZ23_BACKUP_MANIFEST.json', [StringComparison]::OrdinalIgnoreCase)) { throw 'O perfil contém um arquivo reservado pelo formato de backup: __DZ23_BACKUP_MANIFEST.json' }
                    if (-not $seen.Add($relative)) { throw "Colisão de caminho no perfil: $relative" }
                    if ($item.PSIsContainer) {
                        [void]$archive.CreateEntry($relative.TrimEnd('/') + '/')
                    } else {
                        $before = (Get-FileHash -LiteralPath $item.FullName -Algorithm SHA256 -ErrorAction Stop).Hash
                        [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $item.FullName, $relative, [IO.Compression.CompressionLevel]::Optimal)
                        $after = (Get-FileHash -LiteralPath $item.FullName -Algorithm SHA256 -ErrorAction Stop).Hash
                        if ($before -ne $after) { throw (T "O arquivo mudou durante o backup: $relative. Feche aplicativos que possam alterar o perfil e tente novamente." "A file changed during backup: $relative. Close applications that may modify the profile and retry.") }
                        $fileRecords.Add([pscustomobject]@{ path = $relative; length = [long]$item.Length; sha256 = $after })
                    }
                }
                $manifest = [pscustomobject]@{ format = 'dz23-claude-profile-backup'; formatVersion = 3; accountId = $accountId; createdAtUtc = [DateTime]::UtcNow.ToString('o'); accountName = $nome; toolVersion = $ToolVersion; files = @($fileRecords.ToArray()) } | ConvertTo-Json -Depth 8
                $entry = $archive.CreateEntry('__DZ23_BACKUP_MANIFEST.json')
                $writer = [IO.StreamWriter]::new($entry.Open(), [Text.Encoding]::UTF8)
                try { $writer.Write($manifest) } finally { $writer.Dispose() }
                $archive.Dispose(); $archive = $null
                if ($plainZipStream) {
                    $plainZipStream.Dispose(); $plainZipStream = $null
                    $streaming = [DZ23.ChunkedProtectedWriteStream]::new($encrypted)
                    $plainInput = [IO.File]::OpenRead($plainZipPath)
                    try { $plainInput.CopyTo($streaming, 1048576) } finally { $plainInput.Dispose(); $streaming.Dispose(); $streaming = $null }
                    Remove-Item -LiteralPath $plainZipPath -Force -ErrorAction Stop
                    $plainZipPath = $null
                } elseif ($streaming) {
                    $streaming.Dispose(); $streaming = $null
                }
                Set-PrivateBackupFileAcl $encrypted
                Test-BackupCancellation 'before publication'
                Assert-ProfileClosed $folder
                Move-Item -LiteralPath $encrypted -Destination $dest -ErrorAction Stop
                Set-PrivateBackupFileAcl $dest
                if (-not (Test-Path -LiteralPath $dest -PathType Leaf)) { throw 'Atomic backup publication could not be verified.' }
            } finally {
                if ($archive) { $archive.Dispose() }
                if ($streaming) { $streaming.Dispose() }
                if ($plainZipStream) { $plainZipStream.Dispose() }
                if ($plainZipPath -and (Test-Path -LiteralPath $plainZipPath)) { Remove-Item -LiteralPath $plainZipPath -Force -ErrorAction SilentlyContinue }
                if (Test-Path -LiteralPath $encrypted) { Remove-Item -LiteralPath $encrypted -Force -ErrorAction Stop }
            }
            Invoke-BackupRetention $BackupDir $slug $retentionCount $dest
            Write-BackupInventory $BackupDir $retentionCount | Out-Null
            Write-Log "streaming backup perfil '$nome': $dest; files=$($fileRecords.Count)"
            Ok ((T 'Backup streaming criado e verificado: ' 'Streaming backup created and verified: ') + $dest)
            return $dest
        }
        # Build the bounded legacy backup entirely in memory. The previous flow
        # wrote a readable ZIP to disk before DPAPI protection, which could leak
        # session data after a crash. The 64 MiB cap is enforced before publish.
        $zipMemory = [IO.MemoryStream]::new()
        $fs = $zipMemory
        $archive = [IO.Compression.ZipArchive]::new($fs, [IO.Compression.ZipArchiveMode]::Create, $true)
        foreach ($item in $items) {
            Test-BackupCancellation 'archive construction'
            if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
                throw "Reparse point detected: $($item.FullName)"
            }
            $relative = $item.FullName.Substring($basePath.Length).Replace('\','/')
            if (@($relative -split '/').Count -gt 64) { throw 'Backup bloqueado: profundidade de diretórios excede 64 níveis.' }
            if ([string]::Equals($relative, '__DZ23_BACKUP_MANIFEST.json', [StringComparison]::OrdinalIgnoreCase)) {
                throw 'O perfil contém um arquivo reservado pelo formato de backup: __DZ23_BACKUP_MANIFEST.json'
            }
            if (-not $seen.Add($relative)) { throw "Colisão de caminho no perfil: $relative" }
            if ($item.PSIsContainer) {
                [void]$archive.CreateEntry($relative.TrimEnd('/') + '/')
            } else {
                $before = (Get-FileHash -LiteralPath $item.FullName -Algorithm SHA256 -ErrorAction Stop).Hash
                [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
                    $archive, $item.FullName, $relative, [IO.Compression.CompressionLevel]::Optimal
                )
                if ($zipMemory.Length -gt 67108864) {
                    throw 'Backup bloqueado: o ZIP compactado excede o limite de 64 MiB em memória.'
                }
                $after = (Get-FileHash -LiteralPath $item.FullName -Algorithm SHA256 -ErrorAction Stop).Hash
                if ($before -ne $after) {
                    throw (T "O arquivo mudou durante o backup: $relative. Feche aplicativos que possam alterar o perfil e tente novamente." "A file changed during backup: $relative. Close applications that may modify the profile and retry.")
                }
                $fileRecords.Add([pscustomobject]@{
                    path = $relative
                    length = [long]$item.Length
                    sha256 = $after
                })
            }
        }
        $manifest = [pscustomobject]@{
            format = 'dz23-claude-profile-backup'
            formatVersion = 3
            accountId = $accountId
            createdAtUtc = [DateTime]::UtcNow.ToString('o')
            accountName = $nome
            toolVersion = $ToolVersion
            files = @($fileRecords.ToArray())
        } | ConvertTo-Json -Depth 8
        $entry = $archive.CreateEntry('__DZ23_BACKUP_MANIFEST.json')
        $writer = [IO.StreamWriter]::new($entry.Open(), [Text.Encoding]::UTF8)
        try { $writer.Write($manifest) } finally { $writer.Dispose() }
        $archive.Dispose(); $archive = $null
        $fs.Dispose(); $fs = $null

        # Re-open the completed ZIP and hash its actual compressed payload after
        # decompression. The manifest records source hashes; this verifies the
        # archive bytes contain the same file content before the ZIP is published.
        $zipBytes = $zipMemory.ToArray()
        $verifyFs = [IO.MemoryStream]::new($zipBytes, $false)
        $verifyArchive = $null
        try {
            $verifyArchive = [IO.Compression.ZipArchive]::new($verifyFs, [IO.Compression.ZipArchiveMode]::Read, $true)
            $manifestEntry = $verifyArchive.GetEntry('__DZ23_BACKUP_MANIFEST.json')
            if (-not $manifestEntry) { throw 'Manifesto desapareceu do ZIP criado.' }
            $zipFiles = @($verifyArchive.Entries | Where-Object { $_.FullName -ne '__DZ23_BACKUP_MANIFEST.json' -and -not $_.FullName.EndsWith('/') })
            if ($zipFiles.Count -ne $fileRecords.Count) { throw 'Quantidade de arquivos divergente no ZIP criado.' }
            $verifySha = [Security.Cryptography.SHA256]::Create()
            try {
                foreach ($record in $fileRecords) {
                    $zipEntry = $verifyArchive.GetEntry([string]$record.path)
                    if (-not $zipEntry -or $zipEntry.Length -ne [long]$record.length) { throw "Tamanho divergente no ZIP criado: $($record.path)" }
                    $zipStream = $zipEntry.Open()
                    try {
                        $zipHash = [BitConverter]::ToString($verifySha.ComputeHash($zipStream)).Replace('-', '')
                    } finally { $zipStream.Dispose() }
                    if (-not [string]::Equals($zipHash, [string]$record.sha256, [StringComparison]::OrdinalIgnoreCase)) {
                        throw "SHA-256 divergente no ZIP criado: $($record.path)"
                    }
                }
            } finally { $verifySha.Dispose() }
        } finally {
            if ($verifyArchive) { $verifyArchive.Dispose() }
            $verifyFs.Dispose()
        }

        # Detect a user reopening Claude or the profile tree changing during the
        # snapshot. Do not publish a potentially inconsistent archive.
        Assert-ProfileClosed $folder
        Assert-NoProfileReparsePoints $folder
        $finalAllItems = @(Get-ChildItem -LiteralPath $folder -Force -Recurse -ErrorAction Stop)
        $finalItems = @($finalAllItems | Where-Object { -not (Test-BackupExcludedItem $_.FullName $basePath) })
        if ($finalItems.Count -ne $seen.Count) { throw 'A estrutura do perfil mudou durante o backup; o backup em memória foi descartado.' }
        foreach ($finalItem in $finalItems) {
            $finalRelative = $finalItem.FullName.Substring($basePath.Length).Replace('\','/')
            if (-not $seen.Contains($finalRelative)) { throw "A estrutura do perfil mudou durante o backup: $finalRelative" }
        }
        if ($zipBytes.Length -le 0 -or $zipBytes.Length -gt 67108864) { throw 'O arquivo de backup ficou vazio ou excede o limite de 64 MiB compactado.' }
        $encrypted = $dest + '.partial-' + [guid]::NewGuid().ToString('N')
        try {
            Test-BackupCancellation 'before encryption'
            Protect-BackupBytes $zipBytes $encrypted
            Set-PrivateBackupFileAcl $encrypted
            Test-BackupCancellation 'before publication'
            Assert-ProfileClosed $folder
            if (Test-Path -LiteralPath $dest) { throw 'Backup destination already exists; publication refused.' }
            Move-Item -LiteralPath $encrypted -Destination $dest -ErrorAction Stop
            Set-PrivateBackupFileAcl $dest
            if (-not (Test-Path -LiteralPath $dest -PathType Leaf)) { throw 'Atomic backup publication could not be verified.' }
        } finally { if (Test-Path -LiteralPath $encrypted) { Remove-Item -LiteralPath $encrypted -Force -ErrorAction Stop } }
        $zipBytes = $null
        Invoke-BackupRetention $BackupDir $slug $retentionCount $dest
        Write-BackupInventory $BackupDir $retentionCount | Out-Null
        Write-Log "backup perfil '$nome': $dest; files=$($fileRecords.Count)"
        Ok ((T 'Backup criado e verificado por SHA-256: ' 'Backup created and SHA-256 recorded: ') + $dest)
        return $dest
    } catch {
        if ($archive) { $archive.Dispose() }
        if ($fs) { $fs.Dispose() }
        if ($zipMemory) { $zipMemory.Dispose() }
        throw
    } finally {
        if ($zipMemory) { $zipMemory.Dispose() }
        if ($operationLock) { $operationLock.Dispose() }
    }
    } finally { $lifecycleLock.Dispose() }
}

function Restore-Profile([string]$nome, [string]$archivePath) {
    Assert-VersionCompatibilityForMutation
    $lifecycleLock = Enter-ExclusiveFileLock (Join-Path (Join-Path $Base 'locks') 'lifecycle.lock') 'operação de perfil'
    try {
    if ([string]::IsNullOrWhiteSpace($archivePath) -or -not (Test-Path -LiteralPath $archivePath -PathType Leaf)) {
        throw (T 'Informe um arquivo ZIP de backup existente com -De.' 'Provide an existing backup ZIP with -De.')
    }
    $folder = Get-ProfileFolderByName $nome
    $operationLock = Enter-ProfileOperationLock $folder
    $archive = $null
    $fs = $null
    $stage = $folder + '.restore-' + [guid]::NewGuid().ToString('N')
    $rollback = $folder + '.pre-restore-' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff') + '-' + [guid]::NewGuid().ToString('N')
    $movedOriginal = $false
    $journal = [pscustomobject]@{
        version = 1; state = 'PREPARED'; folder = [IO.Path]::GetFullPath($folder)
        stage = [IO.Path]::GetFullPath($stage); rollback = [IO.Path]::GetFullPath($rollback)
        account = $nome; updatedAtUtc = [DateTime]::UtcNow.ToString('o')
    }
    try {
        Assert-ProfileClosed $folder
        if (Test-PathChainHasReparsePoint $folder) {
            throw (T 'Restauração bloqueada: o caminho do perfil contém link/junction/reparse point.' 'Restore blocked: the profile path contains a link/junction/reparse point.')
        }
        if (-not (Test-Path -LiteralPath $BackupDir -PathType Container) -or (Test-PathChainHasReparsePoint $BackupDir)) {
            throw (T 'Pasta de backups inexistente ou insegura.' 'Backup directory is missing or unsafe.')
        }
        $backupRoot = Get-NormalizedPath $BackupDir
        $archiveFull = [IO.Path]::GetFullPath($archivePath)
        if (-not (Test-PathOverlap $archiveFull $backupRoot) -or
            -not $archiveFull.StartsWith($backupRoot + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
            throw (T 'Restauração bloqueada: selecione um ZIP dentro da pasta gerenciada de backups.' 'Restore blocked: select a ZIP inside the managed backup folder.')
        }
        $archiveItem = Get-Item -LiteralPath $archiveFull -Force -ErrorAction Stop
        if (Test-PathChainHasReparsePoint $archiveFull) { throw (T 'Caminho do ZIP contém link/junction/reparse point.' 'ZIP path contains a link/junction/reparse point.') }
        if (($archiveItem.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $archiveItem.Length -gt 5368709120) {
            throw (T 'Arquivo de backup inseguro ou maior que o limite de 5 GB.' 'Backup file is unsafe or exceeds the 5 GB limit.')
        }
        if (-not (Test-Path -LiteralPath $folder -PathType Container)) {
            throw (T 'A pasta atual do perfil não existe. Crie/abra o perfil antes de restaurar.' 'The current profile folder does not exist. Create/open the profile before restoring.')
        }
        Assert-NoProfileReparsePoints $folder

        Add-Type -AssemblyName System.IO.Compression
        $extension = [IO.Path]::GetExtension($archiveFull).ToLowerInvariant()
        if ($extension -eq '.dzbackup') {
            # RC5 used a DPAPI-wrapped ZIP. Keep this import path explicit and
            # read-only with respect to the source artifact.
            $fs = Open-ProtectedBackup $archiveFull
        } elseif ($extension -eq '.zip') {
            # ZIP v1-v3 were unwrapped legacy fixtures. They still require the
            # manifest/profile checks below before any live-profile mutation.
            $fs = [IO.File]::Open($archiveFull, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::Read)
        } else {
            throw 'Formato de backup legado não suportado; use .dzbackup RC5 ou ZIP v1-v3.'
        }
        $decryptedTempPath = $script:LastProtectedBackupTempPath
        $archive = [IO.Compression.ZipArchive]::new($fs, [IO.Compression.ZipArchiveMode]::Read, $true)
        if ($archive.Entries.Count -gt 50001) { throw (T 'ZIP bloqueado: quantidade excessiva de arquivos.' 'ZIP blocked: excessive number of entries.') }
        $manifestEntries = @($archive.Entries | Where-Object { $_.FullName -eq '__DZ23_BACKUP_MANIFEST.json' })
        if ($manifestEntries.Count -ne 1) { throw 'ZIP inválido: deve conter exatamente um manifesto DZ23.' }
        $manifestEntry = $manifestEntries[0]
        if (-not $manifestEntry -or $manifestEntry.Length -gt 33554432) {
            throw (T 'ZIP inválido: manifesto ausente ou maior que 32 MiB.' 'Invalid ZIP: manifest is missing or larger than 32 MiB.')
        }
        $reader = [IO.StreamReader]::new($manifestEntry.Open())
        try { $manifest = $reader.ReadToEnd() | ConvertFrom-Json -ErrorAction Stop } finally { $reader.Dispose() }
        $formatVersion = [int]$manifest.formatVersion
        if ($manifest.format -ne 'dz23-claude-profile-backup' -or $formatVersion -notin @(1,2,3)) {
            throw (T 'O backup usa um formato incompatível.' 'The backup uses an incompatible format.')
        }
        $cfg = Get-Config
        $accountRecord = if (Test-IsPrincipal $cfg $nome) { $cfg.principal } else { Find-Conta $cfg $nome }
        if (-not $accountRecord) { throw (T 'Perfil de destino não encontrado.' 'Destination profile was not found.') }
        if ($formatVersion -eq 3) {
            $manifestGuid = [guid]::Empty
            if (-not [guid]::TryParse([string]$manifest.accountId, [ref]$manifestGuid) -or
                -not [string]::Equals($manifestGuid.ToString('D'), [string]$accountRecord.id, [StringComparison]::OrdinalIgnoreCase)) {
                throw (T 'Este backup pertence a outro perfil. O ID estável não corresponde.' 'This backup belongs to a different profile. The stable ID does not match.')
            }
        } elseif (-not [string]::Equals([string]$manifest.accountName, $nome, [StringComparison]::OrdinalIgnoreCase)) {
            throw (T 'Este backup pertence a outro perfil. Para backups antigos, o nome precisa corresponder.' 'This backup belongs to a different profile. For legacy backups, the account name must match.')
        }

        $stageRoot = [IO.Path]::GetFullPath($stage).TrimEnd([char]'\') + '\'
        $archiveFiles = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
        $seenEntries = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
        $seenUnicodeEntries = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
        $expandedBytes = [long]0
        $compressedBytes = [long]0
        $entryCount = 0
        foreach ($entry in $archive.Entries) {
            if ($entry.FullName -eq '__DZ23_BACKUP_MANIFEST.json') { continue }
            $entryCount++
            if ($entryCount -gt 50000) { throw (T 'ZIP bloqueado: número de entradas excede 50.000.' 'ZIP blocked: entry count exceeds 50,000.') }
            $expandedBytes += [long]$entry.Length
            if ($expandedBytes -gt 10737418240) { throw (T 'ZIP bloqueado: tamanho descompactado excede 10 GB.' 'ZIP blocked: expanded size exceeds 10 GB.') }
            $compressedBytes += [long]$entry.CompressedLength
            $normalizedName = $entry.FullName.Replace('\','/').TrimEnd('/')
            if ([string]::IsNullOrWhiteSpace($normalizedName)) { throw 'ZIP bloqueado: caminho vazio.' }
            $name = $normalizedName.Replace('/','\')
            if ([IO.Path]::IsPathRooted($name) -or $name.Contains(':') -or $name.Length -gt 240 -or
                $name -match '(^|\\)\.\.(\\|$)' -or $name -match '[<>:"|?*\x00-\x1F]') {
                throw (T 'ZIP bloqueado: caminho interno inseguro.' 'ZIP blocked: unsafe internal path.')
            }
            $segments = @($name -split '\\')
            if ($segments.Count -gt 64) { throw (T 'ZIP bloqueado: profundidade de diretórios excede 64 níveis.' 'ZIP blocked: directory depth exceeds 64 levels.') }
            foreach ($segment in $segments) {
                if (-not $segment -or $segment -match '[\. ]$' -or
                    $segment -match '^(?i:CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(\..*)?$') {
                    throw (T 'ZIP bloqueado: nome de arquivo incompatível ou reservado no Windows.' 'ZIP blocked: Windows-incompatible or reserved file name.')
                }
            }
            if (-not $seenEntries.Add($name)) { throw (T 'ZIP bloqueado: caminhos duplicados ou com colisão de maiúsculas/minúsculas.' 'ZIP blocked: duplicate or case-colliding paths.') }
            $unicodeName = $name.Normalize([Text.NormalizationForm]::FormC)
            if (-not $seenUnicodeEntries.Add($unicodeName)) { throw (T 'ZIP bloqueado: caminhos com colisão Unicode.' 'ZIP blocked: Unicode-colliding paths.') }
            $unixType = ([int]$entry.ExternalAttributes -shr 16) -band 0xF000
            $windowsAttributes = [int]$entry.ExternalAttributes -band 0xFFFF
            if ($unixType -eq 0xA000 -or ($windowsAttributes -band [int][IO.FileAttributes]::ReparsePoint)) {
                throw (T 'ZIP bloqueado: contém link simbólico ou reparse point.' 'ZIP blocked: contains a symbolic link or reparse point.')
            }
            $target = [IO.Path]::GetFullPath((Join-Path $stage $name))
            if (-not $target.StartsWith($stageRoot, [StringComparison]::OrdinalIgnoreCase)) {
                throw (T 'ZIP bloqueado: tentativa de sair da pasta de restauração.' 'ZIP blocked: path traversal outside restore directory.')
            }
            if (-not $entry.FullName.EndsWith('/')) { [void]$archiveFiles.Add($name) }
        }
        if ($compressedBytes -gt 0 -and ($expandedBytes / [double]$compressedBytes) -gt 1000) {
            throw (T 'ZIP bloqueado: razão de expansão excede 1.000:1.' 'ZIP blocked: expansion ratio exceeds 1,000:1.')
        }
        $volume = [IO.DriveInfo]::new([IO.Path]::GetPathRoot($stage))
        $requiredBytes = $expandedBytes + 67108864
        if ($volume.AvailableFreeSpace -lt $requiredBytes) {
            throw (T 'Restauração bloqueada: espaço livre insuficiente para staging seguro.' 'Restore blocked: insufficient free space for safe staging.')
        }

        $manifestFiles = @()
        if ($formatVersion -ge 2) {
            if ($null -eq $manifest.files) { throw 'Manifesto v2 sem lista de arquivos.' }
            $manifestSeen = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
            foreach ($record in @($manifest.files)) {
                $relative = [string]$record.path
                if ([string]::IsNullOrWhiteSpace($relative) -or $relative.Length -gt 240 -or
                    $relative.Contains('\') -or $relative.Contains(':') -or
                    $relative -match '(^|/)\.\.(/|$)' -or $relative -match '[<>:"|?*\x00-\x1F]') {
                    throw 'Manifesto bloqueado: caminho de arquivo inválido.'
                }
                if (-not $manifestSeen.Add($relative)) { throw 'Manifesto bloqueado: caminho duplicado.' }
                if ([string]$record.sha256 -notmatch '^[A-Fa-f0-9]{64}$' -or [long]$record.length -lt 0) {
                    throw 'Manifesto bloqueado: hash ou tamanho inválido.'
                }
                $manifestFiles += $record
            }
            if ($manifestSeen.Count -ne $archiveFiles.Count) { throw 'Manifesto não corresponde ao conteúdo do ZIP.' }
            foreach ($record in $manifestFiles) {
                if (-not $archiveFiles.Contains(([string]$record.path).Replace('/','\'))) {
                    throw 'Manifesto lista um arquivo ausente no ZIP.'
                }
            }
        }

        Write-RestoreJournal $journal
        New-Item -ItemType Directory -Path $stage -ErrorAction Stop | Out-Null
        Set-PrivateStagingAcl $stage
        $stagedBytes = [long]0
        foreach ($entry in $archive.Entries) {
            if ($entry.FullName -eq '__DZ23_BACKUP_MANIFEST.json') { continue }
            $name = $entry.FullName.Replace('\','/').TrimEnd('/').Replace('/','\')
            $target = [IO.Path]::GetFullPath((Join-Path $stage $name))
            if ($entry.FullName.EndsWith('/')) {
                New-Item -ItemType Directory -Path $target -Force -ErrorAction Stop | Out-Null
                continue
            }
            New-Item -ItemType Directory -Path (Split-Path -Parent $target) -Force -ErrorAction Stop | Out-Null
            Test-RestoreFault 'during staging'
            $stagedBytes += [long]$entry.Length
            $remainingBytes = [Math]::Max([long]0, $expandedBytes - $stagedBytes)
            $volume = [IO.DriveInfo]::new([IO.Path]::GetPathRoot($stage))
            if ($volume.AvailableFreeSpace -lt ($remainingBytes + 67108864)) {
                throw (T 'Restauração bloqueada: espaço livre insuficiente durante o staging.' 'Restore blocked: insufficient free space during staging.')
            }
            $inputStream = $entry.Open()
            $outputStream = [IO.File]::Open($target, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write, [IO.FileShare]::None)
            try { $inputStream.CopyTo($outputStream) } finally { $outputStream.Dispose(); $inputStream.Dispose() }
        }
        if ($formatVersion -ge 2) {
            Assert-RestoredManifest $stage $manifestFiles
        }

        $journal.state = 'STAGED'; $journal.updatedAtUtc = [DateTime]::UtcNow.ToString('o'); Write-RestoreJournal $journal
        $archive.Dispose(); $archive = $null
        $fs.Dispose(); $fs = $null
        Assert-ProfileClosed $folder
        if (Test-PathChainHasReparsePoint $folder) { throw 'Restauração bloqueada: o caminho do perfil mudou para reparse point.' }
        $journal.state = 'SWAPPING'; $journal.updatedAtUtc = [DateTime]::UtcNow.ToString('o'); Write-RestoreJournal $journal
        Move-Item -LiteralPath $folder -Destination $rollback -ErrorAction Stop
        $movedOriginal = $true
        try {
            Assert-ProfileClosed $folder
            Assert-RestoreCommitTargetAvailable $folder $stage
            Move-Item -LiteralPath $stage -Destination $folder -ErrorAction Stop
        } catch {
            $moveError = $_.Exception.Message
            try {
                if (Test-Path -LiteralPath $folder) { throw "Diretório recriado externamente; preserve ambos os perfis e recupere manualmente: $rollback" }
                Move-Item -LiteralPath $rollback -Destination $folder -ErrorAction Stop
                $movedOriginal = $false
            } catch {
                throw "Falha na restauração e no rollback automático. Dados originais preservados em '$rollback'. Erro: $moveError; rollback: $($_.Exception.Message)"
            }
            throw "Restauração cancelada; perfil original recuperado. Erro: $moveError"
        }
        $journal.state = 'COMMITTED'; $journal.updatedAtUtc = [DateTime]::UtcNow.ToString('o'); Write-RestoreJournal $journal
        Write-Log "restore perfil '$nome': rollback preservado em $rollback; format=$formatVersion"
        Ok ((T 'Perfil restaurado. Cópia anterior preservada em: ' 'Profile restored. Previous copy preserved at: ') + $rollback)
    } catch {
        if ($archive) { $archive.Dispose() }
        if ($fs) { $fs.Dispose() }
        if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue }
        if ($decryptedTempPath -and (Test-Path -LiteralPath $decryptedTempPath)) { Remove-Item -LiteralPath $decryptedTempPath -Force -ErrorAction SilentlyContinue }
        if ($movedOriginal -and (Test-Path -LiteralPath $rollback) -and -not (Test-Path -LiteralPath $folder)) {
            try { Move-Item -LiteralPath $rollback -Destination $folder -ErrorAction Stop; $movedOriginal = $false }
            catch { Write-Log "rollback manual necessário: $rollback; erro=$($_.Exception.Message)" }
        }
        throw
    } finally {
        if ($journal.state -eq 'COMMITTED' -and (Test-Path -LiteralPath $folder)) { $journal.state = 'CLEANED'; $journal.updatedAtUtc = [DateTime]::UtcNow.ToString('o'); Write-RestoreJournal $journal }
        if ($decryptedTempPath -and (Test-Path -LiteralPath $decryptedTempPath)) { Remove-Item -LiteralPath $decryptedTempPath -Force -ErrorAction SilentlyContinue }
        if ($operationLock) { $operationLock.Dispose() }
    }
    } finally { $lifecycleLock.Dispose() }
}

# ---------------------------------------------------------------- self-update
function Get-RemoteScript { throw 'Canal de atualização assinado ainda não provisionado.' }
function Update-Tool([switch]$Quiet) { throw 'Atualização remota indisponível até validação do canal assinado.' }
function Invoke-DailyUpdateCheck { return }

# ---------------------------------------------------------------- Claude Code skill
function Test-ClaudeCode {
    return ((Test-Path (Join-Path $env:USERPROFILE '.claude')) -or [bool](Get-Command claude -ErrorAction SilentlyContinue))
}

function Install-Skill([switch]$Quiet) {
    try {
        New-Item -ItemType Directory -Path $SkillDir -Force | Out-Null
        $dest = Join-Path $SkillDir 'SKILL.md'
        $local = if ($PSScriptRoot) { Join-Path $PSScriptRoot 'claude-code-skill\claude-contas\SKILL.md' } else { $null }
        if ($local -and (Test-Path $local)) { Copy-Item $local $dest -Force }
        else {
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
            Invoke-WebRequest -UseBasicParsing -Uri "$REPO_RAW/claude-code-skill/claude-contas/SKILL.md" -OutFile $dest -TimeoutSec 20
        }
        if (-not $Quiet) { Ok (T "Skill /claude-contas instalada no Claude Code ($dest)" "Skill /claude-contas installed for Claude Code ($dest)") }
        Write-Log 'skill instalada'
        return $true
    } catch {
        Warn ((T 'Não consegui instalar a skill: ' 'Could not install the skill: ') + $_.Exception.Message)
        return $false
    }
}

# ---------------------------------------------------------------- scheduled maintenance
function Get-ValidTimes([string]$text) {
    $out = @()
    foreach ($p in ($text -split '[,; ]+')) {
        if (-not $p) { continue }
        if ($p -match '^(\d{1,2})(?:[:hH](\d{2})?)?$') {
            $h = [int]$Matches[1]; $m = if ($Matches[2]) { [int]$Matches[2] } else { 0 }
            if ($h -le 23 -and $m -le 59) { $out += ('{0:00}:{1:00}' -f $h, $m); continue }
        }
        Warn ((T 'Horário ignorado (use HH:MM): ' 'Time ignored (use HH:MM): ') + $p)
    }
    return @($out | Select-Object -Unique)
}

function Register-Agendador([string[]]$horarios) {
    $ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $conhost = Join-Path $env:SystemRoot 'System32\conhost.exe'
    $psArgs = "-NoProfile -ExecutionPolicy Bypass -File `"$ScriptPath`" -Manutencao -Silencioso"
    if ([Environment]::OSVersion.Version.Build -ge 17763 -and (Test-Path $conhost)) {
        $action = New-ScheduledTaskAction -Execute $conhost -Argument "--headless `"$ps`" $psArgs" -WorkingDirectory $Base
    } else {
        $action = New-ScheduledTaskAction -Execute $ps -Argument "-WindowStyle Hidden $psArgs" -WorkingDirectory $Base
    }
    $user = "$env:USERDOMAIN\$env:USERNAME"
    $triggers = @()
    $logon = New-ScheduledTaskTrigger -AtLogOn -User $user
    $logon.Delay = 'PT2M'
    $triggers += $logon
    foreach ($h in $horarios) { $triggers += New-ScheduledTaskTrigger -Daily -At $h }
    $settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries `
                -ExecutionTimeLimit (New-TimeSpan -Minutes 10) -MultipleInstances IgnoreNew
    $principal = New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Limited
    $desc = T 'Mantém o Claude Contas atualizado e confere se as contas extras continuam abrindo depois de cada atualização do Claude.' 'Keeps Claude Contas up to date and checks that the extra accounts still open after each Claude update.'
    Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger $triggers -Settings $settings -Principal $principal -Description $desc -Force | Out-Null
    $cfg = Get-Config
    $cfg.agendador = [pscustomobject]@{ ativo = $true; horarios = @($horarios) }
    Save-Config $cfg
    Write-Log ("agendador: ao entrar no Windows + {0}" -f ($horarios -join ', '))
    $when = if ($horarios.Count) { (T 'ao ligar o computador e às ' 'at sign-in and at ') + ($horarios -join ', ') } else { T 'ao ligar o computador' 'at sign-in' }
    Ok ((T 'Atualização automática agendada: ' 'Automatic update scheduled: ') + $when)
}

function Unregister-Agendador {
    if (Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue) {
        Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false
    }
    $cfg = Get-Config
    $cfg.agendador = [pscustomobject]@{ ativo = $false; horarios = @() }
    Save-Config $cfg
    Write-Log 'agendador removido'
    Ok (T 'Atualização automática agendada desligada.' 'Scheduled automatic update turned off.')
}

function Get-AgendadorInfo {
    $t = Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue
    if (-not $t) { return $null }
    $i = Get-ScheduledTaskInfo -TaskName $TaskName -ErrorAction SilentlyContinue
    $times = @($t.Triggers | Where-Object { $_.CimClass.CimClassName -eq 'MSFT_TaskDailyTrigger' } |
               ForEach-Object { ([datetime]$_.StartBoundary).ToString('HH:mm') })
    return [pscustomobject]@{ Horarios = $times; Ultima = $i.LastRunTime; Proxima = $i.NextRunTime; Resultado = $i.LastTaskResult }
}

# UPC-05/06/07: update supervision is deliberately observational.  The Claude
# updater is external to DZ23, so these helpers never download, install, kill a
# process, or claim that a conversation/task can be resumed.
function Get-ClaudeUpdateState([string]$ObservedVersion, [string]$KnownVersion, [switch]$Deferred, [switch]$ControlledByDZ23) {
    if ([string]::IsNullOrWhiteSpace($ObservedVersion)) {
        return [pscustomobject]@{ State = 'DESCONHECIDO'; Version = $null; Reason = 'Versão observada ausente.' }
    }
    if ($Deferred) {
        return [pscustomobject]@{ State = 'ADIADO'; Version = $ObservedVersion; Reason = 'A verificação foi adiada por opção do usuário.' }
    }
    if (-not $ControlledByDZ23 -and -not [string]::IsNullOrWhiteSpace($KnownVersion) -and $ObservedVersion -ne $KnownVersion) {
        return [pscustomobject]@{ State = 'CONTROLE_EXTERNO'; Version = $ObservedVersion; Reason = 'A atualização foi observada, mas o canal é externo ao DZ23.' }
    }
    return [pscustomobject]@{ State = 'DISPONIVEL'; Version = $ObservedVersion; Reason = 'Versão observada e pronta para a decisão do usuário.' }
}

function Test-StartupUpdateCheckEnabled($cfg) {
    return ($null -ne $cfg -and $true -eq [bool]$cfg.verificarAtualizacaoNaInicializacao)
}

function Register-ExternalUpdateInterruption([string[]]$ProfileName, [string]$ObservedVersion, [string]$Reason = 'atualização externa observada') {
    if (@($ProfileName).Count -eq 0) { return @() }
    if ([string]::IsNullOrWhiteSpace($ObservedVersion)) { throw 'A versão observada é obrigatória para registrar uma interrupção externa.' }
    $cfg = Get-Config
    $existing = @($cfg.perfisInterrompidosPorAtualizacao)
    foreach ($name in @($ProfileName)) {
        if ([string]::IsNullOrWhiteSpace($name)) { continue }
        $existing += [pscustomobject]@{
            nome = [string]$name
            versao = [string]$ObservedVersion
            motivo = [string]$Reason
            registradoEmUtc = [DateTime]::UtcNow.ToString('o')
            retomadaAutomatica = $false
        }
    }
    $cfg.perfisInterrompidosPorAtualizacao = @($existing | Select-Object -Last 100)
    Save-Config $cfg
    return @($cfg.perfisInterrompidosPorAtualizacao)
}

function Get-ExternalUpdateReopenOffer {
    $cfg = Get-Config
    return @($cfg.perfisInterrompidosPorAtualizacao | ForEach-Object {
        [pscustomobject]@{ Nome = [string]$_.nome; Versao = [string]$_.versao; Motivo = [string]$_.motivo; RequerConsentimento = $true; RetomaTarefa = $false }
    })
}

# VIA-05 gate: a new or unknown Claude version must be smoke-tested before any
# operation can release multiple profiles. A failed smoke keeps the previous
# known-good version and fails closed.
function Invoke-VersionCompatibilityGate([switch]$Quiet) {
    $cfg = Get-Config
    $ver = Get-ClaudeVersion
    if ([string]::IsNullOrWhiteSpace([string]$ver)) {
        if (-not $Quiet) { Warn (T 'Versão do Claude desconhecida; abertura de múltiplos perfis bloqueada.' 'Claude version is unknown; opening multiple profiles is blocked.') }
        return $false
    }
    if ($ver -eq $cfg.ultimaVersaoClaude) { return $true }
    $ok = Invoke-Testar
    $cfg = Get-Config
    $cfg.ultimoTeste = ('{0} {1} {2}' -f (Get-Date).ToString('s'), $ver, $(if ($ok) { 'ok' } else { 'falhou' }))
    if ($ok) { $cfg.ultimaVersaoClaude = $ver }
    Save-Config $cfg
    if (-not $ok) {
        if (-not $Quiet) { Warn ((T "O Claude mudou para $ver, mas o smoke falhou; múltiplos perfis permanecem bloqueados." "Claude changed to $ver, but the smoke test failed; multiple profiles remain blocked.")) }
        return $false
    }
    return $true
}

function Assert-VersionCompatibilityForMutation {
    # TestMode operates only on synthetic roots and must remain usable by the
    # offline backup/restore fixtures.  Real user-root mutations still require
    # the VIA-05 compatibility gate.
    if ($TestMode) { return $true }
    if (-not (Invoke-VersionCompatibilityGate -Quiet)) {
        throw (T 'Operação bloqueada: a versão do Claude não foi aprovada pelo smoke VIA-05. Código de bloqueio: 1.' 'Operation blocked: the Claude version was not approved by the VIA-05 smoke. Block code: 1.')
    }
    return $true
}

# What the scheduled task runs: quiet, no windows, balloon only when it matters.
function Invoke-Manutencao {
    Write-Log 'manutencao: inicio'
    $cfg = Get-Config
    $updated = $null
    if ($cfg.autoAtualizar) {
        $updated = Update-Tool -Quiet
        $cfg = Get-Config
        $cfg.ultimaChecagem = (Get-Date).ToString('s'); Save-Config $cfg
    }
    if ($updated) {
        # Let the new version do the rest of the maintenance.
        & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $ScriptPath -Manutencao -Silencioso
        Show-Balloon ((T 'Ferramenta atualizada para a versão ' 'Tool updated to version ') + $updated)
        return
    }
    # Shortcuts deleted by hand or by a cleanup tool come back.
    $missing = @($cfg.contas | Where-Object { @(Get-ShortcutPaths $_.nome | Where-Object { -not (Test-Path $_) }).Count -gt 0 })
    if ($missing.Count -gt 0 -or -not (Test-Path (Get-ShortcutPaths $cfg.principal.nome)[0])) { Invoke-Reparar }

    $ver = Get-ClaudeVersion
    if (-not $TestMode -and -not (Get-ClaudeLauncher)) {
        Write-Log 'manutencao: Claude Desktop nao encontrado'
        Show-Balloon (T 'O Claude Desktop não foi encontrado. Reinstale em claude.com/download.' 'Claude Desktop was not found. Reinstall it from claude.com/download.') 'Warning'
        return
    }
    # New Claude version since the last good test: test it now.
    if ($ver -and $ver -ne $cfg.ultimaVersaoClaude) {
        $ok = Invoke-VersionCompatibilityGate -Quiet
        $cfg = Get-Config
        if (-not $ok) {
            Show-Balloon ((T "O Claude atualizou ($ver) e as contas extras pararam de abrir. Abra o Claude Code e rode /claude-contas." "Claude updated ($ver) and the extra accounts stopped opening. Open Claude Code and run /claude-contas.")) 'Warning'
        }
    }
    Write-Log "manutencao: fim (Claude $ver)"
}

# ---------------------------------------------------------------- commands
function Invoke-Abrir([string]$nome) {
    $lifecycleLock = Enter-ExclusiveFileLock (Join-Path (Join-Path $Base 'locks') 'lifecycle.lock') 'operação de perfil'
    try {
    $cfg = Get-Config
    if (-not $TestMode -and -not (Get-ClaudeLauncher)) {
        throw (T 'Não encontrei o Claude Desktop. Instale em claude.com/download e tente de novo.' 'Claude Desktop was not found. Install it from claude.com/download and try again.')
    }
    if (Test-IsPrincipal $cfg $nome) {
        Start-ClaudeWith $null $null
        $confirmed = $false
        for ($i = 0; $i -lt 40 -and -not $confirmed; $i++) {
            Start-Sleep -Milliseconds 500
            $confirmed = @(Get-DefaultInstance).Count -gt 0
        }
        if (-not $confirmed) { throw 'A abertura do perfil principal não foi confirmada.' }
        Write-Log "abrir principal"
        Invoke-DailyUpdateCheck
        return
    }
    $conta = Find-Conta $cfg $nome
    if (-not $conta) {
        throw (T "A conta '$nome' não está cadastrada. Abra 'Claude Contas (menu)' no menu Iniciar." "Account '$nome' is not set up. Open 'Claude Contas (menu)' from the Start menu.")
    }
    Start-ClaudeWith $conta.pasta $null
    $confirmed = $false
    for ($i = 0; $i -lt 40 -and -not $confirmed; $i++) {
        Start-Sleep -Milliseconds 500
        $confirmed = @(Get-InstanceOf $conta.pasta).Count -gt 0
    }
    if (-not $confirmed) { throw (T 'A abertura do perfil não foi confirmada.' 'Profile launch was not confirmed.') }
    Write-Log "abrir '$nome': processo confirmado (sessão não verificada)"

    Invoke-DailyUpdateCheck
    } finally { $lifecycleLock.Dispose() }
}


function Invoke-AbrirTodas {
    # VIA-05 may run the isolated smoke, which acquires lifecycle.lock itself.
    # Run that gate before taking the open-all lock to avoid lock re-entry.
    if (-not (Invoke-VersionCompatibilityGate)) {
        return $false
    }
    $lifecycleLock = Enter-ExclusiveFileLock (Join-Path (Join-Path $Base 'locks') 'lifecycle.lock') 'operação de perfil'
    try {
    $operationLock = Enter-ExclusiveFileLock (Join-Path (Join-Path $Base 'locks') 'open-all.lock') 'abertura de todos os perfis'
    try {
    $cfg = Get-Config
    if (-not $TestMode -and -not (Get-ClaudeLauncher)) { throw (T 'O Claude Desktop não está instalado.' 'Claude Desktop is not installed.') }
    $targets = [System.Collections.Generic.List[object]]::new()
    if (@(Get-DefaultInstance).Count -eq 0) {
        $targets.Add([pscustomobject]@{ nome = $cfg.principal.nome; pasta = $null })
    }
    foreach ($account in ($cfg.contas | Sort-Object { [int]$_.numero })) {
        if (@(Get-InstanceOf $account.pasta).Count -eq 0) {
            $targets.Add([pscustomobject]@{ nome = $account.nome; pasta = [string]$account.pasta })
        }
    }
    if ($targets.Count -eq 0) {
        Ok (T 'Todos os perfis cadastrados já estão abertos.' 'All registered profiles are already open.')
        return $true
    }

    $failures = [System.Collections.Generic.List[string]]::new()
    foreach ($target in $targets) {
        try {
            # Re-check immediately before launch to avoid duplicating a window
            # opened manually while this operation was preparing the list.
            $alreadyOpen = if ($target.pasta) { @(Get-InstanceOf $target.pasta).Count -gt 0 } else { @(Get-DefaultInstance).Count -gt 0 }
            if (-not $alreadyOpen) {
                Start-ClaudeWith $target.pasta $null
            }
            $confirmed = $false
            for ($attempt = 0; $attempt -lt 20 -and -not $confirmed; $attempt++) {
                Start-Sleep -Milliseconds 500
                $confirmed = if ($target.pasta) { @(Get-InstanceOf $target.pasta).Count -gt 0 } else { @(Get-DefaultInstance).Count -gt 0 }
            }
            if ($confirmed) {
                Write-Log "abrir todas: perfil '$($target.nome)' confirmado"
                Ok ((T 'Aberto: ' 'Opened: ') + $target.nome)
            } else {
                $failures.Add($target.nome)
                Write-Log "abrir todas: perfil '$($target.nome)' não confirmado em 10s"
                Warn ((T 'Não consegui confirmar a abertura de: ' 'Could not confirm launch of: ') + $target.nome)
            }
        } catch {
            $failures.Add($target.nome)
            Write-Log "abrir todas: falha em '$($target.nome)': $($_.Exception.Message)"
            Warn ((T 'Falha ao abrir ' 'Failed to open ') + $target.nome + ': ' + $_.Exception.Message)
        }
    }
    if ($failures.Count -gt 0) {
        Bad ((T 'Perfis sem confirmação: ' 'Profiles not confirmed: ') + ($failures -join ', '))
        return $false
    }
    Ok (T 'Todos os perfis foram iniciados e tiveram seus processos confirmados.' 'All profiles were started and their processes were confirmed.')
    return $true
    } finally {
        if ($operationLock) { $operationLock.Dispose() }
    }
    } finally { $lifecycleLock.Dispose() }
}

function Invoke-Fechar([string]$nome) {
    $lifecycleLock = Enter-ExclusiveFileLock (Join-Path (Join-Path $Base 'locks') 'lifecycle.lock') 'operação de perfil'
    try {
        $cfg = Get-Config
        $conta = if (Test-IsPrincipal $cfg $nome) { $cfg.principal } else { Find-Conta $cfg $nome }
        if (-not $conta) { throw (T "Perfil '$nome' não encontrado." "Profile '$nome' was not found.") }
        $operationLock = Enter-ProfileOperationLock $conta.pasta
        try {
            $running = @(Get-InstanceOf $conta.pasta)
            if ($running.Count -eq 0) {
                Write-Log "fechar '$nome': nenhuma instância encontrada"
                Ok (T "Nenhuma instância aberta para '$nome'." "No open instance found for '$nome'.")
                return
            }
            foreach ($process in $running) { Stop-Tree ([int]$process.ProcessId) }
            if (@(Get-InstanceOf $conta.pasta).Count -gt 0) {
                throw (T "A instância de '$nome' não confirmou encerramento; nada mais foi alterado." "The '$nome' instance did not confirm shutdown; nothing else was changed.")
            }
            Write-Log "fechar '$nome': encerramento cooperativo confirmado"
            Ok (T "Perfil '$nome' fechado cooperativamente." "Profile '$nome' closed cooperatively.")
        } finally {
            if ($operationLock) { $operationLock.Dispose() }
        }
    } finally { $lifecycleLock.Dispose() }
}
function Invoke-Entrar([string]$nome) {
    $lifecycleLock = Enter-ExclusiveFileLock (Join-Path (Join-Path $Base 'locks') 'lifecycle.lock') 'operação de perfil'
    try {
    $cfg = Get-Config
    if (Test-IsPrincipal $cfg $nome) {
        Say (T 'A conta principal entra pelo próprio Claude normal, sem assistente.' 'The main account signs in through the regular Claude, no helper needed.') 'Yellow'
        return
    }
    $conta = Find-Conta $cfg $nome
    if (-not $conta) { throw (T "Conta '$nome' não cadastrada." "Account '$nome' is not set up.") }

    Say ''
    Say (T "== Entrar na conta '$nome' ==" "== Sign in to '$nome' ==") 'Cyan'
    Say (T @"
Por que este assistente existe: no login pelo Google ou pelo link do e-mail, o
navegador devolve o acesso ao app por um link claude://. O Windows sempre entrega
esse link ao Claude principal, e aí o login cai na conta errada ou é descartado.
Este assistente fecha o Claude principal enquanto você entra, pega o link e
entrega à janela da conta '$nome'.
"@ @"
Why this helper exists: with Google or email-link sign-in, the browser hands the
session back to the app through a claude:// link. Windows always delivers that
link to the main Claude, so the sign-in lands in the wrong account or is dropped.
This helper closes the main Claude while you sign in, catches the link and hands
it to the '$nome' window.
"@)
    Say ''
    $running = @(Get-MainProcesses)
    $hadDefault = @(Get-DefaultInstance).Count -gt 0
    if ($running.Count -gt 0) {
        if (-not (Close-OtherInstancesForCallback $running -CallbackRequired)) { return }
        Start-Sleep -Seconds 1
        if (@(Get-MainProcesses).Count -gt 0) {
            throw (T 'Não consegui fechar todas as janelas do Claude. O login assistido foi cancelado para evitar direcionar a sessão à conta errada.' 'Could not close all Claude windows. Guided sign-in was cancelled to avoid routing the session to the wrong account.')
        }
    }
    Start-ClaudeWith $conta.pasta $null
    Start-Sleep -Seconds 3
    Write-Host ''
    Write-Host (T "Pronto. Na janela do Claude que abriu, entre com a conta '$nome' (Google, e-mail ou SSO)." "Done. In the Claude window that opened, sign in with the '$nome' account (Google, email or SSO).") -ForegroundColor Green
    Write-Host (T 'Se o navegador perguntar se pode abrir o Claude, clique em Abrir. Aguardando (até 15 min, Ctrl+C cancela)...' 'If the browser asks to open Claude, click Open. Waiting (up to 15 min, Ctrl+C cancels)...')
    Write-Log "entrar '$nome': aguardando login"

    $seen = @{}
    Get-DesktopProcesses | ForEach-Object { $seen[$_.ProcessId] = $true }
    $deadline = (Get-Date).AddMinutes(15)
    $forwarded = 0
    $t0 = Get-Date
    $done = $false
    while ((Get-Date) -lt $deadline -and -not $done) {
        Start-Sleep -Milliseconds 120
        foreach ($p in @(Get-DesktopProcesses)) {
            if ($seen.ContainsKey($p.ProcessId)) { continue }
            $seen[$p.ProcessId] = $true
            $ci = Get-CimInstance Win32_Process -Filter "ProcessId=$($p.ProcessId)" -ErrorAction SilentlyContinue
            if (-not $ci -or -not $ci.CommandLine) { continue }
            $cmd = $ci.CommandLine
            if ($cmd -match '--type=' -or $cmd -match '--user-data-dir') { continue }
            if ($cmd -match '(claude://[^"\s]+)') {
                $url = $Matches[1]
                Stop-Tree $p.ProcessId
                Start-ClaudeWith $conta.pasta $url
                $forwarded++
                $kind = 'callback'
                Write-Log "entrar '$nome': link encaminhado ($kind)"
                Write-Host ('  [OK]   ' + (T "Link de login capturado e entregue à conta '$nome' ($kind)." "Sign-in link caught and handed to '$nome' ($kind).")) -ForegroundColor Green
            }
        }
        $log = Get-ProfileLog $conta.pasta
        if ($log -and (Get-Item $log).LastWriteTime -gt $t0) {
            $hit = Get-Content $log -Tail 400 | Where-Object { $_ -match 'account active and logged in' } | Select-Object -Last 1
            if ($hit -and $hit -match '^(\S+ \S+)') {
                $when = [datetime]::MinValue
                if ([datetime]::TryParse($Matches[1], [ref]$when) -and $when -ge $t0.AddSeconds(-1)) { $done = $true }
            }
        }
    }
    Write-Host ''
    if ($done) {
        # Chromium writes cookies to disk in batches about every 30 s. Killing Claude
        # (Task Manager, taskkill /F) before that loses the fresh sign-in cookie, and the
        # account asks to sign in again on the next launch. Wait for the write.
        Write-Host ''
        Write-Host (T 'Login feito. Aguarde: o Claude grava o login no disco a cada ~30 segundos. Não feche nada agora.' 'Signed in. Please wait: Claude writes the sign-in to disk about every 30 seconds. Do not close anything now.') -ForegroundColor Cyan
        for ($s = 45; $s -gt 0; $s -= 5) { Write-Host ("  ... {0} s" -f $s); Start-Sleep -Seconds 5 }
        $st = Get-ProfileState $conta.pasta
        $def = Get-DefaultAccountId
        Write-Host ('  [OK]   ' + (T "Conta '$nome' logada." "'$nome' is signed in.")) -ForegroundColor Green
        if ($st.AccountId -and $def -and $st.AccountId -eq $def) {
            Write-Host ('  [!]    ' + (T "Atenção: '$nome' entrou na MESMA conta do Claude principal. Use outro e-mail para esta conta." "Warning: '$nome' signed in to the SAME account as the main Claude. Use a different email for it.")) -ForegroundColor Yellow
        }
        Write-Host ('  [OK]   ' + (T 'Login gravado. Para fechar uma conta, use o ícone do Claude perto do relógio > Sair, em vez do Gerenciador de Tarefas.' 'Sign-in saved. To close an account, use the Claude icon near the clock > Quit instead of Task Manager.')) -ForegroundColor Green
        Write-Log "entrar '$nome': sucesso (links encaminhados: $forwarded)"
    } else {
        Write-Host (T 'Não vi o login concluir. Se a janela já mostra suas conversas, está tudo certo; senão, rode de novo.' 'Did not see the sign-in finish. If the window already shows your chats, all good; otherwise run it again.') -ForegroundColor Yellow
        Write-Log "entrar '$nome': sem confirmacao (links encaminhados: $forwarded)"
    }
    if ($hadDefault) {
        Write-Host (T 'Reabrindo o Claude principal...' 'Reopening the main Claude...')
        Start-ClaudeWith $null $null
    }
    if (-not $done) { throw (T 'Login não confirmado.' 'Sign-in not confirmed.') }
    } finally { $lifecycleLock.Dispose() }
}

function Invoke-Adicionar([string]$nome, [string]$pastaExistente) {
    $lifecycleLock = Enter-ExclusiveFileLock (Join-Path (Join-Path $Base 'locks') 'lifecycle.lock') 'operação de perfil'
    try {
    $nome = $nome.Trim()
    if (-not $nome -or $nome -notmatch '^[\p{L}\p{N} _.-]{1,40}$') { throw (T 'Nome inválido. Use letras, números, espaço, ponto ou hífen (até 40).' 'Invalid name. Use letters, digits, space, dot or hyphen (up to 40).') }
    # Validate caller-supplied syntax before Get-Config can create the store.
    if ($pastaExistente) { Assert-SafeWindowsPathSyntax ([string]$pastaExistente) -RejectShortName }
    $cfg = Get-Config
    if (Test-IsPrincipal $cfg $nome) { throw (T "'$nome' é o nome da conta principal. Escolha outro." "'$nome' is the main account's name. Pick another.") }
    if (Find-Conta $cfg $nome) { Warn (T "A conta '$nome' já existe." "Account '$nome' already exists."); return (Find-Conta $cfg $nome) }
    $num = Get-NextNumero $cfg
    if ($pastaExistente) { $pasta = [IO.Path]::GetFullPath($pastaExistente) }
    else {
        $slug = Get-Slug $nome
        $pasta = Join-Path $PerfisDir $slug
        $suffix = 2
        while (Test-Path -LiteralPath $pasta) { $pasta = Join-Path $PerfisDir ($slug + '-' + $suffix); $suffix++ }
    }
    $pasta = Get-NormalizedPath $pasta
    $managedRoot = Get-NormalizedPath $PerfisDir
    $protectedPaths = @(
        (Get-NormalizedPath $DefaultProfileDir),
        (Get-NormalizedPath (Join-Path $env:USERPROFILE '.claude'))
    )
    if (-not $TestMode) { $protectedPaths += (Get-NormalizedPath $Base) }
    $rootPath = Get-NormalizedPath ([IO.Path]::GetPathRoot($pasta))
    $overlapsProtectedPath = $false
    foreach ($protectedPath in $protectedPaths) {
        if (Test-PathOverlap $pasta $protectedPath) { $overlapsProtectedPath = $true; break }
    }
    if ($pasta.Equals($rootPath, [StringComparison]::OrdinalIgnoreCase) -or
        (Test-PathContains $pasta $managedRoot) -or
        $overlapsProtectedPath) {
        throw (T 'Diretório inválido: não pode ser raiz, o diretório gerenciado em si ou se sobrepor ao perfil principal.' 'Invalid directory: it cannot be a root, the managed root itself, or overlap the main profile.')
    }
    foreach ($existingAccount in @($cfg.contas)) {
        $existingPath = Get-NormalizedPath ([string]$existingAccount.pasta)
        if (Test-PathOverlap $pasta $existingPath) {
            throw (T 'Este diretório já está associado ou se sobrepõe a outro perfil.' 'This directory is already assigned to or overlaps another profile.')
        }
    }
    if (Test-Path -LiteralPath $pasta -PathType Leaf) {
        throw (T 'O caminho escolhido já é um arquivo. Selecione uma pasta.' 'The selected path is a file. Select a directory.')
    }
    if (Test-PathChainHasReparsePoint $pasta) {
        throw (T 'Diretório de perfil em link/junction/reparse point não é permitido.' 'Profile directories under links/junctions/reparse points are not allowed.')
    }
    $createdFolder = $false
    if (-not (Test-Path -LiteralPath $pasta -PathType Container)) {
        New-Item -ItemType Directory -Path $pasta -Force | Out-Null
        $createdFolder = $true
    }
    Ensure-PrivateDataDirectoryAcl $pasta
    $conta = [pscustomobject]@{ id = ([guid]::NewGuid().ToString('D')); nome = $nome; pasta = $pasta; numero = $num; cor = (Get-CorNumero $num); criadaEm = (Get-Date).ToString('s') }
    $cfg.contas = @($cfg.contas) + $conta
    try { Save-Config $cfg }
    catch {
        $persisted = $false
        try {
            if (Test-Path -LiteralPath $ConfigFile) {
                $savedItem = Get-Item -LiteralPath $ConfigFile -Force -ErrorAction Stop
                if (-not ($savedItem.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
                    $savedConfig = Get-Content -LiteralPath $ConfigFile -Raw -Encoding UTF8 | ConvertFrom-Json -ErrorAction Stop
                    $persisted = @($savedConfig.contas | Where-Object { [string]::Equals([string]$_.id, [string]$conta.id, [StringComparison]::OrdinalIgnoreCase) }).Count -gt 0
                }
            }
        } catch { }
        if ($createdFolder -and -not $persisted -and (Test-Path -LiteralPath $pasta -PathType Container)) {
            try {
                if (@(Get-ChildItem -LiteralPath $pasta -Force -ErrorAction Stop).Count -eq 0) {
                    Remove-Item -LiteralPath $pasta -Force -ErrorAction Stop
                }
            } catch { Write-Log "pasta órfã preservada após falha de configuração: $pasta; erro=$($_.Exception.Message)" }
        }
        throw
    }
    if (-not $TestMode) { Set-AccountShortcuts $cfg $conta }
    Write-Log "adicionada '$nome' (#$num) em $pasta"
    Ok (T "Conta '$nome' criada (nº $num). Atalho 'Claude - $nome' na Área de Trabalho e no menu Iniciar." "Account '$nome' created (#$num). Shortcut 'Claude - $nome' on the Desktop and Start menu.")
    return $conta
    } finally { $lifecycleLock.Dispose() }
}

function Invoke-Importar([string]$nome, [string]$pastaExistente) {
    if ([string]::IsNullOrWhiteSpace($pastaExistente)) {
        throw (T 'Use -Importar <nome> -Pasta <pasta existente>.' 'Use -Importar <name> -Pasta <existing folder>.')
    }
    Assert-SafeWindowsPathSyntax ([string]$pastaExistente) -RejectShortName
    $candidate = Get-NormalizedPath $pastaExistente
    if (-not (Test-Path -LiteralPath $candidate -PathType Container)) {
        throw (T 'A pasta para importação precisa existir e ser uma pasta.' 'The import path must exist and be a directory.')
    }
    if (Test-PathChainHasReparsePoint $candidate) {
        throw (T 'Importação bloqueada: a pasta ou um ancestral contém link/junction/reparse point.' 'Import blocked: the folder or an ancestor contains a link/junction/reparse point.')
    }
    return (Invoke-Adicionar $nome $candidate)
}

function Invoke-ExcluirDados([string]$nome) {
    Assert-VersionCompatibilityForMutation
    if (-not $ConfirmarExclusao) {
        throw (T 'A exclusão exige -ConfirmarExclusao explícito.' 'Deletion requires explicit -ConfirmarExclusao.')
    }
    # Backup-Profile owns its own lifecycle/profile locks. Run it before taking
    # the deletion lock, then re-read and revalidate every mutable condition.
    [string]$backupPath = Backup-Profile $nome
    if ([string]::IsNullOrWhiteSpace($backupPath) -or -not (Test-Path -LiteralPath $backupPath -PathType Leaf)) {
        throw (T 'A exclusão foi abortada: o backup protegido não foi publicado.' 'Deletion aborted: the protected backup was not published.')
    }
    $lifecycleLock = Enter-ExclusiveFileLock (Join-Path (Join-Path $Base 'locks') 'lifecycle.lock') 'exclusão de perfil'
    try {
        $cfg = Get-Config
        $conta = if (Test-IsPrincipal $cfg $nome) { $cfg.principal } else { Find-Conta $cfg $nome }
        if (-not $conta -or (Test-IsPrincipal $cfg $nome)) {
            throw (T 'A conta principal ou um perfil inexistente não pode ser excluído por esta operação.' 'The principal account or a missing profile cannot be deleted by this operation.')
        }
        $operationLock = Enter-ProfileOperationLock $conta.pasta
        try {
            Assert-ProfileClosed $conta.pasta
            if (Test-PathChainHasReparsePoint $conta.pasta) {
                throw (T 'Exclusão bloqueada: o caminho do perfil contém link/junction/reparse point.' 'Deletion blocked: the profile path contains a link/junction/reparse point.')
            }
            $managedRoot = [IO.Path]::GetFullPath($PerfisDir).TrimEnd('\') + '\'
            $candidate = [IO.Path]::GetFullPath([string]$conta.pasta).TrimEnd('\')
            if (-not $candidate.StartsWith($managedRoot, [StringComparison]::OrdinalIgnoreCase) -or
                $candidate -eq [IO.Path]::GetPathRoot($candidate).TrimEnd('\')) {
                throw (T 'Exclusão bloqueada: o perfil não está dentro da área gerenciada.' 'Deletion blocked: the profile is outside the managed area.')
            }
            $nestedLinks = @(Get-ChildItem -LiteralPath $candidate -Force -Recurse -ErrorAction Stop | Where-Object { $_.Attributes -band [IO.FileAttributes]::ReparsePoint })
            if ($nestedLinks.Count -gt 0) { throw (T 'Exclusão bloqueada: há links/reparse points dentro do perfil.' 'Deletion blocked: reparse points exist inside the profile.') }
            Assert-ProfileClosed $candidate
            Remove-Item -LiteralPath $candidate -Recurse -Force -ErrorAction Stop
            $cfg.contas = @($cfg.contas | Where-Object { $_.nome -ne $nome })
            Save-Config $cfg
            if (-not $TestMode) { Remove-AccountShortcuts $nome }
            Write-Log "excluída '$nome' após backup protegido em $backupPath"
            Ok (T "Perfil '$nome' excluído. Backup protegido: $backupPath" "Profile '$nome' deleted. Protected backup: $backupPath")
        } finally {
            if ($operationLock) { $operationLock.Dispose() }
        }
    } finally { $lifecycleLock.Dispose() }
}

function Invoke-Remover([string]$nome) {
    Assert-VersionCompatibilityForMutation
    $lifecycleLock = Enter-ExclusiveFileLock (Join-Path (Join-Path $Base 'locks') 'lifecycle.lock') 'operação de perfil'
    try {
    $cfg = Get-Config
    $conta = Find-Conta $cfg $nome
    if (-not $conta) { throw (T "Conta '$nome' não encontrada." "Account '$nome' not found.") }
    $operationLock = Enter-ProfileOperationLock $conta.pasta
    try {
        $confirmRemoval = if ($TestMode) { $true } else { AskYes (T "Remover o cadastro de '$nome' e seus atalhos? Os dados locais serão preservados, a menos que você autorize separadamente." "Remove '$nome' registration and shortcuts? Local data will be kept unless you separately authorize deletion.") $false }
        if (-not $confirmRemoval) { return }
        $running = @(Get-InstanceOf $conta.pasta)
        if ($running.Count -gt 0 -and -not (AskYes (T "A conta está aberta. Fechar a instância do Claude para continuar?" "This account is open. Close its Claude instance to continue?") $false)) { return }
        foreach ($p in $running) { Stop-Tree $p.ProcessId }
        if (@(Get-InstanceOf $conta.pasta).Count -gt 0) {
            throw (T 'A instância ainda está ativa. O cadastro e os dados foram preservados.' 'The instance is still active. Registration and data were preserved.')
        }
        $cfg.contas = @($cfg.contas | Where-Object { $_.nome -ne $nome })
        Save-Config $cfg
        if (-not $TestMode) { Remove-AccountShortcuts $nome }
        Ok (T "Conta '$nome' removida do menu e atalhos apagados." "Account '$nome' removed and shortcuts deleted.")
        if ($TestMode) {
            Write-Log "removida '$nome' (TestMode: dados preservados)"
            return
        }
        if (AskYes (T "Apagar também a pasta com login e histórico local ($($conta.pasta))?" "Also delete the folder with sign-in and local history ($($conta.pasta))?") $false) {
            if (@(Get-InstanceOf $conta.pasta).Count -gt 0) {
                throw (T 'A conta foi reaberta. Os dados foram preservados; feche o Claude e remova a pasta manualmente após nova confirmação.' 'The account was reopened. Data was preserved; close Claude and remove the folder manually after confirming again.')
            }
            if (Test-PathChainHasReparsePoint $conta.pasta) {
                throw (T 'Exclusão bloqueada: o caminho do perfil agora contém link/junction/reparse point.' 'Deletion blocked: the profile path now contains a link/junction/reparse point.')
            }
            $managedRoot = [IO.Path]::GetFullPath($PerfisDir).TrimEnd('\') + '\'
            $candidate = [IO.Path]::GetFullPath([string]$conta.pasta).TrimEnd('\')
            $isManaged = $candidate.StartsWith($managedRoot, [StringComparison]::OrdinalIgnoreCase)
            $isLegacy = $candidate.Equals([IO.Path]::GetFullPath((Join-Path $env:USERPROFILE 'Claude-Work')).TrimEnd('\'), [StringComparison]::OrdinalIgnoreCase)
            $item = Get-Item -LiteralPath $candidate -Force -ErrorAction Stop
            if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw (T 'Exclusão bloqueada: o perfil é um link/reparse point.' 'Deletion blocked: profile is a link/reparse point.') }
            if ($isManaged -or $isLegacy) {
                $scanRoot = if ($isManaged) { [IO.Path]::GetFullPath($PerfisDir).TrimEnd('\') } else { [IO.Path]::GetFullPath((Join-Path $env:USERPROFILE 'Claude-Work')).TrimEnd('\') }
                $probe = $candidate
                while ($probe.StartsWith($scanRoot, [StringComparison]::OrdinalIgnoreCase) -or $probe.Equals($scanRoot, [StringComparison]::OrdinalIgnoreCase)) {
                    $probeItem = Get-Item -LiteralPath $probe -Force -ErrorAction Stop
                    if ($probeItem.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw (T 'Exclusão bloqueada: existe um link/reparse point no caminho do perfil.' 'Deletion blocked: a reparse point exists in the profile path.') }
                    if ($probe.Equals($scanRoot, [StringComparison]::OrdinalIgnoreCase)) { break }
                    $parent = Split-Path -Parent $probe
                    if (-not $parent -or $parent -eq $probe) { break }
                    $probe = $parent
                }
                $nestedLinks = @(Get-ChildItem -LiteralPath $candidate -Force -Recurse -ErrorAction Stop | Where-Object { $_.Attributes -band [IO.FileAttributes]::ReparsePoint })
                if ($nestedLinks.Count -gt 0) { throw (T 'Exclusão bloqueada: há links/reparse points dentro do perfil.' 'Deletion blocked: reparse points exist inside the profile.') }
            }
            if (-not ($isManaged -or $isLegacy) -or $candidate -eq [IO.Path]::GetPathRoot($candidate).TrimEnd('\')) {
                Warn (T 'A pasta está fora do diretório gerenciado. Por segurança, removi apenas o cadastro e os atalhos; seus dados foram preservados.' 'The folder is outside the managed directory. For safety, only the registration and shortcuts were removed; its data was preserved.')
            } else {
                Start-Sleep -Seconds 2
                Remove-Item -LiteralPath $candidate -Recurse -Force -ErrorAction Stop
                Ok (T 'Pasta apagada.' 'Folder deleted.')
            }
        }
        Write-Log "removida '$nome'"
    } finally {
        if ($operationLock) { $operationLock.Dispose() }
    }
    } finally { $lifecycleLock.Dispose() }
}
function Invoke-Renomear([string]$antigo, [string]$novo) {
    $lifecycleLock = Enter-ExclusiveFileLock (Join-Path (Join-Path $Base 'locks') 'lifecycle.lock') 'operação de perfil'
    try {
    $cfg = Get-Config
    $novo = $novo.Trim()
    if (-not $novo -or $novo -notmatch '^[\p{L}\p{N} _.-]{1,40}$') { throw (T 'Nome inválido.' 'Invalid name.') }
    $conflict = @($cfg.contas | Where-Object { $_.nome -eq $novo -and $_.nome -ne $antigo })
    $newIsPrincipal = Test-IsPrincipal $cfg $novo
    $oldIsPrincipal = Test-IsPrincipal $cfg $antigo
    if (($newIsPrincipal -and -not $oldIsPrincipal) -or $conflict.Count -gt 0) { throw (T 'Já existe um perfil com esse nome.' 'A profile with that name already exists.') }
    if (Test-IsPrincipal $cfg $antigo) {
        $oldName = [string]$cfg.principal.nome
        $cfg.principal.nome = $novo
        Save-Config $cfg
        Remove-AccountShortcuts $oldName
        Set-PrincipalShortcuts $cfg
    } else {
        $c = Find-Conta $cfg $antigo
        if (-not $c) { throw (T "Conta '$antigo' não encontrada." "Account '$antigo' not found.") }
        $oldName = [string]$c.nome
        $c.nome = $novo
        Save-Config $cfg
        if (-not $TestMode) {
            Remove-AccountShortcuts $oldName
            Set-AccountShortcuts $cfg $c
        }
    }
    Ok (T "Renomeada: '$antigo' -> '$novo' (o login continua o mesmo)." "Renamed: '$antigo' -> '$novo' (the sign-in is kept).")
    Write-Log "renomeada '$antigo' -> '$novo'"
    } finally { $lifecycleLock.Dispose() }
}

function Invoke-Reordenar([string]$nome, [int]$posicao) {
    $lifecycleLock = Enter-ExclusiveFileLock (Join-Path (Join-Path $Base 'locks') 'lifecycle.lock') 'operação de perfil'
    try {
        if ($posicao -lt 1) { throw (T 'A posição deve ser maior ou igual a 1.' 'The position must be at least 1.') }
        $cfg = Get-Config
        $contas = @($cfg.contas | Sort-Object { [int]$_.numero })
        $selecionada = @($contas | Where-Object { [string]::Equals([string]$_.nome, $nome, [StringComparison]::OrdinalIgnoreCase) }) | Select-Object -First 1
        if (-not $selecionada) { throw (T "Conta '$nome' não encontrada." "Account '$nome' not found.") }
        if ($posicao -gt $contas.Count) { throw (T "A posição deve estar entre 1 e $($contas.Count)." "The position must be between 1 and $($contas.Count).") }

        $restantes = @($contas | Where-Object { $_ -ne $selecionada })
        $antes = @($restantes | Select-Object -First ($posicao - 1))
        $depois = @($restantes | Select-Object -Skip ($posicao - 1))
        $ordenadas = @($antes) + @($selecionada) + @($depois)
        for ($i = 0; $i -lt $ordenadas.Count; $i++) {
            $ordenadas[$i].numero = $i + 2
            $ordenadas[$i].cor = Get-CorNumero ($i + 2)
        }
        $cfg.contas = @($ordenadas)
        Save-Config $cfg
        if (-not $TestMode) {
            foreach ($conta in $ordenadas) { Set-AccountShortcuts $cfg $conta }
        }
        Write-Log "reordenada '$nome' para posição $posicao"
        Ok (T "Conta '$nome' movida para a posição $posicao." "Account '$nome' moved to position $posicao.")
        return $selecionada
    } finally { $lifecycleLock.Dispose() }
}

function Invoke-TestRootDiagnostics {
    $root = [IO.Path]::GetFullPath($Base).TrimEnd('\')
    if (-not (Test-Path -LiteralPath $root)) {
        New-Item -ItemType Directory -Path $root -Force | Out-Null
    }
    if (Test-PathChainHasReparsePoint $root) {
        throw 'Test root contains a reparse-point ancestor; isolated test aborted.'
    }

    $managedPaths = @{
        Program = $ScriptPath
        Config = $ConfigFile
        Log = $LogFile
        Icons = $IconDir
        Profiles = $PerfisDir
        Backups = $BackupDir
        DefaultProfile = $DefaultProfileDir
        Launcher = $AliasPath
        Skill = $SkillDir
        Locks = (Join-Path $Base 'locks')
        Staging = (Join-Path $Base 'restore-journals')
    }
    foreach ($entry in $managedPaths.GetEnumerator()) {
        $full = [IO.Path]::GetFullPath([string]$entry.Value)
        $isFixturePrincipal = ($entry.Key -eq 'DefaultProfile' -and $Via01DataRoot -and
            [string]::Equals($full.TrimEnd('\'), $Via01DataRoot.TrimEnd('\'), [StringComparison]::OrdinalIgnoreCase) -and
            $Via01DataRootSource -eq 'test-fixture')
        if (-not $isFixturePrincipal -and -not $full.StartsWith(($root + '\'), [StringComparison]::OrdinalIgnoreCase)) {
            throw "Managed path '$($entry.Key)' escapes the isolated DataRoot."
        }
    }

    foreach ($directory in @($root, $PerfisDir, $BackupDir, $DefaultProfileDir, $SkillDir,
            (Join-Path $Base 'locks'), (Join-Path $Base 'restore-journals'))) {
        New-Item -ItemType Directory -Path $directory -Force | Out-Null
        Ensure-PrivateDataDirectoryAcl $directory
    }

    $null = Get-Config
    if (-not (Test-Path -LiteralPath $ConfigFile -PathType Leaf)) {
        throw 'Isolated configuration was not created inside DataRoot.'
    }
    Write-Log 'isolated DataRoot diagnostic completed'
    if (-not (Test-Path -LiteralPath $LogFile -PathType Leaf)) {
        throw 'Isolated log was not created inside DataRoot.'
    }

    if ($Via01DataRoot) {
        Say ("VIA-01 effective Claude data root: {0} (source: {1})" -f $Via01DataRoot, $Via01DataRootSource) 'Cyan'
    } else {
        Say 'VIA-01 effective Claude data root: not detected' 'Yellow'
    }
    Say (T 'Raiz de teste isolada validada; nenhuma integração real foi acessada.' 'Isolated test root validated; no real integration was accessed.') 'Green'
    return 0
}

function Invoke-Diagnostico {
    $problems = 0
    Say ''
    Say (T "== Diagnóstico - Claude Contas v$ToolVersion ==" "== Diagnostics - Claude Contas v$ToolVersion ==") 'Cyan'
    $pkg = Get-ClaudePackage
    if ($pkg) { Ok ("Claude Desktop {0} ({1})" -f $pkg.Version, $pkg.PackageFamilyName) }
    elseif (Test-Path (Join-Path $env:LOCALAPPDATA 'AnthropicClaude\claude.exe')) { Warn (T 'Claude Desktop em instalação antiga (não MSIX).' 'Claude Desktop is a legacy (non-MSIX) install.') }
    else { Bad (T 'Claude Desktop não encontrado. Instale em claude.com/download.' 'Claude Desktop not found. Install from claude.com/download.'); $problems++ }

    $l = Get-ClaudeLauncher
    if ($l -and $l.Kind -eq 'alias') { Ok (T 'Inicializador: apelido claude-desktop.exe (não muda com atualizações)' 'Launcher: claude-desktop.exe alias (unaffected by updates)') }
    elseif ($l) { Warn ((T 'Inicializador: ' 'Launcher: ') + "$($l.Kind) -> $($l.Path)") }
    else { Bad (T 'Nenhum jeito de iniciar o Claude foi encontrado.' 'No way to start Claude was found.'); $problems++ }

    if (Test-Path $ScriptPath) { Ok ((T 'Ferramenta instalada em ' 'Tool installed at ') + $ScriptPath) }
    else { Warn (T 'Ferramenta não instalada na pasta padrão (rode o instalador).' 'Tool not installed in the default folder (run the installer).') }

    $cfg = Get-Config
    $ag = Get-AgendadorInfo
    if ($ag) {
        $h = if ($ag.Horarios.Count) { ', ' + ($ag.Horarios -join ', ') } else { '' }
        $ult = if ($ag.Ultima -and $ag.Ultima.Year -gt 2000) { $ag.Ultima.ToString('dd/MM HH:mm') } else { '-' }
        Ok ((T 'Atualização agendada: ao entrar no Windows' 'Scheduled update: at sign-in') + $h + (T "  (última execução: $ult)" "  (last run: $ult)"))
    } elseif ($cfg.agendador.ativo) { Warn (T 'O agendador estava ligado mas a tarefa sumiu - use Agendador no menu' 'The scheduler was on but the task is gone - use Scheduler in the menu'); $problems++ }
    else { Say (T '  [-]    Atualização agendada: desligada (só atualiza ao abrir um atalho)' '  [-]    Scheduled update: off (updates only when a shortcut is opened)') }
    if (Test-Path (Join-Path $SkillDir 'SKILL.md')) { Ok (T 'Skill /claude-contas instalada no Claude Code' 'Skill /claude-contas installed in Claude Code') }
    if ($cfg.ultimoTeste) { Say ((T '  [-]    Último autoteste: ' '  [-]    Last self-test: ') + $cfg.ultimoTeste) }
    Say ((T '  [-]    Estilo dos ícones: ' '  [-]    Icon style: ') + $cfg.estiloIcone)

    $def = Get-DefaultAccountId
    $mains = @(Get-MainProcesses)
    Say ''
    Say ((T 'Janelas do Claude abertas agora: ' 'Claude instances running now: ') + $mains.Count)
    Say ''
    Say ("  1. {0} {1}" -f $cfg.principal.nome, (T '(Claude normal)' '(regular Claude)')) 'White'
    if (Test-Path (Get-ShortcutPaths $cfg.principal.nome)[0]) { Ok (T 'atalho ok' 'shortcut ok') } else { Warn (T 'sem atalho na Área de Trabalho - use Consertar' 'no Desktop shortcut - use Fix'); $problems++ }
    Say ''
    $ids = @{}
    if ($def) { $ids[$def] = $cfg.principal.nome }
    foreach ($c in ($cfg.contas | Sort-Object { [int]$_.numero })) {
        Say ("  {0}. {1}  ->  {2}" -f $c.numero, $c.nome, $c.pasta) 'White'
        $st = Get-ProfileState $c.pasta
        if (-not $st.Exists) { Bad (T 'pasta não existe' 'folder missing'); $problems++; continue }
        $lnkOk = @(Get-ShortcutPaths $c.nome | Where-Object { Test-Path $_ }).Count
        if ($lnkOk -eq 2) { Ok (T 'atalhos ok' 'shortcuts ok') } else { Warn (T "faltam atalhos ($lnkOk de 2) - use Consertar" "missing shortcuts ($lnkOk of 2) - use Fix"); $problems++ }
        if ($st.LastStart) { Ok ((T 'última abertura: ' 'last opened: ') + $st.LastStart + "  ($($st.Chosen))") } else { Warn (T 'nunca aberta' 'never opened') }
        if ($st.Chosen -and $st.Chosen -ne 'stay_chosen_folder') { Bad ((T 'o app NÃO respeitou a pasta escolhida: ' 'the app did NOT keep the chosen folder: ') + $st.Chosen); $problems++ }
        if ($st.LoggedIn -eq $true) { Ok (T 'logada' 'signed in') }
        elseif ($st.LoggedIn -eq $false) {
            Warn (T 'deslogada - use Entrar' 'signed out - use Sign in'); $problems++
            if ($st.SignedInAtExit -eq $true -and $st.CookieAtStart -eq $false) {
                Warn (T 'o login foi perdido porque o Claude foi encerrado à força (Gerenciador de Tarefas) segundos depois de entrar, antes de gravar o login no disco. Entre de novo e espere 1 minuto antes de fechar; para fechar, use o ícone perto do relógio > Sair.' 'the sign-in was lost because Claude was force-closed (Task Manager) seconds after signing in, before it wrote the sign-in to disk. Sign in again and wait 1 minute before closing; to close, use the icon near the clock > Quit.')
            }
        }
        if ($st.AccountId) {
            if ($ids.ContainsKey($st.AccountId)) { Warn ((T 'é a MESMA conta que ' 'it is the SAME account as ') + "'$($ids[$st.AccountId])'"); $problems++ }
            else { $ids[$st.AccountId] = $c.nome }
        }
        Say ''
    }
    foreach ($x in @(Get-LegacyShortcuts)) { Warn ((T 'atalho antigo (v1) que quebra a cada atualização: ' 'old v1 shortcut that breaks on every update: ') + $x); $problems++ }
    if ($problems -eq 0) { Say (T 'Tudo certo.' 'All good.') 'Green' }
    else { Say ((T 'Pontos de atenção: ' 'Things to look at: ') + $problems) 'Yellow' }
    return $problems
}

function New-DiagnosticExport {
    <#
    Produces a deliberately small, sanitized diagnostic model.  It reuses the
    existing read-only discovery/configuration APIs but never serializes logs,
    profile names, paths, command lines, cookies, tokens, or callback URLs.
    #>
    $cfg = Get-Config
    $package = Get-ClaudePackage
    $launcher = Get-ClaudeLauncher
    $profileStates = @()
    foreach ($account in @($cfg.contas | Sort-Object { [int]$_.numero })) {
        $state = Get-ProfileState ([string]$account.pasta)
        $profileStates += [pscustomobject]@{
            number = [int]$account.numero
            exists = [bool]$state.Exists
            loggedIn = if ($null -eq $state.LoggedIn) { $null } else { [bool]$state.LoggedIn }
        }
    }
    $model = [ordered]@{
        schema = 'dz23-diagnostic-export/v1'
        generatedAtUtc = (Get-Date).ToUniversalTime().ToString('o')
        toolVersion = $ToolVersion
        packageDetected = [bool]$package
        packageVersion = if ($package) { [string]$package.Version } else { $null }
        launcherKind = if ($launcher) { [string]$launcher.Kind } else { $null }
        profileCount = 1 + $profileStates.Count
        extraProfileCount = $profileStates.Count
        profiles = @($profileStates)
        sanitization = [ordered]@{
            source = 'structured-local-health-signals'
            excluded = @('logs', 'profile names', 'filesystem paths', 'command lines', 'tokens', 'cookies', 'callback URLs', 'session contents')
        }
    }
    return [pscustomobject]$model
}

function Export-DiagnosticReport([string]$OutputPath) {
    $json = New-DiagnosticExport | ConvertTo-Json -Depth 8
    if ([string]::IsNullOrWhiteSpace($OutputPath)) {
        Say $json
        return $json
    }
    $full = [IO.Path]::GetFullPath($OutputPath)
    $parent = Split-Path -Parent $full
    if (-not $parent) { throw 'O destino do diagnóstico exportado é inválido.' }
    if (-not (Test-Path -LiteralPath $parent -PathType Container)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }
    $temporary = $full + '.partial-' + [guid]::NewGuid().ToString('N')
    try {
        [IO.File]::WriteAllText($temporary, $json + [Environment]::NewLine, (New-Object Text.UTF8Encoding($false)))
        Move-Item -LiteralPath $temporary -Destination $full -Force
    } finally {
        if (Test-Path -LiteralPath $temporary) { Remove-Item -LiteralPath $temporary -Force -ErrorAction SilentlyContinue }
    }
    return $full
}

# Live test: open a throwaway profile next to whatever is running and confirm the
# app keeps it apart. It is closed as soon as the app logs which folder it took,
# which happens before the window is shown (about 0.4 s vs 0.9 s).
function Invoke-Testar {
    $lifecycleLock = Enter-ExclusiveFileLock (Join-Path (Join-Path $Base 'locks') 'lifecycle.lock') 'operação de perfil'
    try {
    Say ''
    Say (T '== Autoteste (abre e fecha uma instância de teste) ==' '== Self-test (opens and closes a test instance) ==') 'Cyan'
    $l = Get-ClaudeLauncher
    if (-not $l) { Bad (T 'Claude Desktop não encontrado.' 'Claude Desktop not found.'); return $false }
    $tmp = Join-Path $env:TEMP ('claude-contas-teste-' + (Get-Random))
    Start-ClaudeWith $tmp $null @('--startup')
    $result = $null
    for ($i = 0; $i -lt 120 -and -not $result; $i++) {
        Start-Sleep -Milliseconds 150
        $log = Get-ProfileLog $tmp
        if ($log) {
            $hit = Get-Content $log -Tail 300 -ErrorAction SilentlyContinue | Select-String '\[user-data-move\] (\w+)' | Select-Object -Last 1
            if ($hit) { $result = $hit.Matches[0].Groups[1].Value }
        }
    }
    $proc = @(Get-InstanceOf $tmp)
    foreach ($p in $proc) { Stop-Tree $p.ProcessId }
    Start-Sleep -Seconds 2
    foreach ($p in @(Get-InstanceOf $tmp)) { Stop-Tree $p.ProcessId }
    Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
    $ver = Get-ClaudeVersion
    if ($result -eq 'stay_chosen_folder' -and $proc.Count -gt 0) {
        Ok (T "O Claude $ver abre uma instância separada com pasta própria. O método funciona." "Claude $ver opens a separate instance with its own folder. The method works.")
        Write-Log "testar: OK ($ver, $($l.Kind))"
        return $true
    }
    $why = if (-not $result) { T 'a instância de teste não gravou nada na pasta escolhida (o app ignorou --user-data-dir ou não abriu)' 'the test instance wrote nothing to the chosen folder (the app ignored --user-data-dir or did not start)' } else { "user-data-move = $result" }
    Bad ((T "Falhou no Claude $ver" "Failed on Claude $ver") + ": $why")
    Say (T 'Rode a skill /claude-contas no Claude Code para investigar a versão nova do app.' 'Run the /claude-contas skill in Claude Code to investigate the new app version.') 'Yellow'
    Write-Log "testar: FALHOU ($ver, $($l.Kind)): $why"
    return $false
    } finally { $lifecycleLock.Dispose() }
}

function Invoke-Reparar {
    Say ''
    Say (T '== Consertar atalhos ==' '== Fix shortcuts ==') 'Cyan'
    New-Item -ItemType Directory -Path $Base -Force | Out-Null
    $guiSource = if ($PSScriptRoot) { Join-Path $PSScriptRoot 'claude-contas-gui.ps1' } else { $null }
    $guiDestination = Join-Path $Base 'claude-contas-gui.ps1'
    if ($guiSource -and (Test-Path -LiteralPath $guiSource)) {
        $sourceFull = [IO.Path]::GetFullPath($guiSource)
        $destinationFull = [IO.Path]::GetFullPath($guiDestination)
        if (-not $sourceFull.Equals($destinationFull, [StringComparison]::OrdinalIgnoreCase)) {
            Copy-Item -LiteralPath $guiSource -Destination $guiDestination -Force
        }
    }
    $self = $PSCommandPath
    if ($self -and (Test-Path $self) -and ((Resolve-Path $self).Path -ne $ScriptPath)) {
        Copy-Item $self $ScriptPath -Force
        Ok ((T 'Ferramenta copiada para ' 'Tool copied to ') + $ScriptPath)
    }
    Remove-Item (Join-Path $IconDir 'claude-base.png') -Force -ErrorAction SilentlyContinue
    Remove-Item (Join-Path $IconDir 'numerado-*.ico') -Force -ErrorAction SilentlyContinue
    $cfg = Get-Config
    Save-Config $cfg
    Set-MenuShortcut
    Ok (T "Atalho 'Claude Contas (menu)' no menu Iniciar" "'Claude Contas (menu)' shortcut in the Start menu")
    Set-PrincipalShortcuts $cfg
    Ok ((T 'Atalhos refeitos: ' 'Shortcuts rebuilt: ') + "Claude - $($cfg.principal.nome)")
    foreach ($c in $cfg.contas) {
        if (-not (Test-Path $c.pasta)) { New-Item -ItemType Directory -Path $c.pasta -Force | Out-Null }
        Set-AccountShortcuts $cfg $c
        Ok ((T 'Atalhos refeitos: ' 'Shortcuts rebuilt: ') + "Claude - $($c.nome)")
    }
    foreach ($x in @(Get-LegacyShortcuts)) {
        if (AskYes ((T 'Apagar atalho antigo (v1) ' 'Delete old v1 shortcut ') + "$x ?") $true) { Remove-Item $x -Force; Ok ((T 'Removido: ' 'Removed: ') + $x) }
    }
    Write-Log 'reparar: concluido'
}

function Set-IconStyle([string]$estilo) {
    $cfg = Get-Config
    $cfg.estiloIcone = $estilo
    Save-Config $cfg
    Invoke-Reparar
}

function Invoke-Instalar {
    Say ''
    Say "Claude Contas v$ToolVersion" 'Cyan'
    Invoke-Reparar
    $cfg = Get-Config

    # 1. main account name
    if ($NomePrincipal) { $cfg.principal.nome = $NomePrincipal; Save-Config $cfg }
    elseif (-not $NoQuestions -and $cfg.contas.Count -eq 0) {
        $n = Ask (T 'Nome da conta principal (a que você já usa no Claude)' 'Name for the main account (the one you already use)') $cfg.principal.nome
        if ($n -ne $cfg.principal.nome) { Invoke-Renomear $cfg.principal.nome $n }
    }

    # 2. v1 folder
    $cfg = Get-Config
    $legacyFolder = Join-Path $env:USERPROFILE 'Claude-Work'
    if ((Test-Path $legacyFolder) -and -not ($cfg.contas | Where-Object { $_.pasta -eq $legacyFolder })) {
        Say ''
        Say (T "Encontrei a pasta da versão 1 ($legacyFolder)." "Found the version 1 folder ($legacyFolder).") 'Cyan'
        $n = Ask (T 'Nome para essa conta' 'Name for that account') 'Work'
        [void](Invoke-Adicionar $n $legacyFolder)
    }

    # 3. accounts
    $cfg = Get-Config
    if ($Contas) {
        foreach ($n in ($Contas -split '[,;]')) { if ($n.Trim()) { [void](Invoke-Adicionar $n.Trim() $null) } }
    } elseif (-not $NoQuestions -and $cfg.contas.Count -eq 0) {
        Say ''
        $q = Ask (T 'Quantas contas EXTRAS além da principal? (1 a 8)' 'How many EXTRA accounts besides the main one? (1 to 8)') '1'
        $qtd = 1; [void][int]::TryParse($q, [ref]$qtd); $qtd = [Math]::Max(1, [Math]::Min(8, $qtd))
        $sug = if ($UsePT) { @('Trabalho', 'Pessoal', 'Cliente', 'Conta 4', 'Conta 5', 'Conta 6', 'Conta 7', 'Conta 8') } else { @('Work', 'Personal', 'Client', 'Account 4', 'Account 5', 'Account 6', 'Account 7', 'Account 8') }
        for ($i = 0; $i -lt $qtd; $i++) {
            $n = Ask ((T 'Nome da conta extra ' 'Name of extra account ') + ($i + 1)) $sug[$i]
            [void](Invoke-Adicionar $n $null)
        }
    } elseif (-not $NoQuestions) {
        Say ''
        Say ((T 'Contas extras já cadastradas: ' 'Extra accounts already set up: ') + (($cfg.contas | ForEach-Object { $_.nome }) -join ', '))
        if (AskYes (T 'Adicionar mais uma?' 'Add another one?') $false) {
            $n = Ask (T 'Nome da nova conta' 'New account name') ''
            if ($n) { [void](Invoke-Adicionar $n $null) }
        }
    }

    # 4. icon style
    $cfg = Get-Config
    $estilo = $Icones
    if (-not $estilo -and -not $NoQuestions) {
        Say ''
        Say (T 'Estilo dos ícones dos atalhos:' 'Shortcut icon style:')
        Say (T '  1. Logo do Claude com selo colorido e a inicial da conta (recomendado)' '  1. Claude logo with a colored badge and the account initial (recommended)')
        Say (T '  2. Ícones numerados coloridos do projeto (1 = principal, 2, 3...)' '  2. The project''s colored numbered icons (1 = main, 2, 3...)')
        $e = Ask (T 'Escolha' 'Choose') '1'
        $estilo = if ($e -eq '2') { 'numerado' } else { 'logo' }
    }
    if ($estilo -and $estilo -ne $cfg.estiloIcone) { Set-IconStyle $estilo }

    # 5. scheduler
    if ($SemAgendador) { }
    elseif ($Agendar) { $h = Get-ValidTimes $Agendar; Register-Agendador $h }
    elseif ($Sim) { Register-Agendador @() }
    elseif (-not $NoQuestions) {
        Say ''
        Say (T 'Atualização automática: o Windows roda uma checagem rápida e silenciosa ao ligar o computador e nos horários que você escolher (ex.: no almoço). Ela atualiza esta ferramenta e testa as contas quando o Claude muda de versão.' 'Automatic update: Windows runs a quick, silent check at sign-in and at the times you choose (e.g. lunch). It updates this tool and tests the accounts when Claude changes version.')
        if (AskYes (T 'Ligar a atualização automática?' 'Turn on automatic update?') $true) {
            $h = Ask (T 'Horários extras, separados por vírgula (ex.: 12:00, 18:30). Enter = só ao ligar' 'Extra times, comma separated (e.g. 12:00, 18:30). Enter = only at sign-in') '12:00'
            Register-Agendador (Get-ValidTimes $h)
        }
    }

    # 6. Claude Code skill
    if ($ComSkill) { [void](Install-Skill) }
    elseif (-not $SemSkill -and -not $NoQuestions -and (Test-ClaudeCode)) {
        Say ''
        if (AskYes (T 'Você usa o Claude Code. Instalar a skill /claude-contas (conserta tudo se o Claude mudar)?' 'You use Claude Code. Install the /claude-contas skill (fixes things if Claude changes)?') $true) { [void](Install-Skill) }
    }

    # 7. sign in
    $cfg = Get-Config
    if (-not $SemEntrar -and -not $NoQuestions) {
        foreach ($c in ($cfg.contas | Sort-Object { [int]$_.numero })) {
            $st = Get-ProfileState $c.pasta
            if ($st.LoggedIn -ne $true) {
                Say ''
                if (AskYes (T "Entrar agora na conta '$($c.nome)'?" "Sign in to '$($c.nome)' now?") $true) { Invoke-Entrar $c.nome }
            }
        }
    }
    Write-Log ("instalar: concluido ({0} contas extras, icones {1})" -f $cfg.contas.Count, $cfg.estiloIcone)
    Say ''
    Ok (T 'Instalação concluída.' 'Installation finished.')
}

function Invoke-AgendadorMenu {
    $ag = Get-AgendadorInfo
    Say ''
    if ($ag) {
        $h = if ($ag.Horarios.Count) { $ag.Horarios -join ', ' } else { T 'nenhum' 'none' }
        Say ((T 'Ligado: ao entrar no Windows + horários: ' 'On: at sign-in + times: ') + $h)
        $prox = if ($ag.Proxima -and $ag.Proxima.Year -gt 2000) { $ag.Proxima.ToString('dd/MM HH:mm') } else { '-' }
        Say ((T 'Próxima execução: ' 'Next run: ') + $prox)
    } else { Say (T 'Desligado.' 'Off.') }
    Say ''
    Say (T '  1. Ligar / mudar horários   2. Desligar   3. Rodar agora   Enter. Voltar' '  1. Turn on / change times   2. Turn off   3. Run now   Enter. Back')
    switch (Ask (T 'Escolha' 'Choose') '') {
        '1' { $h = Ask (T 'Horários separados por vírgula (ex.: 08:00, 12:00, 18:30). Enter = só ao ligar' 'Times, comma separated (e.g. 08:00, 12:00, 18:30). Enter = only at sign-in') ''; Register-Agendador (Get-ValidTimes $h) }
        '2' { Unregister-Agendador }
        '3' { if (Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue) { Start-ScheduledTask -TaskName $TaskName; Ok (T 'Rodando em segundo plano. Veja o resultado no Diagnóstico daqui a pouco.' 'Running in the background. Check Diagnostics in a moment.') } else { Invoke-Manutencao } }
    }
}

function Show-Menu {
    while ($true) {
        $cfg = Get-Config
        Clear-Host
        Say "Claude Contas v$ToolVersion" 'Cyan'
        Say (T 'Várias contas do Claude Desktop lado a lado.' 'Several Claude Desktop accounts side by side.')
        Say ''
        $openDef = if (@(Get-DefaultInstance).Count -gt 0) { T ', aberta' ', open' } else { '' }
        Say ("  1. {0}  ({1}{2})" -f $cfg.principal.nome, (T 'principal' 'main'), $openDef)
        $lista = @($cfg.contas | Sort-Object { [int]$_.numero })
        foreach ($c in $lista) {
            $st = Get-ProfileState $c.pasta
            $s = if ($st.LoggedIn -eq $true) { T 'logada' 'signed in' } elseif ($st.LoggedIn -eq $false) { T 'deslogada' 'signed out' } else { T 'nunca aberta' 'never opened' }
            $open = if (@(Get-InstanceOf $c.pasta).Count -gt 0) { T ', aberta' ', open' } else { '' }
            Say ("  {0}. {1}  ({2}{3})" -f $c.numero, $c.nome, $s, $open)
        }
        $ag = if (Get-AgendadorInfo) { T 'ligada' 'on' } else { T 'desligada' 'off' }
        Say ''
        Say (T '  [A] Abrir uma conta        [O] Abrir todas        [E] Entrar (login)' '  [A] Open an account         [O] Open all profiles  [E] Sign in')
        Say (T '  [N] Nova conta             [R] Remover conta     [M] Mudar nome' '  [N] New account             [R] Remove account    [M] Rename')
        Say (T "  [H] Atualização agendada ($ag)   [I] Estilo dos ícones" "  [H] Scheduled update ($ag)        [I] Icon style")
        Say (T '  [D] Diagnóstico            [T] Testar se o método funciona' '  [D] Diagnostics             [T] Test that the method works')
        Say (T '  [B] Backup de perfil        [C] Consertar atalhos  [U] Atualizar' '  [B] Profile backup          [C] Fix shortcuts     [U] Update')
        Say (T '  [K] Skill do Claude Code' '  [K] Claude Code skill')
        Say (T '  [S] Sair' '  [S] Exit')
        Say ''
        $op = (Read-Host (T 'Escolha' 'Choose')).Trim().ToUpper()
        $pick = {
            param([switch]$WithMain)
            $k = Read-Host (T 'Número da conta' 'Account number')
            $idx = 0
            if (-not [int]::TryParse($k, [ref]$idx)) { return $null }
            if ($idx -eq 1) { if ($WithMain) { return $cfg.principal.nome } else { Warn (T 'A principal não precisa disso.' 'The main account does not need this.'); return $null } }
            $c = $cfg.contas | Where-Object { [int]$_.numero -eq $idx } | Select-Object -First 1
            if ($c) { return $c.nome }
            return $null
        }
        try {
            switch ($op) {
                'A' { $n = & $pick -WithMain; if ($n) { Invoke-Abrir $n } }
                'O' { [void](Invoke-AbrirTodas) }
                'E' { $n = & $pick; if ($n) { Invoke-Entrar $n } }
                'N' { $n = Read-Host (T 'Nome da nova conta' 'New account name'); if ($n) { $c = Invoke-Adicionar $n $null; if ($c -and (AskYes (T 'Entrar nela agora?' 'Sign in now?') $true)) { Invoke-Entrar $c.nome } } }
                'R' { $n = & $pick; if ($n) { Invoke-Remover $n } }
                'M' { $n = & $pick -WithMain; if ($n) { $novo = Read-Host (T 'Novo nome' 'New name'); if ($novo) { Invoke-Renomear $n $novo } } }
                'H' { Invoke-AgendadorMenu }
                'I' { $e = Read-Host (T '1 = logo do Claude com selo, 2 = ícones numerados' '1 = Claude logo with badge, 2 = numbered icons'); if ($e -eq '2') { Set-IconStyle 'numerado' } elseif ($e -eq '1') { Set-IconStyle 'logo' } }
                'D' { [void](Invoke-Diagnostico) }
                'T' { [void](Invoke-Testar) }
                'B' { $n = & $pick -WithMain; if ($n) { [void](Backup-Profile $n) } }
                'C' { Invoke-Reparar }
                'U' { [void](Update-Tool) }
                'K' { [void](Install-Skill) }
                'S' { return }
                ''  { return }
                default { }
            }
        } catch { Bad $_.Exception.Message; Write-Log "menu erro: $($_.Exception.Message)" }
        Say ''
        [void](Read-Host (T 'Enter para voltar ao menu' 'Enter to go back to the menu'))
    }
}

# ---------------------------------------------------------------- entry point
try {
    Recover-RestoreJournals
    if ($Versao)      { $ToolVersion; return }
    if ($TestMode) {
        if ($Diagnostico) { exit (Invoke-TestRootDiagnostics) }
        if ($ExportarDiagnostico) { Export-DiagnosticReport $SaidaDiagnostico; return }
        if (-not ($Abrir -or $AbrirTodas -or $Fechar -or $Importar -or $Adicionar -or $Remover -or $Renomear -or $Reordenar -or $ExcluirDados)) {
            throw 'TestMode supports only isolated profile management or -Diagnostico/-Versao.'
        }
    }
    if ($Abrir)       { Invoke-Abrir $Abrir; return }
    if ($AbrirTodas)  { if (-not (Invoke-AbrirTodas)) { exit 1 }; return }
    if ($Fechar)      { Invoke-Fechar $Fechar; return }
    if ($Backup)      { [void](Backup-Profile $Backup); return }
    if ($Restaurar)   { if (-not $De) { throw (T 'Use -Restaurar <perfil> -De <arquivo.zip>.' 'Use -Restaurar <profile> -De <backup.zip>.') }; Restore-Profile $Restaurar $De; return }
    if ($Entrar)      { Invoke-Entrar $Entrar; return }
    if ($Importar)    { [void](Invoke-Importar $Importar $Pasta); return }
    if ($Adicionar)   { [void](Invoke-Adicionar $Adicionar $Pasta); return }
    if ($ExcluirDados) { if (-not $Remover) { throw (T 'Use -ExcluirDados -Remover <perfil> -ConfirmarExclusao.' 'Use -ExcluirDados -Remover <profile> -ConfirmarExclusao.') }; Invoke-ExcluirDados $Remover; return }
    if ($Remover)     { Invoke-Remover $Remover; return }
    if ($Renomear)    { if (-not $Para) { throw (T 'Use -Renomear <nome atual> -Para <novo nome>.' 'Use -Renomear <current name> -Para <new name>.') }; Invoke-Renomear $Renomear $Para; return }
    if ($Reordenar)   { if ($Posicao -lt 1) { throw (T 'Use -Reordenar <nome> -Posicao <numero>.' 'Use -Reordenar <name> -Posicao <number>.') }; Invoke-Reordenar $Reordenar $Posicao; return }
    if ($Diagnostico) { $n = Invoke-Diagnostico; exit ([Math]::Min($n, 1)) }
    if ($ExportarDiagnostico) { Export-DiagnosticReport $SaidaDiagnostico; return }
    if ($Testar)      { if (Invoke-Testar) { exit 0 } else { exit 1 } }
    if ($Reparar)     { Invoke-Reparar; return }
    if ($Atualizar)   { [void](Update-Tool); return }
    if ($Desagendar)  { Unregister-Agendador; return }
    if ($Instalar)    { Invoke-Instalar; return }
    if ($Agendar)     { Register-Agendador (Get-ValidTimes $Agendar); return }
    if ($Manutencao)  { Invoke-Manutencao; return }
    Show-Menu
} catch {
    Write-Log "erro: $($_.Exception.Message) @ $($_.InvocationInfo.ScriptLineNumber)"
    if ($Abrir -and -not $TestMode) { Show-Popup ((T 'Erro ao abrir: ' 'Error while opening: ') + $_.Exception.Message) 'Claude Contas' 'Error' }
    else { Bad $_.Exception.Message }
    exit 1
}
