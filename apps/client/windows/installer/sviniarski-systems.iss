; Instalator Windows (Inno Setup 6). Buduje go workflow „Apps”:
;   iscc /DAppVersion=0.1.0 /DAppBuild=57 /DSourceDir=<build\windows\x64\runner\Release> /DOutputDir=<dist> sviniarski-systems.iss
;
; Instalacja dla bieżącego użytkownika (bez uprawnień administratora) do
; %LOCALAPPDATA%\Programs\Sviniarski Systems. Nowa wersja instaluje się na
; starą: ten sam AppId, a otwarta aplikacja jest zamykana przed kopiowaniem.
; Nie zmieniaj AppId — inaczej Windows potraktuje to jako inną aplikację.

#ifndef AppVersion
  #define AppVersion "0.1.0"
#endif
#ifndef AppBuild
  #define AppBuild "0"
#endif
#ifndef SourceDir
  #define SourceDir "..\..\build\windows\x64\runner\Release"
#endif
#ifndef OutputDir
  #define OutputDir "..\..\build\installer"
#endif

#define AppName "Sviniarski Systems"
#define AppExe "sviniarski_systems.exe"

[Setup]
AppId={{C3D12096-8C3B-435B-B47C-D5C1B6E5C8D4}
AppName={#AppName}
AppVersion={#AppVersion} ({#AppBuild})
AppVerName={#AppName} {#AppVersion}
VersionInfoVersion={#AppVersion}.{#AppBuild}
AppPublisher=Sviniarski & Co.
AppPublisherURL=https://www.sviniarskico.com
AppSupportURL=https://www.sviniarskico.com
DefaultDirName={autopf}\{#AppName}
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir={#OutputDir}
OutputBaseFilename=SviniarskiSystems-Windows-Setup
SetupIconFile=..\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\{#AppExe}
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
CloseApplications=force
RestartApplications=no
UsePreviousAppDir=yes

[Languages]
Name: "pl"; MessagesFile: "compiler:Languages\Polish.isl"
Name: "en"; MessagesFile: "compiler:Default.isl"
Name: "de"; MessagesFile: "compiler:Languages\German.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[InstallDelete]
; Stare pliki aplikacji (np. zasoby usunięte w nowej wersji).
Type: filesandordirs; Name: "{app}\data"

[Registry]
; Schemat sviniarski:// — powrót z logowania Google / Facebook / Microsoft
; (sviniarski://login-callback) i z łączenia integracji. Bez tego przeglądarka
; po zalogowaniu zostaje na pustej stronie, bo nie wie, czym otworzyć adres.
; HKA = HKCU przy instalacji dla bieżącego użytkownika, HKLM dla wszystkich.
Root: HKA; Subkey: "Software\Classes\sviniarski"; ValueType: string; ValueName: ""; ValueData: "URL:{#AppName}"; Flags: uninsdeletekey
Root: HKA; Subkey: "Software\Classes\sviniarski"; ValueType: string; ValueName: "URL Protocol"; ValueData: ""
Root: HKA; Subkey: "Software\Classes\sviniarski\DefaultIcon"; ValueType: string; ValueName: ""; ValueData: """{app}\{#AppExe}"",0"
Root: HKA; Subkey: "Software\Classes\sviniarski\shell\open\command"; ValueType: string; ValueName: ""; ValueData: """{app}\{#AppExe}"" ""%1"""

[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\{#AppExe}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#AppExe}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent
