unit mangohud_next_activation;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, process, StrUtils,
  {$IFDEF UNIX}
  BaseUnix,
  {$ENDIF}
  configmanager, mangohud_next_detect, mangohud_next_yaml;

type
  // Testability hook for systemctl --user set-environment / unset-environment
  TNextRunSystemctlHook = function(const AArgs: array of string;
    out AOutput: string; out AExitCode: Integer): Boolean;

var
  NextRunSystemctlHook: TNextRunSystemctlHook = nil;

function SetGlobalMangoHudMode(AMode: TMangoHudGlobalMode;
  ASyncSystemd: Boolean; out AMsg: string;
  const AEnvDFileOverride: string = ''): Boolean;

function ResolveSystemdEnvConflict(APreferredMode: TMangoHudGlobalMode;
  out AMsg: string; const AEnvDFileOverride: string = ''): Boolean;

function SyncBlacklistToMangoHudYaml(const ABlacklist: TStrings;
  const AYamlPath: string = ''; ACreateIfMissing: Boolean = False): Boolean;

function LoadBlacklistFromMangoHudYaml(ABlacklist: TStrings;
  const AYamlPath: string = ''): Boolean;

implementation

function RunSystemctlCommand(const AArgs: array of string;
  out AOutput: string; out AExitCode: Integer): Boolean;
var
  SystemctlBin: string;
  Proc: TProcess;
  Stream: TMemoryStream;
  Buf: array[0..2047] of Byte;
  BytesRead: LongInt;
  SL: TStringList;
  i: Integer;
  StartTick: QWord;
begin
  AOutput := '';
  AExitCode := -1;

  if Assigned(NextRunSystemctlHook) then
  begin
    Result := NextRunSystemctlHook(AArgs, AOutput, AExitCode);
    Exit;
  end;

  if NextGetLiveEnv('GOVERLAY_TEST') = '1' then
  begin
    AExitCode := 0;
    Result := True;
    Exit;
  end;

  SystemctlBin := NextFindExecutable('systemctl');
  if SystemctlBin = '' then
  begin
    AOutput := 'systemctl not found on PATH';
    Exit(False);
  end;

  Proc := TProcess.Create(nil);
  Stream := TMemoryStream.Create;
  SL := TStringList.Create;
  try
    Proc.Executable := SystemctlBin;
    for i := Low(AArgs) to High(AArgs) do
      Proc.Parameters.Add(AArgs[i]);
    Proc.Options := [poUsePipes, poStderrToOutPut];
    StartTick := GetTickCount64;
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
        if (GetTickCount64 - StartTick) >= 1500 then
        begin
          Proc.Terminate(1);
          Break;
        end;
        Sleep(10);
      end;
      while Proc.Output.NumBytesAvailable > 0 do
      begin
        BytesRead := Proc.Output.Read(Buf[0], SizeOf(Buf));
        if BytesRead > 0 then
          Stream.Write(Buf[0], BytesRead)
        else
          Break;
      end;
      AExitCode := Proc.ExitStatus;
      Stream.Position := 0;
      SL.LoadFromStream(Stream);
      AOutput := Trim(SL.Text);
      Result := AExitCode = 0;
    except
      on E: Exception do
      begin
        AOutput := E.Message;
        Result := False;
      end;
    end;
  finally
    SL.Free;
    Stream.Free;
    Proc.Free;
  end;
end;

function WriteEnvDAtomic(const AFilePath, AContent: string; out AErrMsg: string): Boolean;
var
  Dir, TmpPath: string;
  SL: TStringList;
