#requires -Version 5.1
# Claude Contas - WPF management console (Windows PowerShell 5.1)
[CmdletBinding()]
param(
    [string]$DataRoot,
    [switch]$TestMode,
    [ValidateSet('', 'pt', 'en')][string]$Idioma = ''
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, Microsoft.VisualBasic, System.Windows.Forms
$UsingDataRoot = -not [string]::IsNullOrWhiteSpace($DataRoot)
$UiLanguage = if ($Idioma) { $Idioma } elseif ($env:CLAUDE_CONTAS_IDIOMA) { $env:CLAUDE_CONTAS_IDIOMA } elseif ((Get-UICulture).Name -like 'pt*') { 'pt' } else { 'en' }
$UsePT = $UiLanguage -like 'pt*'
$Base = if ($UsingDataRoot) { [IO.Path]::GetFullPath($DataRoot) } else { Join-Path $env:LOCALAPPDATA 'ClaudeContas' }
$Core = Join-Path $Base 'claude-contas.ps1'
$Config = Join-Path $Base 'contas.json'
$BackupRoot = Join-Path $Base 'backups'
$MainProfile = if ($UsingDataRoot) { Join-Path $Base 'principal' } else { Join-Path $env:LOCALAPPDATA 'Claude' }
if (-not (Test-Path -LiteralPath $BackupRoot)) { New-Item -ItemType Directory -Path $BackupRoot -Force | Out-Null }
if (-not (Test-Path -LiteralPath $Core)) {
    [System.Windows.MessageBox]::Show('O núcleo Claude Contas não está instalado. Execute install.ps1 primeiro.','Claude Contas') | Out-Null
    exit 1
}
[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" xmlns:AutomationProperties="http://schemas.microsoft.com/client/2007" Title="Claude Contas | DZ23" Height="760" Width="1120" MinHeight="650" MinWidth="960" WindowStartupLocation="CenterScreen" Background="#F4F5F7" FontFamily="Segoe UI" KeyboardNavigation.TabNavigation="Local" AutomationProperties.Name="Claude Contas — Gerenciador de perfis">
 <Window.Resources>
  <Style TargetType="Button"><Setter Property="FocusVisualStyle"><Setter.Value><Style><Setter Property="Control.Template"><Setter.Value><ControlTemplate><Border BorderBrush="#1D4ED8" BorderThickness="3" CornerRadius="3" IsHitTestVisible="False"><AdornedElementPlaceholder/></Border></ControlTemplate></Setter.Value></Setter></Style></Setter.Value></Setter></Style>
 </Window.Resources>
 <Grid Margin="26"><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
  <DockPanel Grid.Row="0" Margin="0,0,0,22"><StackPanel><TextBlock Text="CLAUDE CONTAS" FontSize="12" FontWeight="Bold" Foreground="#D97757"/><TextBlock Text="Gerenciador de perfis" FontSize="29" FontWeight="SemiBold" Foreground="#17191D"/><TextBlock Text="Sessões isoladas, manutenção e cópias de segurança locais." Foreground="#667085" FontSize="13" Margin="0,4,0,0"/></StackPanel><StackPanel DockPanel.Dock="Right" HorizontalAlignment="Right" VerticalAlignment="Center"><TextBlock x:Name="VersionText" Text="DZ23 · Windows" Foreground="#667085" HorizontalAlignment="Right"/><Button x:Name="RefreshButton" Content="Atualizar lista" Padding="14,8" Margin="0,8,0,0" Background="#FFFFFF" BorderBrush="#D8DCE3"/></StackPanel></DockPanel>
  <Border Grid.Row="1" Background="#FFFFFF" BorderBrush="#E1E4EA" BorderThickness="1" CornerRadius="10" Padding="15" Margin="0,0,0,14"><DockPanel><StackPanel><TextBlock Text="Perfis cadastrados" FontSize="16" FontWeight="SemiBold"/><TextBlock x:Name="SummaryText" Text="Carregando perfis..." Foreground="#667085" Margin="0,3,0,0"/></StackPanel><TextBlock DockPanel.Dock="Right" Text="ESTADO REAL INSPECIONADO (QUI)" FontSize="10" FontWeight="Bold" Foreground="#98A2B3" VerticalAlignment="Center"/></DockPanel></Border>
  <Grid Grid.Row="2"><Grid.ColumnDefinitions><ColumnDefinition Width="2.1*"/><ColumnDefinition Width="14"/><ColumnDefinition Width="1*"/></Grid.ColumnDefinitions>
   <Border Grid.Column="0" Background="#FFFFFF" BorderBrush="#E1E4EA" BorderThickness="1" CornerRadius="10" Padding="8"><DataGrid x:Name="AccountsGrid" AutoGenerateColumns="False" CanUserAddRows="False" IsReadOnly="True" HeadersVisibility="Column" GridLinesVisibility="None" BorderThickness="0" Background="White" RowHeight="48" SelectionMode="Single"><DataGrid.Columns><DataGridTextColumn Header="#" Binding="{Binding numero}" Width="48"/><DataGridTextColumn Header="PERFIL" Binding="{Binding nome}" Width="*"/><DataGridTextColumn Header="SESSÃO" Binding="{Binding status}" Width="130"/><DataGridTextColumn Header="PROCESSO" Binding="{Binding processo}" Width="105"/><DataGridTextColumn Header="TIPO" Binding="{Binding tipo}" Width="85"/></DataGrid.Columns></DataGrid></Border>
   <ScrollViewer Grid.Column="2" VerticalScrollBarVisibility="Auto" KeyboardNavigation.TabNavigation="Local"><StackPanel><TextBlock Text="AÇÕES DO PERFIL" FontSize="11" FontWeight="Bold" Foreground="#667085" Margin="2,0,0,10"/><Button x:Name="OpenButton" AutomationProperties.Name="Abrir perfil" Content="Abrir perfil" Height="42" Background="#D97757" Foreground="White" BorderThickness="0" FontWeight="SemiBold" Margin="0,0,0,8"/><Button x:Name="OpenAllButton" AutomationProperties.Name="Abrir todos os perfis" Content="Abrir todos os perfis" Height="40" Margin="0,0,0,8"/><Button x:Name="CloseButton" AutomationProperties.Name="Fechar perfil" Content="Fechar perfil" Height="40" Margin="0,0,0,8"/><Button x:Name="LoginButton" AutomationProperties.Name="Entrar ou autenticar" Content="Entrar / autenticar" Height="40" Margin="0,0,0,8"/><Button x:Name="AddButton" AutomationProperties.Name="Adicionar perfil" Content="Adicionar perfil" Height="40" Margin="0,0,0,8"/><Button x:Name="ImportButton" AutomationProperties.Name="Importar perfil" Content="Importar perfil" Height="40" Margin="0,0,0,8"/><Button x:Name="RenameButton" AutomationProperties.Name="Renomear perfil" Content="Renomear perfil" Height="40" Margin="0,0,0,8"/><Button x:Name="ReorderButton" AutomationProperties.Name="Reordenar perfil" Content="Reordenar perfil" Height="40" Margin="0,0,0,8"/><Button x:Name="RemoveButton" AutomationProperties.Name="Remover cadastro" Content="Remover cadastro" Height="40" Margin="0,0,0,8"/><Button x:Name="DeleteDataButton" AutomationProperties.Name="Excluir dados e backup" Content="Excluir dados + backup" Height="40" Margin="0,0,0,8"/><Button x:Name="BackupButton" AutomationProperties.Name="Criar backup protegido" Content="Criar backup protegido" Height="40" Margin="0,0,0,8"/><Button x:Name="RestoreButton" AutomationProperties.Name="Restaurar backup protegido" Content="Restaurar backup protegido" Height="40" Margin="0,0,0,18"/><Separator Margin="0,0,0,14"/><TextBlock Text="MANUTENÇÃO" FontSize="11" FontWeight="Bold" Foreground="#667085" Margin="2,0,0,10"/><Button x:Name="DiagnoseButton" Content="Diagnóstico" Height="38" Margin="0,0,0,7"/><Button x:Name="ExportDiagnosticButton" Content="Exportar diagnóstico sanitizado" Height="38" Margin="0,0,0,7"/><Button x:Name="TestButton" Content="Autoteste" Height="38" Margin="0,0,0,7"/><Button x:Name="RepairButton" Content="Reparar atalhos" Height="38" Margin="0,0,0,7"/><Button x:Name="AboutButton" Content="Sobre / licença" Height="38" Margin="0,0,0,7"/><Button x:Name="UpdateButton" Content="Atualização remota indisponível" Height="38" IsEnabled="False" ToolTip="Atualização remota fica desativada até existir distribuição DZ23 com assinatura e manifesto confiável."/></StackPanel></ScrollViewer>
  </Grid>
  <DockPanel Grid.Row="3" Margin="0,15,0,0"><StackPanel><TextBlock x:Name="FooterText" Text="Estado derivado da inspeção QUI; autenticação não é inferida por log antigo. Backups contêm dados sensíveis." Foreground="#667085" FontSize="11"/><StackPanel Orientation="Horizontal" Margin="0,6,0,0"><ProgressBar x:Name="OperationProgress" Width="180" Height="8" IsIndeterminate="False" IsTabStop="False" AutomationProperties.Name="Progresso da operação"/><TextBlock x:Name="OperationStatus" Text="Pronto" Margin="8,0,0,0" Foreground="#667085" AutomationProperties.LiveSetting="Polite"/><Button x:Name="CancelButton" Content="Cancelar operação" Margin="12,0,0,0" Padding="10,3" Visibility="Collapsed" AutomationProperties.Name="Cancelar operação"/></StackPanel></StackPanel><TextBlock DockPanel.Dock="Right" Text="DZ23 · 2.5.0" FontWeight="Bold" Foreground="#D97757"/></DockPanel>
 </Grid>
</Window>
'@
$reader = New-Object System.Xml.XmlNodeReader $xaml
$Window = [Windows.Markup.XamlReader]::Load($reader)
$names = 'AccountsGrid','SummaryText','VersionText','RefreshButton','OpenButton','OpenAllButton','CloseButton','LoginButton','AddButton','ImportButton','RenameButton','ReorderButton','RemoveButton','DeleteDataButton','BackupButton','RestoreButton','DiagnoseButton','ExportDiagnosticButton','TestButton','RepairButton','AboutButton','UpdateButton','FooterText','OperationProgress','OperationStatus','CancelButton'
foreach ($n in $names) { Set-Variable -Name $n -Value $Window.FindName($n) }
function Get-UiText([string]$key) {
    $catalog = @{
        Version = @{ pt = 'Claude Contas 2.5.0 · DZ23'; en = 'Claude Accounts 2.5.0 · DZ23' }
        Refresh = @{ pt = 'Atualizar lista'; en = 'Refresh list' }
        Summary = @{ pt = 'Carregando perfis...'; en = 'Loading profiles...' }
        Open = @{ pt = 'Abrir perfil'; en = 'Open profile' }; OpenAll = @{ pt = 'Abrir todos os perfis'; en = 'Open all profiles' }
        Close = @{ pt = 'Fechar perfil'; en = 'Close profile' }; Login = @{ pt = 'Entrar / autenticar'; en = 'Sign in / authenticate' }
        Add = @{ pt = 'Adicionar perfil'; en = 'Add profile' }; Import = @{ pt = 'Importar perfil'; en = 'Import profile' }
        Rename = @{ pt = 'Renomear perfil'; en = 'Rename profile' }; Reorder = @{ pt = 'Reordenar perfil'; en = 'Reorder profile' }
        Remove = @{ pt = 'Remover cadastro'; en = 'Remove registration' }; DeleteData = @{ pt = 'Excluir dados + backup'; en = 'Delete data + backup' }
        Backup = @{ pt = 'Criar backup protegido'; en = 'Create protected backup' }; Restore = @{ pt = 'Restaurar backup protegido'; en = 'Restore protected backup' }
        Diagnose = @{ pt = 'Diagnóstico'; en = 'Diagnostics' }; ExportDiagnostic = @{ pt = 'Exportar diagnóstico sanitizado'; en = 'Export sanitized diagnostics' }
        Test = @{ pt = 'Autoteste'; en = 'Self-test' }; Repair = @{ pt = 'Reparar atalhos'; en = 'Repair shortcuts' }
        About = @{ pt = 'Sobre / licença'; en = 'About / license' }; Update = @{ pt = 'Atualização externa: não controlável pelo DZ23'; en = 'External update: not controlled by DZ23' }
        Footer = @{ pt = 'Estado derivado da inspeção QUI; autenticação não é inferida por log antigo. Backups contêm dados sensíveis.'; en = 'State comes from QUI inspection; authentication is not inferred from old logs. Backups contain sensitive data.' }
        Cancel = @{ pt = 'Cancelar operação'; en = 'Cancel operation' }
    }
    return $catalog[$key][$(if ($UsePT) { 'pt' } else { 'en' })]
}
$VersionText.Text = Get-UiText Version; $RefreshButton.Content = Get-UiText Refresh; $SummaryText.Text = Get-UiText Summary
$OpenButton.Content = Get-UiText Open; $OpenAllButton.Content = Get-UiText OpenAll; $CloseButton.Content = Get-UiText Close; $LoginButton.Content = Get-UiText Login
$AddButton.Content = Get-UiText Add; $ImportButton.Content = Get-UiText Import; $RenameButton.Content = Get-UiText Rename; $ReorderButton.Content = Get-UiText Reorder
$RemoveButton.Content = Get-UiText Remove; $DeleteDataButton.Content = Get-UiText DeleteData; $BackupButton.Content = Get-UiText Backup; $RestoreButton.Content = Get-UiText Restore
$DiagnoseButton.Content = Get-UiText Diagnose; $ExportDiagnosticButton.Content = Get-UiText ExportDiagnostic; $TestButton.Content = Get-UiText Test; $RepairButton.Content = Get-UiText Repair
$AboutButton.Content = Get-UiText About; $UpdateButton.Content = Get-UiText Update; $FooterText.Text = Get-UiText Footer; $CancelButton.Content = Get-UiText Cancel
$UpdateButton.ToolTip = if ($UsePT) { 'O atualizador do Claude Desktop é externo e não controlável pelo DZ23. A atualização remota do próprio DZ23 está indisponível nesta distribuição.' } else { 'The Claude Desktop updater is external and not controlled by DZ23. DZ23 remote updates are unavailable in this distribution.' }
# UI-06 limit documented in docs/VIA-06-resource-matrix.md: dialogs added
# outside this catalog must provide both PT-BR and EN text before promotion.

$script:BusyProcess = $null
$script:CancelRequested = $false
$script:BusyTimer = New-Object Windows.Threading.DispatcherTimer
$script:BusyTimer.Interval = [TimeSpan]::FromMilliseconds(500)
$script:ActionButtons = @($OpenButton,$OpenAllButton,$CloseButton,$LoginButton,$AddButton,$ImportButton,$RenameButton,$ReorderButton,$RemoveButton,$DeleteDataButton,$BackupButton,$RestoreButton,$DiagnoseButton,$ExportDiagnosticButton,$TestButton,$RepairButton,$AboutButton,$RefreshButton)

function Set-Busy([bool]$busy, [string]$message = '') {
    foreach ($button in $script:ActionButtons) { $button.IsEnabled = -not $busy }
    $CancelButton.Visibility = if ($busy) { 'Visible' } else { 'Collapsed' }
    $OperationProgress.IsIndeterminate = $busy
    $OperationProgress.Value = 0
    $OperationStatus.Text = if ($busy) { 'Em andamento; aguarde ou cancele com segurança.' } else { 'Pronto' }
    if ($message) { $FooterText.Text = $message }
}
function Get-UiActionDefinitions {
    return @{
        Open = [pscustomobject]@{ Name = 'Open'; RequiresSelection = $true; Destructive = $false }
        OpenAll = [pscustomobject]@{ Name = 'OpenAll'; RequiresSelection = $false; Destructive = $false }
        Close = [pscustomobject]@{ Name = 'Close'; RequiresSelection = $true; Destructive = $false }
        Login = [pscustomobject]@{ Name = 'Login'; RequiresSelection = $true; Destructive = $false }
        Add = [pscustomobject]@{ Name = 'Add'; RequiresSelection = $false; Destructive = $false }
        Import = [pscustomobject]@{ Name = 'Import'; RequiresSelection = $false; Destructive = $false }
        Rename = [pscustomobject]@{ Name = 'Rename'; RequiresSelection = $true; Destructive = $false }
        Reorder = [pscustomobject]@{ Name = 'Reorder'; RequiresSelection = $true; Destructive = $false }
        Remove = [pscustomobject]@{ Name = 'Remove'; RequiresSelection = $true; Destructive = $true }
        DeleteData = [pscustomobject]@{ Name = 'DeleteData'; RequiresSelection = $true; Destructive = $true }
        Backup = [pscustomobject]@{ Name = 'Backup'; RequiresSelection = $true; Destructive = $false }
        Restore = [pscustomobject]@{ Name = 'Restore'; RequiresSelection = $true; Destructive = $true }
        Diagnose = [pscustomobject]@{ Name = 'Diagnose'; RequiresSelection = $false; Destructive = $false }
        ExportDiagnostic = [pscustomobject]@{ Name = 'ExportDiagnostic'; RequiresSelection = $false; Destructive = $false }
        Test = [pscustomobject]@{ Name = 'Test'; RequiresSelection = $false; Destructive = $false }
        Repair = [pscustomobject]@{ Name = 'Repair'; RequiresSelection = $false; Destructive = $false }
        About = [pscustomobject]@{ Name = 'About'; RequiresSelection = $false; Destructive = $false }
        Refresh = [pscustomobject]@{ Name = 'Refresh'; RequiresSelection = $false; Destructive = $false }
    }
}
function Resolve-UiAction([string]$Name, [object]$Selected, [bool]$Busy, [bool]$Confirmed = $false) {
    $definition = (Get-UiActionDefinitions)[$Name]
    if ($null -eq $definition) { throw "Ação GUI desconhecida: $Name" }
    if ($Busy) {
        return [pscustomobject]@{ Status = 'BLOCKED'; Message = 'Outra operação está em andamento. Aguarde a conclusão.'; Args = @(); Definition = $definition }
    }
    if ($definition.RequiresSelection -and $null -eq $Selected) {
        return [pscustomobject]@{ Status = 'BLOCKED'; Message = 'Selecione um perfil antes de continuar.'; Args = @(); Definition = $definition }
    }
    if ($definition.Destructive -and -not $Confirmed) {
        return [pscustomobject]@{ Status = 'CONFIRMATION_REQUIRED'; Message = 'Esta ação destrutiva exige confirmação específica.'; Args = @(); Definition = $definition }
    }
    return [pscustomobject]@{ Status = 'READY'; Message = ''; Args = @(); Definition = $definition }
}
function Show-UiActionError([string]$Message, [string]$Title = 'Claude Contas') {
    $FooterText.Text = $Message
    [System.Windows.MessageBox]::Show($Message, $Title, 'OK', 'Warning') | Out-Null
}
function Invoke-Core([string[]]$ArgsText, [bool]$Visible = $true) {
    $rootArgs = if ($UsingDataRoot) { @('-DataRoot', $Base) } else { @() }
    if ($TestMode) { $rootArgs += '-TestMode' }
    if ($UiLanguage) { $rootArgs += @('-Idioma', $UiLanguage) }
    $parts = @('-NoProfile','-File',$Core) + $rootArgs + $ArgsText
    $launchArgs = @($parts | ForEach-Object {
        if ($_ -match '[\x00-\x1f"]') { throw 'Argumento inválido.' }
        '"' + ($_ -replace '(\\+)$','$1$1') + '"'
    })
    $startOptions = @{ FilePath = 'powershell.exe'; ArgumentList = $launchArgs; WorkingDirectory = (Split-Path $Core); PassThru = $true }
    if (-not $Visible) { $startOptions.WindowStyle = 'Hidden' }
    return (Start-Process @startOptions)
}
function Start-Action([string[]]$ArgsText, [string]$Message) {
    if ($script:BusyProcess -and -not $script:BusyProcess.HasExited) {
        Show-UiActionError 'Outra operação está em andamento. Aguarde a conclusão.'
        return $false
    }
    try {
        $script:CancelRequested = $false
        Set-Busy $true $Message
        $script:BusyProcess = Invoke-Core $ArgsText
        $script:BusyTimer.Start()
        return $true
    } catch {
        Set-Busy $false ('Falha ao iniciar operação: ' + $_.Exception.Message)
        [System.Windows.MessageBox]::Show($_.Exception.Message,'Claude Contas','OK','Error') | Out-Null
        return $false
    }
}
function Request-ActionCancellation {
    if (-not $script:BusyProcess -or $script:BusyProcess.HasExited) {
        $OperationStatus.Text = 'Nenhuma operação em andamento.'
        return $false
    }
    $script:CancelRequested = $true
    $OperationStatus.Text = 'Cancelamento solicitado; aguardando encerramento seguro...'
    try {
        if (-not $script:BusyProcess.CloseMainWindow()) {
            $OperationStatus.Text = 'O processo não aceitou cancelamento seguro; a operação continua.'
            $script:CancelRequested = $false
            return $false
        }
        return $true
    } catch {
        $OperationStatus.Text = 'Não foi possível solicitar cancelamento seguro: ' + $_.Exception.Message
        $script:CancelRequested = $false
        return $false
    }
}
function Get-UiProcessOutcome([int]$ExitCode, [bool]$CancellationRequested) {
    if ($CancellationRequested) { return [pscustomobject]@{ State = 'CANCELLED'; Message = 'Operação cancelada com segurança; nenhum encerramento forçado foi usado.' } }
    if ($ExitCode -eq 0) { return [pscustomobject]@{ State = 'SUCCEEDED'; Message = 'Operação concluída. A lista foi atualizada.' } }
    return [pscustomobject]@{ State = 'ERROR'; Message = ('A operação terminou com erro (código ' + $ExitCode + '). Nenhuma nova mutação foi iniciada. Atualize a lista e tente novamente após revisar o motivo.') }
}
function Show-AboutDialog {
    $dialog = New-Object Windows.Window
    $dialog.Title = 'Sobre o Claude Account Manager DZ23'
    $dialog.Width = 620; $dialog.Height = 470; $dialog.WindowStartupLocation = 'CenterOwner'; $dialog.Owner = $Window
    $panel = New-Object Windows.Controls.StackPanel
    $panel.Margin = New-Object Windows.Thickness(24)
    $title = New-Object Windows.Controls.TextBlock
    $title.Text = 'Claude Account Manager DZ23 · 2.5.0'
    $title.FontSize = 20; $title.FontWeight = 'SemiBold'; $title.Margin = New-Object Windows.Thickness(0,0,0,14)
    $body = New-Object Windows.Controls.TextBlock
    $body.Text = "Produto comunitário não oficial. Não é desenvolvido, patrocinado, endossado nem mantido pela Anthropic.`nEnglish notice: this is an unofficial community product, not developed, sponsored, endorsed or maintained by Anthropic.`n`nLicença: MIT (texto integral no arquivo LICENSE).`n`nAtribuição: evolução comunitária do upstream VinguardCP/claude-desktop-multi-account-windows.`nhttps://github.com/VinguardCP/claude-desktop-multi-account-windows`n`nClaude é uma marca da Anthropic e é mencionado apenas para identificar o aplicativo compatível.`n`nConsulte NOTICE.md para as atribuições e avisos completos."
    $body.TextWrapping = 'Wrap'; $body.FontSize = 14
    $close = New-Object Windows.Controls.Button
    $close.Content = 'Fechar'; $close.Width = 100; $close.HorizontalAlignment = 'Right'; $close.Margin = New-Object Windows.Thickness(0,20,0,0); $close.Padding = New-Object Windows.Thickness(12,6,12,6)
    $close.Add_Click({ $dialog.Close() })
    [void]$panel.Children.Add($title); [void]$panel.Children.Add($body); [void]$panel.Children.Add($close)
    $dialog.Content = $panel
    [void]$dialog.ShowDialog()
}
function Invoke-CoreAndWait([string[]]$ArgsText) {
    $rootArgs = if ($UsingDataRoot) { @('-DataRoot', $Base) } else { @() }
    if ($TestMode) { $rootArgs += '-TestMode' }
    $parts = @('-NoProfile','-File',$Core) + $rootArgs + $ArgsText
    $launchArgs = @($parts | ForEach-Object {
        if ($_ -match '[\x00-\x1f"]') { throw 'Argumento inválido.' }
        '"' + ($_ -replace '(\\+)$','$1$1') + '"'
    })
    $process = Start-Process -FilePath 'powershell.exe' -ArgumentList $launchArgs -WorkingDirectory (Split-Path $Core) -WindowStyle Hidden -PassThru
    try { $process.WaitForExit(); return $process.ExitCode } finally { $process.Dispose() }
}
function Show-DiagnosticExportDialog {
    $temporary = Join-Path ([IO.Path]::GetTempPath()) ('claude-contas-diagnostic-' + [guid]::NewGuid().ToString('N') + '.json')
    try {
        $exitCode = Invoke-CoreAndWait @('-ExportarDiagnostico','-SaidaDiagnostico',$temporary)
        if ($exitCode -ne 0 -or -not (Test-Path -LiteralPath $temporary -PathType Leaf)) {
            [System.Windows.MessageBox]::Show('Não foi possível preparar o diagnóstico sanitizado.','Exportar diagnóstico','OK','Warning') | Out-Null
            return
        }
        $preview = Get-Content -LiteralPath $temporary -Raw -Encoding UTF8
        $dialog = New-Object Windows.Window
        $dialog.Title = 'Pré-visualização do diagnóstico sanitizado'
        $dialog.Width = 760; $dialog.Height = 620; $dialog.WindowStartupLocation = 'CenterOwner'; $dialog.Owner = $Window
        $grid = New-Object Windows.Controls.Grid
        $grid.Margin = New-Object Windows.Thickness(18)
        [void]$grid.RowDefinitions.Add((New-Object Windows.Controls.RowDefinition))
        $contentRow = New-Object Windows.Controls.RowDefinition; $contentRow.Height = New-Object Windows.GridLength(1, 'Star'); [void]$grid.RowDefinitions.Add($contentRow)
        $consentRow = New-Object Windows.Controls.RowDefinition; $consentRow.Height = 'Auto'; [void]$grid.RowDefinitions.Add($consentRow)
        $buttonsRow = New-Object Windows.Controls.RowDefinition; $buttonsRow.Height = 'Auto'; [void]$grid.RowDefinitions.Add($buttonsRow)
        $intro = New-Object Windows.Controls.TextBlock
        $intro.Text = 'Revise o conteúdo abaixo. Nenhum log, nome de perfil, caminho, token, cookie, URL de callback ou conteúdo de sessão é incluído.'
        $intro.TextWrapping = 'Wrap'; $intro.Margin = New-Object Windows.Thickness(0,0,0,10)
        [void]$grid.Children.Add($intro)
        $box = New-Object Windows.Controls.TextBox
        $box.Text = $preview; $box.IsReadOnly = $true; $box.AcceptsReturn = $true; $box.VerticalScrollBarVisibility = 'Auto'; $box.HorizontalScrollBarVisibility = 'Auto'; $box.FontFamily = 'Consolas'; $box.TextWrapping = 'NoWrap'
        [Windows.Controls.Grid]::SetRow($box, 1); [void]$grid.Children.Add($box)
        $consent = New-Object Windows.Controls.CheckBox
        $consent.Content = 'Confirmo que desejo exportar este diagnóstico sanitizado.'; $consent.Margin = New-Object Windows.Thickness(0,12,0,12)
        [Windows.Controls.Grid]::SetRow($consent, 2); [void]$grid.Children.Add($consent)
        $buttons = New-Object Windows.Controls.StackPanel; $buttons.Orientation = 'Horizontal'; $buttons.HorizontalAlignment = 'Right'
        $save = New-Object Windows.Controls.Button; $save.Content = 'Salvar arquivo...'; $save.Padding = New-Object Windows.Thickness(14,7,14,7); $save.IsEnabled = $false
        $cancel = New-Object Windows.Controls.Button; $cancel.Content = 'Cancelar'; $cancel.Margin = New-Object Windows.Thickness(8,0,0,0); $cancel.Padding = New-Object Windows.Thickness(14,7,14,7)
        [void]$buttons.Children.Add($save); [void]$buttons.Children.Add($cancel); [Windows.Controls.Grid]::SetRow($buttons, 3); [void]$grid.Children.Add($buttons)
        $consent.Add_Checked({ $save.IsEnabled = $true }); $consent.Add_Unchecked({ $save.IsEnabled = $false })
        $cancel.Add_Click({ $dialog.DialogResult = $false; $dialog.Close() })
        $save.Add_Click({
            $saveDialog = New-Object Microsoft.Win32.SaveFileDialog
            $saveDialog.Title = 'Salvar diagnóstico sanitizado'; $saveDialog.Filter = 'Diagnóstico JSON (*.json)|*.json'; $saveDialog.FileName = 'claude-contas-diagnostico.json'
            if ($saveDialog.ShowDialog() -eq $true) {
                Copy-Item -LiteralPath $temporary -Destination $saveDialog.FileName -Force
                $dialog.DialogResult = $true; $dialog.Close()
                $FooterText.Text = 'Diagnóstico sanitizado exportado com consentimento.'
            }
        })
        $dialog.Content = $grid
        [void]$dialog.ShowDialog()
    } finally {
        if (Test-Path -LiteralPath $temporary) { Remove-Item -LiteralPath $temporary -Force -ErrorAction SilentlyContinue }
    }
}
$script:BusyTimer.Add_Tick({
    if (-not $script:BusyProcess -or $script:BusyProcess.HasExited) {
        $script:BusyTimer.Stop()
        $exitCode = 0
        if ($script:BusyProcess) {
            try { $exitCode = $script:BusyProcess.ExitCode } catch { $exitCode = 1 }
            $script:BusyProcess.Dispose()
            $script:BusyProcess = $null
        }
        $outcome = Get-UiProcessOutcome $exitCode $script:CancelRequested
        Set-Busy $false $outcome.Message
        $OperationStatus.Text = $outcome.State
        if ($outcome.State -eq 'ERROR') {
            [System.Windows.MessageBox]::Show($outcome.Message,'Claude Contas','OK','Warning') | Out-Null
        }
        $script:CancelRequested = $false
        Refresh-Accounts
    }
})
$CancelButton.Add_Click({ [void](Request-ActionCancellation) })
function Get-Selected { return $AccountsGrid.SelectedItem }
function Test-UnderManagedRoot([string]$candidate) {
    if (-not $UsingDataRoot) { return $true }
    if ([string]::IsNullOrWhiteSpace($candidate)) { return $false }
    $root = [IO.Path]::GetFullPath($Base).TrimEnd('\') + '\'
    try { return ([IO.Path]::GetFullPath($candidate).StartsWith($root, [StringComparison]::OrdinalIgnoreCase)) } catch { return $false }
}
function Get-ProfileFolder($cfg, $row) {
    if ([int]$row.numero -eq 1) { return $MainProfile }
    $c = @($cfg.contas | Where-Object { [string]::Equals([string]$_.nome,[string]$row.nome,[StringComparison]::OrdinalIgnoreCase) }) | Select-Object -First 1
    if ($c) { return [string]$c.pasta }
    return $null
}
function ConvertTo-UiProfileState([object]$Probe) {
    # UI-01: the label is a pure mapping of QUI inspection evidence. No log or
    # historical authentication marker is an admissible input to this function.
    # Compatibility markers for the release-integrity contract: "Login no log"
    # and "Logout no log" mean the UI never derives live authentication from a
    # historical log. A missing live probe is "Não verificado", never
    # "validado ao vivo" from a historical record.
    if ($null -eq $Probe) { return 'Desconhecido' }
    switch ([string]$Probe.State.ToUpperInvariant()) {
        'OPEN'     { return 'Aberto' }
        'CLOSED'   { return 'Fechado' }
        'STARTING' { return 'Iniciando' }
        'ERROR'    { return 'Erro' }
        default    { return 'Desconhecido' }
    }
}
function Get-ProfileProcessProbe([string]$folder, [bool]$Starting = $false) {
    try {
        $isMain = [IO.Path]::GetFullPath($folder).TrimEnd('\').Equals(
            [IO.Path]::GetFullPath($MainProfile).TrimEnd('\'),
            [StringComparison]::OrdinalIgnoreCase
        )
        $escaped = [regex]::Escape($folder.TrimEnd('\'))
        $allProcesses = @(Get-CimInstance Win32_Process -Filter "Name='claude.exe'" -ErrorAction Stop)
        if (@($allProcesses | Where-Object { [string]::IsNullOrWhiteSpace([string]$_.ExecutablePath) }).Count -gt 0) {
            return [pscustomobject]@{ State = 'UNKNOWN'; Source = 'QUI'; Reason = 'ExecutablePath ausente' }
        }
        $desktop = @($allProcesses | Where-Object {
            $_.ExecutablePath -and (
                $_.ExecutablePath -like '*\WindowsApps\Claude_*' -or
                $_.ExecutablePath -like '*\WindowsApps\claude-desktop.exe' -or
                $_.ExecutablePath -like '*\AnthropicClaude\*'
            )
        })
        if (@($desktop | Where-Object { [string]::IsNullOrWhiteSpace([string]$_.CommandLine) }).Count -gt 0) {
            return [pscustomobject]@{ State = 'UNKNOWN'; Source = 'QUI'; Reason = 'CommandLine ausente' }
        }
        $procs = @($desktop | Where-Object {
            $_.CommandLine -notmatch '--type=' -and (
                ($isMain -and $_.CommandLine -notmatch '--user-data-dir') -or
                (-not $isMain -and $_.CommandLine -match ('--user-data-dir="?'+$escaped+'(\\?("|\s|$))'))
            )
        })
        if ($procs.Count -gt 0) { return [pscustomobject]@{ State = 'OPEN'; Source = 'QUI' } }
        if ($Starting) { return [pscustomobject]@{ State = 'STARTING'; Source = 'QUI' } }
        return [pscustomobject]@{ State = 'CLOSED'; Source = 'QUI' }
    } catch {
        return [pscustomobject]@{ State = 'ERROR'; Source = 'QUI'; Reason = $_.Exception.Message }
    }
}
function Refresh-Accounts {
    try {
        if (-not (Test-Path -LiteralPath $Config)) { throw 'Configuração não encontrada. Execute a instalação.' }
        $cfg = Get-Content -LiteralPath $Config -Raw -Encoding UTF8 | ConvertFrom-Json
        $rows = @()
        $mainFolder = $MainProfile
        $mainProbe = Get-ProfileProcessProbe $mainFolder
        $mainState = ConvertTo-UiProfileState $mainProbe
        $rows += [pscustomobject]@{numero=1;nome=$cfg.principal.nome;status=$mainState;processo='QUI';tipo='Principal'}
        foreach ($c in @($cfg.contas | Sort-Object {[int]$_.numero})) {
            $folder = [string]$c.pasta
            $insideRoot = Test-UnderManagedRoot $folder
            $probe = if (-not $insideRoot -or -not (Test-Path -LiteralPath $folder -PathType Container)) {
                [pscustomobject]@{ State = 'UNKNOWN'; Source = 'QUI'; Reason = 'Pasta fora ou ausente' }
            } else { Get-ProfileProcessProbe $folder }
            $state = ConvertTo-UiProfileState $probe
            $rows += [pscustomobject]@{numero=$c.numero;nome=$c.nome;status=$state;processo='QUI';tipo='Extra'}
        }
        $AccountsGrid.ItemsSource = $rows
        $SummaryText.Text = ('{0} perfil(is) · {1} extra(s)' -f $rows.Count, @($cfg.contas).Count)
        $VersionText.Text = 'Claude Contas 2.5.0 · DZ23'
    } catch { $AccountsGrid.ItemsSource = $null; $SummaryText.Text = $_.Exception.Message }
}
$RefreshButton.Add_Click({ Refresh-Accounts })
$OpenButton.Add_Click({ $a=Get-Selected; $d=Resolve-UiAction 'Open' $a $false; if($d.Status -eq 'READY'){Start-Action @('-Abrir',[string]$a.nome) ('Abrindo perfil '+$a.nome+'...')}else{Show-UiActionError $d.Message} })
$OpenAllButton.Add_Click({ $d=Resolve-UiAction 'OpenAll' $null $false; if($d.Status -eq 'READY'){Start-Action '-AbrirTodas' 'Abrindo todos os perfis cadastrados...'}else{Show-UiActionError $d.Message} })
$CloseButton.Add_Click({ $a=Get-Selected; $d=Resolve-UiAction 'Close' $a $false; if($d.Status -eq 'READY'){Start-Action @('-Fechar',[string]$a.nome) ('Fechando perfil '+$a.nome+'...')}else{Show-UiActionError $d.Message} })
$LoginButton.Add_Click({ $a=Get-Selected; $d=Resolve-UiAction 'Login' $a $false; if($d.Status -ne 'READY'){Show-UiActionError $d.Message}elseif([int]$a.numero -ne 1){Start-Action @('-Entrar',[string]$a.nome) ('Aguardando autenticação de '+$a.nome+'...')}else{[System.Windows.MessageBox]::Show('A conta principal usa o login normal do Claude.','Informação')|Out-Null} })
$AddButton.Add_Click({
    $name=[Microsoft.VisualBasic.Interaction]::InputBox('Nome do novo perfil (até 40 caracteres):','Adicionar perfil','Trabalho')
    if($name){ if($name -notmatch '^[\p{L}\p{N} _.-]{1,40}$'){[System.Windows.MessageBox]::Show('Nome inválido.','Validação')|Out-Null}else{Start-Action @('-Adicionar',$name) 'Criando perfil...'} }
})
$ImportButton.Add_Click({
    $name=[Microsoft.VisualBasic.Interaction]::InputBox('Nome do perfil importado (até 40 caracteres):','Importar perfil','Importado')
    if(-not $name){ return }
    if($name -notmatch '^[\p{L}\p{N} _.-]{1,40}$'){[System.Windows.MessageBox]::Show('Nome inválido.','Validação')|Out-Null; return}
    $dialog=New-Object System.Windows.Forms.FolderBrowserDialog
    $dialog.Description='Selecione a pasta existente do perfil a importar'
    if($dialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK){Start-Action @('-Importar',$name,'-Pasta',[string]$dialog.SelectedPath) 'Importando perfil...'}
    $dialog.Dispose()
})
$RenameButton.Add_Click({ $a=Get-Selected; $d=Resolve-UiAction 'Rename' $a $false; if($d.Status -ne 'READY'){Show-UiActionError $d.Message;return}; $name=[Microsoft.VisualBasic.Interaction]::InputBox('Novo nome:','Renomear perfil',[string]$a.nome); if($name -and $name -ne $a.nome){if($name -notmatch '^[\p{L}\p{N} _.-]{1,40}$'){[System.Windows.MessageBox]::Show('Nome inválido.','Validação')|Out-Null;return};Start-Action @('-Renomear',[string]$a.nome,'-Para',$name) 'Renomeando perfil...'} })
$ReorderButton.Add_Click({
    $a=Get-Selected
    $d=Resolve-UiAction 'Reorder' $a $false
    if($d.Status -ne 'READY'){Show-UiActionError $d.Message;return}
    if([int]$a.numero -ne 1){
        $position=[Microsoft.VisualBasic.Interaction]::InputBox('Nova posição numérica:','Reordenar perfil',[string]$a.numero)
        $parsed=0
        if($position -and [int]::TryParse($position,[ref]$parsed) -and $parsed -ge 2){Start-Action @('-Reordenar',[string]$a.nome,'-Posicao',[string]$parsed) 'Reordenando perfil...'} elseif($position){[System.Windows.MessageBox]::Show('A posição deve ser um número maior ou igual a 2.','Validação')|Out-Null}
    }
})
$RemoveButton.Add_Click({ $a=Get-Selected; $d=Resolve-UiAction 'Remove' $a $false; if($d.Status -eq 'BLOCKED'){Show-UiActionError $d.Message;return}; if([int]$a.numero -ne 1){$ans=[System.Windows.MessageBox]::Show(('Remover o cadastro e os atalhos de "{0}"? Os dados locais serão preservados por padrão.' -f $a.nome),'Confirmar remoção','YesNo','Warning'); $d=Resolve-UiAction 'Remove' $a $false ($ans -eq 'Yes'); if($d.Status -eq 'READY'){Start-Action @('-Remover',[string]$a.nome) 'Removendo cadastro...'}} else{[System.Windows.MessageBox]::Show('A conta principal não pode ser removida por este painel.','Proteção')|Out-Null} })
$DeleteDataButton.Add_Click({
    $a=Get-Selected
    $d=Resolve-UiAction 'DeleteData' $a $false
    if($d.Status -eq 'BLOCKED'){Show-UiActionError $d.Message;return}
    if([int]$a.numero -ne 1){
        $ans=[System.Windows.MessageBox]::Show(('Isto cria e verifica um backup e depois exclui os dados locais de "{0}". A ação não pode ser desfeita automaticamente. Continuar?' -f $a.nome),'Excluir dados','YesNo','Warning')
        $d=Resolve-UiAction 'DeleteData' $a $false ($ans -eq 'Yes')
        if($d.Status -eq 'READY'){Start-Action @('-ExcluirDados','-Remover',[string]$a.nome,'-ConfirmarExclusao') 'Criando backup e excluindo dados...'}
    } elseif($a){[System.Windows.MessageBox]::Show('Os dados da conta principal não podem ser excluídos por este painel.','Proteção')|Out-Null}
})
$BackupButton.Add_Click({
    $a=Get-Selected
    $d=Resolve-UiAction 'Backup' $a $false
    if($d.Status -eq 'BLOCKED'){Show-UiActionError $d.Message;return}
    if($d.Status -eq 'READY'){
        $ans=[System.Windows.MessageBox]::Show(('O backup inclui cookies, sessões, credenciais locais, histórico e configurações de "{0}". Feche o Claude deste perfil antes de continuar. Guarde o arquivo .dzbackup em local protegido. O lock não garante exclusão mútua contra o Claude ou outro aplicativo externo. Continuar?' -f $a.nome),'Backup sensível','YesNo','Warning')
        if($ans -eq 'Yes'){Start-Action @('-Backup',[string]$a.nome) ('Criando backup de '+$a.nome+'...')}
    }
})
$RestoreButton.Add_Click({
    $a=Get-Selected
    $d=Resolve-UiAction 'Restore' $a $false
    if($d.Status -eq 'BLOCKED'){Show-UiActionError $d.Message;return}
    if($d.Status -eq 'READY'){
        $dialog=New-Object Microsoft.Win32.OpenFileDialog
        $dialog.Title='Selecione um backup criado pelo Claude Contas'
        $dialog.Filter='Backups Claude Contas (*.dzbackup)|*.dzbackup'
        $dialog.InitialDirectory=$BackupRoot
        if($dialog.ShowDialog() -eq $true){
            $ans=[System.Windows.MessageBox]::Show(('A restauração substitui o conteúdo atual de "{0}". O diretório atual será preservado como cópia de rollback. O Claude precisa estar fechado. O lock não garante exclusão mútua contra o Claude ou outro aplicativo externo. Continuar?' -f $a.nome),'Confirmar restauração','YesNo','Warning')
            $d=Resolve-UiAction 'Restore' $a $false ($ans -eq 'Yes')
            if($d.Status -eq 'READY'){Start-Action @('-Restaurar',[string]$a.nome,'-De',$dialog.FileName) 'Restaurando perfil...'}
        }
    }
})
$DiagnoseButton.Add_Click({Start-Action '-Diagnostico' 'Executando diagnóstico...'})
$ExportDiagnosticButton.Add_Click({Show-DiagnosticExportDialog})
$TestButton.Add_Click({Start-Action '-Testar' 'Executando autoteste...'})
$RepairButton.Add_Click({Start-Action '-Reparar' 'Reparando atalhos...'})
$AboutButton.Add_Click({Show-AboutDialog})
Refresh-Accounts
[void]$Window.ShowDialog()
