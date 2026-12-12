; The optional SYSTEM service has its own installer and protected directory.
[Setup]
AppId=online.pvpnass.client
AppName=PVPNASS
AppVersion={#AppRelease}
AppPublisher=PVPNASS
AppPublisherURL=https://github.com/asseriess000-sys/PVPNASS
AppUpdatesURL=https://github.com/asseriess000-sys/PVPNASS/releases
VersionInfoVersion={#FileVersion}
SetupIconFile=..\..\app\windows\runner\resources\app_icon.ico
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0.17763
DefaultDirName={userpf}\PVPNASS
DisableDirPage=auto
DisableProgramGroupPage=yes
UninstallDisplayIcon={app}\pvpnass.exe
UninstallDisplayName=PVPNASS {#AppRelease}
WizardStyle=modern
ShowLanguageDialog=auto
OutputBaseFilename=PVPNASS-{#AppRelease}-windows-x64-setup
Compression=lzma2/normal
SolidCompression=yes
CloseApplications=no
RestartApplications=no

[Languages]
Name: "en"; MessagesFile: "compiler:Default.isl"
Name: "ru"; MessagesFile: "compiler:Languages\Russian.isl"

[CustomMessages]
en.ClientBusy=Cannot replace or remove pvpnass.exe. Disconnect, exit PVPNASS from the system tray and check folder permissions.
ru.ClientBusy=Не удалось получить доступ к pvpnass.exe. Отключитесь, закройте PVPNASS через значок в трее и проверьте права на папку.

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Icons]
Name: "{userprograms}\PVPNASS"; Filename: "{app}\pvpnass.exe"; WorkingDir: "{app}"
Name: "{userdesktop}\PVPNASS"; Filename: "{app}\pvpnass.exe"; WorkingDir: "{app}"; Tasks: desktopicon

[Files]
; Only ship release artifacts. The build directory may contain debug files.
#define ClientFile(str File) "Source: """ + Payload + "\" + File + """; DestDir: ""{app}""; Flags: ignoreversion"
{#ClientFile("pvpnass.exe")}
{#ClientFile("pvpnass-helper.exe")}
{#ClientFile("pvpnass-tun-setup.exe")}
{#ClientFile("flutter_windows.dll")}
{#ClientFile("app_links_plugin.dll")}
{#ClientFile("cnativeapi.dll")}
{#ClientFile("dartjni.dll")}
{#ClientFile("flutter_secure_storage_windows_plugin.dll")}
{#ClientFile("pasteboard_plugin.dll")}
{#ClientFile("permission_handler_windows_plugin.dll")}
{#ClientFile("share_plus_plugin.dll")}
{#ClientFile("sqlite3.dll")}
{#ClientFile("url_launcher_windows_plugin.dll")}
Source: "{#CRT}\msvcp140.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#CRT}\vcruntime140.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#CRT}\vcruntime140_1.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#Payload}\core\xray.exe"; DestDir: "{app}\core"; Flags: ignoreversion
Source: "{#Payload}\core\wintun.dll"; DestDir: "{app}\core"; Flags: ignoreversion
Source: "{#Payload}\core\geoip.dat"; DestDir: "{app}\core"; Flags: ignoreversion
Source: "{#Payload}\core\geosite.dat"; DestDir: "{app}\core"; Flags: ignoreversion
Source: "{#Payload}\core\LICENSE-*.txt"; DestDir: "{app}\core"; Flags: ignoreversion
Source: "{#Payload}\data\app.so"; DestDir: "{app}\data"; Flags: ignoreversion
Source: "{#Payload}\data\icudtl.dat"; DestDir: "{app}\data"; Flags: ignoreversion
Source: "{#Payload}\data\flutter_assets\*"; DestDir: "{app}\data\flutter_assets"; Excludes: "kernel_blob.bin,*.pdb,*.log,*.db,*.sqlite*,native_assets.json"; Flags: recursesubdirs ignoreversion

[Run]
Filename: "{app}\pvpnass.exe"; Description: "{cm:LaunchProgram,PVPNASS}"; WorkingDir: "{app}"; Flags: postinstall nowait skipifsilent runasoriginaluser

[Code]
// A portable copy can run from a different directory. Only check this copy.
function ClientBusy(): Boolean;
var
  Client: String;
  Stream: TFileStream;
begin
  Result := False;
  Client := ExpandConstant('{app}\pvpnass.exe');
  if not FileExists(Client) then Exit;
  try
    Stream := TFileStream.Create(Client, fmOpenReadWrite or fmShareDenyNone);
    Stream.Free;
  except
    Result := True;
  end;
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
begin
  if ClientBusy() then Result := CustomMessage('ClientBusy');
end;

function InitializeUninstall(): Boolean;
begin
  Result := not ClientBusy();
  if not Result then
    SuppressibleMsgBox(CustomMessage('ClientBusy'), mbError, MB_OK, IDOK);
end;

// Both options can be enabled in the client. A portable copy may own them.
const
  RunKey = 'Software\Microsoft\Windows\CurrentVersion\Run';
  Scheme = 'Software\Classes\pvpnass';
  CommandKey = 'Software\Classes\pvpnass\shell\open\command';

procedure CurUninstallStepChanged(Step: TUninstallStep);
var
  Client, Value: String;
begin
  if Step <> usPostUninstall then Exit;
  Client := ExpandConstant('{app}\pvpnass.exe');
  if RegQueryStringValue(HKCU, RunKey, 'PVPNASS', Value) and
    ((CompareText(Value, Client) = 0) or (CompareText(Value, '"' + Client + '"') = 0)) then
    RegDeleteValue(HKCU, RunKey, 'PVPNASS');
  if RegQueryStringValue(HKCU, CommandKey, '', Value) and
    (CompareText(Value, '"' + Client + '" "%1"') = 0) then
  begin
    RegDeleteValue(HKCU, CommandKey, '');
    RegDeleteKeyIfEmpty(HKCU, CommandKey);
    RegDeleteKeyIfEmpty(HKCU, Scheme + '\shell\open');
    RegDeleteKeyIfEmpty(HKCU, Scheme + '\shell');
    RegDeleteValue(HKCU, Scheme, 'URL Protocol');
    RegDeleteValue(HKCU, Scheme, '');
    RegDeleteKeyIfEmpty(HKCU, Scheme);
  end;
end;