begin
  Result := False;
  AErrMsg := '';
  Dir := ExtractFilePath(AFilePath);
  if Dir <> '' then
    TConfigManager.EnsureDirectoryExists(Dir);
  TmpPath := AFilePath + '.tmp.' + IntToStr({$IFDEF UNIX}FpGetpid{$ELSE}GetProcessID{$ENDIF});
  SL := TStringList.Create;
  try
    try
      SL.Text := AContent;
      SL.SaveToFile(TmpPath);
      {$IFDEF UNIX}
      if fpRename(PChar(TmpPath), PChar(AFilePath)) = 0 then
        Result := True
      else
      begin
        AErrMsg := 'Atomic rename failed for ' + AFilePath;
        DeleteFile(TmpPath);
      end;
      {$ELSE}
      if FileExists(AFilePath) then
        DeleteFile(AFilePath);
      Result := RenameFile(TmpPath, AFilePath);
      {$ENDIF}
    except
      on E: Exception do
      begin
        AErrMsg := E.Message;
        if FileExists(TmpPath) then
          DeleteFile(TmpPath);
      end;
    end;
  finally
    SL.Free;
  end;
end;

function SetGlobalMangoHudMode(AMode: TMangoHudGlobalMode;
  ASyncSystemd: Boolean; out AMsg: string;
  const AEnvDFileOverride: string): Boolean;
var
  EnvFile, ErrMsg, SysOut: string;
  SysExit: Integer;
  Ok1, Ok2: Boolean;
begin
  Result := False;
  AMsg := '';

  if AMode = mgmConflict then
  begin
    AMsg := 'Cannot set conflicting global mode (both Classic and Next).';
    Exit(False);
  end;

  if AEnvDFileOverride <> '' then
    EnvFile := AEnvDFileOverride
  else
    EnvFile := NextGetEnvironmentDFile;

  case AMode of
    mgmClassic:
      begin
        if not WriteEnvDAtomic(EnvFile,
          '# Managed by GOverlay (mutually exclusive)' + LineEnding +
          'MANGOHUD=1', ErrMsg) then
        begin
          AMsg := 'Failed to write ' + EnvFile + ': ' + ErrMsg;
          Exit(False);
        end;
        if ASyncSystemd then
        begin
          Ok1 := RunSystemctlCommand(['--user', 'set-environment', 'MANGOHUD=1'], SysOut, SysExit);
          Ok2 := RunSystemctlCommand(['--user', 'unset-environment', 'MANGOHUD_NEXT'], SysOut, SysExit);
          if not (Ok1 and Ok2) then
            AMsg := 'Saved ' + EnvFile + ' (MANGOHUD=1), but systemctl --user sync reported: ' + SysOut
          else
            AMsg := 'Global mode set to Classic (MANGOHUD=1; MANGOHUD_NEXT unset).';
        end
        else
          AMsg := 'Global environment.d updated to Classic (MANGOHUD=1).';
        Result := True;
      end;

    mgmNext:
      begin
        if not WriteEnvDAtomic(EnvFile,
          '# Managed by GOverlay (mutually exclusive)' + LineEnding +
          'MANGOHUD_NEXT=1', ErrMsg) then
        begin
          AMsg := 'Failed to write ' + EnvFile + ': ' + ErrMsg;
          Exit(False);
        end;
        if ASyncSystemd then
        begin
          Ok1 := RunSystemctlCommand(['--user', 'set-environment', 'MANGOHUD_NEXT=1'], SysOut, SysExit);
          Ok2 := RunSystemctlCommand(['--user', 'unset-environment', 'MANGOHUD'], SysOut, SysExit);
          if not (Ok1 and Ok2) then
            AMsg := 'Saved ' + EnvFile + ' (MANGOHUD_NEXT=1), but systemctl --user sync reported: ' + SysOut
          else
            AMsg := 'Global mode set to MangoHud-next (MANGOHUD_NEXT=1; MANGOHUD unset).';
        end
        else
          AMsg := 'Global environment.d updated to MangoHud-next (MANGOHUD_NEXT=1).';
        Result := True;
      end;

    mgmDisabled:
      begin
        if FileExists(EnvFile) and (not DeleteFile(EnvFile)) then
        begin
          AMsg := 'Failed to remove ' + EnvFile;
          Exit(False);
        end;
        if ASyncSystemd then
        begin
          Ok1 := RunSystemctlCommand(['--user', 'unset-environment', 'MANGOHUD', 'MANGOHUD_NEXT'], SysOut, SysExit);
          if not Ok1 then
            AMsg := 'Removed ' + EnvFile + ', but systemctl --user unset reported: ' + SysOut
          else
            AMsg := 'Global MangoHud activation disabled (both MANGOHUD and MANGOHUD_NEXT unset).';
        end
        else
          AMsg := 'Global environment.d configuration removed.';
        Result := True;
      end;
  end;
