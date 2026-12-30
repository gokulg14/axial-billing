; AXIAL Billing Inno Setup 6.7 / 7.x Installer Script
; Installs application binaries only; leaves all shop data directories untouched on uninstall.

#ifndef MyAppVersion
  #define MyAppVersion "0.1.0"
#endif

[Setup]
AppId={{7D9E3A6C-2B8F-4E91-9A5C-4D2F1C3A8B10}
AppName=AXIAL Billing
AppVersion={#MyAppVersion}
AppPublisher=Axial Technologies
DefaultDirName={autopf}\Axial\Billing
DefaultGroupName=AXIAL Billing
AllowNoIcons=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=..\dist
OutputBaseFilename=axial_billing_setup_{#MyAppVersion}
Compression=lzma2/ultra64
SolidCompression=yes
WizardStyle=modern
PrivilegesRequired=admin

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "redist\vc_redist.x64.exe"; DestDir: "{tmp}"; Flags: deleteafterinstall

[Icons]
Name: "{group}\AXIAL Billing"; Filename: "{app}\axial_billing.exe"
Name: "{autodesktop}\AXIAL Billing"; Filename: "{app}\axial_billing.exe"; Tasks: desktopicon

[Run]
Filename: "{tmp}\vc_redist.x64.exe"; Parameters: "/install /quiet /norestart"; StatusMsg: "Installing Microsoft Visual C++ Redistributable (x64)..."; Check: NeedsVcRedist; Flags: waituntilterminated
Filename: "{app}\axial_billing.exe"; Description: "{cm:LaunchProgram,AXIAL Billing}"; Flags: nowait postinstall skipifsilent

[Code]
function NeedsVcRedist: Boolean;
var
  Installed: Cardinal;
begin
  Result := True;
  if RegQueryDWordValue(
    HKEY_LOCAL_MACHINE,
    'SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\x64',
    'Installed',
    Installed
  ) then
    Result := (Installed <> 1);
end;
