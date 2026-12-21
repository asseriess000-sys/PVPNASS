; Per-user client and a bundled, separately elevated machine-wide component.
#ifndef TunSHA256
  #error The TUN installer digest is required
#endif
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
en.IncludeTun=Install or update TUN for all users (requires administrator approval)
ru.IncludeTun=Установить или обновить TUN для всех пользователей (потребуются права администратора)
en.TunStage=Installing the PVPNASS TUN service…
ru.TunStage=Установка службы PVPNASS TUN…
en.TunSkipped=PVPNASS was installed. TUN setup did not finish. You can retry from the connection settings. System proxy is still available.
ru.TunSkipped=PVPNASS установлен. Установка TUN не завершилась. Её можно повторить в настройках подключения. Системный прокси доступен.

[Tasks]
Name: "tun"; Description: "{cm:IncludeTun}"; GroupDescription: "PVPNASS"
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
#ifndef LegacyBeta1
; The release bundle is pinned and checked in tools/check-media-bundle.ps1.
; Do not use *.dll here. Old versions or debug-only plugins may remain on disk.
{#ClientFile("ffmpeg_kit_flutter_new_video_plugin.dll")}
{#ClientFile("avcodec-63.dll")}
{#ClientFile("avdevice-63.dll")}
{#ClientFile("avfilter-12.dll")}
{#ClientFile("avformat-63.dll")}
{#ClientFile("avutil-61.dll")}
{#ClientFile("libass-9.dll")}
{#ClientFile("libbrotlicommon.dll")}
{#ClientFile("libbrotlidec.dll")}
{#ClientFile("libbz2-1.dll")}
{#ClientFile("libcryptopp.dll")}
{#ClientFile("libdav1d-7.dll")}
{#ClientFile("libexpat-1.dll")}
{#ClientFile("libffmpegkit.dll")}
{#ClientFile("libfontconfig-1.dll")}
{#ClientFile("libfreetype-6.dll")}
{#ClientFile("libfribidi-0.dll")}
{#ClientFile("libgcc_s_seh-1.dll")}
{#ClientFile("libglib-2.0-0.dll")}
{#ClientFile("libgraphite2.dll")}
{#ClientFile("libharfbuzz-0.dll")}
{#ClientFile("libiconv-2.dll")}
{#ClientFile("libintl-8.dll")}
{#ClientFile("libkvazaar-7.dll")}
{#ClientFile("liblzma-5.dll")}
{#ClientFile("libogg-0.dll")}
{#ClientFile("libpcre2-8-0.dll")}
{#ClientFile("libpng16-16.dll")}
{#ClientFile("libsharpyuv-0.dll")}
{#ClientFile("libsnappy.dll")}
{#ClientFile("libstdc++-6.dll")}
{#ClientFile("libtheoradec-2.dll")}
{#ClientFile("libtheoraenc-2.dll")}
{#ClientFile("libunibreak-7.dll")}
{#ClientFile("libva_win32.dll")}
{#ClientFile("libva.dll")}
{#ClientFile("libvpx-1.dll")}
{#ClientFile("libwebp-7.dll")}
{#ClientFile("libwebpmux-3.dll")}
{#ClientFile("libwinpthread-1.dll")}
{#ClientFile("libz-1.dll")}
{#ClientFile("libzimg-2.dll")}
{#ClientFile("swresample-7.dll")}
{#ClientFile("swscale-10.dll")}
{#ClientFile("zlib1.dll")}
Source: "{#Payload}\licenses\ffmpeg_kit_flutter_new_video\*"; DestDir: "{app}\licenses\ffmpeg_kit_flutter_new_video"; Flags: recursesubdirs ignoreversion
#endif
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
Filename: "{app}\pvpnass.exe"; WorkingDir: "{app}"; Flags: nowait runasoriginaluser; Check: IsClientUpdate
Filename: "{app}\pvpnass.exe"; Description: "{cm:LaunchProgram,PVPNASS}"; WorkingDir: "{app}"; Flags: postinstall nowait skipifsilent runasoriginaluser

[Code]
// Extract from the original installer rather than elevating the copy in the
// user-selected directory. Keep the existing per-user install location.
function InstallTun(): Boolean;
var
  FileName, Params: String;
  ExitCode: Integer;
begin
  Result := False;
  try
    ExtractTemporaryFile('pvpnass-tun-setup.exe');
    FileName := ExpandConstant('{tmp}\pvpnass-tun-setup.exe');
    if CompareText(GetSHA256OfFile(FileName), '{#TunSHA256}') <> 0 then Exit;
    Params := '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /LANG=' + ActiveLanguage;
    if ShellExec('runas', FileName, Params, ExpandConstant('{tmp}'), SW_SHOWNORMAL, ewWaitUntilTerminated, ExitCode) then
      Result := ExitCode = 0;
  except
    Log('Bundled TUN setup did not complete.');
  end;
end;

procedure CurStepChanged(Step: TSetupStep);
begin
  if Step <> ssPostInstall then Exit;
  if not WizardIsTaskSelected('tun') then Exit;
  // An unattended client upgrade must not open an unexpected UAC prompt.
  if WizardSilent and (ExpandConstant('{param:INSTALLTUN|0}') <> '1') then Exit;
  WizardForm.StatusLabel.Caption := CustomMessage('TunStage');
  if not InstallTun() then
  begin
    Log(CustomMessage('TunSkipped'));
    SuppressibleMsgBox(CustomMessage('TunSkipped'), mbInformation, MB_OK, IDOK);
  end;
end;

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

function IsClientUpdate(): Boolean;
begin
  Result := WizardSilent and (ExpandConstant('{param:PVPNASSUPDATE|0}') = '1');
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  Attempts: Integer;
begin
  if IsClientUpdate() then
    for Attempts := 1 to 100 do
    begin
      if not ClientBusy() then Break;
      Sleep(150);
    end;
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
