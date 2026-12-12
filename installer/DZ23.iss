[Setup]
AppId=DZ23.ClaudeAccountManager
AppName=Claude Account Manager DZ23
AppVersion=2.5.0
DefaultDirName={localappdata}\DZ23\ClaudeAccountManagerSetup
PrivilegesRequired=lowest
OutputBaseFilename=ClaudeAccountManager-DZ23-Setup
Uninstallable=yes
Compression=lzma2
SolidCompression=yes
[Files]
Source: "..\claude-contas.ps1"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\claude-contas-gui.ps1"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\install.ps1"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\uninstall.ps1"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\LICENSE"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\NOTICE.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\README.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\README.pt-BR.md"; DestDir: "{app}"; Flags: ignoreversion
[Code]
procedure CurStepChanged(CurStep: TSetupStep);
var ResultCode: Integer;
begin
  if CurStep = ssPostInstall then begin
    if not Exec(ExpandConstant('{sys}\WindowsPowerShell\v1.0\powershell.exe'), '-NoProfile -ExecutionPolicy Bypass -File "' + ExpandConstant('{app}\install.ps1') + '"', '', SW_SHOW, ewWaitUntilTerminated, ResultCode) then
      RaiseException('Falha ao iniciar instalador PowerShell.');
    if ResultCode <> 0 then RaiseException('Falha na instalação do aplicativo.');
  end;
end;

[UninstallRun]
Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -File \"{app}\uninstall.ps1\" -Silent"; Flags: runhidden waituntilterminated

[UninstallDelete]
Type: filesandordirs; Name: "{app}"