end;

function ResolveSystemdEnvConflict(APreferredMode: TMangoHudGlobalMode;
  out AMsg: string; const AEnvDFileOverride: string): Boolean;
var
  SysOut: string;
  SysExit: Integer;
begin
  if APreferredMode = mgmConflict then
    APreferredMode := mgmDisabled;
  if APreferredMode <> mgmDisabled then
    RunSystemctlCommand(['--user', 'unset-environment', 'MANGOHUD', 'MANGOHUD_NEXT'], SysOut, SysExit);
  Result := SetGlobalMangoHudMode(APreferredMode, True, AMsg, AEnvDFileOverride);
end;

function SyncBlacklistToMangoHudYaml(const ABlacklist: TStrings;
  const AYamlPath: string; ACreateIfMissing: Boolean): Boolean;
var
  TargetPath, YamlOut, ErrMsg, Entry: string;
  Cfg: TMangoHudNextConfig;
  Errs: TStringList;
  i: Integer;
begin
  Result := False;
  if AYamlPath <> '' then
    TargetPath := AYamlPath
  else
    TargetPath := NextGetMangoHudYmlPath;

  if (not FileExists(TargetPath)) and (not ACreateIfMissing) then
    Exit(True);

  Cfg := nil;
  Errs := nil;
  try
    if FileExists(TargetPath) then
    begin
      if not LoadMangoHudNextConfigFromFile(TargetPath, Cfg, Errs) then
      begin
        FreeAndNil(Cfg);
        FreeAndNil(Errs);
        Exit(False);
      end;
      FreeAndNil(Errs);
    end
    else
    begin
      Cfg := TMangoHudNextConfig.Create;
      Cfg.ResetToDefault;
    end;

    Cfg.Options.HasOptionsBlock := True;
    Cfg.Options.HasBlacklist := True;
    Cfg.Options.Blacklist.Clear;
    if ABlacklist <> nil then
    begin
      for i := 0 to ABlacklist.Count - 1 do
      begin
        Entry := Trim(ABlacklist[i]);
        if Entry <> '' then
          Cfg.Options.Blacklist.Add(Entry);
      end;
    end;

    YamlOut := EmitMangoHudNextYaml(Cfg);
    Result := SaveMangoHudNextYamlAtomic(TargetPath, YamlOut, True, ErrMsg);
  finally
    Cfg.Free;
    Errs.Free;
  end;
end;

function LoadBlacklistFromMangoHudYaml(ABlacklist: TStrings;
  const AYamlPath: string): Boolean;
var
  TargetPath: string;
  Cfg: TMangoHudNextConfig;
  Errs: TStringList;
begin
  Result := False;
  if ABlacklist = nil then
    Exit;
  if AYamlPath <> '' then
    TargetPath := AYamlPath
  else
    TargetPath := NextGetMangoHudYmlPath;

  if not FileExists(TargetPath) then
    Exit(False);

  Cfg := nil;
  Errs := nil;
  try
    if LoadMangoHudNextConfigFromFile(TargetPath, Cfg, Errs) then
    begin
      ABlacklist.Assign(Cfg.Options.Blacklist);
      Result := True;
    end;
  finally
    Cfg.Free;
    Errs.Free;
  end;
end;

end.
