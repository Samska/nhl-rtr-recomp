; Inno Setup 6 script for NHL Rock the Rink Recompiled.
;
; The installer ships only this project's files plus the psxrecomp and
; recomp-ui sources (staged by tools/make_release.py). It asks for the user's
; own .cue and then runs install.ps1, which rebuilds the game from that disc.
; No game data is ever packaged.
;
; Build (from the repository root):
;   python tools/make_release.py --version 0.1.0 --out dist
;   iscc /DAppVersion=0.1.0 installer\nhl-rtr-recomp.iss

#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif
#ifndef SourceDir
  #define SourceDir "..\dist\nhl-rtr-recomp-" + AppVersion
#endif
#define AppName "NHL Rock the Rink Recompiled"
#define ShortcutName "NHL Rock the Rink (Recomp)"
#define ExeName "NHL_Rock_the_Rink_Recompiled.exe"
#define DiscCue "disc\NHL Rock the Rink.cue"

[Setup]
AppId={{5CE4C5B0-E866-4507-826D-D0FE7105113D}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher=nhl-rtr-recomp contributors
AppPublisherURL=https://github.com/Samska/nhl-rtr-recomp
AppSupportURL=https://github.com/Samska/nhl-rtr-recomp/issues
AppUpdatesURL=https://github.com/Samska/nhl-rtr-recomp/releases
DefaultDirName={%USERPROFILE}\Games\nhl-rtr-recomp
UsePreviousAppDir=yes
DirExistsWarning=no
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
InfoBeforeFile=before-install.txt
LicenseFile={#SourceDir}\LICENSE
OutputDir=..\dist
OutputBaseFilename=NHL-Rock-the-Rink-Recomp-Setup-{#AppVersion}
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
UninstallDisplayName={#AppName}
UninstallDisplayIcon={app}\build-release\{#ExeName}

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[InstallDelete]
; Updates replace the framework sources and the recompiled code completely.
Type: filesandordirs; Name: "{app}\psxrecomp"
Type: filesandordirs; Name: "{app}\recomp-ui"
Type: filesandordirs; Name: "{app}\generated"

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: recursesubdirs createallsubdirs ignoreversion

[Icons]
Name: "{autoprograms}\{#ShortcutName}"; Filename: "{app}\build-release\{#ExeName}"; \
  Parameters: "--game game.toml --disc ""{app}\{#DiscCue}"""; WorkingDir: "{app}\build-release"
Name: "{autoprograms}\Rebuild {#ShortcutName}"; Filename: "{app}\Install.bat"; WorkingDir: "{app}"

[UninstallDelete]
; Everything the build made. Memory cards in {app}\saves are kept.
Type: filesandordirs; Name: "{app}\generated"
Type: filesandordirs; Name: "{app}\build-release"
Type: filesandordirs; Name: "{app}\disc"
Type: files; Name: "{userdesktop}\{#ShortcutName}.lnk"

[Code]
var
  DiscPage: TInputFileWizardPage;

procedure InitializeWizard;
begin
  DiscPage := CreateInputFilePage(wpSelectDir,
    'Your game disc',
    'Select your own NHL Rock the Rink (USA) dump.',
    'The game is rebuilt on this PC from your own disc; nothing from the game is downloaded. ' +
    'Select the .cue file of your NHL Rock the Rink (USA, SLUS-01085) dump. Its .bin file ' +
    'must be in the same folder.' + #13#10#13#10 +
    'When updating, you can leave this empty to reuse the disc from the previous install.');
  DiscPage.Add('CUE sheet (.cue):', 'CUE sheet (*.cue)|*.cue', '.cue');
  DiscPage.Values[0] := GetPreviousData('Disc', '');
end;

procedure RegisterPreviousData(PreviousDataKey: Integer);
begin
  SetPreviousData(PreviousDataKey, 'Disc', DiscPage.Values[0]);
end;

function PreviousDisc: String;
begin
  Result := ExpandConstant('{app}\{#DiscCue}');
end;

function NextButtonClick(CurPageID: Integer): Boolean;
var
  Cue: String;
begin
  Result := True;
  if CurPageID <> DiscPage.ID then
    Exit;
  Cue := Trim(DiscPage.Values[0]);
  if (Cue = '') and FileExists(PreviousDisc) then
    Exit;
  if (Cue = '') or (not FileExists(Cue)) or (CompareText(ExtractFileExt(Cue), '.cue') <> 0) then
  begin
    MsgBox('Select the .cue file of your NHL Rock the Rink (USA) dump.', mbError, MB_OK);
    Result := False;
  end;
end;

function UpdateReadyMemo(Space, NewLine, MemoUserInfoInfo, MemoDirInfo, MemoTypeInfo,
  MemoComponentsInfo, MemoGroupInfo, MemoTasksInfo: String): String;
var
  Cue: String;
begin
  Cue := Trim(DiscPage.Values[0]);
  if Cue = '' then
    Cue := PreviousDisc + ' (previous install)';
  Result := MemoDirInfo + NewLine + NewLine +
    'Game disc:' + NewLine + Space + Cue + NewLine + NewLine +
    'After copying the files, a console window builds the game from your disc ' +
    '(about 10 to 60 minutes). Keep it open until it says "Done!".';
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  Params, Cue: String;
  ResultCode: Integer;
begin
  if CurStep <> ssPostInstall then
    Exit;
  Cue := Trim(DiscPage.Values[0]);
  Params := '';
  if Cue <> '' then
    Params := ' -Disc "' + Cue + '"';
  WizardForm.StatusLabel.Caption :=
    'Building the game from your disc. Follow the progress in the console window (10 to 60 minutes)...';
  WizardForm.FilenameLabel.Caption := '';
  // cmd /c ""bat" -Disc "cue"": cmd strips the outer pair of quotes.
  if not Exec(ExpandConstant('{cmd}'),
      '/c ""' + ExpandConstant('{app}\Install.bat') + '"' + Params + '"',
      ExpandConstant('{app}'), SW_SHOW, ewWaitUntilTerminated, ResultCode) then
    ResultCode := -1;
  if ResultCode <> 0 then
    MsgBox('The game build did not finish (exit code ' + IntToStr(ResultCode) + ').' + #13#10#13#10 +
      'The console window showed the reason. Fix it, then run "Rebuild {#ShortcutName}" ' +
      'from the Start menu, or run this installer again.', mbError, MB_OK);
end;
