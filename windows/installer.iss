; Inno Setup script for the Windows installer. Built by
; .github/workflows/windows-release.yml:
;   iscc /DAppVersion=1.4.0 windows\installer.iss
; Output: build\windows\burner-setup-<version>.exe

#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif

[Setup]
AppId={{5E0F3C0A-8B41-4B3E-9C57-0B0E00000001}
AppName=Peteca
AppVersion={#AppVersion}
AppPublisher=Peteca
DefaultDirName={autopf}\Peteca
DefaultGroupName=Peteca
UninstallDisplayIcon={app}\burner.exe
SetupIconFile=runner\resources\app_icon.ico
OutputDir=..\build\windows
OutputBaseFilename=burner-setup-{#AppVersion}
Compression=lzma2
SolidCompression=yes
ArchitecturesInstallIn64BitMode=x64compatible
PrivilegesRequired=lowest
CloseApplications=yes
RestartApplications=yes
WizardStyle=modern

[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion

[Icons]
Name: "{group}\Peteca"; Filename: "{app}\burner.exe"
Name: "{autodesktop}\Peteca"; Filename: "{app}\burner.exe"; Tasks: desktopicon

[Tasks]
Name: "desktopicon"; Description: "Create a desktop shortcut"; Flags: unchecked

[Run]
Filename: "{app}\burner.exe"; Description: "Start Peteca"; Flags: nowait postinstall skipifsilent
