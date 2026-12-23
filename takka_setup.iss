[Setup]
AppName=تكة - TAKKA
AppVersion=1.0.0
DefaultDirName={autopf}\TAKKA
DefaultGroupName=TAKKA
OutputBaseFilename=TAKKA-Setup
SetupIconFile=E:\fixhub_app\windows\runner\resources\app_icon.ico
Compression=lzma
SolidCompression=yes

[Files]
Source: "E:\fixhub_app\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autodesktop}\TAKKA"; Filename: "{app}\TAKKA.exe"
Name: "{group}\TAKKA"; Filename: "{app}\TAKKA.exe"