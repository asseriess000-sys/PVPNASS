#ifndef Payload
  #error Payload directory is required
#endif
[Setup]
AppId=online.pvpnass.client.helper
AppName=PVPNASS TUN
AppVersion=0.1.1
AppPublisher=PVPNASS
DefaultDirName={commonpf64}\PVPNASS Helper
DisableDirPage=yes
UsePreviousAppDir=no
DisableProgramGroupPage=yes
PrivilegesRequired=admin
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputBaseFilename=pvpnass-tun-setup
Compression=lzma2/fast
SolidCompression=yes
CloseApplications=no
UninstallDisplayName=PVPNASS TUN
WizardStyle=modern

[Languages]
Name: "en"; MessagesFile: "compiler:Default.isl"
Name: "ru"; MessagesFile: "compiler:Languages\Russian.isl"

[Files]
Source: "{#Payload}\pvpnass-helper.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#Payload}\core\xray.exe"; DestDir: "{app}\core"; Flags: ignoreversion
Source: "{#Payload}\core\wintun.dll"; DestDir: "{app}\core"; Flags: ignoreversion
Source: "{#Payload}\core\geoip.dat"; DestDir: "{app}\core"; Flags: ignoreversion
Source: "{#Payload}\core\geosite.dat"; DestDir: "{app}\core"; Flags: ignoreversion
Source: "{#Payload}\core\LICENSE-*.txt"; DestDir: "{app}\core"; Flags: ignoreversion

[Code]
function ServiceCommand(Command: String): Boolean;
var Code: Integer;
begin
  Result := Exec(ExpandConstant('{app}\pvpnass-helper.exe'), Command, ExpandConstant('{app}'), SW_HIDE, ewWaitUntilTerminated, Code) and (Code = 0);
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
begin
  if CompareText(ExpandConstant('{app}'), ExpandConstant('{commonpf64}\PVPNASS Helper')) <> 0 then
    Result := 'PVPNASS Helper requires Program Files.'
  else if FileExists(ExpandConstant('{app}\pvpnass-helper.exe')) then
    if not ServiceCommand('prepare-update') then Result := 'PvpnassHelper: service stop failed.';
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssPostInstall then
    if not ServiceCommand('register') then RaiseException('PvpnassHelper: service registration failed.');
end;

function InitializeUninstall(): Boolean;
begin
  Result := ServiceCommand('unregister');
end;
