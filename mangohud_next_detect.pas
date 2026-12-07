unit mangohud_next_detect;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, process, IniFiles, StrUtils,
  configmanager, overlay_utils, systemdetector;

type
  TMangoHudBackend = (mhbClassic, mhbNext);

  TMangoHudGlobalMode = (
    mgmDisabled,
    mgmClassic,
    mgmNext,
    mgmConflict
  );

  TMangoNextInstallInfo = record
    ClassicInstalled: Boolean;
    ClassicBinPath: string;
    ClassicVersion: string;
    ClassicLayer64Path: string;
    ClassicLayer32Path: string;
    ClassicConfigPath: string;

    NextInstalled: Boolean;
    NextServerInstalled: Boolean;
    NextBinPath: string;
    NextServerPath: string;
    NextVersion: string;
    NextLib64Path: string;
    NextLib32Path: string;
    NextLib64Exists: Boolean;
    NextLib32Exists: Boolean;
    NextLayer64Path: string;
    NextLayer32Path: string;
    NextLayer64Exists: Boolean;
    NextLayer32Exists: Boolean;
    NextLayersComplete: Boolean;
    NextConfigPath: string;

    FlatpakHostConfigDir: string;
    FlatpakHostDataDir: string;
    EnvironmentDFilePath: string;
    GlobalEnvDMode: TMangoHudGlobalMode;
    LiveSystemdMode: TMangoHudGlobalMode;
    HasSystemdConflict: Boolean;
    HasEnvMismatch: Boolean;

    DBusServiceActivatable: Boolean;
    DBusServiceRunning: Boolean;
    IsWaylandSession: Boolean;
    IsXWaylandLikely: Boolean;
  end;

function NextGetLiveEnv(const AName: string): string;
function NextGetHomeDir: string;
function NextFindExecutable(const AName: string): string;
function NextGetMangoHudYmlPath: string;
function NextGetMangoHudConfPath: string;
function NextGetGoverlayNextProfilesDir: string;
function NextGetEnvironmentDFile: string;

function ParseGlobalEnvLines(const ALines: TStrings): TMangoHudGlobalMode;
function ReadGlobalEnvDMode(out AFilePath: string): TMangoHudGlobalMode;
function ReadLiveSystemdEnvMode(out ARawOutput: string): TMangoHudGlobalMode;

function DetectMangoHudNext(ACheckDBus: Boolean = True;
  ACheckSystemd: Boolean = True): TMangoNextInstallInfo;

function LoadMangoHudBackendPreference: TMangoHudBackend;
procedure SaveMangoHudBackendPreference(ABackend: TMangoHudBackend);

function MangoHudBackendToStr(ABackend: TMangoHudBackend): string;
function MangoHudGlobalModeToStr(AMode: TMangoHudGlobalMode): string;

implementation

{$IFDEF UNIX}
function c_getenv(name: PChar): PChar; cdecl; external 'c' name 'getenv';
{$ENDIF}

function NextGetLiveEnv(const AName: string): string;
{$IFDEF UNIX}
var
  Val: PChar;
begin
  Val := c_getenv(PChar(AName));
  if Val <> nil then
    Result := string(Val)
  else
    Result := '';
end;
{$ELSE}
begin
  Result := GetEnvironmentVariable(AName);
end;
{$ENDIF}

function NextGetHomeDir: string;
begin
  Result := NextGetLiveEnv('HOME');
  if Result = '' then
    Result := ExcludeTrailingPathDelimiter(GetUserDir);
end;

function NextFindExecutable(const AName: string): string;
var
  PathEnv, HomeDir: string;
  Dirs: TStringArray;
  Candidate: string;
  i: Integer;
begin
  Result := '';
  if Trim(AName) = '' then
    Exit;

  PathEnv := NextGetLiveEnv('PATH');
  if PathEnv <> '' then
  begin
    Dirs := PathEnv.Split([':']);
    for i := 0 to High(Dirs) do
    begin
      if Trim(Dirs[i]) = '' then Continue;
      Candidate := IncludeTrailingPathDelimiter(Dirs[i]) + AName;
      if FileExists(Candidate) then
        Exit(Candidate);
    end;
  end;

  HomeDir := NextGetHomeDir;
  for Candidate in [
    IncludeTrailingPathDelimiter(HomeDir) + '.local/bin/' + AName,
    '/usr/local/bin/' + AName,
    '/usr/bin/' + AName,
    '/bin/' + AName
  ] do
  begin
    if FileExists(Candidate) then
      Exit(Candidate);
  end;
end;

function NextGetMangoHudYmlPath: string;
begin
  Result := IncludeTrailingPathDelimiter(TConfigManager.GetHostConfigDir) +
    'MangoHud' + PathDelim + 'MangoHud.yml';
end;

function NextGetMangoHudConfPath: string;
begin
  Result := IncludeTrailingPathDelimiter(TConfigManager.GetHostConfigDir) +
    'MangoHud' + PathDelim + 'MangoHud.conf';
end;

function NextGetGoverlayNextProfilesDir: string;
begin
  Result := IncludeTrailingPathDelimiter(TConfigManager.GetGoverlayFolder) +
    'next_profiles';
end;

function NextGetEnvironmentDFile: string;
var
  HostCfg: string;
begin
  HostCfg := TConfigManager.GetHostConfigDir;
  Result := IncludeTrailingPathDelimiter(HostCfg) +
    'environment.d' + PathDelim + 'mangohud.conf';
end;

function RunQuickCommandCapture(const AExecutable: string;
  const AArgs: array of string; out AOutput: string; out AExitCode: Integer): Boolean;
var
  Proc: TProcess;
  Stream: TMemoryStream;
  Buf: array[0..2047] of Byte;
  BytesRead: LongInt;
  SL: TStringList;
  i: Integer;
begin
  Result := False;
  AOutput := '';
  AExitCode := -1;
  if (AExecutable = '') or (not FileExists(AExecutable)) then
    Exit;

  Proc := TProcess.Create(nil);
  Stream := TMemoryStream.Create;
  SL := TStringList.Create;
  try
    Proc.Executable := AExecutable;
    for i := Low(AArgs) to High(AArgs) do
      Proc.Parameters.Add(AArgs[i]);
    Proc.Options := [poUsePipes, poStderrToOutPut];
    try
      Proc.Execute;
      while Proc.Running do
      begin
        while Proc.Output.NumBytesAvailable > 0 do
        begin
          BytesRead := Proc.Output.Read(Buf[0], SizeOf(Buf));
          if BytesRead > 0 then
            Stream.Write(Buf[0], BytesRead)
          else
            Break;
        end;
        Sleep(5);
      end;
      repeat
        BytesRead := Proc.Output.Read(Buf[0], SizeOf(Buf));
        if BytesRead > 0 then
          Stream.Write(Buf[0], BytesRead);
      until BytesRead <= 0;

      AExitCode := Proc.ExitStatus;
      Stream.Position := 0;
      SL.LoadFromStream(Stream);
      AOutput := Trim(SL.Text);
      Result := True;
    except
      Result := False;
    end;
  finally
    SL.Free;
    Stream.Free;
    Proc.Free;
  end;
end;

function ParseLayerLibraryPath(const AJsonFile: string): string;
var
  SL: TStringList;
  Line, TrimLine, KeyPart, ValPart: string;
  i, ColonPos: Integer;
begin
  Result := '';
  if not FileExists(AJsonFile) then
    Exit;
  SL := TStringList.Create;
  try
    try
      SL.LoadFromFile(AJsonFile);
      for i := 0 to SL.Count - 1 do
      begin
        Line := SL[i];
        if Pos('library_path', Line) > 0 then
        begin
          ColonPos := Pos(':', Line);
          if ColonPos > 0 then
          begin
            KeyPart := Trim(Copy(Line, 1, ColonPos - 1));
            ValPart := Trim(Copy(Line, ColonPos + 1, MaxInt));
            if Pos('library_path', KeyPart) > 0 then
            begin
              ValPart := StringReplace(ValPart, '"', '', [rfReplaceAll]);
              ValPart := StringReplace(ValPart, ',', '', [rfReplaceAll]);
              Result := Trim(ValPart);
              Exit;
            end;
          end;
        end;
      end;
    except
      Result := '';
    end;
  finally
    SL.Free;
  end;
end;

function FindFirstExistingFile(const ACandidates: array of string): string;
var
  i: Integer;
begin
  Result := '';
  for i := Low(ACandidates) to High(ACandidates) do
  begin
    if (ACandidates[i] <> '') and FileExists(ACandidates[i]) then
      Exit(ACandidates[i]);
  end;
end;

function ParseGlobalEnvLines(const ALines: TStrings): TMangoHudGlobalMode;
var
  i, EqPos: Integer;
  Line, Key, Val: string;
  HasClassic, HasNext: Boolean;
begin
  HasClassic := False;
  HasNext := False;
  if ALines <> nil then
  begin
    for i := 0 to ALines.Count - 1 do
    begin
      Line := Trim(ALines[i]);
      if (Line = '') or (Line[1] = '#') then
        Continue;
      EqPos := Pos('=', Line);
      if EqPos <= 0 then
        Continue;
      Key := Trim(Copy(Line, 1, EqPos - 1));
      Val := Trim(Copy(Line, EqPos + 1, MaxInt));
      if Key = 'MANGOHUD' then
        HasClassic := (Val = '1') or SameText(Val, 'true')
      else if Key = 'MANGOHUD_NEXT' then
        HasNext := (Val = '1') or SameText(Val, 'true');
    end;
  end;

  if HasClassic and HasNext then
    Result := mgmConflict
  else if HasNext then
    Result := mgmNext
  else if HasClassic then
    Result := mgmClassic
  else
    Result := mgmDisabled;
end;

function ReadGlobalEnvDMode(out AFilePath: string): TMangoHudGlobalMode;
var
  SL: TStringList;
begin
  AFilePath := NextGetEnvironmentDFile;
  Result := mgmDisabled;
  if not FileExists(AFilePath) then
    Exit;
  SL := TStringList.Create;
  try
    try
      SL.LoadFromFile(AFilePath);
      Result := ParseGlobalEnvLines(SL);
    except
      Result := mgmDisabled;
    end;
  finally
    SL.Free;
  end;
end;

function ReadLiveSystemdEnvMode(out ARawOutput: string): TMangoHudGlobalMode;
var
  SystemctlBin: string;
  ExitCode: Integer;
  SL: TStringList;
begin
  ARawOutput := '';
  Result := mgmDisabled;
  if NextGetLiveEnv('GOVERLAY_TEST') = '1' then
    Exit;
  SystemctlBin := NextFindExecutable('systemctl');
  if SystemctlBin = '' then
    Exit;
  if RunQuickCommandCapture(SystemctlBin, ['--user', 'show-environment'], ARawOutput, ExitCode) and
     (ExitCode = 0) then
  begin
    SL := TStringList.Create;
    try
      SL.Text := ARawOutput;
      Result := ParseGlobalEnvLines(SL);
    finally
      SL.Free;
    end;
  end;
end;

function DetectVersionOutput(const ABinPath: string): string;
var
  OutTxt, Line: string;
  ExitCode, i: Integer;
  SL: TStringList;
begin
  Result := '';
  if ABinPath = '' then
    Exit;
  if NextGetLiveEnv('GOVERLAY_TEST') = '1' then
    Exit('detected');
  if RunQuickCommandCapture(ABinPath, ['--version'], OutTxt, ExitCode) then
  begin
    SL := TStringList.Create;
    try
      SL.Text := OutTxt;
      for i := 0 to SL.Count - 1 do
      begin
        Line := Trim(SL[i]);
        if Line <> '' then
          Exit(Line);
      end;
    finally
      SL.Free;
    end;
  end;
end;

function DetectMangoHudNext(ACheckDBus: Boolean;
  ACheckSystemd: Boolean): TMangoNextInstallInfo;
var
  HomeDir, HostData, HostConfig, UserLayerDir, DbusAddr, RawOut, BusctlBin: string;
  ExitCode: Integer;
  WaylandDisp, DisplayVar, SessionType: string;
begin
  Result := Default(TMangoNextInstallInfo);
  HomeDir := NextGetHomeDir;
  HostConfig := TConfigManager.GetHostConfigDir;
  HostData := TConfigManager.GetHostDataDir;
  UserLayerDir := IncludeTrailingPathDelimiter(HostData) + 'vulkan' + PathDelim + 'implicit_layer.d' + PathDelim;

  Result.FlatpakHostConfigDir := HostConfig;
  Result.FlatpakHostDataDir := HostData;
  Result.ClassicConfigPath := NextGetMangoHudConfPath;
  Result.NextConfigPath := NextGetMangoHudYmlPath;
  Result.EnvironmentDFilePath := NextGetEnvironmentDFile;

  // Classic binary & layers
  Result.ClassicBinPath := NextFindExecutable('mangohud');
  Result.ClassicInstalled := Result.ClassicBinPath <> '';
  Result.ClassicLayer64Path := FindFirstExistingFile([
    UserLayerDir + 'MangoHud.x86_64.json',
    IncludeTrailingPathDelimiter(HomeDir) + '.local/share/vulkan/implicit_layer.d/MangoHud.x86_64.json',
    '/usr/share/vulkan/implicit_layer.d/MangoHud.x86_64.json',
    '/usr/local/share/vulkan/implicit_layer.d/MangoHud.x86_64.json',
    '/etc/vulkan/implicit_layer.d/MangoHud.x86_64.json'
  ]);
  Result.ClassicLayer32Path := FindFirstExistingFile([
    UserLayerDir + 'MangoHud.x86.json',
    IncludeTrailingPathDelimiter(HomeDir) + '.local/share/vulkan/implicit_layer.d/MangoHud.x86.json',
    '/usr/share/vulkan/implicit_layer.d/MangoHud.x86.json',
    '/usr/local/share/vulkan/implicit_layer.d/MangoHud.x86.json',
    '/etc/vulkan/implicit_layer.d/MangoHud.x86.json'
  ]);
  if Result.ClassicInstalled then
    Result.ClassicVersion := DetectVersionOutput(Result.ClassicBinPath);

  // MangoHud-next binaries
  Result.NextBinPath := NextFindExecutable('mangohud-next');
  Result.NextServerPath := NextFindExecutable('mangohud-server');
  Result.NextInstalled := Result.NextBinPath <> '';
  Result.NextServerInstalled := Result.NextServerPath <> '';
  if Result.NextInstalled then
    Result.NextVersion := DetectVersionOutput(Result.NextBinPath);

  // MangoHud-next Vulkan implicit layers
  Result.NextLayer64Path := FindFirstExistingFile([
    UserLayerDir + 'MangoHud-next.x86_64.json',
    IncludeTrailingPathDelimiter(HomeDir) + '.local/share/vulkan/implicit_layer.d/MangoHud-next.x86_64.json',
    '/usr/share/vulkan/implicit_layer.d/MangoHud-next.x86_64.json',
    '/usr/local/share/vulkan/implicit_layer.d/MangoHud-next.x86_64.json',
    '/etc/vulkan/implicit_layer.d/MangoHud-next.x86_64.json'
  ]);
  Result.NextLayer32Path := FindFirstExistingFile([
    UserLayerDir + 'MangoHud-next.x86.json',
    IncludeTrailingPathDelimiter(HomeDir) + '.local/share/vulkan/implicit_layer.d/MangoHud-next.x86.json',
    '/usr/share/vulkan/implicit_layer.d/MangoHud-next.x86.json',
    '/usr/local/share/vulkan/implicit_layer.d/MangoHud-next.x86.json',
    '/etc/vulkan/implicit_layer.d/MangoHud-next.x86.json'
  ]);
  Result.NextLayer64Exists := Result.NextLayer64Path <> '';
  Result.NextLayer32Exists := Result.NextLayer32Path <> '';

  // Next libraries (resolve from layer JSON first, then standard paths)
  if Result.NextLayer64Exists then
    Result.NextLib64Path := ParseLayerLibraryPath(Result.NextLayer64Path);
  if (Result.NextLib64Path = '') or (not FileExists(Result.NextLib64Path)) then
    Result.NextLib64Path := FindFirstExistingFile([
      IncludeTrailingPathDelimiter(HomeDir) + '.local/lib/mangohud/libMangoHud-next.so',
      '/usr/lib/mangohud/libMangoHud-next.so',
      '/usr/lib64/mangohud/libMangoHud-next.so',
      '/usr/lib/x86_64-linux-gnu/mangohud/libMangoHud-next.so',
      '/usr/local/lib/mangohud/libMangoHud-next.so'
    ]);
  Result.NextLib64Exists := (Result.NextLib64Path <> '') and FileExists(Result.NextLib64Path);

  if Result.NextLayer32Exists then
    Result.NextLib32Path := ParseLayerLibraryPath(Result.NextLayer32Path);
  if (Result.NextLib32Path = '') or (not FileExists(Result.NextLib32Path)) then
    Result.NextLib32Path := FindFirstExistingFile([
      IncludeTrailingPathDelimiter(HomeDir) + '.local/lib32/mangohud/libMangoHud-next.so',
      '/usr/lib32/mangohud/libMangoHud-next.so',
      '/usr/lib/i386-linux-gnu/mangohud/libMangoHud-next.so'
    ]);
  Result.NextLib32Exists := (Result.NextLib32Path <> '') and FileExists(Result.NextLib32Path);

  Result.NextLayersComplete := Result.NextLayer64Exists and Result.NextLib64Exists and
    ((not Result.NextLayer32Exists) or Result.NextLib32Exists);

  // Global environment.d and live systemd state
  Result.GlobalEnvDMode := ReadGlobalEnvDMode(Result.EnvironmentDFilePath);
  if ACheckSystemd then
  begin
    Result.LiveSystemdMode := ReadLiveSystemdEnvMode(RawOut);
    Result.HasSystemdConflict := Result.LiveSystemdMode = mgmConflict;
    Result.HasEnvMismatch := Result.LiveSystemdMode <> Result.GlobalEnvDMode;
  end
  else
  begin
    Result.LiveSystemdMode := Result.GlobalEnvDMode;
    Result.HasSystemdConflict := Result.GlobalEnvDMode = mgmConflict;
    Result.HasEnvMismatch := False;
  end;

  // D-Bus activation & live service status
  Result.DBusServiceActivatable := FileExists(
    IncludeTrailingPathDelimiter(HostData) + 'dbus-1/services/io.mangohud.socket.service') or
    FileExists('/usr/share/dbus-1/services/io.mangohud.socket.service') or
    FileExists('/usr/local/share/dbus-1/services/io.mangohud.socket.service');

  DbusAddr := NextGetLiveEnv('DBUS_SESSION_BUS_ADDRESS');
  if ACheckDBus and (NextGetLiveEnv('GOVERLAY_TEST') <> '1') and (DbusAddr <> '') then
  begin
    BusctlBin := NextFindExecutable('busctl');
    if BusctlBin <> '' then
    begin
      if RunQuickCommandCapture(BusctlBin, ['--user', 'list', '--acquired'], RawOut, ExitCode) and
         (ExitCode = 0) then
        Result.DBusServiceRunning := Pos('io.mangohud.socket', RawOut) > 0;
    end;
  end;

  // Session type (Wayland / XWayland)
  SessionType := LowerCase(NextGetLiveEnv('XDG_SESSION_TYPE'));
  WaylandDisp := NextGetLiveEnv('WAYLAND_DISPLAY');
  DisplayVar := NextGetLiveEnv('DISPLAY');
  Result.IsWaylandSession := (SessionType = 'wayland') or (WaylandDisp <> '');
  Result.IsXWaylandLikely := Result.IsWaylandSession and (DisplayVar <> '');
end;

function LoadMangoHudBackendPreference: TMangoHudBackend;
var
  Ini: TIniFile;
  Val: string;
begin
  Result := mhbClassic;
  try
    Ini := TIniFile.Create(TConfigManager.GetConfigFilePath);
    try
      Val := LowerCase(Trim(Ini.ReadString('MangoHud', 'Backend', 'classic')));
      if Val = 'next' then
        Result := mhbNext
      else
        Result := mhbClassic;
    finally
      Ini.Free;
    end;
  except
    Result := mhbClassic;
  end;
end;

procedure SaveMangoHudBackendPreference(ABackend: TMangoHudBackend);
var
  Ini: TIniFile;
begin
  try
    TConfigManager.EnsureDirectoryExists(TConfigManager.GetGoverlayFolder);
    Ini := TIniFile.Create(TConfigManager.GetConfigFilePath);
    try
      Ini.WriteString('MangoHud', 'Backend', MangoHudBackendToStr(ABackend));
    finally
      Ini.Free;
    end;
  except
  end;
end;

function MangoHudBackendToStr(ABackend: TMangoHudBackend): string;
begin
  if ABackend = mhbNext then
    Result := 'next'
  else
    Result := 'classic';
end;

function MangoHudGlobalModeToStr(AMode: TMangoHudGlobalMode): string;
begin
  case AMode of
    mgmClassic:  Result := 'Classic (MANGOHUD=1)';
    mgmNext:     Result := 'MangoHud-next (MANGOHUD_NEXT=1)';
    mgmConflict: Result := 'Conflict (MANGOHUD=1 & MANGOHUD_NEXT=1)';
  else
    Result := 'Disabled';
  end;
end;

end.
