#ifndef AppVersion
  #define AppVersion "0.1.0"
#endif

[Setup]
AppId={{7D74B7B2-6F9C-4E19-9D5E-8B53E9A21F10}
AppName=Phone Backup (USB)
AppVersion={#AppVersion}
AppPublisher=rakshi1701
AppPublisherURL=https://github.com/rakshi1701/mobile-backup
DefaultDirName={autopf}\Phone Backup (USB)
DefaultGroupName=Phone Backup (USB)
DisableProgramGroupPage=yes
OutputDir=..\build
OutputBaseFilename=PhoneBackupUSB-Setup-{#AppVersion}
Compression=lzma2
SolidCompression=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
UninstallDisplayName=Phone Backup (USB)
WizardStyle=modern

[Tasks]
Name: "desktopicon"; Description: "Create a &desktop shortcut"; GroupDescription: "Additional shortcuts:"; Flags: unchecked

[Files]
Source: "dist\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\Phone Backup (USB)"; Filename: "{app}\PhoneBackupUSB.exe"
Name: "{autodesktop}\Phone Backup (USB)"; Filename: "{app}\PhoneBackupUSB.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\PhoneBackupUSB.exe"; Description: "Launch Phone Backup (USB)"; Flags: nowait postinstall skipifsilent
