unit mangohud_next_dbus;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, process, fpjson, jsonparser, StrUtils, Math,
  {$IFDEF UNIX}
  BaseUnix,
  {$ENDIF}
  mangohud_next_detect;

const
  MANGOHUD_DBUS_SERVICE   = 'io.mangohud.socket';
  MANGOHUD_DBUS_PATH      = '/io/mangohud/socket';
  MANGOHUD_DBUS_INTERFACE = 'io.mangohud.socket1';
  DEFAULT_DBUS_TIMEOUT_MS = 800;

type
  TNextMetricValue = record
    Key: string;
    HasValue: Boolean; // False => JSON null (present key, unavailable sensor)
    IsString: Boolean;
    IsNumber: Boolean;
    IsArray: Boolean;
    NumValue: Double;
    IntValue: Int64;
    StrValue: string;
    UnitText: string;
    StatusCode: string;
    HasScale: Boolean;
    Scale: Double;
    HasMin: Boolean;
    MinVal: Double;
    HasMax: Boolean;
    MaxVal: Double;
    HasAvg: Boolean;
    AvgVal: Double;
  end;

  TNextMetricValueArray = array of TNextMetricValue;

  TNextGpuSnapshot = record
    GroupKey: string; // e.g. GPU0
    Index: Integer;
    Name: string;
    HasPollingFlag: Boolean;
    PollingActive: Boolean;
    Metrics: TNextMetricValueArray;
  end;

  TNextCpuCoreSnapshot = record
    GroupKey: string; // e.g. CPU0
    CoreIndex: Integer;
    Metrics: TNextMetricValueArray;
  end;

  TNextSystemSnapshot = record
    Valid: Boolean;
    TimestampMs: QWord;
    RawJson: string;
    Gpus: array of TNextGpuSnapshot;
    CpuMetrics: TNextMetricValueArray;
    CpuCores: array of TNextCpuCoreSnapshot;
    RamMetrics: TNextMetricValueArray;
    HwStatsMetrics: TNextMetricValueArray;
    SensorMetrics: TNextMetricValueArray;
  end;

  TNextClientGpuSnapshot = record
    GroupKey: string; // e.g. GPU0
    Metrics: TNextMetricValueArray;
  end;

  TNextClientSnapshot = record
    Pid: Int64;
    Metrics: TNextMetricValueArray;
    Gpus: array of TNextClientGpuSnapshot;
  end;

  TNextClientsSnapshot = record
    Valid: Boolean;
    TimestampMs: QWord;
    RawJson: string;
    Clients: array of TNextClientSnapshot;
  end;

  TNextHardwareStatsState = record
    Paused: Boolean;
    DurationS: Double;
    TotalSamples: QWord;
    ActiveSensors: QWord;
    CsvEnabled: Boolean;
    CsvActive: Boolean;
    CsvPath: string;
    CsvRows: QWord;
  end;

  TNextBenchmarkClientState = record
    Pid: Int64;
    AppName: string;
    Focused: Boolean;
    Paused: Boolean;
    Frames: QWord;
    DurationS: Double;
    HasFpsAvg: Boolean;
    FpsAvg: Double;
    HasFpsMin: Boolean;
    FpsMin: Double;
    HasFpsMax: Boolean;
    FpsMax: Double;
    HasFps1Low: Boolean;
    Fps1Low: Double;
    HasFps01Low: Boolean;
    Fps01Low: Double;
    FrameCsvActive: Boolean;
    FrameCsvPath: string;
    CsvRows: QWord;
  end;

  TNextStatsState = record
    Valid: Boolean;
    RawJson: string;
    HudPosition: string;
    Hardware: TNextHardwareStatsState;
    BenchmarkEnabled: Boolean;
    BenchmarkPaused: Boolean;
    FrameCsvEnabled: Boolean;
    Clients: array of TNextBenchmarkClientState;
  end;

  // Testability hook for headless/mock D-Bus unit testing without session bus
  TNextDBusCallHook = function(const AMethod: string;
    const AArgs: array of string; out AOutPayload: string;
    out AErrMsg: string): Boolean;

var
  NextDBusCallHook: TNextDBusCallHook = nil;

function NextDBusGetSystemJson(out AJson: string; out AErrMsg: string;
  ATimeoutMs: Integer = DEFAULT_DBUS_TIMEOUT_MS): Boolean;
function NextDBusGetClientsJson(out AJson: string; out AErrMsg: string;
  ATimeoutMs: Integer = DEFAULT_DBUS_TIMEOUT_MS): Boolean;
function NextDBusGetSystem(out ASnapshot: TNextSystemSnapshot; out AErrMsg: string;
  ATimeoutMs: Integer = DEFAULT_DBUS_TIMEOUT_MS): Boolean;
function NextDBusGetClients(out ASnapshot: TNextClientsSnapshot; out AErrMsg: string;
  ATimeoutMs: Integer = DEFAULT_DBUS_TIMEOUT_MS): Boolean;
function NextDBusHideHud(AHidden: Boolean; out AErrMsg: string;
  ATimeoutMs: Integer = DEFAULT_DBUS_TIMEOUT_MS): Boolean;
function NextDBusToggleHud(out ANowHidden: Boolean; out AErrMsg: string;
  ATimeoutMs: Integer = DEFAULT_DBUS_TIMEOUT_MS): Boolean;
function NextDBusSetOption(const AKey, AValue: string; out AErrMsg: string;
  ATimeoutMs: Integer = DEFAULT_DBUS_TIMEOUT_MS): Boolean;

function NextDBusResetStats(out AErrMsg: string;
  ATimeoutMs: Integer = DEFAULT_DBUS_TIMEOUT_MS): Boolean;
function NextDBusResetSensorMetrics(out AErrMsg: string;
  ATimeoutMs: Integer = DEFAULT_DBUS_TIMEOUT_MS): Boolean;
function NextDBusResetFpsMetrics(out AErrMsg: string;
  ATimeoutMs: Integer = DEFAULT_DBUS_TIMEOUT_MS): Boolean;
function NextDBusPauseStats(APaused: Boolean; out AErrMsg: string;
  ATimeoutMs: Integer = DEFAULT_DBUS_TIMEOUT_MS): Boolean;
function NextDBusResumeStats(out AErrMsg: string;
  ATimeoutMs: Integer = DEFAULT_DBUS_TIMEOUT_MS): Boolean;
function NextDBusTogglePauseStats(out ANowPaused: Boolean; out AErrMsg: string;
  ATimeoutMs: Integer = DEFAULT_DBUS_TIMEOUT_MS): Boolean;
function NextDBusPauseSensorStats(APaused: Boolean; out AErrMsg: string;
  ATimeoutMs: Integer = DEFAULT_DBUS_TIMEOUT_MS): Boolean;
function NextDBusPauseBenchmark(APaused: Boolean; out AErrMsg: string;
  ATimeoutMs: Integer = DEFAULT_DBUS_TIMEOUT_MS): Boolean;
function NextDBusGetStatsStateJson(out AJson: string; out AErrMsg: string;
  ATimeoutMs: Integer = DEFAULT_DBUS_TIMEOUT_MS): Boolean;
function NextDBusGetStatsState(out AState: TNextStatsState; out AErrMsg: string;
  ATimeoutMs: Integer = DEFAULT_DBUS_TIMEOUT_MS): Boolean;
function NextDBusReloadCfg(out AReloaded: Boolean; out AErrMsg: string;
  ATimeoutMs: Integer = DEFAULT_DBUS_TIMEOUT_MS): Boolean;
function NextDBusToggleHudPosition(out ANewPosition: string; out AErrMsg: string;
  ATimeoutMs: Integer = DEFAULT_DBUS_TIMEOUT_MS): Boolean;
function NextDBusStartLogging(out AActive: Boolean; out AErrMsg: string;
  ATimeoutMs: Integer = DEFAULT_DBUS_TIMEOUT_MS): Boolean;
function NextDBusStopLogging(out AStopped: Boolean; out AErrMsg: string;
  ATimeoutMs: Integer = DEFAULT_DBUS_TIMEOUT_MS): Boolean;
function NextDBusToggleLogging(out ANowActive: Boolean; out AErrMsg: string;
  ATimeoutMs: Integer = DEFAULT_DBUS_TIMEOUT_MS): Boolean;

function ParseSystemJson(const AJson: string; out ASnapshot: TNextSystemSnapshot;
  out AErrMsg: string): Boolean;
function ParseClientsJson(const AJson: string; out ASnapshot: TNextClientsSnapshot;
  out AErrMsg: string): Boolean;
function ParseStatsStateJson(const AJson: string; out AState: TNextStatsState;
  out AErrMsg: string): Boolean;

function FindSnapshotMetric(const AMetrics: array of TNextMetricValue;
  const AKey: string; out AValue: TNextMetricValue): Boolean;
function FormatMetricSnapshotValue(const AValue: TNextMetricValue;
  APrecision: Integer = 1): string;

implementation

function RunProcessBounded(const AExecutable: string;
  const AArgs: array of string; ATimeoutMs: Integer;
  out AStdout: string; out AExitCode: Integer; out ATimedOut: Boolean): Boolean;
var
  Proc: TProcess;
  Stream: TMemoryStream;
  Buf: array[0..4095] of Byte;
  BytesRead: LongInt;
  StartTick, Elapsed: QWord;
  SL: TStringList;
  i: Integer;
begin
  Result := False;
  AStdout := '';
  AExitCode := -1;
  ATimedOut := False;

  if (AExecutable = '') or (not FileExists(AExecutable)) then
    Exit;

  if ATimeoutMs <= 0 then
    ATimeoutMs := DEFAULT_DBUS_TIMEOUT_MS;

  Proc := TProcess.Create(nil);
  Stream := TMemoryStream.Create;
  SL := TStringList.Create;
  try
    Proc.Executable := AExecutable;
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
        Elapsed := GetTickCount64 - StartTick;
        if Elapsed >= QWord(ATimeoutMs) then
        begin
          ATimedOut := True;
          {$IFDEF UNIX}
          if Proc.ProcessID > 0 then
            FpKill(Proc.ProcessID, 9);
          {$ENDIF}
          Proc.Terminate(1);
          Break;
        end;
        Sleep(10);
      end;

      if not ATimedOut then
      begin
        repeat
          if Proc.Output.NumBytesAvailable <= 0 then
            Break;
          BytesRead := Proc.Output.Read(Buf[0], SizeOf(Buf));
          if BytesRead > 0 then
            Stream.Write(Buf[0], BytesRead);
        until BytesRead <= 0;
        AExitCode := Proc.ExitStatus;
      end;

      Stream.Position := 0;
      SL.LoadFromStream(Stream);
      AStdout := Trim(SL.Text);
      Result := not ATimedOut;
    except
      on E: Exception do
      begin
        AStdout := E.Message;
        Result := False;
      end;
    end;
  finally
    SL.Free;
    Stream.Free;
    Proc.Free;
  end;
end;

function ExtractBusctlJsonString(const ARaw: string; out AOutStr: string): Boolean;
var
  J: TJSONData;
  Obj: TJSONObject;
  Arr: TJSONArray;
begin
  Result := False;
  AOutStr := '';
  if Trim(ARaw) = '' then
    Exit;
  try
    J := GetJSON(ARaw);
    try
      if J is TJSONObject then
      begin
        Obj := TJSONObject(J);
        if (Obj.IndexOfName('data') >= 0) and (Obj.Elements['data'] is TJSONArray) then
        begin
          Arr := Obj.Arrays['data'];
          if Arr.Count > 0 then
          begin
            if Arr[0].JSONType = jtString then
              AOutStr := Arr.Strings[0]
            else if Arr[0].JSONType = jtBoolean then
              AOutStr := IfThen(Arr.Booleans[0], 'true', 'false')
            else
              AOutStr := Arr[0].AsJSON;
            Exit(True);
          end;
        end;
      end;
    finally
      J.Free;
    end;
  except
    Result := False;
  end;
end;

function UnwrapGdbusTupleOutput(const ARaw: string): string;
var
  S: string;
begin
  S := Trim(ARaw);
  // Example: ('{"system":{...}}',) or (true,)
  if (Length(S) >= 2) and (S[1] = '(') and (S[Length(S)] = ')') then
    S := Trim(Copy(S, 2, Length(S) - 2));
  if (Length(S) >= 1) and (S[Length(S)] = ',') then
    S := Trim(Copy(S, 1, Length(S) - 1));
  if (Length(S) >= 2) and (S[1] = '''') and (S[Length(S)] = '''') then
  begin
    S := Copy(S, 2, Length(S) - 2);
    S := StringReplace(S, '\''', '''', [rfReplaceAll]);
  end;
  Result := S;
end;

function InvokeNextDBus(const AMethod: string; const ASig: string;
  const AArgs: array of string; out AOutPayload: string;
  out AErrMsg: string; ATimeoutMs: Integer): Boolean;
var
  BusctlBin, GdbusBin, RawOut: string;
  Params: array of string;
  ExitCode, i, BaseIdx: Integer;
  TimedOut: Boolean;
begin
  Result := False;
  AOutPayload := '';
  AErrMsg := '';

  if Assigned(NextDBusCallHook) then
  begin
    Result := NextDBusCallHook(AMethod, AArgs, AOutPayload, AErrMsg);
    Exit;
  end;

  if NextGetLiveEnv('GOVERLAY_TEST') = '1' then
  begin
    AErrMsg := 'D-Bus transport disabled in GOVERLAY_TEST mode';
    Exit(False);
  end;

  if NextGetLiveEnv('DBUS_SESSION_BUS_ADDRESS') = '' then
  begin
    AErrMsg := 'DBUS_SESSION_BUS_ADDRESS is not set';
    Exit(False);
  end;

  BusctlBin := NextFindExecutable('busctl');
  if BusctlBin <> '' then
  begin
    if ASig <> '' then
      SetLength(Params, 9 + Length(AArgs))
    else
      SetLength(Params, 8 + Length(AArgs));

    Params[0] := '--user';
    Params[1] := '--timeout=1';
    Params[2] := '--json=short';
    Params[3] := 'call';
    Params[4] := MANGOHUD_DBUS_SERVICE;
    Params[5] := MANGOHUD_DBUS_PATH;
    Params[6] := MANGOHUD_DBUS_INTERFACE;
    Params[7] := AMethod;
    if ASig <> '' then
    begin
      Params[8] := ASig;
      BaseIdx := 9;
    end
    else
      BaseIdx := 8;

    for i := Low(AArgs) to High(AArgs) do
      Params[BaseIdx + i] := AArgs[i];

    if RunProcessBounded(BusctlBin, Params, ATimeoutMs, RawOut, ExitCode, TimedOut) then
    begin
      if ExitCode = 0 then
      begin
        if not ExtractBusctlJsonString(RawOut, AOutPayload) then
          AOutPayload := RawOut;
        Exit(True);
      end
      else
      begin
        AErrMsg := RawOut;
        if AErrMsg = '' then
          AErrMsg := Format('busctl exited with code %d', [ExitCode]);
        Exit(False);
      end;
    end
    else if TimedOut then
    begin
      AErrMsg := Format('D-Bus call "%s" timed out after %d ms', [AMethod, ATimeoutMs]);
      Exit(False);
    end;
  end;

  GdbusBin := NextFindExecutable('gdbus');
  if GdbusBin <> '' then
  begin
    SetLength(Params, 8 + Length(AArgs));
    Params[0] := 'call';
    Params[1] := '--session';
    Params[2] := '--timeout';
    Params[3] := '1';
    Params[4] := '--dest';
    Params[5] := MANGOHUD_DBUS_SERVICE;
    Params[6] := '--object-path';
    Params[7] := MANGOHUD_DBUS_PATH;
    SetLength(Params, 10 + Length(AArgs));
    Params[8] := '--method';
    Params[9] := MANGOHUD_DBUS_INTERFACE + '.' + AMethod;
    for i := Low(AArgs) to High(AArgs) do
      Params[10 + i] := AArgs[i];

    if RunProcessBounded(GdbusBin, Params, ATimeoutMs, RawOut, ExitCode, TimedOut) then
    begin
      if ExitCode = 0 then
      begin
        AOutPayload := UnwrapGdbusTupleOutput(RawOut);
        Exit(True);
      end
      else
      begin
        AErrMsg := RawOut;
        Exit(False);
      end;
    end
    else if TimedOut then
    begin
      AErrMsg := Format('D-Bus call "%s" timed out after %d ms', [AMethod, ATimeoutMs]);
      Exit(False);
    end;
  end;

  if AErrMsg = '' then
    AErrMsg := 'Neither busctl nor gdbus is available on PATH';
end;

function NextDBusGetSystemJson(out AJson: string; out AErrMsg: string;
  ATimeoutMs: Integer): Boolean;
begin
  Result := InvokeNextDBus('get_system', '', [], AJson, AErrMsg, ATimeoutMs);
end;

function NextDBusGetClientsJson(out AJson: string; out AErrMsg: string;
  ATimeoutMs: Integer): Boolean;
begin
  Result := InvokeNextDBus('get_clients', '', [], AJson, AErrMsg, ATimeoutMs);
end;

function NextDBusGetSystem(out ASnapshot: TNextSystemSnapshot; out AErrMsg: string;
  ATimeoutMs: Integer): Boolean;
var
  JsonStr: string;
begin
  ASnapshot := Default(TNextSystemSnapshot);
  if not NextDBusGetSystemJson(JsonStr, AErrMsg, ATimeoutMs) then
    Exit(False);
  Result := ParseSystemJson(JsonStr, ASnapshot, AErrMsg);
end;

function NextDBusGetClients(out ASnapshot: TNextClientsSnapshot; out AErrMsg: string;
  ATimeoutMs: Integer): Boolean;
var
  JsonStr: string;
begin
  ASnapshot := Default(TNextClientsSnapshot);
  if not NextDBusGetClientsJson(JsonStr, AErrMsg, ATimeoutMs) then
    Exit(False);
  Result := ParseClientsJson(JsonStr, ASnapshot, AErrMsg);
end;

function NextDBusHideHud(AHidden: Boolean; out AErrMsg: string;
  ATimeoutMs: Integer): Boolean;
var
  Dummy: string;
begin
  Result := InvokeNextDBus('hide_hud', 'b', [IfThen(AHidden, 'true', 'false')],
    Dummy, AErrMsg, ATimeoutMs);
end;

function NextDBusToggleHud(out ANowHidden: Boolean; out AErrMsg: string;
  ATimeoutMs: Integer): Boolean;
var
  OutStr: string;
begin
  ANowHidden := False;
  Result := InvokeNextDBus('toggle_hud', '', [], OutStr, AErrMsg, ATimeoutMs);
  if Result then
    ANowHidden := SameText(Trim(OutStr), 'true') or (Trim(OutStr) = '1');
end;

function NextDBusSetOption(const AKey, AValue: string; out AErrMsg: string;
  ATimeoutMs: Integer): Boolean;
var
  Dummy, CleanKey: string;
begin
  CleanKey := Trim(AKey);
  if CleanKey = '' then
  begin
    AErrMsg := 'Option key cannot be empty';
    Exit(False);
  end;
  if CleanKey = 'output' then
  begin
    AErrMsg := 'options.output cannot be changed at runtime in MangoHud-next yet (edit MangoHud.yml instead).';
    Exit(False);
  end;
  Result := InvokeNextDBus('set_option', 'ss', [CleanKey, AValue], Dummy, AErrMsg, ATimeoutMs);
end;

function ParseBoolOut(const S: string): Boolean;
begin
  Result := SameText(Trim(S), 'true') or (Trim(S) = '1');
end;

function NextDBusResetStats(out AErrMsg: string; ATimeoutMs: Integer): Boolean;
var
  Dummy: string;
begin
  Result := InvokeNextDBus('reset_stats', '', [], Dummy, AErrMsg, ATimeoutMs);
end;

function NextDBusResetSensorMetrics(out AErrMsg: string; ATimeoutMs: Integer): Boolean;
var
  Dummy: string;
begin
  Result := InvokeNextDBus('reset_sensor_metrics', '', [], Dummy, AErrMsg, ATimeoutMs);
end;

function NextDBusResetFpsMetrics(out AErrMsg: string; ATimeoutMs: Integer): Boolean;
var
  Dummy: string;
begin
  Result := InvokeNextDBus('reset_fps_metrics', '', [], Dummy, AErrMsg, ATimeoutMs);
end;

function NextDBusPauseStats(APaused: Boolean; out AErrMsg: string;
  ATimeoutMs: Integer): Boolean;
var
  Dummy: string;
begin
  Result := InvokeNextDBus('pause_stats', 'b', [IfThen(APaused, 'true', 'false')],
    Dummy, AErrMsg, ATimeoutMs);
end;

function NextDBusResumeStats(out AErrMsg: string; ATimeoutMs: Integer): Boolean;
var
  Dummy: string;
begin
  Result := InvokeNextDBus('resume_stats', '', [], Dummy, AErrMsg, ATimeoutMs);
end;

function NextDBusTogglePauseStats(out ANowPaused: Boolean; out AErrMsg: string;
  ATimeoutMs: Integer): Boolean;
var
  OutStr: string;
begin
  ANowPaused := False;
  Result := InvokeNextDBus('toggle_pause_stats', '', [], OutStr, AErrMsg, ATimeoutMs);
  if Result then
    ANowPaused := ParseBoolOut(OutStr);
end;

function NextDBusPauseSensorStats(APaused: Boolean; out AErrMsg: string;
  ATimeoutMs: Integer): Boolean;
var
  Dummy: string;
begin
  Result := InvokeNextDBus('pause_sensor_stats', 'b', [IfThen(APaused, 'true', 'false')],
    Dummy, AErrMsg, ATimeoutMs);
end;

function NextDBusPauseBenchmark(APaused: Boolean; out AErrMsg: string;
  ATimeoutMs: Integer): Boolean;
var
  Dummy: string;
begin
  Result := InvokeNextDBus('pause_benchmark', 'b', [IfThen(APaused, 'true', 'false')],
    Dummy, AErrMsg, ATimeoutMs);
end;

function NextDBusGetStatsStateJson(out AJson: string; out AErrMsg: string;
  ATimeoutMs: Integer): Boolean;
begin
  Result := InvokeNextDBus('get_stats_state', '', [], AJson, AErrMsg, ATimeoutMs);
end;

function NextDBusGetStatsState(out AState: TNextStatsState; out AErrMsg: string;
  ATimeoutMs: Integer): Boolean;
var
  JsonStr: string;
begin
  AState := Default(TNextStatsState);
  if not NextDBusGetStatsStateJson(JsonStr, AErrMsg, ATimeoutMs) then
    Exit(False);
  Result := ParseStatsStateJson(JsonStr, AState, AErrMsg);
end;

function NextDBusReloadCfg(out AReloaded: Boolean; out AErrMsg: string;
  ATimeoutMs: Integer): Boolean;
var
  OutStr: string;
begin
  AReloaded := False;
  Result := InvokeNextDBus('reload_cfg', '', [], OutStr, AErrMsg, ATimeoutMs);
  if Result then
    AReloaded := ParseBoolOut(OutStr);
end;

function NextDBusToggleHudPosition(out ANewPosition: string; out AErrMsg: string;
  ATimeoutMs: Integer): Boolean;
begin
  ANewPosition := '';
  Result := InvokeNextDBus('toggle_hud_position', '', [], ANewPosition, AErrMsg, ATimeoutMs);
  if Result then
    ANewPosition := Trim(ANewPosition);
end;

function NextDBusStartLogging(out AActive: Boolean; out AErrMsg: string;
  ATimeoutMs: Integer): Boolean;
var
  OutStr: string;
begin
  AActive := False;
  Result := InvokeNextDBus('start_logging', '', [], OutStr, AErrMsg, ATimeoutMs);
  if Result then
    AActive := ParseBoolOut(OutStr);
end;

function NextDBusStopLogging(out AStopped: Boolean; out AErrMsg: string;
  ATimeoutMs: Integer): Boolean;
var
  OutStr: string;
begin
  AStopped := False;
  Result := InvokeNextDBus('stop_logging', '', [], OutStr, AErrMsg, ATimeoutMs);
  if Result then
    AStopped := ParseBoolOut(OutStr);
end;

function NextDBusToggleLogging(out ANowActive: Boolean; out AErrMsg: string;
  ATimeoutMs: Integer): Boolean;
var
  OutStr: string;
begin
  ANowActive := False;
  Result := InvokeNextDBus('toggle_logging', '', [], OutStr, AErrMsg, ATimeoutMs);
  if Result then
    ANowActive := ParseBoolOut(OutStr);
end;

function ParseMetricsObject(AMetricsObj: TJSONObject): TNextMetricValueArray;
var
  i: Integer;
  Entry: TJSONData;
  EntryObj: TJSONObject;
  ValData, ExtraData: TJSONData;
  M: TNextMetricValue;
begin
  SetLength(Result, 0);
  if AMetricsObj = nil then
    Exit;

  SetLength(Result, AMetricsObj.Count);
  for i := 0 to AMetricsObj.Count - 1 do
  begin
    M := Default(TNextMetricValue);
    M.Key := AMetricsObj.Names[i];
    Entry := AMetricsObj.Items[i];
    if Entry is TJSONObject then
    begin
      EntryObj := TJSONObject(Entry);
      if EntryObj.IndexOfName('unit') >= 0 then
        M.UnitText := EntryObj.Get('unit', '');
      if EntryObj.IndexOfName('status') >= 0 then
        M.StatusCode := EntryObj.Get('status', '');
      if EntryObj.IndexOfName('scale') >= 0 then
      begin
        ExtraData := EntryObj.Elements['scale'];
        if (ExtraData <> nil) and (ExtraData.JSONType = jtNumber) then
        begin
          M.HasScale := True;
          M.Scale := ExtraData.AsFloat;
        end;
      end;
      if EntryObj.IndexOfName('min') >= 0 then
      begin
        ExtraData := EntryObj.Elements['min'];
        if (ExtraData <> nil) and (ExtraData.JSONType = jtNumber) then
        begin
          M.HasMin := True;
          M.MinVal := ExtraData.AsFloat;
        end;
      end;
      if EntryObj.IndexOfName('max') >= 0 then
      begin
        ExtraData := EntryObj.Elements['max'];
        if (ExtraData <> nil) and (ExtraData.JSONType = jtNumber) then
        begin
          M.HasMax := True;
          M.MaxVal := ExtraData.AsFloat;
        end;
      end;
      if EntryObj.IndexOfName('avg') >= 0 then
      begin
        ExtraData := EntryObj.Elements['avg'];
        if (ExtraData <> nil) and (ExtraData.JSONType = jtNumber) then
        begin
          M.HasAvg := True;
          M.AvgVal := ExtraData.AsFloat;
        end;
      end;
      if EntryObj.IndexOfName('value') >= 0 then
      begin
        ValData := EntryObj.Elements['value'];
        if (ValData = nil) or (ValData.JSONType = jtNull) then
          M.HasValue := False
        else if ValData.JSONType = jtString then
        begin
          M.HasValue := True;
          M.IsString := True;
          M.StrValue := ValData.AsString;
        end
        else if ValData.JSONType = jtNumber then
        begin
          M.HasValue := True;
          M.IsNumber := True;
          M.NumValue := ValData.AsFloat;
          M.IntValue := Round(M.NumValue);
        end
        else if ValData.JSONType = jtBoolean then
        begin
          M.HasValue := True;
          M.IsString := True;
          M.StrValue := IfThen(ValData.AsBoolean, 'true', 'false');
        end
        else if ValData.JSONType = jtArray then
        begin
          M.HasValue := True;
          M.IsArray := True;
          M.StrValue := Format('[%d samples]', [TJSONArray(ValData).Count]);
        end;
      end;
    end;
    Result[i] := M;
  end;
end;

function ExtractTrailingInt(const APrefix, AKey: string; out AIdx: Integer): Boolean;
var
  Rest: string;
begin
  Result := False;
  AIdx := -1;
  if not AnsiStartsStr(APrefix, AKey) then
    Exit;
  Rest := Copy(AKey, Length(APrefix) + 1, MaxInt);
  if Rest = '' then
    Exit;
  Result := TryStrToInt(Rest, AIdx);
end;

function ParseSystemJson(const AJson: string; out ASnapshot: TNextSystemSnapshot;
  out AErrMsg: string): Boolean;
var
  Root, SysData, GroupData: TJSONData;
  RootObj, SysObj, GroupObj: TJSONObject;
  i, j, Idx: Integer;
  GroupKey: string;
  GpuRec: TNextGpuSnapshot;
  GpuTmp: TNextGpuSnapshot;
  CoreRec, CoreTmp: TNextCpuCoreSnapshot;
  MVal: TNextMetricValue;
begin
  Result := False;
  AErrMsg := '';
  ASnapshot := Default(TNextSystemSnapshot);
  ASnapshot.RawJson := AJson;
  ASnapshot.TimestampMs := GetTickCount64;

  if Trim(AJson) = '' then
  begin
    AErrMsg := 'Empty JSON payload';
    Exit;
  end;

  try
    Root := GetJSON(AJson);
    try
      if not (Root is TJSONObject) then
      begin
        AErrMsg := 'Expected top-level JSON object';
        Exit;
      end;
      RootObj := TJSONObject(Root);
      if RootObj.IndexOfName('system') < 0 then
      begin
        AErrMsg := 'Missing "system" object in JSON';
        Exit;
      end;
      SysData := RootObj.Elements['system'];
      if not (SysData is TJSONObject) then
      begin
        AErrMsg := '"system" is not a JSON object';
        Exit;
      end;
      SysObj := TJSONObject(SysData);

      for i := 0 to SysObj.Count - 1 do
      begin
        GroupKey := SysObj.Names[i];
        GroupData := SysObj.Items[i];
        if not (GroupData is TJSONObject) then
          Continue;
        GroupObj := TJSONObject(GroupData);

        if ExtractTrailingInt('GPU', GroupKey, Idx) then
        begin
          GpuRec := Default(TNextGpuSnapshot);
          GpuRec.GroupKey := GroupKey;
          GpuRec.Index := Idx;
          if GroupObj.IndexOfName('polling') >= 0 then
          begin
            GpuRec.HasPollingFlag := True;
            GpuRec.PollingActive := GroupObj.Get('polling', False);
          end;
          if (GroupObj.IndexOfName('metrics') >= 0) and (GroupObj.Elements['metrics'] is TJSONObject) then
          begin
            GpuRec.Metrics := ParseMetricsObject(GroupObj.Objects['metrics']);
            if FindSnapshotMetric(GpuRec.Metrics, 'NAME', MVal) and MVal.HasValue then
              GpuRec.Name := MVal.StrValue;
          end;
          SetLength(ASnapshot.Gpus, Length(ASnapshot.Gpus) + 1);
          ASnapshot.Gpus[High(ASnapshot.Gpus)] := GpuRec;
        end
        else if GroupKey = 'CPU' then
        begin
          if (GroupObj.IndexOfName('metrics') >= 0) and (GroupObj.Elements['metrics'] is TJSONObject) then
            ASnapshot.CpuMetrics := ParseMetricsObject(GroupObj.Objects['metrics']);
        end
        else if ExtractTrailingInt('CPU', GroupKey, Idx) then
        begin
          CoreRec := Default(TNextCpuCoreSnapshot);
          CoreRec.GroupKey := GroupKey;
          CoreRec.CoreIndex := Idx;
          if (GroupObj.IndexOfName('metrics') >= 0) and (GroupObj.Elements['metrics'] is TJSONObject) then
            CoreRec.Metrics := ParseMetricsObject(GroupObj.Objects['metrics']);
          SetLength(ASnapshot.CpuCores, Length(ASnapshot.CpuCores) + 1);
          ASnapshot.CpuCores[High(ASnapshot.CpuCores)] := CoreRec;
        end
        else if GroupKey = 'RAM' then
        begin
          if (GroupObj.IndexOfName('metrics') >= 0) and (GroupObj.Elements['metrics'] is TJSONObject) then
            ASnapshot.RamMetrics := ParseMetricsObject(GroupObj.Objects['metrics']);
        end
        else if GroupKey = 'HW_STATS' then
        begin
          if (GroupObj.IndexOfName('metrics') >= 0) and (GroupObj.Elements['metrics'] is TJSONObject) then
            ASnapshot.HwStatsMetrics := ParseMetricsObject(GroupObj.Objects['metrics']);
        end
        else if GroupKey = 'SENSORS' then
        begin
          if (GroupObj.IndexOfName('metrics') >= 0) and (GroupObj.Elements['metrics'] is TJSONObject) then
            ASnapshot.SensorMetrics := ParseMetricsObject(GroupObj.Objects['metrics']);
        end;
      end;

      // Sort GPUs and CPU cores numerically
      for i := 0 to High(ASnapshot.Gpus) - 1 do
        for j := i + 1 to High(ASnapshot.Gpus) do
          if ASnapshot.Gpus[j].Index < ASnapshot.Gpus[i].Index then
          begin
            GpuTmp := ASnapshot.Gpus[i];
            ASnapshot.Gpus[i] := ASnapshot.Gpus[j];
            ASnapshot.Gpus[j] := GpuTmp;
          end;

      for i := 0 to High(ASnapshot.CpuCores) - 1 do
        for j := i + 1 to High(ASnapshot.CpuCores) do
          if ASnapshot.CpuCores[j].CoreIndex < ASnapshot.CpuCores[i].CoreIndex then
          begin
            CoreTmp := ASnapshot.CpuCores[i];
            ASnapshot.CpuCores[i] := ASnapshot.CpuCores[j];
            ASnapshot.CpuCores[j] := CoreTmp;
          end;

      ASnapshot.Valid := True;
      Result := True;
    finally
      Root.Free;
    end;
  except
    on E: Exception do
    begin
      AErrMsg := 'JSON parse error: ' + E.Message;
      Result := False;
    end;
  end;
end;

function ParseClientsJson(const AJson: string; out ASnapshot: TNextClientsSnapshot;
  out AErrMsg: string): Boolean;
var
  Root, ClientsData, ClientItem, GpusData, GpuMetricsData: TJSONData;
  RootObj, ClientObj, GpusObj: TJSONObject;
  Arr: TJSONArray;
  i, j: Integer;
  C: TNextClientSnapshot;
begin
  Result := False;
  AErrMsg := '';
  ASnapshot := Default(TNextClientsSnapshot);
  ASnapshot.RawJson := AJson;
  ASnapshot.TimestampMs := GetTickCount64;

  if Trim(AJson) = '' then
  begin
    AErrMsg := 'Empty JSON payload';
    Exit;
  end;

  try
    Root := GetJSON(AJson);
    try
      if not (Root is TJSONObject) then
      begin
        AErrMsg := 'Expected top-level JSON object';
        Exit;
      end;
      RootObj := TJSONObject(Root);
      if RootObj.IndexOfName('clients') < 0 then
      begin
        AErrMsg := 'Missing "clients" array in JSON';
        Exit;
      end;
      ClientsData := RootObj.Elements['clients'];
      if not (ClientsData is TJSONArray) then
      begin
        AErrMsg := '"clients" is not a JSON array';
        Exit;
      end;
      Arr := TJSONArray(ClientsData);
      SetLength(ASnapshot.Clients, Arr.Count);
      for i := 0 to Arr.Count - 1 do
      begin
        C := Default(TNextClientSnapshot);
        ClientItem := Arr[i];
        if ClientItem is TJSONObject then
        begin
          ClientObj := TJSONObject(ClientItem);
          C.Pid := ClientObj.Get('pid', Int64(0));
          if (ClientObj.IndexOfName('metrics') >= 0) and (ClientObj.Elements['metrics'] is TJSONObject) then
            C.Metrics := ParseMetricsObject(ClientObj.Objects['metrics']);
          if (ClientObj.IndexOfName('gpus') >= 0) and (ClientObj.Elements['gpus'] is TJSONObject) then
          begin
            GpusData := ClientObj.Elements['gpus'];
            GpusObj := TJSONObject(GpusData);
            SetLength(C.Gpus, GpusObj.Count);
            for j := 0 to GpusObj.Count - 1 do
            begin
              C.Gpus[j].GroupKey := GpusObj.Names[j];
              GpuMetricsData := GpusObj.Items[j];
              if GpuMetricsData is TJSONObject then
                C.Gpus[j].Metrics := ParseMetricsObject(TJSONObject(GpuMetricsData));
            end;
          end;
        end;
        ASnapshot.Clients[i] := C;
      end;
      ASnapshot.Valid := True;
      Result := True;
    finally
      Root.Free;
    end;
  except
    on E: Exception do
    begin
      AErrMsg := 'JSON parse error: ' + E.Message;
      Result := False;
    end;
  end;
end;

procedure ReadOptJsonDouble(Obj: TJSONObject; const Key: string;
  out HasVal: Boolean; out Val: Double);
var
  D: TJSONData;
begin
  HasVal := False;
  Val := 0.0;
  if (Obj = nil) or (Obj.IndexOfName(Key) < 0) then
    Exit;
  D := Obj.Elements[Key];
  if (D <> nil) and (D.JSONType = jtNumber) then
  begin
    HasVal := True;
    Val := D.AsFloat;
  end;
end;

function ParseStatsStateJson(const AJson: string; out AState: TNextStatsState;
  out AErrMsg: string): Boolean;
var
  Root, HwData, BenchData, ClientsData, Item: TJSONData;
  RootObj, HwObj, BenchObj, CliObj: TJSONObject;
  Arr: TJSONArray;
  i: Integer;
  C: TNextBenchmarkClientState;
begin
  Result := False;
  AErrMsg := '';
  AState := Default(TNextStatsState);
  AState.RawJson := AJson;

  if Trim(AJson) = '' then
  begin
    AErrMsg := 'Empty stats state JSON payload';
    Exit;
  end;

  try
    Root := GetJSON(AJson);
    try
      if not (Root is TJSONObject) then
      begin
        AErrMsg := 'Expected top-level JSON object';
        Exit;
      end;
      RootObj := TJSONObject(Root);
      AState.HudPosition := RootObj.Get('hud_position', 'auto');

      if RootObj.IndexOfName('hardware') >= 0 then
      begin
        HwData := RootObj.Elements['hardware'];
        if HwData is TJSONObject then
        begin
          HwObj := TJSONObject(HwData);
          AState.Hardware.Paused := HwObj.Get('paused', False);
          AState.Hardware.DurationS := HwObj.Get('duration_s', 0.0);
          AState.Hardware.TotalSamples := QWord(Max(Int64(0), HwObj.Get('total_samples', Int64(0))));
          AState.Hardware.ActiveSensors := QWord(Max(Int64(0), HwObj.Get('active_sensors', Int64(0))));
          AState.Hardware.CsvEnabled := HwObj.Get('csv_enabled', False);
          AState.Hardware.CsvActive := HwObj.Get('csv_active', False);
          AState.Hardware.CsvPath := HwObj.Get('csv_path', '');
          AState.Hardware.CsvRows := QWord(Max(Int64(0), HwObj.Get('csv_rows', Int64(0))));
        end;
      end;

      if RootObj.IndexOfName('benchmark') >= 0 then
      begin
        BenchData := RootObj.Elements['benchmark'];
        if BenchData is TJSONObject then
        begin
          BenchObj := TJSONObject(BenchData);
          AState.BenchmarkEnabled := BenchObj.Get('enabled', False);
          AState.BenchmarkPaused := BenchObj.Get('paused', False);
          AState.FrameCsvEnabled := BenchObj.Get('frame_csv_enabled', False);
          if BenchObj.IndexOfName('clients') >= 0 then
          begin
            ClientsData := BenchObj.Elements['clients'];
            if ClientsData is TJSONArray then
            begin
              Arr := TJSONArray(ClientsData);
              SetLength(AState.Clients, Arr.Count);
              for i := 0 to Arr.Count - 1 do
              begin
                C := Default(TNextBenchmarkClientState);
                Item := Arr[i];
                if Item is TJSONObject then
                begin
                  CliObj := TJSONObject(Item);
                  C.Pid := CliObj.Get('pid', Int64(0));
                  C.AppName := CliObj.Get('app_name', '');
                  C.Focused := CliObj.Get('focused', False);
                  C.Paused := CliObj.Get('paused', False);
                  C.Frames := QWord(Max(Int64(0), CliObj.Get('frames', Int64(0))));
                  C.DurationS := CliObj.Get('duration_s', 0.0);
                  ReadOptJsonDouble(CliObj, 'fps_avg', C.HasFpsAvg, C.FpsAvg);
                  ReadOptJsonDouble(CliObj, 'fps_min', C.HasFpsMin, C.FpsMin);
                  ReadOptJsonDouble(CliObj, 'fps_max', C.HasFpsMax, C.FpsMax);
                  ReadOptJsonDouble(CliObj, 'fps_1_low', C.HasFps1Low, C.Fps1Low);
                  ReadOptJsonDouble(CliObj, 'fps_01_low', C.HasFps01Low, C.Fps01Low);
                  C.FrameCsvActive := CliObj.Get('frame_csv_active', False);
                  C.FrameCsvPath := CliObj.Get('frame_csv_path', '');
                  C.CsvRows := QWord(Max(Int64(0), CliObj.Get('csv_rows', Int64(0))));
                end;
                AState.Clients[i] := C;
              end;
            end;
          end;
        end;
      end;

      AState.Valid := True;
      Result := True;
    finally
      Root.Free;
    end;
  except
    on E: Exception do
    begin
      AErrMsg := 'JSON parse error: ' + E.Message;
      Result := False;
    end;
  end;
end;

function FindSnapshotMetric(const AMetrics: array of TNextMetricValue;
  const AKey: string; out AValue: TNextMetricValue): Boolean;
var
  i: Integer;
begin
  Result := False;
  AValue := Default(TNextMetricValue);
  for i := Low(AMetrics) to High(AMetrics) do
  begin
    if SameText(AMetrics[i].Key, AKey) then
    begin
      AValue := AMetrics[i];
      Exit(True);
    end;
  end;
end;

function FormatMetricSnapshotValue(const AValue: TNextMetricValue;
  APrecision: Integer): string;
var
  FS: TFormatSettings;
  NumStr: string;
begin
  if not AValue.HasValue then
    Exit('null');

  if AValue.IsString or AValue.IsArray then
  begin
    Result := AValue.StrValue;
    if (AValue.UnitText <> '') and (Result <> '') then
      Result := Result + ' ' + AValue.UnitText;
    Exit;
  end;

  if AValue.IsNumber then
  begin
    FS := DefaultFormatSettings;
    FS.DecimalSeparator := '.';
    if Abs(AValue.NumValue - Round(AValue.NumValue)) < 1e-6 then
      NumStr := IntToStr(Round(AValue.NumValue))
    else
      NumStr := Format('%.*f', [Max(0, APrecision), AValue.NumValue], FS);
    if AValue.UnitText <> '' then
      Result := NumStr + ' ' + AValue.UnitText
    else
      Result := NumStr;
    Exit;
  end;

  Result := 'null';
end;

end.
