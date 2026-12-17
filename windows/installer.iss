; Instalador do Orações Católicas para Windows (Inno Setup, gratuito).
; Gerado automaticamente pelo GitHub Actions. Para gerar no seu PC:
;   flutter build windows --release
;   "C:\Program Files (x86)\Inno Setup 6\iscc.exe" /DAppVersion=1.1.2 windows\installer.iss

#ifndef AppVersion
  #define AppVersion "1.0.0"
#endif

[Setup]
AppId={{E86C6E45-1C40-4DD6-AAFE-28CF6400F1EE}
AppName=Orações Católicas
AppVersion={#AppVersion}
AppPublisher=Kleber O Messias
DefaultDirName={autopf}\Orações Católicas
DefaultGroupName=Orações Católicas
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
OutputDir=Output
OutputBaseFilename=oracoes-catolicas-instalador
SetupIconFile=runner\resources\app_icon.ico
UninstallDisplayIcon={app}\oracoes_catolicas.exe
Compression=lzma2
SolidCompression=yes
WizardStyle=modern

[Languages]
Name: "brazilianportuguese"; MessagesFile: "compiler:Languages\BrazilianPortuguese.isl"

[Tasks]
Name: "desktopicon"; Description: "Criar atalho na Área de Trabalho"; GroupDescription: "Atalhos:"

[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\Orações Católicas"; Filename: "{app}\oracoes_catolicas.exe"
Name: "{autodesktop}\Orações Católicas"; Filename: "{app}\oracoes_catolicas.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\oracoes_catolicas.exe"; Description: "Abrir o Orações Católicas"; Flags: nowait postinstall skipifsilent
