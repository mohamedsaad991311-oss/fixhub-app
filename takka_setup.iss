#ifndef MyAppVersion
  #define MyAppVersion "1.0.30"
#endif
[Setup]
AppName=تكة - TAKKA
AppVersion={#MyAppVersion}
DefaultDirName={autopf}\TAKKA
DefaultGroupName=TAKKA
OutputBaseFilename=TAKKA-Setup
SetupIconFile=windows\runner\resources\app_icon.ico
Compression=lzma
SolidCompression=yes

[Files]
Source: "build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autodesktop}\TAKKA"; Filename: "{app}\TAKKA.exe"
Name: "{group}\TAKKA"; Filename: "{app}\TAKKA.exe"