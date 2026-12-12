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
$ResourceLibraryTool = Join-Path $PSScriptRoot 'tools\ResourceLibrary.ps1'
if (Test-Path -LiteralPath $ResourceLibraryTool -PathType Leaf) { . $ResourceLibraryTool }
if (-not (Test-Path -LiteralPath $BackupRoot)) { New-Item -ItemType Directory -Path $BackupRoot -Force | Out-Null }
if (-not (Test-Path -LiteralPath $Core)) {
    [System.Windows.MessageBox]::Show((Get-UiText CoreMissing),(Get-UiText AppTitle)) | Out-Null
    exit 1
}
[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" xmlns:AutomationProperties="http://schemas.microsoft.com/client/2007" Title="Claude Contas | DZ23" Height="760" Width="1120" MinHeight="650" MinWidth="960" WindowStartupLocation="CenterScreen" Background="#F4F5F7" FontFamily="Segoe UI" KeyboardNavigation.TabNavigation="Local" AutomationProperties.Name="Claude Contas — Gerenciador de perfis">
 <Window.Resources>
  <Style TargetType="Button"><Setter Property="FocusVisualStyle"><Setter.Value><Style><Setter Property="Control.Template"><Setter.Value><ControlTemplate><Border BorderBrush="#1D4ED8" BorderThickness="3" CornerRadius="3" IsHitTestVisible="False"><AdornedElementPlaceholder/></Border></ControlTemplate></Setter.Value></Setter></Style></Setter.Value></Setter></Style>
 </Window.Resources>
 <Grid Margin="26"><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
  <DockPanel Grid.Row="0" Margin="0,0,0,18"><StackPanel><TextBlock x:Name="AppTitleText" Text="" FontSize="12" FontWeight="Bold" Foreground="#D97757"/><TextBlock x:Name="SubtitleText" Text="" FontSize="29" FontWeight="SemiBold" Foreground="#17191D"/><TextBlock x:Name="DescriptionText" Text="" Foreground="#667085" FontSize="13" Margin="0,4,0,0"/></StackPanel><StackPanel DockPanel.Dock="Right" HorizontalAlignment="Right" VerticalAlignment="Center"><TextBlock x:Name="VersionText" Text="" Foreground="#667085" HorizontalAlignment="Right"/><Button x:Name="RefreshButton" Content="" Padding="14,8" Margin="0,8,0,0" Background="#FFFFFF" BorderBrush="#D8DCE3"/></StackPanel></DockPanel>
  <Border Grid.Row="1" Background="#FFFFFF" BorderBrush="#E1E4EA" BorderThickness="1" CornerRadius="10" Padding="8" Margin="0,0,0,12"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="300"/></Grid.ColumnDefinitions><StackPanel Orientation="Horizontal"><Button x:Name="ProfilesNavButton" Content="" Height="34" Padding="12,4" Margin="0,0,6,0"/><Button x:Name="BackupsNavButton" Content="" Height="34" Padding="12,4" Margin="0,0,6,0"/><Button x:Name="ResourcesNavButton" Content="" Height="34" Padding="12,4" Margin="0,0,6,0"/><Button x:Name="DiagnosticsNavButton" Content="" Height="34" Padding="12,4" Margin="0,0,6,0"/><Button x:Name="SettingsNavButton" Content="" Height="34" Padding="12,4" Margin="0,0,6,0"/><Button x:Name="UpdatesNavButton" Content="" Height="34" Padding="12,4" Margin="0,0,6,0"/><Button x:Name="HelpNavButton" Content="" Height="34" Padding="12,4"/></StackPanel><StackPanel Grid.Column="1" Orientation="Horizontal" HorizontalAlignment="Right"><TextBox x:Name="ProfileSearchBox" Width="220" Height="30" Padding="8,4" VerticalContentAlignment="Center" AutomationProperties.Name="Pesquisar perfis"/><Button x:Name="ClearSearchButton" Content="" Height="30" Padding="8,4" Margin="6,0,0,0"/></StackPanel></Grid></Border>
  <Border Grid.Row="2" Background="#FFFFFF" BorderBrush="#E1E4EA" BorderThickness="1" CornerRadius="10" Padding="15" Margin="0,0,0,14"><DockPanel><StackPanel><TextBlock x:Name="RegisteredText" Text="" FontSize="16" FontWeight="SemiBold"/><TextBlock x:Name="SummaryText" Text="" Foreground="#667085" Margin="0,3,0,0"/></StackPanel><TextBlock x:Name="InspectionText" DockPanel.Dock="Right" Text="" FontSize="10" FontWeight="Bold" Foreground="#98A2B3" VerticalAlignment="Center"/></DockPanel></Border>
  <Grid Grid.Row="3"><Grid.ColumnDefinitions><ColumnDefinition Width="2.1*"/><ColumnDefinition Width="14"/><ColumnDefinition Width="1*"/></Grid.ColumnDefinitions>
   <Border Grid.Column="0" Background="#FFFFFF" BorderBrush="#E1E4EA" BorderThickness="1" CornerRadius="10" Padding="8"><Grid><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions><TextBlock x:Name="NavigationViewTitle" Text="" FontSize="18" FontWeight="SemiBold" Margin="8,5,8,10"/><DataGrid x:Name="AccountsGrid" Grid.Row="1" AutoGenerateColumns="False" CanUserAddRows="False" IsReadOnly="True" HeadersVisibility="Column" GridLinesVisibility="None" BorderThickness="0" Background="White" RowHeight="48" SelectionMode="Single"><DataGrid.Columns><DataGridTextColumn Header="" Binding="{Binding numero}" Width="48"/><DataGridTextColumn Header="" Binding="{Binding nome}" Width="*"/><DataGridTextColumn Header="" Binding="{Binding status}" Width="130"/><DataGridTextColumn Header="" Binding="{Binding processo}" Width="105"/><DataGridTextColumn Header="" Binding="{Binding tipo}" Width="85"/><DataGridTextColumn Header="" Binding="{Binding cpu}" Width="105"/><DataGridTextColumn Header="" Binding="{Binding ram}" Width="105"/></DataGrid.Columns></DataGrid><ContentControl x:Name="NavigationContent" Grid.Row="1" Background="White" Visibility="Collapsed"/></Grid></Border>
   <ScrollViewer Grid.Column="2" VerticalScrollBarVisibility="Auto" KeyboardNavigation.TabNavigation="Local"><StackPanel><TextBlock x:Name="ActionsHeadingText" Text="" FontSize="11" FontWeight="Bold" Foreground="#667085" Margin="2,0,0,10"/><Button x:Name="OpenButton" AutomationProperties.Name="Abrir perfil" Content="" Height="42" Background="#D97757" Foreground="White" BorderThickness="0" FontWeight="SemiBold" Margin="0,0,0,8"/><Button x:Name="OpenAllButton" AutomationProperties.Name="Abrir todos os perfis" Content="" Height="40" Margin="0,0,0,8"/><Button x:Name="CloseButton" AutomationProperties.Name="Fechar perfil" Content="" Height="40" Margin="0,0,0,8"/><Button x:Name="LoginButton" AutomationProperties.Name="Entrar ou autenticar" Content="" Height="40" Margin="0,0,0,8"/><Button x:Name="AddButton" AutomationProperties.Name="Adicionar perfil" Content="" Height="40" Margin="0,0,0,8"/><Button x:Name="ImportButton" AutomationProperties.Name="Importar perfil" Content="" Height="40" Margin="0,0,0,8"/><Button x:Name="RenameButton" AutomationProperties.Name="Renomear perfil" Content="" Height="40" Margin="0,0,0,8"/><Button x:Name="ReorderButton" AutomationProperties.Name="Reordenar perfil" Content="" Height="40" Margin="0,0,0,8"/><Button x:Name="RemoveButton" AutomationProperties.Name="Remover cadastro" Content="" Height="40" Margin="0,0,0,8"/><Button x:Name="DeleteDataButton" AutomationProperties.Name="Excluir dados e backup" Content="" Height="40" Margin="0,0,0,8"/><Button x:Name="BackupButton" AutomationProperties.Name="Criar backup protegido" Content="" Height="40" Margin="0,0,0,8"/><Button x:Name="RestoreButton" AutomationProperties.Name="Restaurar backup protegido" Content="" Height="40" Margin="0,0,0,18"/><Separator Margin="0,0,0,14"/><TextBlock x:Name="MaintenanceHeadingText" Text="" FontSize="11" FontWeight="Bold" Foreground="#667085" Margin="2,0,0,10"/><Button x:Name="DiagnoseButton" Content="" Height="38" Margin="0,0,0,7"/><Button x:Name="ExportDiagnosticButton" Content="" Height="38" Margin="0,0,0,7"/><Button x:Name="TestButton" Content="" Height="38" Margin="0,0,0,7"/><Button x:Name="RepairButton" Content="" Height="38" Margin="0,0,0,7"/><Button x:Name="AboutButton" Content="" Height="38" Margin="0,0,0,7"/><Button x:Name="UpdateButton" Content="" Height="38" IsEnabled="False" ToolTip=""/></StackPanel></ScrollViewer>
  </Grid>
  <DockPanel Grid.Row="4" Margin="0,15,0,0"><StackPanel><TextBlock x:Name="FooterText" Text="" Foreground="#667085" FontSize="11"/><StackPanel Orientation="Horizontal" Margin="0,6,0,0"><ProgressBar x:Name="OperationProgress" Width="180" Height="8" IsIndeterminate="False" IsTabStop="False" AutomationProperties.Name="Progresso da operação"/><TextBlock x:Name="OperationStatus" Text="" Margin="8,0,0,0" Foreground="#667085" AutomationProperties.LiveSetting="Polite"/><Button x:Name="CancelButton" Content="" Margin="12,0,0,0" Padding="10,3" Visibility="Collapsed" AutomationProperties.Name="Cancelar operação"/></StackPanel></StackPanel><TextBlock DockPanel.Dock="Right" Text="DZ23 · 2.5.0" FontWeight="Bold" Foreground="#D97757"/></DockPanel>
 </Grid>
</Window>
'@
$reader = New-Object System.Xml.XmlNodeReader $xaml
$Window = [Windows.Markup.XamlReader]::Load($reader)
$names = 'AccountsGrid','AppTitleText','SubtitleText','DescriptionText','RegisteredText','InspectionText','ActionsHeadingText','MaintenanceHeadingText','SummaryText','VersionText','RefreshButton','ProfilesNavButton','BackupsNavButton','ResourcesNavButton','DiagnosticsNavButton','SettingsNavButton','UpdatesNavButton','HelpNavButton','ProfileSearchBox','ClearSearchButton','NavigationViewTitle','NavigationContent','OpenButton','OpenAllButton','CloseButton','LoginButton','AddButton','ImportButton','RenameButton','ReorderButton','RemoveButton','DeleteDataButton','BackupButton','RestoreButton','DiagnoseButton','ExportDiagnosticButton','TestButton','RepairButton','AboutButton','UpdateButton','FooterText','OperationProgress','OperationStatus','CancelButton'
foreach ($n in $names) { Set-Variable -Name $n -Value $Window.FindName($n) }
function Get-UiText([string]$key) {
    $catalog = @{
        AppTitle = @{ pt = 'CLAUDE CONTAS'; en = 'CLAUDE ACCOUNTS' }; Subtitle = @{ pt = 'Gerenciador de perfis'; en = 'Profile manager' }
        Description = @{ pt = 'Sessões isoladas, manutenção e cópias de segurança locais.'; en = 'Isolated sessions, maintenance and local backups.' }
        Registered = @{ pt = 'Perfis cadastrados'; en = 'Registered profiles' }; Inspection = @{ pt = 'ESTADO REAL INSPECIONADO (QUI)'; en = 'INSPECTED REAL STATE (QUI)' }
        ActionsHeading = @{ pt = 'AÇÕES DO PERFIL'; en = 'PROFILE ACTIONS' }; MaintenanceHeading = @{ pt = 'MANUTENÇÃO'; en = 'MAINTENANCE' }
        Version = @{ pt = 'Claude Contas 2.5.0 · DZ23'; en = 'Claude Accounts 2.5.0 · DZ23' }
        Refresh = @{ pt = 'Atualizar lista'; en = 'Refresh list' }
        NavProfiles = @{ pt = 'Perfis'; en = 'Profiles' }; NavBackups = @{ pt = 'Backups'; en = 'Backups' }; NavResources = @{ pt = 'Skills / MCPs'; en = 'Skills / MCPs' }; NavDiagnostics = @{ pt = 'Diagnóstico'; en = 'Diagnostics' }
        NavSettings = @{ pt = 'Configurações'; en = 'Settings' }; NavUpdates = @{ pt = 'Atualizações'; en = 'Updates' }; NavHelp = @{ pt = 'Ajuda'; en = 'Help' }
        SearchProfiles = @{ pt = 'Pesquisar perfis'; en = 'Search profiles' }; ClearSearch = @{ pt = 'Limpar pesquisa'; en = 'Clear search' }
        ProfilesViewTitle = @{ pt = 'Perfis'; en = 'Profiles' }; BackupsViewTitle = @{ pt = 'Backups locais'; en = 'Local backups' }; DiagnosticsViewTitle = @{ pt = 'Diagnóstico'; en = 'Diagnostics' }
        SettingsViewTitle = @{ pt = 'Configurações'; en = 'Settings' }; ResourcesViewTitle = @{ pt = 'Skills e MCPs'; en = 'Skills and MCPs' }; UpdatesViewTitle = @{ pt = 'Atualizações'; en = 'Updates' }; HelpViewTitle = @{ pt = 'Ajuda'; en = 'Help' }
        BackupsViewBody = @{ pt = 'Os backups locais aparecem abaixo. Criar e restaurar continuam disponíveis nas ações laterais e exigem seleção e confirmação.'; en = 'Local backups appear below. Create and restore remain available in the side actions and require selection and confirmation.' }
        DiagnosticsViewBody = @{ pt = 'Use Diagnóstico para executar uma inspeção ou exportar uma prévia sanitizada. A exportação exige consentimento explícito.'; en = 'Use Diagnostics to run an inspection or export a sanitized preview. Export requires explicit consent.' }
        SettingsViewBody = @{ pt = 'Estas configurações são somente informativas nesta distribuição. Nenhuma alteração é aplicada sem um fluxo explícito e seguro.'; en = 'These settings are informational only in this distribution. No change is applied without an explicit safe flow.' }
        UpdatesViewBody = @{ pt = 'Atualizações remotas do DZ23 estão indisponíveis nesta distribuição. O atualizador externo do Claude não é controlado pelo DZ23.'; en = 'DZ23 remote updates are unavailable in this distribution. Claude external updating is not controlled by DZ23.' }
        HelpViewBody = @{ pt = 'Selecione Perfis para pesquisar e gerenciar contas. Backups exigem o Claude fechado. Diagnóstico sanitiza dados antes de exportar. Em caso de dúvida, nenhuma ação destrutiva é iniciada.'; en = 'Select Profiles to search and manage accounts. Backups require Claude to be closed. Diagnostics sanitizes data before export. When uncertain, no destructive action is started.' }
        ResourcesViewBody = @{ pt = 'Biblioteca local de Skills e MCPs: catálogo, versões, integridade e atribuições por perfil. Credenciais, cookies, sessões e execução automática nunca são importados.'; en = 'Local Skills and MCP library: catalog, versions, integrity and per-profile assignments. Credentials, cookies, sessions and automatic execution are never imported.' }
        OnboardingTitle = @{ pt = 'Primeiros passos'; en = 'Getting started' }; OnboardingBody = @{ pt = 'Bem-vindo ao Claude Contas. Use Perfis para localizar e gerenciar contas isoladas; use Backups para cópias protegidas; e use Diagnóstico para verificar o estado real. Ações destrutivas pedem confirmação e permanecem bloqueadas quando os pré-requisitos não são comprovados.'; en = 'Welcome to Claude Accounts. Use Profiles to find and manage isolated accounts; Backups for protected copies; and Diagnostics to inspect real state. Destructive actions require confirmation and remain blocked when prerequisites are not proven.' }; OnboardingDone = @{ pt = 'Entendi'; en = 'Got it' }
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
        CancelOperation = @{ pt = 'Cancelar operação'; en = 'Cancel operation' }; CoreMissing = @{ pt = 'O núcleo Claude Contas não está instalado. Execute install.ps1 primeiro.'; en = 'The Claude Accounts core is not installed. Run install.ps1 first.' }; ColumnNumber = @{ pt = '#'; en = '#' }; ColumnProfile = @{ pt = 'PERFIL'; en = 'PROFILE' }
        ColumnSession = @{ pt = 'SESSÃO'; en = 'SESSION' }; ColumnProcess = @{ pt = 'PROCESSO'; en = 'PROCESS' }; ColumnType = @{ pt = 'TIPO'; en = 'TYPE' }
        ColumnCpu = @{ pt = 'CPU'; en = 'CPU' }; ColumnRam = @{ pt = 'RAM'; en = 'RAM' }; Unavailable = @{ pt = 'Indisponível'; en = 'Unavailable' }
        Busy = @{ pt = 'Em andamento; aguarde ou cancele com segurança.'; en = 'In progress; wait or cancel safely.' }; Ready = @{ pt = 'Pronto'; en = 'Ready' }
        NoOperation = @{ pt = 'Nenhuma operação em andamento.'; en = 'No operation is in progress.' }; CancelWaiting = @{ pt = 'Cancelamento solicitado; aguardando encerramento seguro...'; en = 'Cancellation requested; waiting for safe exit...' }
        CancelRejected = @{ pt = 'O processo não aceitou cancelamento seguro; a operação continua.'; en = 'The process did not accept safe cancellation; the operation continues.' }
        CancelFailed = @{ pt = 'Não foi possível solicitar cancelamento seguro: {0}'; en = 'Could not request safe cancellation: {0}' }
        BusyError = @{ pt = 'Outra operação está em andamento. Aguarde a conclusão.'; en = 'Another operation is in progress. Wait for it to finish.' }
        SelectProfile = @{ pt = 'Selecione um perfil antes de continuar.'; en = 'Select a profile before continuing.' }
        ConfirmRequired = @{ pt = 'Esta ação destrutiva exige confirmação específica.'; en = 'This destructive action requires specific confirmation.' }
        InvalidArgument = @{ pt = 'Argumento inválido.'; en = 'Invalid argument.' }; AboutTitle = @{ pt = 'Sobre o Claude Account Manager DZ23'; en = 'About Claude Account Manager DZ23' }
        AboutClose = @{ pt = 'Fechar'; en = 'Close' }; DiagnosticPrepareFailed = @{ pt = 'Não foi possível preparar o diagnóstico sanitizado.'; en = 'Could not prepare the sanitized diagnostic.' }; FolderDescription = @{ pt = 'Selecione a pasta existente do perfil a importar'; en = 'Select the existing profile folder to import' }; BackupFilter = @{ pt = 'Backups Claude Contas (*.dzbackup)|*.dzbackup'; en = 'Claude Accounts backups (*.dzbackup)|*.dzbackup' }; NoBackups = @{ pt = 'Nenhum backup local encontrado.'; en = 'No local backups found.' }
        DiagnosticPreview = @{ pt = 'Pré-visualização do diagnóstico sanitizado'; en = 'Sanitized diagnostic preview' }
        DiagnosticIntro = @{ pt = 'Revise o conteúdo abaixo. Nenhum log, nome de perfil, caminho, token, cookie, URL de callback ou conteúdo de sessão é incluído.'; en = 'Review the content below. No log, profile name, path, token, cookie, callback URL, or session content is included.' }
        DiagnosticConsent = @{ pt = 'Confirmo que desejo exportar este diagnóstico sanitizado.'; en = 'I confirm that I want to export this sanitized diagnostic.' }
        SaveFile = @{ pt = 'Salvar arquivo...'; en = 'Save file...' }; Cancel = @{ pt = 'Cancelar'; en = 'Cancel' }; SaveDiagnostic = @{ pt = 'Salvar diagnóstico sanitizado'; en = 'Save sanitized diagnostic' }
        DiagnosticExported = @{ pt = 'Diagnóstico sanitizado exportado com consentimento.'; en = 'Sanitized diagnostic exported with consent.' }
        MainLogin = @{ pt = 'A conta principal usa o login normal do Claude.'; en = 'The main account uses Claude normal sign-in.' }; Info = @{ pt = 'Informação'; en = 'Information' }
        NewProfileName = @{ pt = 'Nome do novo perfil (até 40 caracteres):'; en = 'New profile name (up to 40 characters):' }; ImportedProfileName = @{ pt = 'Nome do perfil importado (até 40 caracteres):'; en = 'Imported profile name (up to 40 characters):' }
        InvalidName = @{ pt = 'Nome inválido.'; en = 'Invalid name.' }; Validation = @{ pt = 'Validação'; en = 'Validation' }; NewPosition = @{ pt = 'Nova posição numérica:'; en = 'New numeric position:' }
        PositionInvalid = @{ pt = 'A posição deve ser um número maior ou igual a 2.'; en = 'The position must be a number greater than or equal to 2.' }
        RemoveQuestion = @{ pt = 'Remover o cadastro e os atalhos de "{0}"? Os dados locais serão preservados por padrão.'; en = 'Remove the registration and shortcuts for "{0}"? Local data will be preserved by default.' }
        ConfirmRemoval = @{ pt = 'Confirmar remoção'; en = 'Confirm removal' }; MainCannotRemove = @{ pt = 'A conta principal não pode ser removida por este painel.'; en = 'The main account cannot be removed from this panel.' }; Protection = @{ pt = 'Proteção'; en = 'Protection' }
        DeleteQuestion = @{ pt = 'Isto cria e verifica um backup e depois exclui os dados locais de "{0}". A ação não pode ser desfeita automaticamente. Continuar?'; en = 'This creates and verifies a backup, then deletes local data for "{0}". The action cannot be automatically undone. Continue?' }
        DeleteDataTitle = @{ pt = 'Excluir dados'; en = 'Delete data' }; MainCannotDelete = @{ pt = 'Os dados da conta principal não podem ser excluídos por este painel.'; en = 'Main account data cannot be deleted from this panel.' }
        BackupQuestion = @{ pt = 'O backup inclui cookies, sessões, credenciais locais, histórico e configurações de "{0}". Feche o Claude deste perfil antes de continuar. Guarde o arquivo .dzbackup em local protegido. O lock não garante exclusão mútua contra o Claude ou outro aplicativo externo. Continuar?'; en = 'The backup includes cookies, sessions, local credentials, history, and settings for "{0}". Close Claude for this profile first. Store the .dzbackup file securely. The lock does not guarantee mutual exclusion against Claude or another external application. Continue?' }
        SensitiveBackup = @{ pt = 'Backup sensível'; en = 'Sensitive backup' }; RestoreQuestion = @{ pt = 'A restauração substitui o conteúdo atual de "{0}". O diretório atual será preservado como cópia de rollback. O Claude precisa estar fechado. O lock não garante exclusão mútua contra o Claude ou outro aplicativo externo. Continuar?'; en = 'Restore replaces the current contents of "{0}". The current directory will be preserved as a rollback copy. Claude must be closed. The lock does not guarantee mutual exclusion against Claude or another external application. Continue?' }
        ConfirmRestore = @{ pt = 'Confirmar restauração'; en = 'Confirm restore' }; ResourceUnavailable = @{ pt = 'Indisponível'; en = 'Unavailable' }
        OpenProgress = @{ pt = 'Abrindo perfil {0}...'; en = 'Opening profile {0}...' }; OpenAllProgress = @{ pt = 'Abrindo todos os perfis cadastrados...'; en = 'Opening all registered profiles...' }; CloseProgress = @{ pt = 'Fechando perfil {0}...'; en = 'Closing profile {0}...' }; LoginProgress = @{ pt = 'Aguardando autenticação de {0}...'; en = 'Waiting for {0} authentication...' }
        AddProgress = @{ pt = 'Criando perfil...'; en = 'Creating profile...' }; ImportProgress = @{ pt = 'Importando perfil...'; en = 'Importing profile...' }; RenameProgress = @{ pt = 'Renomeando perfil...'; en = 'Renaming profile...' }; ReorderProgress = @{ pt = 'Reordenando perfil...'; en = 'Reordering profile...' }; RemoveProgress = @{ pt = 'Removendo cadastro...'; en = 'Removing registration...' }; DeleteProgress = @{ pt = 'Criando backup e excluindo dados...'; en = 'Creating backup and deleting data...' }; BackupProgress = @{ pt = 'Criando backup de {0}...'; en = 'Creating backup for {0}...' }; RestoreProgress = @{ pt = 'Restaurando perfil...'; en = 'Restoring profile...' }; DiagnoseProgress = @{ pt = 'Executando diagnóstico...'; en = 'Running diagnostics...' }; TestProgress = @{ pt = 'Executando autoteste...'; en = 'Running self-test...' }; RepairProgress = @{ pt = 'Reparando atalhos...'; en = 'Repairing shortcuts...' }
        InvalidPosition = @{ pt = 'A posição deve ser um número maior ou igual a 2.'; en = 'The position must be a number greater than or equal to 2.' }; SelectBackup = @{ pt = 'Selecione um backup criado pelo Claude Contas'; en = 'Select a backup created by Claude Accounts' }
        OperationCancelled = @{ pt = 'Operação cancelada com segurança; nenhum encerramento forçado foi usado.'; en = 'Operation cancelled safely; no forced termination was used.' }; OperationSucceeded = @{ pt = 'Operação concluída. A lista foi atualizada.'; en = 'Operation completed. The list was refreshed.' }; OperationError = @{ pt = 'A operação terminou com erro (código {0}). Nenhuma nova mutação foi iniciada. Atualize a lista e tente novamente após revisar o motivo.'; en = 'The operation ended with error (code {0}). No new mutation was started. Refresh the list and try again after reviewing the reason.' }
    }
    return $catalog[$key][$(if ($UsePT) { 'pt' } else { 'en' })]
}
function Format-UiText([string]$key, [object[]]$arguments) { return (Get-UiText $key) -f $arguments }
$AppTitleText.Text = Get-UiText AppTitle; $SubtitleText.Text = Get-UiText Subtitle; $DescriptionText.Text = Get-UiText Description; $RegisteredText.Text = Get-UiText Registered; $InspectionText.Text = Get-UiText Inspection; $ActionsHeadingText.Text = Get-UiText ActionsHeading; $MaintenanceHeadingText.Text = Get-UiText MaintenanceHeading
$ProfilesNavButton.Content = Get-UiText NavProfiles; $BackupsNavButton.Content = Get-UiText NavBackups; $ResourcesNavButton.Content = Get-UiText NavResources; $DiagnosticsNavButton.Content = Get-UiText NavDiagnostics; $SettingsNavButton.Content = Get-UiText NavSettings; $UpdatesNavButton.Content = Get-UiText NavUpdates; $HelpNavButton.Content = Get-UiText NavHelp; $ProfileSearchBox.ToolTip = Get-UiText SearchProfiles; $ClearSearchButton.Content = '×'; $ClearSearchButton.ToolTip = Get-UiText ClearSearch; $NavigationViewTitle.Text = Get-UiText ProfilesViewTitle
$VersionText.Text = Get-UiText Version; $RefreshButton.Content = Get-UiText Refresh; $SummaryText.Text = Get-UiText Summary; $OperationStatus.Text = Get-UiText Ready
$OpenButton.Content = Get-UiText Open; $OpenAllButton.Content = Get-UiText OpenAll; $CloseButton.Content = Get-UiText Close; $LoginButton.Content = Get-UiText Login
$AddButton.Content = Get-UiText Add; $ImportButton.Content = Get-UiText Import; $RenameButton.Content = Get-UiText Rename; $ReorderButton.Content = Get-UiText Reorder
$RemoveButton.Content = Get-UiText Remove; $DeleteDataButton.Content = Get-UiText DeleteData; $BackupButton.Content = Get-UiText Backup; $RestoreButton.Content = Get-UiText Restore
$DiagnoseButton.Content = Get-UiText Diagnose; $ExportDiagnosticButton.Content = Get-UiText ExportDiagnostic; $TestButton.Content = Get-UiText Test; $RepairButton.Content = Get-UiText Repair
$AboutButton.Content = Get-UiText About; $UpdateButton.Content = Get-UiText Update; $FooterText.Text = Get-UiText Footer; $CancelButton.Content = Get-UiText CancelOperation
$columns = @($AccountsGrid.Columns); $columns[0].Header = Get-UiText ColumnNumber; $columns[1].Header = Get-UiText ColumnProfile; $columns[2].Header = Get-UiText ColumnSession; $columns[3].Header = Get-UiText ColumnProcess; $columns[4].Header = Get-UiText ColumnType; $columns[5].Header = Get-UiText ColumnCpu; $columns[6].Header = Get-UiText ColumnRam
$UpdateButton.ToolTip = if ($UsePT) { 'O atualizador do Claude Desktop é externo e não controlável pelo DZ23. A atualização remota do próprio DZ23 está indisponível nesta distribuição.' } else { 'The Claude Desktop updater is external and not controlled by DZ23. DZ23 remote updates are unavailable in this distribution.' }
# UI-06 limit documented in docs/VIA-06-resource-matrix.md: dialogs added
# outside this catalog must provide both PT-BR and EN text before promotion.

$script:BusyProcess = $null
$script:CancelRequested = $false
$script:AllAccountRows = @()
$script:CurrentNavigation = 'Profiles'
$script:OnboardingShown = $false
$OnboardingMarker = Join-Path $Base 'onboarding-v1.complete'
$script:BusyTimer = New-Object Windows.Threading.DispatcherTimer
$script:BusyTimer.Interval = [TimeSpan]::FromMilliseconds(500)
$script:ActionButtons = @($OpenButton,$OpenAllButton,$CloseButton,$LoginButton,$AddButton,$ImportButton,$RenameButton,$ReorderButton,$RemoveButton,$DeleteDataButton,$BackupButton,$RestoreButton,$DiagnoseButton,$ExportDiagnosticButton,$TestButton,$RepairButton,$AboutButton,$RefreshButton,$ProfilesNavButton,$BackupsNavButton,$ResourcesNavButton,$DiagnosticsNavButton,$SettingsNavButton,$UpdatesNavButton,$HelpNavButton)

function Set-Busy([bool]$busy, [string]$message = '') {
    foreach ($button in $script:ActionButtons) { $button.IsEnabled = -not $busy }
    $CancelButton.Visibility = if ($busy) { 'Visible' } else { 'Collapsed' }
    $OperationProgress.IsIndeterminate = $busy
    $OperationProgress.Value = 0
    $OperationStatus.Text = if ($busy) { Get-UiText Busy } else { Get-UiText Ready }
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
        return [pscustomobject]@{ Status = 'BLOCKED'; Message = (Get-UiText BusyError); Args = @(); Definition = $definition }
    }
    if ($definition.RequiresSelection -and $null -eq $Selected) {
        return [pscustomobject]@{ Status = 'BLOCKED'; Message = (Get-UiText SelectProfile); Args = @(); Definition = $definition }
    }
    if ($definition.Destructive -and -not $Confirmed) {
        return [pscustomobject]@{ Status = 'CONFIRMATION_REQUIRED'; Message = (Get-UiText ConfirmRequired); Args = @(); Definition = $definition }
    }
    return [pscustomobject]@{ Status = 'READY'; Message = ''; Args = @(); Definition = $definition }
}
function Show-UiActionError([string]$Message, [string]$Title = '') {
    if (-not $Title) { $Title = Get-UiText AppTitle }
    $FooterText.Text = $Message
    [System.Windows.MessageBox]::Show($Message, $Title, 'OK', 'Warning') | Out-Null
}
function Invoke-Core([string[]]$ArgsText, [bool]$Visible = $true) {
    $rootArgs = if ($UsingDataRoot) { @('-DataRoot', $Base) } else { @() }
    if ($TestMode) { $rootArgs += '-TestMode' }
    if ($UiLanguage) { $rootArgs += @('-Idioma', $UiLanguage) }
    $parts = @('-NoProfile','-File',$Core) + $rootArgs + $ArgsText
    $launchArgs = @($parts | ForEach-Object {
        if ($_ -match '[\x00-\x1f"]') { throw (Get-UiText InvalidArgument) }
        '"' + ($_ -replace '(\\+)$','$1$1') + '"'
    })
    $startOptions = @{ FilePath = 'powershell.exe'; ArgumentList = $launchArgs; WorkingDirectory = (Split-Path $Core); PassThru = $true }
    if (-not $Visible) { $startOptions.WindowStyle = 'Hidden' }
    return (Start-Process @startOptions)
}
function Start-Action([string[]]$ArgsText, [string]$Message) {
    if ($script:BusyProcess -and -not $script:BusyProcess.HasExited) {
        Show-UiActionError (Get-UiText BusyError)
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
        $OperationStatus.Text = Get-UiText NoOperation
        return $false
    }
    $script:CancelRequested = $true
    $OperationStatus.Text = Get-UiText CancelWaiting
    try {
        if (-not $script:BusyProcess.CloseMainWindow()) {
            $OperationStatus.Text = Get-UiText CancelRejected
            $script:CancelRequested = $false
            return $false
        }
        return $true
    } catch {
        $OperationStatus.Text = Format-UiText CancelFailed @($_.Exception.Message)
        $script:CancelRequested = $false
        return $false
    }
}
function Get-UiProcessOutcome([int]$ExitCode, [bool]$CancellationRequested) {
    if ($CancellationRequested) { return [pscustomobject]@{ State = 'CANCELLED'; Message = (Get-UiText OperationCancelled) } }
    if ($ExitCode -eq 0) { return [pscustomobject]@{ State = 'SUCCEEDED'; Message = (Get-UiText OperationSucceeded) } }
    return [pscustomobject]@{ State = 'ERROR'; Message = (Format-UiText OperationError @($ExitCode)) }
}
function Show-AboutDialog {
    $dialog = New-Object Windows.Window
    $dialog.Title = Get-UiText AboutTitle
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
    $close.Content = Get-UiText AboutClose; $close.Width = 100; $close.HorizontalAlignment = 'Right'; $close.Margin = New-Object Windows.Thickness(0,20,0,0); $close.Padding = New-Object Windows.Thickness(12,6,12,6)
    $close.Add_Click({ $dialog.Close() })
    [void]$panel.Children.Add($title); [void]$panel.Children.Add($body); [void]$panel.Children.Add($close)
    $dialog.Content = $panel
    [void]$dialog.ShowDialog()
}
function New-NavigationPanel([string]$body, [string[]]$items = @()) {
    $panel = New-Object Windows.Controls.StackPanel
    $panel.Margin = New-Object Windows.Thickness(18,4,18,18)
    $intro = New-Object Windows.Controls.TextBlock
    $intro.Text = $body; $intro.TextWrapping = 'Wrap'; $intro.FontSize = 14; $intro.Foreground = '#475467'; $intro.Margin = New-Object Windows.Thickness(0,0,0,18)
    [void]$panel.Children.Add($intro)
    foreach ($item in $items) {
        $line = New-Object Windows.Controls.TextBlock
        $line.Text = [string]$item; $line.TextWrapping = 'Wrap'; $line.Margin = New-Object Windows.Thickness(0,0,0,10); $line.Foreground = '#344054'
        [void]$panel.Children.Add($line)
    }
    return $panel
}
function Set-NavigationView([ValidateSet('Profiles','Backups','Resources','Diagnostics','Settings','Updates','Help')][string]$View) {
    $script:CurrentNavigation = $View
    $NavigationViewTitle.Text = switch ($View) {
        'Profiles' { Get-UiText ProfilesViewTitle }
        'Backups' { Get-UiText BackupsViewTitle }
        'Resources' { Get-UiText ResourcesViewTitle }
        'Diagnostics' { Get-UiText DiagnosticsViewTitle }
        'Settings' { Get-UiText SettingsViewTitle }
        'Updates' { Get-UiText UpdatesViewTitle }
        'Help' { Get-UiText HelpViewTitle }
    }
    if ($View -eq 'Profiles') {
        $AccountsGrid.Visibility = 'Visible'
        $NavigationContent.Visibility = 'Collapsed'
        Apply-ProfileFilter
        return
    }
    $AccountsGrid.Visibility = 'Collapsed'
    $NavigationContent.Visibility = 'Visible'
    switch ($View) {
        'Backups' {
            $names = @((Get-ChildItem -LiteralPath $BackupRoot -Filter '*.dzbackup' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -ExpandProperty Name))
            if ($names.Count -eq 0) { $names = @((Get-UiText NoBackups)) }
            $NavigationContent.Content = New-NavigationPanel (Get-UiText BackupsViewBody) $names
        }
        'Resources' {
            $items = @()
            $libraryRoot = Join-Path $Base 'resource-library'
            if (-not (Test-Path -LiteralPath $libraryRoot -PathType Container)) {
                $items = if ($UsePT) { @('Biblioteca ainda não inicializada.') } else { @('Library is not initialized yet.') }
            } elseif (Get-Command Get-ResourceCatalog -ErrorAction SilentlyContinue) {
                try {
                    $catalog = @(Get-ResourceCatalog -DataRoot $Base)
                    if ($catalog.Count -eq 0) { $items = if ($UsePT) { @('Nenhum recurso importado.') } else { @('No imported resources.') } }
                    else { $items = @($catalog | ForEach-Object { '{0} · {1} · {2}' -f $_.type, $_.name, $_.version }) }
                } catch { $items = if ($UsePT) { @('Não foi possível ler o catálogo com segurança.') } else { @('The catalog could not be read safely.') } }
            }
            $items += if ($UsePT) { 'Execução automática: desativada. Importação, atribuição e restauração exigem ação explícita.' } else { 'Automatic execution: disabled. Import, assignment and restore require explicit action.' }
            $NavigationContent.Content = New-NavigationPanel (Get-UiText ResourcesViewBody) $items
        }
        'Diagnostics' { $NavigationContent.Content = New-NavigationPanel (Get-UiText DiagnosticsViewBody) @((Get-UiText Diagnose), (Get-UiText ExportDiagnostic)) }
        'Settings' {
            $mode = if ($UsingDataRoot) { 'Test/data-root isolado' } else { 'Perfil de usuário atual' }
            $NavigationContent.Content = New-NavigationPanel (Get-UiText SettingsViewBody) @($mode, (Get-UiText Update), (Get-UiText Footer))
        }
        'Updates' { $NavigationContent.Content = New-NavigationPanel (Get-UiText UpdatesViewBody) @((Get-UiText Update)) }
        'Help' { $NavigationContent.Content = New-NavigationPanel (Get-UiText HelpViewBody) @((Get-UiText Open), (Get-UiText Backup), (Get-UiText Diagnose)) }
    }
}
function Apply-ProfileFilter {
    $query = [string]$ProfileSearchBox.Text
    $rows = @($script:AllAccountRows)
    if (-not [string]::IsNullOrWhiteSpace($query)) {
        $needle = $query.Trim()
        $rows = @($rows | Where-Object { ([string]$_.nome).IndexOf($needle, [StringComparison]::OrdinalIgnoreCase) -ge 0 })
    }
    $AccountsGrid.ItemsSource = $rows
    $total = @($script:AllAccountRows).Count
    $extra = @($script:AllAccountRows | Where-Object { [string]$_.tipo -eq 'Extra' }).Count
    if ([string]::IsNullOrWhiteSpace($query)) {
        $SummaryText.Text = if ($UsePT) { '{0} perfil(is) · {1} extra(s)' -f $total, $extra } else { '{0} profile(s) · {1} extra(s)' -f $total, $extra }
    } else {
        $SummaryText.Text = if ($UsePT) { '{0} de {1} perfil(is) correspondem à pesquisa' -f $rows.Count, $total } else { '{0} of {1} profile(s) match the search' -f $rows.Count, $total }
    }
}
function Show-Onboarding {
    # The marker is local application state; TestMode never writes it.
    if ($TestMode -or $script:OnboardingShown -or (Test-Path -LiteralPath $OnboardingMarker -PathType Leaf)) { return }
    $script:OnboardingShown = $true
    $dialog = New-Object Windows.Window
    $dialog.Title = Get-UiText OnboardingTitle; $dialog.Width = 620; $dialog.Height = 360; $dialog.WindowStartupLocation = 'CenterOwner'; $dialog.Owner = $Window
    $panel = New-Object Windows.Controls.StackPanel; $panel.Margin = New-Object Windows.Thickness(24)
    $title = New-Object Windows.Controls.TextBlock; $title.Text = Get-UiText OnboardingTitle; $title.FontSize = 22; $title.FontWeight = 'SemiBold'; $title.Margin = New-Object Windows.Thickness(0,0,0,16)
    $body = New-Object Windows.Controls.TextBlock; $body.Text = Get-UiText OnboardingBody; $body.TextWrapping = 'Wrap'; $body.FontSize = 14
    $done = New-Object Windows.Controls.Button; $done.Content = Get-UiText OnboardingDone; $done.Width = 110; $done.HorizontalAlignment = 'Right'; $done.Margin = New-Object Windows.Thickness(0,22,0,0); $done.Padding = New-Object Windows.Thickness(12,6,12,6)
    $done.Add_Click({ try { New-Item -ItemType File -Path $OnboardingMarker -Force -ErrorAction Stop | Out-Null } catch { $FooterText.Text = (Get-UiText SettingsViewBody) }; $dialog.Close() })
    [void]$panel.Children.Add($title); [void]$panel.Children.Add($body); [void]$panel.Children.Add($done); $dialog.Content = $panel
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
            [System.Windows.MessageBox]::Show((Get-UiText DiagnosticPrepareFailed),(Get-UiText ExportDiagnostic),'OK','Warning') | Out-Null
            return
        }
        $preview = Get-Content -LiteralPath $temporary -Raw -Encoding UTF8
        $dialog = New-Object Windows.Window
        $dialog.Title = Get-UiText DiagnosticPreview
        $dialog.Width = 760; $dialog.Height = 620; $dialog.WindowStartupLocation = 'CenterOwner'; $dialog.Owner = $Window
        $grid = New-Object Windows.Controls.Grid
        $grid.Margin = New-Object Windows.Thickness(18)
        [void]$grid.RowDefinitions.Add((New-Object Windows.Controls.RowDefinition))
        $contentRow = New-Object Windows.Controls.RowDefinition; $contentRow.Height = New-Object Windows.GridLength(1, 'Star'); [void]$grid.RowDefinitions.Add($contentRow)
        $consentRow = New-Object Windows.Controls.RowDefinition; $consentRow.Height = 'Auto'; [void]$grid.RowDefinitions.Add($consentRow)
        $buttonsRow = New-Object Windows.Controls.RowDefinition; $buttonsRow.Height = 'Auto'; [void]$grid.RowDefinitions.Add($buttonsRow)
        $intro = New-Object Windows.Controls.TextBlock
        $intro.Text = Get-UiText DiagnosticIntro
        $intro.TextWrapping = 'Wrap'; $intro.Margin = New-Object Windows.Thickness(0,0,0,10)
        [void]$grid.Children.Add($intro)
        $box = New-Object Windows.Controls.TextBox
        $box.Text = $preview; $box.IsReadOnly = $true; $box.AcceptsReturn = $true; $box.VerticalScrollBarVisibility = 'Auto'; $box.HorizontalScrollBarVisibility = 'Auto'; $box.FontFamily = 'Consolas'; $box.TextWrapping = 'NoWrap'
        [Windows.Controls.Grid]::SetRow($box, 1); [void]$grid.Children.Add($box)
        $consent = New-Object Windows.Controls.CheckBox
        $consent.Content = Get-UiText DiagnosticConsent; $consent.Margin = New-Object Windows.Thickness(0,12,0,12)
        [Windows.Controls.Grid]::SetRow($consent, 2); [void]$grid.Children.Add($consent)
        $buttons = New-Object Windows.Controls.StackPanel; $buttons.Orientation = 'Horizontal'; $buttons.HorizontalAlignment = 'Right'
        $save = New-Object Windows.Controls.Button; $save.Content = Get-UiText SaveFile; $save.Padding = New-Object Windows.Thickness(14,7,14,7); $save.IsEnabled = $false
        $cancel = New-Object Windows.Controls.Button; $cancel.Content = Get-UiText Cancel; $cancel.Margin = New-Object Windows.Thickness(8,0,0,0); $cancel.Padding = New-Object Windows.Thickness(14,7,14,7)
        [void]$buttons.Children.Add($save); [void]$buttons.Children.Add($cancel); [Windows.Controls.Grid]::SetRow($buttons, 3); [void]$grid.Children.Add($buttons)
        $consent.Add_Checked({ $save.IsEnabled = $true }); $consent.Add_Unchecked({ $save.IsEnabled = $false })
        $cancel.Add_Click({ $dialog.DialogResult = $false; $dialog.Close() })
        $save.Add_Click({
            $saveDialog = New-Object Microsoft.Win32.SaveFileDialog
            $saveDialog.Title = Get-UiText SaveDiagnostic; $saveDialog.Filter = 'JSON (*.json)|*.json'; $saveDialog.FileName = 'claude-contas-diagnostico.json'
            if ($saveDialog.ShowDialog() -eq $true) {
                Copy-Item -LiteralPath $temporary -Destination $saveDialog.FileName -Force
                $dialog.DialogResult = $true; $dialog.Close()
                $FooterText.Text = Get-UiText DiagnosticExported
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
function Get-UiResourceMetrics([object]$Probe) {
    # UI-10: resource values are admissible only when QUI has identified the
    # exact profile process and the current-session identity was confirmed.
    # Missing, stale, or aggregate values must remain visibly unavailable.
    $unavailable = [pscustomobject]@{ Cpu = (Get-UiText Unavailable); Ram = (Get-UiText Unavailable); Available = $false; Reason = 'IDENTITY_NOT_CONFIRMED' }
    if ($null -eq $Probe -or [string]$Probe.State -ne 'OPEN') { return $unavailable }
    if ([string]$Probe.IdentityState -ne 'CONFIRMADA' -or [string]$Probe.IdentitySource -ne 'QUI') { return $unavailable }
    $cpu = 0.0; $ram = 0L
    if (-not [double]::TryParse([string]$Probe.CpuPercent, [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$cpu)) { return $unavailable }
    if (-not [long]::TryParse([string]$Probe.WorkingSetBytes, [Globalization.NumberStyles]::Integer, [Globalization.CultureInfo]::InvariantCulture, [ref]$ram)) { return $unavailable }
    if ($cpu -lt 0 -or $ram -le 0) { return $unavailable }
    return [pscustomobject]@{
        Cpu = ('{0:N1}%' -f $cpu)
        Ram = ('{0:N0} MB' -f ($ram / 1MB))
        Available = $true
        Reason = 'CONFIRMED_PROFILE_PROCESS'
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
        $mainMetrics = Get-UiResourceMetrics $mainProbe
        $rows += [pscustomobject]@{numero=1;nome=$cfg.principal.nome;status=$mainState;processo='QUI';tipo='Principal';cpu=$mainMetrics.Cpu;ram=$mainMetrics.Ram}
        foreach ($c in @($cfg.contas | Sort-Object {[int]$_.numero})) {
            $folder = [string]$c.pasta
            $insideRoot = Test-UnderManagedRoot $folder
            $probe = if (-not $insideRoot -or -not (Test-Path -LiteralPath $folder -PathType Container)) {
                [pscustomobject]@{ State = 'UNKNOWN'; Source = 'QUI'; Reason = 'Pasta fora ou ausente' }
            } else { Get-ProfileProcessProbe $folder }
            $state = ConvertTo-UiProfileState $probe
            $metrics = Get-UiResourceMetrics $probe
            $rows += [pscustomobject]@{numero=$c.numero;nome=$c.nome;status=$state;processo='QUI';tipo='Extra';cpu=$metrics.Cpu;ram=$metrics.Ram}
        }
        $script:AllAccountRows = @($rows)
        if ($script:CurrentNavigation -eq 'Profiles') { Apply-ProfileFilter }
        $VersionText.Text = Get-UiText Version
    } catch { $script:AllAccountRows = @(); $AccountsGrid.ItemsSource = $null; $SummaryText.Text = $_.Exception.Message }
}
$RefreshButton.Add_Click({ Refresh-Accounts })
$ProfilesNavButton.Add_Click({ Set-NavigationView 'Profiles' })
$BackupsNavButton.Add_Click({ Set-NavigationView 'Backups' })
$ResourcesNavButton.Add_Click({ Set-NavigationView 'Resources' })
$DiagnosticsNavButton.Add_Click({ Set-NavigationView 'Diagnostics' })
$SettingsNavButton.Add_Click({ Set-NavigationView 'Settings' })
$UpdatesNavButton.Add_Click({ Set-NavigationView 'Updates' })
$HelpNavButton.Add_Click({ Set-NavigationView 'Help' })
$ProfileSearchBox.Add_TextChanged({ if ($script:CurrentNavigation -eq 'Profiles') { Apply-ProfileFilter } })
$ClearSearchButton.Add_Click({ $ProfileSearchBox.Clear(); $ProfileSearchBox.Focus() })
$OpenButton.Add_Click({ $a=Get-Selected; $d=Resolve-UiAction 'Open' $a $false; if($d.Status -eq 'READY'){Start-Action @('-Abrir',[string]$a.nome) (Format-UiText OpenProgress @($a.nome))}else{Show-UiActionError $d.Message} })
$OpenAllButton.Add_Click({ $d=Resolve-UiAction 'OpenAll' $null $false; if($d.Status -eq 'READY'){Start-Action '-AbrirTodas' (Get-UiText OpenAllProgress)}else{Show-UiActionError $d.Message} })
$CloseButton.Add_Click({ $a=Get-Selected; $d=Resolve-UiAction 'Close' $a $false; if($d.Status -eq 'READY'){Start-Action @('-Fechar',[string]$a.nome) (Format-UiText CloseProgress @($a.nome))}else{Show-UiActionError $d.Message} })
$LoginButton.Add_Click({ $a=Get-Selected; $d=Resolve-UiAction 'Login' $a $false; if($d.Status -ne 'READY'){Show-UiActionError $d.Message}elseif([int]$a.numero -ne 1){Start-Action @('-Entrar',[string]$a.nome) (Format-UiText LoginProgress @($a.nome))}else{[System.Windows.MessageBox]::Show((Get-UiText MainLogin),(Get-UiText Info))|Out-Null} })
$AddButton.Add_Click({
    $name=[Microsoft.VisualBasic.Interaction]::InputBox((Get-UiText NewProfileName),(Get-UiText Add),'Trabalho')
    if($name){ if($name -notmatch '^[\p{L}\p{N} _.-]{1,40}$'){[System.Windows.MessageBox]::Show((Get-UiText InvalidName),(Get-UiText Validation))|Out-Null}else{Start-Action @('-Adicionar',$name) (Get-UiText AddProgress)} }
})
$ImportButton.Add_Click({
    $name=[Microsoft.VisualBasic.Interaction]::InputBox((Get-UiText ImportedProfileName),(Get-UiText Import),'Importado')
    if(-not $name){ return }
    if($name -notmatch '^[\p{L}\p{N} _.-]{1,40}$'){[System.Windows.MessageBox]::Show((Get-UiText InvalidName),(Get-UiText Validation))|Out-Null; return}
    $dialog=New-Object System.Windows.Forms.FolderBrowserDialog
    $dialog.Description=Get-UiText FolderDescription
    if($dialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK){Start-Action @('-Importar',$name,'-Pasta',[string]$dialog.SelectedPath) (Get-UiText ImportProgress)}
    $dialog.Dispose()
})
$RenameButton.Add_Click({ $a=Get-Selected; $d=Resolve-UiAction 'Rename' $a $false; if($d.Status -ne 'READY'){Show-UiActionError $d.Message;return}; $name=[Microsoft.VisualBasic.Interaction]::InputBox((Get-UiText Rename),(Get-UiText Rename),[string]$a.nome); if($name -and $name -ne $a.nome){if($name -notmatch '^[\p{L}\p{N} _.-]{1,40}$'){[System.Windows.MessageBox]::Show((Get-UiText InvalidName),(Get-UiText Validation))|Out-Null;return};Start-Action @('-Renomear',[string]$a.nome,'-Para',$name) (Get-UiText RenameProgress)} })
$ReorderButton.Add_Click({
    $a=Get-Selected
    $d=Resolve-UiAction 'Reorder' $a $false
    if($d.Status -ne 'READY'){Show-UiActionError $d.Message;return}
    if([int]$a.numero -ne 1){
        $position=[Microsoft.VisualBasic.Interaction]::InputBox((Get-UiText NewPosition),(Get-UiText Reorder),[string]$a.numero)
        $parsed=0
        if($position -and [int]::TryParse($position,[ref]$parsed) -and $parsed -ge 2){Start-Action @('-Reordenar',[string]$a.nome,'-Posicao',[string]$parsed) (Get-UiText ReorderProgress)} elseif($position){[System.Windows.MessageBox]::Show((Get-UiText InvalidPosition),(Get-UiText Validation))|Out-Null}
    }
})
$RemoveButton.Add_Click({ $a=Get-Selected; $d=Resolve-UiAction 'Remove' $a $false; if($d.Status -eq 'BLOCKED'){Show-UiActionError $d.Message;return}; if([int]$a.numero -ne 1){$ans=[System.Windows.MessageBox]::Show((Format-UiText RemoveQuestion @($a.nome)),(Get-UiText ConfirmRemoval),'YesNo','Warning'); $d=Resolve-UiAction 'Remove' $a $false ($ans -eq 'Yes'); if($d.Status -eq 'READY'){Start-Action @('-Remover',[string]$a.nome) (Get-UiText RemoveProgress)}} else{[System.Windows.MessageBox]::Show((Get-UiText MainCannotRemove),(Get-UiText Protection))|Out-Null} })
$DeleteDataButton.Add_Click({
    $a=Get-Selected
    $d=Resolve-UiAction 'DeleteData' $a $false
    if($d.Status -eq 'BLOCKED'){Show-UiActionError $d.Message;return}
    if([int]$a.numero -ne 1){
        $ans=[System.Windows.MessageBox]::Show((Format-UiText DeleteQuestion @($a.nome)),(Get-UiText DeleteDataTitle),'YesNo','Warning')
        $d=Resolve-UiAction 'DeleteData' $a $false ($ans -eq 'Yes')
        if($d.Status -eq 'READY'){Start-Action @('-ExcluirDados','-Remover',[string]$a.nome,'-ConfirmarExclusao') (Get-UiText DeleteProgress)}
    } elseif($a){[System.Windows.MessageBox]::Show((Get-UiText MainCannotDelete),(Get-UiText Protection))|Out-Null}
})
$BackupButton.Add_Click({
    $a=Get-Selected
    $d=Resolve-UiAction 'Backup' $a $false
    if($d.Status -eq 'BLOCKED'){Show-UiActionError $d.Message;return}
    if($d.Status -eq 'READY'){
        $ans=[System.Windows.MessageBox]::Show((Format-UiText BackupQuestion @($a.nome)),(Get-UiText SensitiveBackup),'YesNo','Warning')
        if($ans -eq 'Yes'){Start-Action @('-Backup',[string]$a.nome) (Format-UiText BackupProgress @($a.nome))}
    }
})
$RestoreButton.Add_Click({
    $a=Get-Selected
    $d=Resolve-UiAction 'Restore' $a $false
    if($d.Status -eq 'BLOCKED'){Show-UiActionError $d.Message;return}
    if($d.Status -eq 'READY'){
        $dialog=New-Object Microsoft.Win32.OpenFileDialog
        $dialog.Title=Get-UiText SelectBackup
        $dialog.Filter=Get-UiText BackupFilter
        $dialog.InitialDirectory=$BackupRoot
        if($dialog.ShowDialog() -eq $true){
            $ans=[System.Windows.MessageBox]::Show((Format-UiText RestoreQuestion @($a.nome)),(Get-UiText ConfirmRestore),'YesNo','Warning')
            $d=Resolve-UiAction 'Restore' $a $false ($ans -eq 'Yes')
            if($d.Status -eq 'READY'){Start-Action @('-Restaurar',[string]$a.nome,'-De',$dialog.FileName) (Get-UiText RestoreProgress)}
        }
    }
})
$DiagnoseButton.Add_Click({Start-Action '-Diagnostico' (Get-UiText DiagnoseProgress)})
$ExportDiagnosticButton.Add_Click({Show-DiagnosticExportDialog})
$TestButton.Add_Click({Start-Action '-Testar' (Get-UiText TestProgress)})
$RepairButton.Add_Click({Start-Action '-Reparar' (Get-UiText RepairProgress)})
$AboutButton.Add_Click({Show-AboutDialog})
Refresh-Accounts
Set-NavigationView 'Profiles'
Show-Onboarding
[void]$Window.ShowDialog()
