; Inno Setup 6 script for NHL Rock the Rink Recompiled.
;
; Packs the folder that scripts\package_release.ps1 stages from a finished
; build. It holds the recompiled game program but no disc data: the game asks
; for the player's own .cue the first time it runs. Build it with
; scripts\package_release.ps1, which passes AppVersion, StageDir and OutDir.

#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif
#ifndef StageDir
  #define StageDir "..\dist\stage\NHL Rock the Rink Recomp"
#endif
#ifndef OutDir
  #define OutDir "..\dist"
#endif
#define AppName "NHL Rock the Rink Recompiled"
#define ShortcutName "NHL Rock the Rink (Recomp)"
#define ExeName "NHL_Rock_the_Rink_Recompiled.exe"

[Setup]
AppId={{5CE4C5B0-E866-4507-826D-D0FE7105113D}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher=nhl-rtr-recomp contributors
AppPublisherURL=https://github.com/Samska/nhl-rtr-recomp
AppSupportURL=https://github.com/Samska/nhl-rtr-recomp/issues
AppUpdatesURL=https://github.com/Samska/nhl-rtr-recomp/releases
; Per-user install (no admin): {autopf} is %LOCALAPPDATA%\Programs, which the
; game can write to (settings, disc choice, memory cards, overlay cache).
PrivilegesRequired=lowest
DefaultDirName={autopf}\NHL Rock the Rink Recomp
DisableProgramGroupPage=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
InfoBeforeFile={#StageDir}\START_HERE.txt
OutputDir={#OutDir}
OutputBaseFilename=NHL-Rock-the-Rink-Recomp-Setup-v{#AppVersion}
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
UninstallDisplayName={#AppName}
UninstallDisplayIcon={app}\{#ExeName}

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "Create a desktop shortcut"; GroupDescription: "Shortcuts:"

[Files]
Source: "{#StageDir}\*"; DestDir: "{app}"; Excludes: "\settings.toml,\mods\state.toml"; \
  Flags: recursesubdirs createallsubdirs ignoreversion
; Defaults only on a first install: an update keeps the player's settings and mod choices.
Source: "{#StageDir}\settings.toml"; DestDir: "{app}"; Flags: onlyifdoesntexist uninsneveruninstall
Source: "{#StageDir}\mods\state.toml"; DestDir: "{app}\mods"; Flags: onlyifdoesntexist uninsneveruninstall

[Icons]
Name: "{autoprograms}\{#ShortcutName}"; Filename: "{app}\{#ExeName}"; WorkingDir: "{app}"
Name: "{autodesktop}\{#ShortcutName}"; Filename: "{app}\{#ExeName}"; WorkingDir: "{app}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#ExeName}"; WorkingDir: "{app}"; Description: "Play now (asks for your .cue the first time)"; \
  Flags: postinstall nowait skipifsilent

[UninstallDelete]
; Files the game writes beside itself. Memory cards in {app}\saves and settings.toml are kept.
Type: filesandordirs; Name: "{app}\cache"
Type: files; Name: "{app}\disc.cfg"
Type: files; Name: "{app}\*.log"
Type: files; Name: "{app}\psx_*.json"
Type: files; Name: "{app}\psx_crash.txt"
