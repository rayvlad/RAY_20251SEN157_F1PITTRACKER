; Inno Setup script - turns the dist/ folder (made by build_windows.sh) into HotelManagerSetup.exe
[Setup]
AppName=Hotel Reservation and Management System
AppVersion=1.0
DefaultDirName={autopf}\HotelManager
DefaultGroupName=Hotel Manager
OutputBaseFilename=HotelManagerSetup
Compression=lzma
ArchitecturesInstallIn64BitMode=x64compatible

[Files]
Source: "dist\*"; DestDir: "{app}"; Flags: recursesubdirs createallsubdirs

[Icons]
Name: "{group}\Hotel Manager"; Filename: "{app}\bin\hotel.exe"
Name: "{autodesktop}\Hotel Manager"; Filename: "{app}\bin\hotel.exe"

[Run]
Filename: "{app}\bin\hotel.exe"; Description: "Start Hotel Manager"; Flags: nowait postinstall skipifsilent
