unit mangohud_next_metrics;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, StrUtils, Math, process,
  {$IFDEF UNIX}
  BaseUnix,
  {$ENDIF}
  mangohud_next_detect, mangohud_next_yaml, mangohud_next_dbus;

type
  TNextMetricCategory = (
    nmcGpuSystem,
    nmcGpuProcess,
    nmcCpuAggregate,
    nmcCpuCore,
    nmcMemory,
    nmcAppFrame,
    nmcSystemExec,
    nmcHardwareSensors,
    nmcFuturePr
  );

  TNextMetricAvailability = (
    nasImplemented,         // Known in MangoHud-next, live status not queried yet
    nasAvailableNow,        // Live value (including valid numeric 0, e.g. 0 RPM) currently reported
    nasAppRuntimeOnly,      // Only populated while a Vulkan/OpenGL client is attached
    nasUnsupportedHardware, // Queried live with active polling, returned null / missing sensor
    nasTemporarilyMissing,  // Idle GPU (polling=false), no MPRIS player, or non-Wine native app
    nasNotYetImplemented,   // Known upstream gap / open PR (e.g. BATTERY)
    nasUnverified           // Unverified hardware sensor (e.g. it8628 temp/in); explicit opt-in only
  );

  TNextMetricValueType = (
    nvtInt,
    nvtFloat,
    nvtUint64,
    nvtString,
    nvtFloatArray
  );

  TNextMetricCatalogEntry = record
    Id: string;
    Category: TNextMetricCategory;
    Ref: TMangoNextMetricRef;
    DisplayName: string;
    Description: string;
    DefaultUnit: string;
    ValueType: TNextMetricValueType;
    SuggestedCellKind: TMangoNextCellKind;
    SuggestedColor: string;
    Availability: TNextMetricAvailability;
    LiveValueText: string;
    Notes: string;
  end;

  TNextMetricCatalogArray = array of TNextMetricCatalogEntry;

  TNextHardwareSensorEntry = record
    Id: string;
    LabelText: string;
    UnitText: string;
    StatusText: string;
    HasValue: Boolean;
    ValueText: string;
    Alarm: Boolean;
    KindText: string;
    GroupText: string;
    StatusCode: string;
    RawText: string;
    SourceText: string;
    ErrorText: string;
    ScaleText: string;
  end;

  TNextHardwareSensorArray = array of TNextHardwareSensorEntry;

  TNextRunSensorListHook = function(AIncludeUnverified: Boolean;
    out AStdout: string; out AErrMsg: string): Boolean;

  TNextIconEntry = record
    Name: string;
    Category: string; // 'Distro / OS', 'DE / WM', 'App / Tool', 'Hardware / UI'
  end;

  TNextIconArray = array of TNextIconEntry;

var
  NextRunSensorListHook: TNextRunSensorListHook = nil;

function ParseSensorCatalogTsv(const ATsv: string;
  out ASensors: TNextHardwareSensorArray; out AErrMsg: string): Boolean;
function DiscoverMangoHudNextSensors(AIncludeUnverified: Boolean;
  out ASensors: TNextHardwareSensorArray; out AErrMsg: string;
  const ABinOverride: string = ''): Boolean;

function GetStaticMangoHudNextMetricCatalog: TNextMetricCatalogArray;
function BuildLiveMangoHudNextMetricCatalog(const ASys: TNextSystemSnapshot;
  const AClients: TNextClientsSnapshot; AHasSys: Boolean;
  AHasClients: Boolean): TNextMetricCatalogArray; overload;
function BuildLiveMangoHudNextMetricCatalog(const ASys: TNextSystemSnapshot;
  const AClients: TNextClientsSnapshot; AHasSys: Boolean;
  AHasClients: Boolean; const ASensors: TNextHardwareSensorArray;
  AIncludeUnverified: Boolean): TNextMetricCatalogArray; overload;

function MetricCategoryToStr(ACat: TNextMetricCategory): string;
function MetricAvailabilityToStr(AAvail: TNextMetricAvailability): string;
function MetricValueTypeToPrintfHint(AType: TNextMetricValueType): string;
function CreateDefaultCellForMetric(const AEntry: TNextMetricCatalogEntry;
  ACellKind: TMangoNextCellKind): TMangoNextCell;

function GetMangoHudNextIconCatalog: TNextIconArray;
function IsKnownMangoHudNextIcon(const AName: string): Boolean;

implementation

function ParseSensorCatalogTsv(const ATsv: string;
  out ASensors: TNextHardwareSensorArray; out AErrMsg: string): Boolean;
var
  Lines: TStringList;
  i, Count: Integer;
  Line: string;
  Cols: TStringArray;
  HeaderOk: Boolean;
  E: TNextHardwareSensorEntry;
begin
  Result := False;
  AErrMsg := '';
  SetLength(ASensors, 0);
  if Trim(ATsv) = '' then
  begin
    AErrMsg := 'Empty sensor catalog TSV output';
    Exit;
  end;

  Lines := TStringList.Create;
  try
    Lines.Text := StringReplace(ATsv, #13#10, #10, [rfReplaceAll]);
    HeaderOk := False;
    Count := 0;
    for i := 0 to Lines.Count - 1 do
    begin
      Line := TrimRight(Lines[i]);
      if Trim(Line) = '' then
        Continue;
      Cols := SplitString(Line, #9);
      if not HeaderOk then
      begin
        if (Length(Cols) >= 2) and SameText(Trim(Cols[0]), 'mangohud-sensors') then
        begin
          HeaderOk := True;
          Continue;
        end
        else
        begin
          AErrMsg := 'Unexpected sensor catalog header: ' + Line;
          Exit;
        end;
      end;

      if Length(Cols) < 9 then
        Continue;
      E := Default(TNextHardwareSensorEntry);
      E.Id := Trim(Cols[0]);
      if E.Id = '' then
        Continue;
      E.LabelText := Trim(Cols[1]);
      E.UnitText := Trim(Cols[2]);
      E.StatusText := Trim(Cols[3]);
      E.ValueText := Trim(Cols[4]);
      E.HasValue := (E.ValueText <> '') and (not SameText(E.ValueText, 'null'));
      E.Alarm := SameText(Trim(Cols[5]), 'alarm') or SameText(Trim(Cols[5]), 'true') or (Trim(Cols[5]) = '1');
      E.KindText := Trim(Cols[6]);
      E.GroupText := Trim(Cols[7]);
      E.StatusCode := UpperCase(Trim(Cols[8]));
      if Length(Cols) > 9 then E.RawText := Trim(Cols[9]);
      if Length(Cols) > 10 then E.SourceText := Trim(Cols[10]);
      if Length(Cols) > 11 then E.ErrorText := Trim(Cols[11]);
      if Length(Cols) > 12 then E.ScaleText := Trim(Cols[12]);

      SetLength(ASensors, Count + 1);
      ASensors[Count] := E;
      Inc(Count);
    end;
    Result := HeaderOk;
    if not HeaderOk then
      AErrMsg := 'Missing mangohud-sensors TSV header';
  finally
    Lines.Free;
  end;
end;

function DiscoverMangoHudNextSensors(AIncludeUnverified: Boolean;
  out ASensors: TNextHardwareSensorArray; out AErrMsg: string;
  const ABinOverride: string): Boolean;
var
  BinPath, StdoutStr, HookErr: string;
  Proc: TProcess;
  Stream: TMemoryStream;
  SL: TStringList;
  Buf: array[0..4095] of Byte;
  BytesRead: LongInt;
  StartTick, Elapsed: QWord;
  TimedOut: Boolean;
begin
  Result := False;
  AErrMsg := '';
  SetLength(ASensors, 0);

  if Assigned(NextRunSensorListHook) then
  begin
    if not NextRunSensorListHook(AIncludeUnverified, StdoutStr, HookErr) then
    begin
      AErrMsg := HookErr;
      Exit(False);
    end;
    Exit(ParseSensorCatalogTsv(StdoutStr, ASensors, AErrMsg));
  end;

  if (ABinOverride = '') and (NextGetLiveEnv('GOVERLAY_TEST') = '1') then
  begin
    AErrMsg := 'Sensor discovery skipped under GOVERLAY_TEST=1';
    Exit(False);
  end;

  if ABinOverride <> '' then
    BinPath := ABinOverride
  else
    BinPath := NextFindExecutable('mangohud-next-sensor-list');

  if (BinPath = '') or (not FileExists(BinPath)) then
  begin
    AErrMsg := 'mangohud-next-sensor-list not found in PATH or ~/.local/bin';
    Exit(False);
  end;

  Proc := TProcess.Create(nil);
  Stream := TMemoryStream.Create;
  SL := TStringList.Create;
  TimedOut := False;
  try
    Proc.Executable := BinPath;
    Proc.Parameters.Add('--details');
    if AIncludeUnverified then
      Proc.Parameters.Add('--include-unverified');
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
        if Elapsed >= 1500 then
        begin
          TimedOut := True;
          {$IFDEF UNIX}
          if Proc.ProcessID > 0 then
            FpKill(Proc.ProcessID, SIGKILL);
          {$ENDIF}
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
      if TimedOut then
      begin
        AErrMsg := 'mangohud-next-sensor-list timed out after 1500 ms';
        Exit(False);
      end;
      Stream.Position := 0;
      SL.LoadFromStream(Stream);
      StdoutStr := SL.Text;
      if Proc.ExitStatus <> 0 then
      begin
        AErrMsg := 'mangohud-next-sensor-list failed (' + IntToStr(Proc.ExitStatus) + '): ' + Trim(StdoutStr);
        Exit(False);
      end;
      Result := ParseSensorCatalogTsv(StdoutStr, ASensors, AErrMsg);
    except
      on E: Exception do
      begin
        AErrMsg := 'Sensor discovery exception: ' + E.Message;
        Result := False;
      end;
    end;
  finally
    SL.Free;
    Stream.Free;
    Proc.Free;
  end;
end;

procedure AddMetric(var Arr: TNextMetricCatalogArray;
  const AId: string; ACat: TNextMetricCategory; const ARef: TMangoNextMetricRef;
  const AName, ADesc, AUnit: string; AType: TNextMetricValueType;
  ACellKind: TMangoNextCellKind; const AColor: string;
  AAvail: TNextMetricAvailability = nasImplemented; const ANotes: string = '');
var
  E: TNextMetricCatalogEntry;
begin
  E := Default(TNextMetricCatalogEntry);
  E.Id := AId;
  E.Category := ACat;
  E.Ref := ARef;
  E.DisplayName := AName;
  E.Description := ADesc;
  E.DefaultUnit := AUnit;
  E.ValueType := AType;
  E.SuggestedCellKind := ACellKind;
  E.SuggestedColor := AColor;
  E.Availability := AAvail;
  E.Notes := ANotes;
  SetLength(Arr, Length(Arr) + 1);
  Arr[High(Arr)] := E;
end;

function GetStaticMangoHudNextMetricCatalog: TNextMetricCatalogArray;
begin
  SetLength(Result, 0);

  // GPU System (GPU0 default; multi-GPU / dynamic indices added in live builder)
  AddMetric(Result, 'GPU0.NAME', nmcGpuSystem, MakeMetricRef3('GPU', '0', 'NAME'),
    'GPU Name', 'Detected GPU device name (sysfs / NVML)', '', nvtString, nckValue, '2E9762');
  AddMetric(Result, 'GPU0.LOAD', nmcGpuSystem, MakeMetricRef3('GPU', '0', 'LOAD'),
    'GPU Load', 'Overall GPU utilization percentage', '%', nvtInt, nckValue, '2E9762');
  AddMetric(Result, 'GPU0.TEMP', nmcGpuSystem, MakeMetricRef3('GPU', '0', 'TEMP'),
    'GPU Edge Temp', 'Primary GPU temperature sensor', '°C', nvtInt, nckValue, '2E9762');
  AddMetric(Result, 'GPU0.JUNCTION_TEMP', nmcGpuSystem, MakeMetricRef3('GPU', '0', 'JUNCTION_TEMP'),
    'GPU Junction Temp', 'Hotspot / junction GPU temperature (AMDGPU)', '°C', nvtInt, nckValue, '2E9762');
  AddMetric(Result, 'GPU0.VRAM_TEMP', nmcGpuSystem, MakeMetricRef3('GPU', '0', 'VRAM_TEMP'),
    'GPU VRAM Temp', 'GPU memory temperature (AMDGPU/NVML if exposed)', '°C', nvtInt, nckValue, 'AD64C1');
  AddMetric(Result, 'GPU0.CORE_CLOCK', nmcGpuSystem, MakeMetricRef3('GPU', '0', 'CORE_CLOCK'),
    'GPU Core Clock', 'GPU graphics clock frequency', 'MHz', nvtInt, nckValue, '2E9762');
  AddMetric(Result, 'GPU0.VRAM_CLOCK', nmcGpuSystem, MakeMetricRef3('GPU', '0', 'VRAM_CLOCK'),
    'GPU VRAM Clock', 'GPU memory clock frequency', 'MHz', nvtInt, nckValue, 'AD64C1');
  AddMetric(Result, 'GPU0.POWER', nmcGpuSystem, MakeMetricRef3('GPU', '0', 'POWER'),
    'GPU Power', 'Current GPU package/board power draw', 'W', nvtInt, nckValue, '2E9762');
  AddMetric(Result, 'GPU0.POWER_LIMIT', nmcGpuSystem, MakeMetricRef3('GPU', '0', 'POWER_LIMIT'),
    'GPU Power Limit', 'Configured GPU TDP / PPT power cap', 'W', nvtInt, nckValue, '2E9762');
  AddMetric(Result, 'GPU0.VOLTAGE', nmcGpuSystem, MakeMetricRef3('GPU', '0', 'VOLTAGE'),
    'GPU Voltage', 'GPU core voltage in millivolts', 'mV', nvtInt, nckValue, '2E9762');
  AddMetric(Result, 'GPU0.FAN_SPEED', nmcGpuSystem, MakeMetricRef3('GPU', '0', 'FAN_SPEED'),
    'GPU Fan Speed', 'GPU fan speed (RPM or %; 0 RPM is valid Zero-RPM idle)', 'RPM', nvtInt, nckValue, '2E9762');
  AddMetric(Result, 'GPU0.VRAM_USED', nmcGpuSystem, MakeMetricRef3('GPU', '0', 'VRAM_USED'),
    'GPU VRAM Used', 'System-wide VRAM used on GPU 0', 'GiB', nvtFloat, nckValue, 'AD64C1');
  AddMetric(Result, 'GPU0.VRAM_TOTAL', nmcGpuSystem, MakeMetricRef3('GPU', '0', 'VRAM_TOTAL'),
    'GPU VRAM Total', 'Total dedicated GPU VRAM capacity', 'GiB', nvtFloat, nckValue, 'AD64C1');
  AddMetric(Result, 'GPU0.GTT_USED', nmcGpuSystem, MakeMetricRef3('GPU', '0', 'GTT_USED'),
    'GPU GTT Used', 'System-wide GTT / shared GPU memory (AMDGPU)', 'GiB', nvtFloat, nckValue, 'AD64C1');

  // GPU Per-Process (get_clients -> gpus)
  AddMetric(Result, 'GPU0.PROCESS_LOAD', nmcGpuProcess, MakeMetricRef3('GPU', '0', 'PROCESS_LOAD'),
    'Process GPU Load', 'Per-process GPU engine utilization (fdinfo)', '%', nvtInt, nckValue, '2E9762',
    nasAppRuntimeOnly, 'Populated only when a client app is attached');
  AddMetric(Result, 'GPU0.PROCESS_VRAM_USED', nmcGpuProcess, MakeMetricRef3('GPU', '0', 'PROCESS_VRAM_USED'),
    'Process VRAM Used', 'Per-process VRAM allocation (fdinfo)', 'GiB', nvtFloat, nckValue, 'AD64C1',
    nasAppRuntimeOnly, 'Populated only when a client app is attached');
  AddMetric(Result, 'GPU0.PROCESS_GTT_USED', nmcGpuProcess, MakeMetricRef3('GPU', '0', 'PROCESS_GTT_USED'),
    'Process GTT Used', 'Per-process GTT allocation (fdinfo)', 'GiB', nvtFloat, nckValue, 'AD64C1',
    nasAppRuntimeOnly, 'Populated only when a client app is attached');

  // CPU Aggregate
  AddMetric(Result, 'CPU.LOAD', nmcCpuAggregate, MakeMetricRef2('CPU', 'LOAD'),
    'CPU Total Load', 'Aggregate CPU utilization across all cores', '%', nvtInt, nckValue, '2E97CB');
  AddMetric(Result, 'CPU.MAX_LOAD', nmcCpuAggregate, MakeMetricRef2('CPU', 'MAX_LOAD'),
    'CPU Max Core Load', 'Highest utilization across any individual CPU core', '%', nvtInt, nckValue, '2E97CB');
  AddMetric(Result, 'CPU.FREQ', nmcCpuAggregate, MakeMetricRef2('CPU', 'FREQ'),
    'CPU Frequency', 'Average / active CPU clock frequency', 'MHz', nvtInt, nckValue, '2E97CB');
  AddMetric(Result, 'CPU.TEMP', nmcCpuAggregate, MakeMetricRef2('CPU', 'TEMP'),
    'CPU Temperature', 'CPU package / Tctl temperature', '°C', nvtInt, nckValue, '2E97CB');
  AddMetric(Result, 'CPU.POWER', nmcCpuAggregate, MakeMetricRef2('CPU', 'POWER'),
    'CPU Power', 'CPU package power draw (RAPL / zenpower)', 'W', nvtInt, nckValue, '2E97CB');
  AddMetric(Result, 'CPU.UNCORE_POWER', nmcCpuAggregate, MakeMetricRef2('CPU', 'UNCORE_POWER'),
    'CPU Uncore Power', 'Uncore / SoC RAPL power domain (Intel/AMD if exposed)', 'W', nvtInt, nckValue, '2E97CB');

  // CPU Per-Core representative entries (live builder expands all CPU0..CPUN)
  AddMetric(Result, 'CPU0.LOAD', nmcCpuCore, MakeMetricRef3('CPU', '0', 'LOAD'),
    'CPU Core 0 Load', 'Per-core CPU utilization (index 0..N-1)', '%', nvtInt, nckValue, '2E97CB');
  AddMetric(Result, 'CPU0.FREQ', nmcCpuCore, MakeMetricRef3('CPU', '0', 'FREQ'),
    'CPU Core 0 Freq', 'Per-core CPU clock frequency (index 0..N-1)', 'MHz', nvtInt, nckValue, '2E97CB');

  // RAM / Swap
  AddMetric(Result, 'RAM.USED', nmcMemory, MakeMetricRef2('RAM', 'USED'),
    'RAM Used', 'System physical RAM currently in use', 'GiB', nvtFloat, nckValue, 'C26693');
  AddMetric(Result, 'RAM.TOTAL', nmcMemory, MakeMetricRef2('RAM', 'TOTAL'),
    'RAM Total', 'Total physical system RAM capacity', 'GiB', nvtFloat, nckValue, 'C26693');
  AddMetric(Result, 'RAM.SWAP_USED', nmcMemory, MakeMetricRef2('RAM', 'SWAP_USED'),
    'Swap Used', 'Used swap space', 'GiB', nvtFloat, nckValue, 'C26693');
  AddMetric(Result, 'RAM.TEMP', nmcMemory, MakeMetricRef2('RAM', 'TEMP'),
    'RAM Temperature', 'System RAM / DIMM temperature (null on systems without DDR4/DDR5 SPD thermal sensor)',
    '°C', nvtFloat, nckValue, 'C26693', nasImplemented,
    'Returns null when no SPD/jc42/spd5118 thermal sensor is exposed');

  // App / Frame / Refresh / HUD client metrics
  AddMetric(Result, 'FPS', nmcAppFrame, MakeMetricRef1('FPS'),
    'FPS (Frame)', 'Average presented frames per second', 'FPS', nvtFloat, nckValue, 'EB5B5B', nasAppRuntimeOnly);
  AddMetric(Result, 'REFRESH_FPS', nmcAppFrame, MakeMetricRef1('REFRESH_FPS'),
    'Refresh FPS', 'Display refresh rate estimate', 'FPS', nvtFloat, nckValue, 'EB5B5B', nasAppRuntimeOnly);
  AddMetric(Result, 'APP_FPS', nmcAppFrame, MakeMetricRef1('APP_FPS'),
    'App FPS', 'Application render loop FPS', 'FPS', nvtFloat, nckValue, 'EB5B5B', nasAppRuntimeOnly);
  AddMetric(Result, 'HUD_FPS', nmcAppFrame, MakeMetricRef1('HUD_FPS'),
    'HUD FPS', 'MangoHud-next overlay compositor FPS', 'FPS', nvtFloat, nckValue, 'EB5B5B', nasAppRuntimeOnly);
  AddMetric(Result, 'FRAMETIME', nmcAppFrame, MakeMetricRef1('FRAMETIME'),
    'Frametime (Avg)', 'Average frame presentation time', 'ms', nvtFloat, nckValue, 'EB5B5B', nasAppRuntimeOnly);
  AddMetric(Result, 'FRAMETIME_MIN', nmcAppFrame, MakeMetricRef1('FRAMETIME_MIN'),
    'Frametime Min', 'Minimum frame time in current window', 'ms', nvtFloat, nckValue, 'EB5B5B', nasAppRuntimeOnly);
  AddMetric(Result, 'FRAMETIME_MAX', nmcAppFrame, MakeMetricRef1('FRAMETIME_MAX'),
    'Frametime Max', 'Maximum frame time in current window', 'ms', nvtFloat, nckValue, 'EB5B5B', nasAppRuntimeOnly);
  AddMetric(Result, 'REFRESH_FRAMETIME', nmcAppFrame, MakeMetricRef1('REFRESH_FRAMETIME'),
    'Refresh Frametime', 'Average refresh interval', 'ms', nvtFloat, nckValue, 'EB5B5B', nasAppRuntimeOnly);
  AddMetric(Result, 'REFRESH_FRAMETIME_MIN', nmcAppFrame, MakeMetricRef1('REFRESH_FRAMETIME_MIN'),
    'Refresh Frametime Min', 'Minimum refresh interval', 'ms', nvtFloat, nckValue, 'EB5B5B', nasAppRuntimeOnly);
  AddMetric(Result, 'REFRESH_FRAMETIME_MAX', nmcAppFrame, MakeMetricRef1('REFRESH_FRAMETIME_MAX'),
    'Refresh Frametime Max', 'Maximum refresh interval', 'ms', nvtFloat, nckValue, 'EB5B5B', nasAppRuntimeOnly);
  AddMetric(Result, 'APP_FRAMETIME', nmcAppFrame, MakeMetricRef1('APP_FRAMETIME'),
    'App Frametime', 'Average app frame duration', 'ms', nvtFloat, nckValue, 'EB5B5B', nasAppRuntimeOnly);
  AddMetric(Result, 'APP_FRAMETIME_MIN', nmcAppFrame, MakeMetricRef1('APP_FRAMETIME_MIN'),
    'App Frametime Min', 'Minimum app frame duration', 'ms', nvtFloat, nckValue, 'EB5B5B', nasAppRuntimeOnly);
  AddMetric(Result, 'APP_FRAMETIME_MAX', nmcAppFrame, MakeMetricRef1('APP_FRAMETIME_MAX'),
    'App Frametime Max', 'Maximum app frame duration', 'ms', nvtFloat, nckValue, 'EB5B5B', nasAppRuntimeOnly);
  AddMetric(Result, 'HUD_FRAMETIME', nmcAppFrame, MakeMetricRef1('HUD_FRAMETIME'),
    'HUD Frametime', 'Average HUD draw duration', 'ms', nvtFloat, nckValue, 'EB5B5B', nasAppRuntimeOnly);
  AddMetric(Result, 'HUD_FRAMETIME_MIN', nmcAppFrame, MakeMetricRef1('HUD_FRAMETIME_MIN'),
    'HUD Frametime Min', 'Minimum HUD draw duration', 'ms', nvtFloat, nckValue, 'EB5B5B', nasAppRuntimeOnly);
  AddMetric(Result, 'HUD_FRAMETIME_MAX', nmcAppFrame, MakeMetricRef1('HUD_FRAMETIME_MAX'),
    'HUD Frametime Max', 'Maximum HUD draw duration', 'ms', nvtFloat, nckValue, 'EB5B5B', nasAppRuntimeOnly);
  AddMetric(Result, 'FRAMETIMES', nmcAppFrame, MakeMetricRef1('FRAMETIMES'),
    'Frametimes Graph', 'Rolling frametime series for {graph: FRAMETIMES}', 'ms', nvtFloatArray, nckGraph, 'EB5B5B', nasAppRuntimeOnly);
  AddMetric(Result, 'REFRESH_FRAMETIMES', nmcAppFrame, MakeMetricRef1('REFRESH_FRAMETIMES'),
    'Refresh Frametimes Graph', 'Rolling refresh frametime series', 'ms', nvtFloatArray, nckGraph, 'EB5B5B', nasAppRuntimeOnly);
  AddMetric(Result, 'APP_FRAMETIMES', nmcAppFrame, MakeMetricRef1('APP_FRAMETIMES'),
    'App Frametimes Graph', 'Rolling app frametime series', 'ms', nvtFloatArray, nckGraph, 'EB5B5B', nasAppRuntimeOnly);
  AddMetric(Result, 'HUD_FRAMETIMES', nmcAppFrame, MakeMetricRef1('HUD_FRAMETIMES'),
    'HUD Frametimes Graph', 'Rolling HUD frametime series', 'ms', nvtFloatArray, nckGraph, 'EB5B5B', nasAppRuntimeOnly);
  AddMetric(Result, 'FRAME_COUNT', nmcAppFrame, MakeMetricRef1('FRAME_COUNT'),
    'Frame Count', 'Total presented frame counter (uint64)', '', nvtUint64, nckValue, 'EB5B5B', nasAppRuntimeOnly);
  AddMetric(Result, 'ENGINE_NAME', nmcAppFrame, MakeMetricRef1('ENGINE_NAME'),
    'Engine / Graphics API', 'Active graphics API / translation layer (DXVK, VKD3D, VULKAN, OpenGL)', '', nvtString, nckValue, 'EB5B5B', nasAppRuntimeOnly);
  AddMetric(Result, 'VULKAN_DRIVER', nmcAppFrame, MakeMetricRef1('VULKAN_DRIVER'),
    'Vulkan Driver', 'Active Vulkan ICD driver name (e.g. radv, nvidia, anv)', '', nvtString, nckValue, '46B8E8', nasAppRuntimeOnly);
  AddMetric(Result, 'RESOLUTION', nmcAppFrame, MakeMetricRef1('RESOLUTION'),
    'Resolution', 'Client swapchain width x height', '', nvtString, nckValue, '46B8E8', nasAppRuntimeOnly);
  AddMetric(Result, 'HDR', nmcAppFrame, MakeMetricRef1('HDR'),
    'HDR Status', 'Swapchain HDR colorspace / state', '', nvtString, nckValue, '46B8E8', nasAppRuntimeOnly);
  AddMetric(Result, 'FOCUSED', nmcAppFrame, MakeMetricRef1('FOCUSED'),
    'Window Focused', 'Whether the target client window currently has focus', '', nvtString, nckValue, 'AAAAAA', nasAppRuntimeOnly);
  AddMetric(Result, 'FOCUSED_SEATS', nmcAppFrame, MakeMetricRef1('FOCUSED_SEATS'),
    'Focused Seats', 'Wayland seat names holding focus', '', nvtString, nckValue, 'AAAAAA', nasAppRuntimeOnly);

  // Benchmark accumulator metrics (enabled via options.benchmark: true)
  AddMetric(Result, 'BENCHMARK_FPS_AVG', nmcAppFrame, MakeMetricRef1('BENCHMARK_FPS_AVG'),
    'Benchmark FPS Avg', 'Accumulated benchmark average FPS (pause-aware)', 'FPS', nvtFloat, nckValue, 'EB5B5B', nasAppRuntimeOnly);
  AddMetric(Result, 'BENCHMARK_FPS_MIN', nmcAppFrame, MakeMetricRef1('BENCHMARK_FPS_MIN'),
    'Benchmark FPS Min', 'Accumulated benchmark minimum FPS', 'FPS', nvtFloat, nckValue, 'EB5B5B', nasAppRuntimeOnly);
  AddMetric(Result, 'BENCHMARK_FPS_MAX', nmcAppFrame, MakeMetricRef1('BENCHMARK_FPS_MAX'),
    'Benchmark FPS Max', 'Accumulated benchmark maximum FPS', 'FPS', nvtFloat, nckValue, 'EB5B5B', nasAppRuntimeOnly);
  AddMetric(Result, 'BENCHMARK_FPS_LOW_1', nmcAppFrame, MakeMetricRef1('BENCHMARK_FPS_LOW_1'),
    'Benchmark 1% Low FPS', 'Accumulated benchmark 1% low FPS', 'FPS', nvtFloat, nckValue, 'EB5B5B', nasAppRuntimeOnly);
  AddMetric(Result, 'BENCHMARK_FPS_LOW_01', nmcAppFrame, MakeMetricRef1('BENCHMARK_FPS_LOW_01'),
    'Benchmark 0.1% Low FPS', 'Accumulated benchmark 0.1% low FPS', 'FPS', nvtFloat, nckValue, 'EB5B5B', nasAppRuntimeOnly);
  AddMetric(Result, 'BENCHMARK_FT_AVG', nmcAppFrame, MakeMetricRef1('BENCHMARK_FT_AVG'),
    'Benchmark Frametime Avg', 'Accumulated benchmark mean frametime', 'ms', nvtFloat, nckValue, 'EB5B5B', nasAppRuntimeOnly);
  AddMetric(Result, 'BENCHMARK_FT_MIN', nmcAppFrame, MakeMetricRef1('BENCHMARK_FT_MIN'),
    'Benchmark Frametime Min', 'Accumulated benchmark minimum frametime', 'ms', nvtFloat, nckValue, 'EB5B5B', nasAppRuntimeOnly);
  AddMetric(Result, 'BENCHMARK_FT_MAX', nmcAppFrame, MakeMetricRef1('BENCHMARK_FT_MAX'),
    'Benchmark Frametime Max', 'Accumulated benchmark maximum frametime', 'ms', nvtFloat, nckValue, 'EB5B5B', nasAppRuntimeOnly);
  AddMetric(Result, 'BENCHMARK_FRAMES', nmcAppFrame, MakeMetricRef1('BENCHMARK_FRAMES'),
    'Benchmark Frames', 'Accumulated benchmark frame count', '', nvtUint64, nckValue, 'EB5B5B', nasAppRuntimeOnly);
  AddMetric(Result, 'BENCHMARK_DURATION', nmcAppFrame, MakeMetricRef1('BENCHMARK_DURATION'),
    'Benchmark Duration', 'Active accumulated benchmark duration (excludes paused intervals)', 's', nvtFloat, nckValue, 'EB5B5B', nasAppRuntimeOnly);
  AddMetric(Result, 'BENCHMARK_PAUSED', nmcAppFrame, MakeMetricRef1('BENCHMARK_PAUSED'),
    'Benchmark Paused', 'Whether benchmark/frame stats are paused (true / false)', '', nvtString, nckValue, 'D6A84E', nasAppRuntimeOnly);

  // Built-in Exec::value_command metrics (server/metrics/exec.h)
  AddMetric(Result, 'KERNEL', nmcSystemExec, MakeMetricRef1('KERNEL'),
    'Kernel Release', 'Linux kernel version (uname -r)', '', nvtString, nckValue, '8BA4C8');
  AddMetric(Result, 'OS_NAME', nmcSystemExec, MakeMetricRef1('OS_NAME'),
    'OS Name', 'PRETTY_NAME from /etc/os-release', '', nvtString, nckValue, '8BA4C8');
  AddMetric(Result, 'CPU_NAME', nmcSystemExec, MakeMetricRef1('CPU_NAME'),
    'CPU Model Name', 'CPU model string from /proc/cpuinfo (keep untruncated!)', '', nvtString, nckValue, '2E97CB');
  AddMetric(Result, 'CPU_GOVERNOR', nmcSystemExec, MakeMetricRef1('CPU_GOVERNOR'),
    'CPU Governor', 'Active cpufreq scaling_governor', '', nvtString, nckValue, '2E97CB');
  AddMetric(Result, 'ARCH', nmcSystemExec, MakeMetricRef1('ARCH'),
    'Binary Architecture', 'Client executable architecture (x86_64, x86, aarch64, ...)', '', nvtString, nckValue, '8BA4C8', nasAppRuntimeOnly);
  AddMetric(Result, 'DESKTOP_SESSION', nmcSystemExec, MakeMetricRef1('DESKTOP_SESSION'),
    'Desktop Session', '$XDG_CURRENT_DESKTOP of mangohud-server', '', nvtString, nckValue, '8BA4C8');
  AddMetric(Result, 'GAMEMODE', nmcSystemExec, MakeMetricRef1('GAMEMODE'),
    'GameMode', 'Feral GameMode active for client (ON / OFF)', '', nvtString, nckValue, '46B8E8', nasAppRuntimeOnly);
  AddMetric(Result, 'VKBASALT', nmcSystemExec, MakeMetricRef1('VKBASALT'),
    'vkBasalt', 'vkBasalt post-processing loaded in client (ON / OFF)', '', nvtString, nckValue, '46B8E8', nasAppRuntimeOnly);
  AddMetric(Result, 'WINESYNC', nmcSystemExec, MakeMetricRef1('WINESYNC'),
    'Wine Sync', 'Wine synchronization primitive (NTsync, Fsync, Esync, Wserver, NONE)', '', nvtString, nckValue, 'D6A84E', nasAppRuntimeOnly);
  AddMetric(Result, 'WINE_VERSION', nmcSystemExec, MakeMetricRef1('WINE_VERSION'),
    'Wine / Proton Version', 'Proton / Wine build version (empty on native Linux apps; avoid truncate)', '', nvtString, nckValue, 'D6A84E', nasAppRuntimeOnly);
  AddMetric(Result, 'CLIENT_EXE', nmcSystemExec, MakeMetricRef1('CLIENT_EXE'),
    'Client Executable', 'Resolved target binary / .exe filename', '', nvtString, nckValue, 'FFFFFF', nasAppRuntimeOnly);
  AddMetric(Result, 'POWER_PROFILE', nmcSystemExec, MakeMetricRef1('POWER_PROFILE'),
    'Power Profile', 'power-profiles-daemon ActiveProfile (Power Save / Balanced / Performance)', '', nvtString, nckValue, '46B8E8');
  AddMetric(Result, 'MEDIA_TITLE', nmcSystemExec, MakeMetricRef1('MEDIA_TITLE'),
    'Media Title', 'Current MPRIS track title via playerctl', '', nvtString, nckValue, 'C26693', nasTemporarilyMissing);
  AddMetric(Result, 'MEDIA_ALBUM', nmcSystemExec, MakeMetricRef1('MEDIA_ALBUM'),
    'Media Album', 'Current MPRIS album via playerctl', '', nvtString, nckValue, 'C26693', nasTemporarilyMissing);
  AddMetric(Result, 'MEDIA_ARTIST', nmcSystemExec, MakeMetricRef1('MEDIA_ARTIST'),
    'Media Artist', 'Current MPRIS artist via playerctl', '', nvtString, nckValue, 'C26693', nasTemporarilyMissing);
  AddMetric(Result, 'HW_STATS.PAUSED', nmcSystemExec, MakeMetricRef2('HW_STATS', 'PAUSED'),
    'HW Stats Paused', 'Whether hardware statistics accumulation is paused (true / false)', '', nvtString, nckValue, 'D6A84E');
  AddMetric(Result, 'HW_STATS.DURATION', nmcSystemExec, MakeMetricRef2('HW_STATS', 'DURATION'),
    'HW Stats Duration', 'Active accumulated hardware statistics duration (excludes paused intervals)', 's', nvtFloat, nckValue, '8BA4C8');

  // Known upstream gaps & open upstream PR placeholders (explicitly marked Not Yet Implemented)
  AddMetric(Result, 'BATTERY.PERCENT', nmcFuturePr, MakeMetricRef2('BATTERY', 'PERCENT'),
    'Battery Percent [Upstream PR #2230]',
    'Battery charge percentage proposed in upstream PR #2230; not yet merged in base commit 5cb62523.',
    '%', nvtInt, nckValue, '2E9762', nasNotYetImplemented,
    'Upstream PR #2230 (battery telemetry)');
  AddMetric(Result, 'BATTERY.POWER', nmcFuturePr, MakeMetricRef2('BATTERY', 'POWER'),
    'Battery Power [Upstream PR #2230]',
    'Battery discharge/charge power proposed in upstream PR #2230; not yet merged in base commit 5cb62523.',
    'W', nvtFloat, nckValue, '2E9762', nasNotYetImplemented,
    'Upstream PR #2230 (battery telemetry)');
end;

function BuildLiveMangoHudNextMetricCatalog(const ASys: TNextSystemSnapshot;
  const AClients: TNextClientsSnapshot; AHasSys: Boolean;
  AHasClients: Boolean): TNextMetricCatalogArray;
var
  EmptySensors: TNextHardwareSensorArray;
begin
  SetLength(EmptySensors, 0);
  Result := BuildLiveMangoHudNextMetricCatalog(ASys, AClients, AHasSys, AHasClients,
    EmptySensors, False);
end;

function BuildLiveMangoHudNextMetricCatalog(const ASys: TNextSystemSnapshot;
  const AClients: TNextClientsSnapshot; AHasSys: Boolean;
  AHasClients: Boolean; const ASensors: TNextHardwareSensorArray;
  AIncludeUnverified: Boolean): TNextMetricCatalogArray;
var
  i, g, c, s: Integer;
  MVal: TNextMetricValue;
  GpuIdx: Integer;
  KeyName, ScopeKey, LiveDesc, NoteStr: string;
  Found: Boolean;
  NewEntry: TNextMetricCatalogEntry;
  SEntry: TNextHardwareSensorEntry;
begin
  Result := GetStaticMangoHudNextMetricCatalog;

  // Add extra GPUs if GPU1+ exist in live snapshot
  if AHasSys and ASys.Valid then
  begin
    for g := 0 to High(ASys.Gpus) do
    begin
      if ASys.Gpus[g].Index > 0 then
      begin
        GpuIdx := ASys.Gpus[g].Index;
        for i := 0 to High(ASys.Gpus[g].Metrics) do
        begin
          KeyName := ASys.Gpus[g].Metrics[i].Key;
          NewEntry := Default(TNextMetricCatalogEntry);
          NewEntry.Id := Format('GPU%d.%s', [GpuIdx, KeyName]);
          NewEntry.Category := nmcGpuSystem;
          NewEntry.Ref := MakeMetricRef3('GPU', IntToStr(GpuIdx), KeyName);
          NewEntry.DisplayName := Format('GPU %d %s', [GpuIdx, KeyName]);
          NewEntry.Description := 'Detected GPU ' + IntToStr(GpuIdx) + ' metric';
          NewEntry.DefaultUnit := ASys.Gpus[g].Metrics[i].UnitText;
          NewEntry.SuggestedCellKind := nckValue;
          NewEntry.SuggestedColor := '2E9762';
          NewEntry.Availability := nasImplemented;
          SetLength(Result, Length(Result) + 1);
          Result[High(Result)] := NewEntry;
        end;
      end;
    end;

    // Add CPU1..CPUN per-core entries dynamically from live CPU cores
    for c := 0 to High(ASys.CpuCores) do
    begin
      if ASys.CpuCores[c].CoreIndex > 0 then
      begin
        for KeyName in ['LOAD', 'FREQ'] do
        begin
          NewEntry := Default(TNextMetricCatalogEntry);
          NewEntry.Id := Format('CPU%d.%s', [ASys.CpuCores[c].CoreIndex, KeyName]);
          NewEntry.Category := nmcCpuCore;
          NewEntry.Ref := MakeMetricRef3('CPU', IntToStr(ASys.CpuCores[c].CoreIndex), KeyName);
          NewEntry.DisplayName := Format('CPU Core %d %s', [ASys.CpuCores[c].CoreIndex, KeyName]);
          NewEntry.Description := 'Per-core CPU metric';
          if KeyName = 'LOAD' then NewEntry.DefaultUnit := '%' else NewEntry.DefaultUnit := 'MHz';
          NewEntry.ValueType := nvtInt;
          NewEntry.SuggestedCellKind := nckValue;
          NewEntry.SuggestedColor := '2E97CB';
          NewEntry.Availability := nasImplemented;
          SetLength(Result, Length(Result) + 1);
          Result[High(Result)] := NewEntry;
        end;
      end;
    end;
  end;

  // Merge live availability and live values
  for i := 0 to High(Result) do
  begin
    if Result[i].Availability = nasNotYetImplemented then
    begin
      Result[i].LiveValueText := '(not implemented upstream)';
      Continue;
    end;

    Found := False;
    MVal := Default(TNextMetricValue);

    if (Result[i].Category = nmcGpuSystem) and AHasSys and ASys.Valid then
    begin
      GpuIdx := StrToIntDef(Result[i].Ref.IndexStr, 0);
      for g := 0 to High(ASys.Gpus) do
      begin
        if ASys.Gpus[g].Index = GpuIdx then
        begin
          if FindSnapshotMetric(ASys.Gpus[g].Metrics, Result[i].Ref.MetricKey, MVal) then
          begin
            Found := True;
            if MVal.HasValue then
            begin
              Result[i].Availability := nasAvailableNow;
              Result[i].LiveValueText := FormatMetricSnapshotValue(MVal, 1);
            end
            else if ASys.Gpus[g].HasPollingFlag and (not ASys.Gpus[g].PollingActive) then
            begin
              Result[i].Availability := nasTemporarilyMissing;
              Result[i].LiveValueText := '(GPU polling idle; active when app runs)';
            end
            else
            begin
              Result[i].Availability := nasUnsupportedHardware;
              Result[i].LiveValueText := 'null (unsupported on hardware)';
            end;
          end
          else if ASys.Gpus[g].HasPollingFlag and (not ASys.Gpus[g].PollingActive) then
          begin
            Result[i].Availability := nasTemporarilyMissing;
            Result[i].LiveValueText := '(GPU polling idle; active when app runs)';
            Found := True;
          end
          else
          begin
            Result[i].Availability := nasUnsupportedHardware;
            Result[i].LiveValueText := '(not exposed by GPU backend)';
            Found := True;
          end;
          Break;
        end;
      end;
    end
    else if (Result[i].Category = nmcCpuAggregate) and AHasSys and ASys.Valid then
    begin
      if FindSnapshotMetric(ASys.CpuMetrics, Result[i].Ref.MetricKey, MVal) then
      begin
        Found := True;
        if MVal.HasValue then
        begin
          Result[i].Availability := nasAvailableNow;
          Result[i].LiveValueText := FormatMetricSnapshotValue(MVal, 1);
        end
        else
        begin
          Result[i].Availability := nasUnsupportedHardware;
          Result[i].LiveValueText := 'null (sensor unavailable)';
        end;
      end;
    end
    else if (Result[i].Category = nmcCpuCore) and AHasSys and ASys.Valid then
    begin
      GpuIdx := StrToIntDef(Result[i].Ref.IndexStr, 0);
      for c := 0 to High(ASys.CpuCores) do
      begin
        if ASys.CpuCores[c].CoreIndex = GpuIdx then
        begin
          if FindSnapshotMetric(ASys.CpuCores[c].Metrics, Result[i].Ref.MetricKey, MVal) then
          begin
            Found := True;
            if MVal.HasValue then
            begin
              Result[i].Availability := nasAvailableNow;
              Result[i].LiveValueText := FormatMetricSnapshotValue(MVal, 0);
            end
            else
            begin
              Result[i].Availability := nasUnsupportedHardware;
              Result[i].LiveValueText := 'null';
            end;
          end;
          Break;
        end;
      end;
    end
    else if (Result[i].Category = nmcMemory) and AHasSys and ASys.Valid then
    begin
      if FindSnapshotMetric(ASys.RamMetrics, Result[i].Ref.MetricKey, MVal) then
      begin
        Found := True;
        if MVal.HasValue then
        begin
          Result[i].Availability := nasAvailableNow;
          Result[i].LiveValueText := FormatMetricSnapshotValue(MVal, 1);
        end
        else
        begin
          Result[i].Availability := nasUnsupportedHardware;
          Result[i].LiveValueText := 'null';
        end;
      end;
    end
    else if (Result[i].Category = nmcGpuProcess) and AHasClients and AClients.Valid then
    begin
      if Length(AClients.Clients) = 0 then
      begin
        Result[i].Availability := nasAppRuntimeOnly;
        Result[i].LiveValueText := '(no active client)';
        Found := True;
      end
      else
      begin
        ScopeKey := 'GPU' + Result[i].Ref.IndexStr;
        for g := 0 to High(AClients.Clients[0].Gpus) do
        begin
          if SameText(AClients.Clients[0].Gpus[g].GroupKey, ScopeKey) then
          begin
            if FindSnapshotMetric(AClients.Clients[0].Gpus[g].Metrics, Result[i].Ref.MetricKey, MVal) then
            begin
              Found := True;
              if MVal.HasValue then
              begin
                Result[i].Availability := nasAvailableNow;
                Result[i].LiveValueText := FormatMetricSnapshotValue(MVal, 1);
              end
              else
              begin
                Result[i].Availability := nasUnsupportedHardware;
                Result[i].LiveValueText := 'null';
              end;
            end;
            Break;
          end;
        end;
      end;
    end
    else if (Result[i].Category = nmcAppFrame) and AHasClients and AClients.Valid then
    begin
      if Length(AClients.Clients) = 0 then
      begin
        Result[i].Availability := nasAppRuntimeOnly;
        Result[i].LiveValueText := '(no active client)';
        Found := True;
      end
      else if FindSnapshotMetric(AClients.Clients[0].Metrics, Result[i].Ref.MetricKey, MVal) then
      begin
        Found := True;
        if MVal.HasValue then
        begin
          Result[i].Availability := nasAvailableNow;
          Result[i].LiveValueText := FormatMetricSnapshotValue(MVal, 1);
        end
        else
        begin
          Result[i].Availability := nasTemporarilyMissing;
          Result[i].LiveValueText := 'null';
        end;
      end;
    end
    else if (Result[i].Category = nmcSystemExec) and AHasSys and ASys.Valid and
            SameText(Result[i].Ref.Scope, 'HW_STATS') then
    begin
      if FindSnapshotMetric(ASys.HwStatsMetrics, Result[i].Ref.MetricKey, MVal) then
      begin
        Found := True;
        if MVal.HasValue then
        begin
          Result[i].Availability := nasAvailableNow;
          Result[i].LiveValueText := FormatMetricSnapshotValue(MVal, 1);
        end
        else
        begin
          Result[i].Availability := nasTemporarilyMissing;
          Result[i].LiveValueText := 'null';
        end;
      end;
    end;

    if not Found then
    begin
      if Result[i].Category in [nmcGpuProcess, nmcAppFrame] then
      begin
        Result[i].Availability := nasAppRuntimeOnly;
        if Result[i].LiveValueText = '' then
          Result[i].LiveValueText := '(available when app runs)';
      end;
    end;
  end;

  // Append hardware sensor catalog entries (TSV v2 from mangohud-next-sensor-list)
  for s := 0 to High(ASensors) do
  begin
    SEntry := ASensors[s];
    if (SEntry.StatusCode = 'UNVERIFIED') and (not AIncludeUnverified) then
      Continue;

    NewEntry := Default(TNextMetricCatalogEntry);
    NewEntry.Id := SEntry.Id;
    NewEntry.Category := nmcHardwareSensors;
    NewEntry.Ref := MakeMetricRef2('SENSORS', SEntry.Id);
    if SEntry.LabelText <> '' then
      NewEntry.DisplayName := SEntry.LabelText
    else
      NewEntry.DisplayName := SEntry.Id;
    if SEntry.StatusCode = 'UNVERIFIED' then
      NewEntry.DisplayName := NewEntry.DisplayName + ' [UNVERIFIED]';

    LiveDesc := Format('%s (%s)', [SEntry.KindText, SEntry.GroupText]);
    if SEntry.SourceText <> '' then
      LiveDesc := LiveDesc + ' | ' + SEntry.SourceText;
    NewEntry.Description := LiveDesc;
    NewEntry.DefaultUnit := SEntry.UnitText;
    NewEntry.ValueType := nvtFloat;
    NewEntry.SuggestedCellKind := nckValue;
    NewEntry.SuggestedColor := IfThen(SEntry.StatusCode = 'UNVERIFIED', 'D6A84E', '46B8E8');

    NoteStr := 'status=' + SEntry.StatusCode;
    if SEntry.RawText <> '' then
      NoteStr := NoteStr + '; raw=' + SEntry.RawText;
    if SEntry.ScaleText <> '' then
      NoteStr := NoteStr + '; scale=' + SEntry.ScaleText;
    if SEntry.ErrorText <> '' then
      NoteStr := NoteStr + '; err=' + SEntry.ErrorText;
    NewEntry.Notes := NoteStr;

    if SEntry.StatusCode = 'VALID' then
    begin
      NewEntry.Availability := nasAvailableNow;
      if SEntry.HasValue then
        NewEntry.LiveValueText := Trim(SEntry.ValueText + ' ' + SEntry.UnitText)
      else
        NewEntry.LiveValueText := 'null';
    end
    else if SEntry.StatusCode = 'UNVERIFIED' then
    begin
      NewEntry.Availability := nasUnverified;
      NewEntry.Description := '[UNVERIFIED opt-in] Raw uncalibrated channel — ' + LiveDesc;
      if SEntry.HasValue then
        NewEntry.LiveValueText := Trim(SEntry.ValueText + ' ' + SEntry.UnitText) + ' [UNVERIFIED]'
      else
        NewEntry.LiveValueText := 'null [UNVERIFIED]';
    end
    else
    begin
      NewEntry.Availability := nasUnsupportedHardware;
      NewEntry.LiveValueText := 'null (' + SEntry.StatusCode + ')';
    end;

    // Overlay live D-Bus SENSORS snapshot value if selected and available
    if AHasSys and ASys.Valid and FindSnapshotMetric(ASys.SensorMetrics, SEntry.Id, MVal) then
    begin
      if MVal.StatusCode <> '' then
        NewEntry.Notes := 'status=' + MVal.StatusCode + IfThen(NewEntry.Notes <> '', ' | ' + NewEntry.Notes, '');
      if MVal.HasValue then
      begin
        if (NewEntry.Availability <> nasUnverified) then
          NewEntry.Availability := nasAvailableNow;
        NewEntry.LiveValueText := FormatMetricSnapshotValue(MVal, 2) +
          IfThen(NewEntry.Availability = nasUnverified, ' [UNVERIFIED]', '');
      end
      else if NewEntry.Availability <> nasUnverified then
        NewEntry.LiveValueText := 'null (' + IfThen(MVal.StatusCode <> '', MVal.StatusCode, 'UNAVAILABLE') + ')';
    end;

    SetLength(Result, Length(Result) + 1);
    Result[High(Result)] := NewEntry;
  end;

  // Also include any SENSORS.* reported via live D-Bus that weren't in ASensors
  if AHasSys and ASys.Valid then
  begin
    for s := 0 to High(ASys.SensorMetrics) do
    begin
      MVal := ASys.SensorMetrics[s];
      Found := False;
      for i := 0 to High(Result) do
        if SameText(Result[i].Id, MVal.Key) then
        begin
          Found := True;
          Break;
        end;
      if Found then
        Continue;
      if (MVal.StatusCode = 'UNVERIFIED') and (not AIncludeUnverified) then
        Continue;
      NewEntry := Default(TNextMetricCatalogEntry);
      NewEntry.Id := MVal.Key;
      NewEntry.Category := nmcHardwareSensors;
      NewEntry.Ref := MakeMetricRef2('SENSORS', MVal.Key);
      NewEntry.DisplayName := MVal.Key + IfThen(MVal.StatusCode = 'UNVERIFIED', ' [UNVERIFIED]', '');
      NewEntry.Description := 'Live D-Bus selected sensor';
      NewEntry.DefaultUnit := MVal.UnitText;
      NewEntry.ValueType := nvtFloat;
      NewEntry.SuggestedCellKind := nckValue;
      NewEntry.SuggestedColor := IfThen(MVal.StatusCode = 'UNVERIFIED', 'D6A84E', '46B8E8');
      if MVal.StatusCode = 'UNVERIFIED' then
      begin
        NewEntry.Availability := nasUnverified;
        NewEntry.LiveValueText := IfThen(MVal.HasValue, FormatMetricSnapshotValue(MVal, 2) + ' [UNVERIFIED]', 'null [UNVERIFIED]');
      end
      else if MVal.HasValue then
      begin
        NewEntry.Availability := nasAvailableNow;
        NewEntry.LiveValueText := FormatMetricSnapshotValue(MVal, 2);
      end
      else
      begin
        NewEntry.Availability := nasUnsupportedHardware;
        NewEntry.LiveValueText := 'null (' + IfThen(MVal.StatusCode <> '', MVal.StatusCode, 'UNAVAILABLE') + ')';
      end;
      NewEntry.Notes := 'status=' + IfThen(MVal.StatusCode <> '', MVal.StatusCode, 'LIVE');
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := NewEntry;
    end;
  end;
end;

function MetricCategoryToStr(ACat: TNextMetricCategory): string;
begin
  case ACat of
    nmcGpuSystem:       Result := 'GPU System';
    nmcGpuProcess:      Result := 'GPU Per-Process';
    nmcCpuAggregate:    Result := 'CPU Aggregate';
    nmcCpuCore:         Result := 'CPU Per-Core';
    nmcMemory:          Result := 'RAM / Swap';
    nmcAppFrame:        Result := 'App / Frame / HUD';
    nmcSystemExec:      Result := 'System / Wine / Exec';
    nmcHardwareSensors: Result := 'Hardware Sensors (Catalog)';
    nmcFuturePr:        Result := 'Future / Upstream PR';
  else
    Result := 'Other';
  end;
end;

function MetricAvailabilityToStr(AAvail: TNextMetricAvailability): string;
begin
  case AAvail of
    nasImplemented:         Result := 'Implemented';
    nasAvailableNow:        Result := 'Available now';
    nasAppRuntimeOnly:      Result := 'App runtime only';
    nasUnsupportedHardware: Result := 'Unsupported / null on hardware';
    nasTemporarilyMissing:  Result := 'Temporarily missing / idle';
    nasNotYetImplemented:   Result := 'Not implemented upstream';
    nasUnverified:          Result := 'Unverified (opt-in)';
  else
    Result := 'Unknown';
  end;
end;

function MetricValueTypeToPrintfHint(AType: TNextMetricValueType): string;
begin
  case AType of
    nvtInt:        Result := '%i / %d (int)';
    nvtFloat:      Result := '%.1f / %.2f (float)';
    nvtUint64:     Result := '%llu (uint64_t)';
    nvtString:     Result := '%s (string)';
    nvtFloatArray: Result := 'vector<float> (graph cell only)';
  else
    Result := '%s';
  end;
end;

function CreateDefaultCellForMetric(const AEntry: TNextMetricCatalogEntry;
  ACellKind: TMangoNextCellKind): TMangoNextCell;
begin
  Result := TMangoNextCell.Create(ACellKind);
  Result.Color := AEntry.SuggestedColor;
  case ACellKind of
    nckValue:
      begin
        Result.Ref := AEntry.Ref;
        if AEntry.ValueType = nvtFloat then
        begin
          Result.HasPrecision := True;
          Result.Precision := 1;
        end;
      end;
    nckProgress:
      begin
        Result.Ref := AEntry.Ref;
        Result.HasProgressMin := True;
        Result.ProgressMinIsRef := False;
        Result.ProgressMinVal := 0.0;
        Result.HasProgressMax := True;
        if (AEntry.Ref.Scope = 'GPU') and (AEntry.Ref.MetricKey = 'VRAM_USED') then
        begin
          Result.ProgressMaxIsRef := True;
          Result.ProgressMaxRef := MakeMetricRef3('GPU', AEntry.Ref.IndexStr, 'VRAM_TOTAL');
        end
        else if (AEntry.Ref.Scope = 'RAM') and (AEntry.Ref.MetricKey = 'USED') then
        begin
          Result.ProgressMaxIsRef := True;
          Result.ProgressMaxRef := MakeMetricRef2('RAM', 'TOTAL');
        end
        else
        begin
          Result.ProgressMaxIsRef := False;
          Result.ProgressMaxVal := 100.0;
        end;
        Result.Text := '{value}';
        Result.ProgressBgColor := '303030FF';
      end;
    nckGraph:
      begin
        Result.Ref := AEntry.Ref;
        Result.Style.Colspan := 3;
      end;
    nckFormat:
      begin
        SetLength(Result.FormatValues, 1);
        Result.FormatValues[0] := AEntry.Ref;
        case AEntry.ValueType of
          nvtInt:    Result.FormatTemplate := '%i';
          nvtFloat:  Result.FormatTemplate := '%.1f';
          nvtUint64: Result.FormatTemplate := '%llu';
        else
          Result.FormatTemplate := '%s';
        end;
        if AEntry.DefaultUnit <> '' then
        begin
          Result.HasUnit := True;
          Result.UnitText := AEntry.DefaultUnit;
        end;
      end;
    nckText:
      Result.Text := AEntry.DisplayName;
    nckExec:
      Result.ExecCommand := 'echo "' + AEntry.DisplayName + '"';
    nckIcon:
      Result.IconName := 'tux';
  end;
end;

procedure AddIcons(var Dest: TNextIconArray; const ACat: string;
  const ANames: array of string);
var
  Base, i: Integer;
begin
  Base := Length(Dest);
  SetLength(Dest, Base + Length(ANames));
  for i := 0 to High(ANames) do
  begin
    Dest[Base + i].Name := ANames[i];
    Dest[Base + i].Category := ACat;
  end;
end;

function GetMangoHudNextIconCatalog: TNextIconArray;
begin
  SetLength(Result, 0);

  // Complete table mirrored from MangoHud-next server/icon_lookup.cpp
  AddIcons(Result, 'Distro / DE', [
    'alpine', 'aosc', 'apple', 'arch', 'centos', 'coreos', 'debian', 'devuan',
    'docker', 'elementary', 'fedora', 'fedora-i', 'freebsd', 'gentoo', 'mint',
    'mint-i', 'mageia', 'mandriva', 'manjaro', 'nixos', 'opensuse',
    'raspberrypi', 'redhat', 'sabayon', 'slackware', 'slackware-i', 'tux',
    'ubuntu', 'ubuntu-i', 'alma', 'archlabs', 'artix', 'budgie', 'deepin',
    'endeavour', 'ferris', 'flathub', 'gnuguix', 'illumos', 'kali', 'openbsd',
    'parrot', 'popos', 'rocky', 'snappy', 'solus', 'void', 'zorin', 'codeberg',
    'kdeneon', 'kdeplasma', 'kubuntu', 'kubuntu-i', 'forgejo', 'freecad',
    'garuda', 'gimp', 'gitea', 'hyperbola', 'inkscape', 'kdenlive', 'krita',
    'lxle', 'mx', 'parabola', 'puppy', 'qubesos', 'tails', 'trisquel',
    'archcraft', 'arcolinux', 'biglinux', 'crystal', 'locos', 'xerolinux',
    'arduino', 'kicad', 'octoprint', 'openscad', 'osh', 'oshwa',
    'prusaslicer', 'reprap', 'riscv', 'awesome', 'bspwm', 'dwm',
    'enlightenment', 'fluxbox', 'hyprland', 'i3', 'jwm', 'qtile', 'sway',
    'xmonad', 'cinnamon', 'freedesktoporg', 'gnome', 'gtk', 'lxde', 'lxqt',
    'mate', 'vanilla', 'wayland', 'xfce', 'xorg', 'fdroid', 'fosdem', 'osi',
    'wikimedia', 'mpv', 'neovim'
  ]);

  AddIcons(Result, 'Distro / App', [
    'thunderbird', 'torbrowser', 'vscodium', 'kde', 'postmarketos', 'qt',
    'libreoffice', 'libreofficebase', 'libreofficecalc', 'libreofficedraw',
    'libreofficeimpress', 'libreofficemath', 'libreofficewriter',
    'opensusetumbleweed', 'opensuseleap', 'typst', 'nobara', 'river',
    'openwrt', 'wireguard', 'ffmpeg', 'cachyos'
  ]);

  AddIcons(Result, 'Hardware / UI / Symbol', [
    'glass', 'music', 'search', 'envelope_o', 'heart', 'star', 'star_o', 'user',
    'film', 'th_large', 'th', 'th_list', 'check', 'times', 'search_plus',
    'search_minus', 'power_off', 'signal', 'cog', 'trash_o', 'home', 'file_o',
    'clock_o', 'road', 'download', 'arrow_circle_o_down', 'arrow_circle_o_up',
    'inbox', 'play_circle_o', 'repeat', 'refresh', 'list_alt', 'lock', 'flag',
    'headphones', 'volume_off', 'volume_down', 'volume_up', 'qrcode', 'barcode',
    'tag', 'tags', 'book', 'bookmark', 'print', 'camera', 'font', 'bold',
    'italic', 'text_height', 'text_width', 'align_left', 'align_center',
    'align_right', 'align_justify', 'list', 'outdent', 'indent', 'video_camera',
    'picture_o', 'pencil', 'map_marker', 'adjust', 'tint', 'pencil_square_o',
    'share_square_o', 'check_square_o', 'arrows', 'step_backward',
    'fast_backward', 'backward', 'play', 'pause', 'stop', 'forward',
    'fast_forward', 'step_forward', 'eject', 'chevron_left', 'chevron_right',
    'plus_circle', 'minus_circle', 'times_circle', 'check_circle',
    'question_circle', 'info_circle', 'crosshairs', 'times_circle_o',
    'check_circle_o', 'ban', 'arrow_left', 'arrow_right', 'arrow_up',
    'arrow_down', 'share', 'expand', 'compress', 'plus', 'minus', 'asterisk',
    'exclamation_circle', 'gift', 'leaf', 'fire', 'eye', 'eye_slash',
    'exclamation_triangle', 'plane', 'calendar', 'random', 'comment', 'magnet',
    'chevron_up', 'chevron_down', 'retweet', 'shopping_cart', 'folder',
    'folder_open', 'arrows_v', 'arrows_h', 'bar_chart', 'twitter_square',
    'facebook_square', 'camera_retro', 'key', 'cogs', 'comments', 'thumbs_o_up',
    'thumbs_o_down', 'star_half', 'heart_o', 'sign_out', 'linkedin_square',
    'thumb_tack', 'external_link', 'sign_in', 'trophy', 'github_square',
    'upload', 'lemon_o', 'phone', 'square_o', 'bookmark_o', 'phone_square',
    'twitter', 'facebook', 'github', 'unlock', 'credit_card', 'rss', 'hdd_o',
    'bullhorn', 'bell_o', 'certificate', 'hand_o_right', 'hand_o_left',
    'hand_o_up', 'hand_o_down', 'arrow_circle_left', 'arrow_circle_right',
    'arrow_circle_up', 'arrow_circle_down', 'globe', 'globe_e', 'globe_w',
    'wrench', 'tasks', 'filter', 'briefcase', 'arrows_alt', 'users', 'link',
    'cloud', 'flask', 'scissors', 'files_o', 'paperclip', 'floppy_o', 'square',
    'bars', 'list_ul', 'list_ol', 'strikethrough', 'underline', 'table',
    'magic', 'truck', 'pinterest', 'pinterest_square', 'google_plus_square',
    'google_plus', 'money', 'caret_down', 'caret_up', 'caret_left',
    'caret_right', 'columns', 'sort', 'sort_desc', 'sort_asc', 'envelope',
    'linkedin', 'undo', 'gavel', 'tachometer', 'comment_o', 'comments_o',
    'bolt', 'sitemap', 'umbrella', 'clipboard', 'lightbulb_o', 'exchange',
    'cloud_download', 'cloud_upload', 'user_md', 'stethoscope', 'suitcase',
    'bell', 'coffee', 'cutlery', 'file_text_o', 'building_o', 'hospital_o',
    'ambulance', 'medkit', 'fighter_jet', 'beer', 'h_square', 'plus_square',
    'angle_double_left', 'angle_double_right', 'angle_double_up',
    'angle_double_down', 'angle_left', 'angle_right', 'angle_up', 'angle_down',
    'desktop', 'laptop', 'tablet', 'mobile', 'circle_o', 'quote_left',
    'quote_right', 'spinner', 'circle', 'reply', 'github_alt', 'folder_o',
    'folder_open_o', 'smile_o', 'frown_o', 'meh_o', 'gamepad', 'keyboard_o',
    'flag_o', 'flag_checkered', 'terminal', 'code', 'reply_all', 'star_half_o',
    'location_arrow', 'crop', 'code_fork', 'chain_broken', 'question', 'info',
    'exclamation', 'superscript', 'subscript', 'eraser', 'puzzle_piece',
    'microphone', 'microphone_slash', 'shield', 'calendar_o',
    'fire_extinguisher', 'rocket', 'maxcdn', 'chevron_circle_left',
    'chevron_circle_right', 'chevron_circle_up', 'chevron_circle_down',
    'html5', 'css3', 'anchor', 'unlock_alt', 'bullseye', 'ellipsis_h',
    'ellipsis_v', 'rss_square', 'play_circle', 'ticket', 'minus_square',
    'minus_square_o', 'level_up', 'level_down', 'check_square',
    'pencil_square', 'external_link_square', 'share_square', 'compass',
    'caret_square_o_down', 'caret_square_o_up', 'caret_square_o_right', 'eur',
    'gbp', 'usd', 'inr', 'jpy', 'rub', 'krw', 'btc', 'file', 'file_text',
    'sort_alpha_asc', 'sort_alpha_desc', 'sort_amount_asc',
    'sort_amount_desc', 'sort_numeric_asc', 'sort_numeric_desc', 'thumbs_up',
    'thumbs_down', 'youtube_square', 'youtube', 'xing', 'xing_square',
    'youtube_play', 'dropbox', 'stack_overflow', 'instagram', 'flickr', 'adn',
    'bitbucket', 'bitbucket_square', 'tumblr', 'tumblr_square',
    'long_arrow_down', 'long_arrow_up', 'long_arrow_left', 'long_arrow_right',
    'apple', 'windows', 'android', 'dribbble', 'skype', 'foursquare', 'trello',
    'female', 'male', 'gratipay', 'sun_o', 'moon_o', 'archive', 'bug', 'vk',
    'weibo', 'renren', 'pagelines', 'stack_exchange', 'arrow_circle_o_right',
    'arrow_circle_o_left', 'caret_square_o_left', 'dot_circle_o', 'wheelchair',
    'vimeo_square', 'try', 'plus_square_o', 'space_shuttle', 'slack',
    'envelope_square', 'wordpress', 'openid', 'university', 'graduation_cap',
    'yahoo', 'google', 'reddit', 'reddit_square', 'stumbleupon_circle',
    'stumbleupon', 'delicious', 'digg', 'drupal', 'joomla', 'language', 'fax',
    'building', 'child', 'paw', 'spoon', 'cube', 'cubes', 'behance',
    'behance_square', 'steam', 'steam_square', 'recycle', 'car', 'taxi', 'tree',
    'spotify', 'deviantart', 'soundcloud', 'database', 'file_pdf_o',
    'file_word_o', 'file_excel_o', 'file_powerpoint_o', 'file_image_o',
    'file_archive_o', 'file_audio_o', 'file_video_o', 'file_code_o', 'vine',
    'codepen', 'jsfiddle', 'life_ring', 'circle_o_notch', 'rebel', 'empire',
    'git_square', 'git', 'hacker_news', 'tencent_weibo', 'qq', 'weixin',
    'paper_plane', 'paper_plane_o', 'history', 'circle_thin', 'header',
    'paragraph', 'sliders', 'share_alt', 'share_alt_square', 'bomb',
    'futbol_o', 'tty', 'binoculars', 'plug', 'slideshare', 'twitch', 'yelp',
    'newspaper_o', 'wifi', 'calculator', 'paypal', 'google_wallet', 'cc_visa',
    'cc_mastercard', 'cc_discover', 'cc_amex', 'cc_paypal', 'cc_stripe',
    'bell_slash', 'bell_slash_o', 'trash', 'copyright', 'at', 'eyedropper',
    'paint_brush', 'birthday_cake', 'area_chart', 'pie_chart', 'line_chart'
  ]);

  AddIcons(Result, 'Hardware / UI / Symbol', [
    'lastfm', 'lastfm_square', 'toggle_off', 'toggle_on', 'bicycle', 'bus',
    'ioxhost', 'angellist', 'cc', 'ils', 'meanpath', 'buysellads',
    'connectdevelop', 'dashcube', 'forumbee', 'leanpub', 'sellsy',
    'shirtsinbulk', 'simplybuilt', 'skyatlas', 'cart_plus', 'cart_arrow_down',
    'diamond', 'ship', 'user_secret', 'motorcycle', 'street_view', 'heartbeat',
    'venus', 'mars', 'mercury', 'transgender', 'transgender_alt',
    'venus_double', 'mars_double', 'venus_mars', 'mars_stroke',
    'mars_stroke_v', 'mars_stroke_h', 'neuter', 'genderless',
    'facebook_official', 'pinterest_p', 'whatsapp', 'server', 'user_plus',
    'user_times', 'bed', 'viacoin', 'train', 'subway', 'medium',
    'medium_square', 'y_combinator', 'optin_monster', 'opencart',
    'expeditedssl', 'battery_full', 'battery_three_quarters', 'battery_half',
    'battery_quarter', 'battery_empty', 'mouse_pointer', 'i_cursor',
    'object_group', 'object_ungroup', 'sticky_note', 'sticky_note_o', 'cc_jcb',
    'cc_diners_club', 'clone', 'balance_scale', 'hourglass_o',
    'hourglass_start', 'hourglass_half', 'hourglass_end', 'hourglass',
    'hand_rock_o', 'hand_paper_o', 'hand_scissors_o', 'hand_lizard_o',
    'hand_spock_o', 'hand_pointer_o', 'hand_peace_o', 'trademark',
    'registered', 'creative_commons', 'gg', 'gg_circle', 'tripadvisor',
    'odnoklassniki', 'odnoklassniki_square', 'get_pocket', 'wikipedia_w',
    'safari', 'chrome', 'firefox', 'opera', 'internet_explorer', 'television',
    'contao', '500px', 'amazon', 'calendar_plus_o', 'calendar_minus_o',
    'calendar_times_o', 'calendar_check_o', 'industry', 'map_pin', 'map_signs',
    'map_o', 'map', 'commenting', 'commenting_o', 'houzz', 'vimeo',
    'black_tie', 'fonticons', 'reddit_alien', 'edge', 'credit_card_alt',
    'codiepie', 'modx', 'fort_awesome', 'usb', 'product_hunt', 'mixcloud',
    'scribd', 'pause_circle', 'pause_circle_o', 'stop_circle', 'stop_circle_o',
    'shopping_bag', 'shopping_basket', 'hashtag', 'bluetooth', 'bluetooth_b',
    'percent', 'gitlab', 'wpbeginner', 'wpforms', 'envira',
    'universal_access', 'wheelchair_alt', 'question_circle_o', 'blind',
    'audio_description', 'volume_control_phone', 'braille',
    'assistive_listening_systems', 'american_sign_language_interpreting',
    'deaf', 'glide', 'glide_g', 'sign_language', 'low_vision', 'viadeo',
    'viadeo_square', 'snapchat', 'snapchat_ghost', 'snapchat_square',
    'first_order', 'yoast', 'themeisle', 'google_plus_official',
    'font_awesome', 'handshake_o', 'envelope_open', 'envelope_open_o', 'linode',
    'address_book', 'address_book_o', 'address_card', 'address_card_o',
    'user_circle', 'user_circle_o', 'user_o', 'id_badge', 'id_card',
    'id_card_o', 'quora', 'free_code_camp', 'telegram', 'thermometer_full',
    'thermometer_three_quarters', 'thermometer_half', 'thermometer_quarter',
    'thermometer_empty', 'shower', 'bath', 'podcast', 'window_maximize',
    'window_minimize', 'window_restore', 'window_close', 'window_close_o',
    'bandcamp', 'grav', 'etsy', 'imdb', 'ravelry', 'eercast', 'microchip',
    'snowflake_o', 'superpowers', 'wpexplorer', 'meetup', 'mastodon',
    'mastodon_alt', 'fork_awesome', 'peertube', 'diaspora', 'friendica',
    'gnu_social', 'liberapay_square', 'liberapay', 'scuttlebutt', 'hubzilla',
    'social_home', 'artstation', 'discord', 'discord_alt', 'patreon',
    'snowdrift', 'activitypub', 'ethereum', 'keybase', 'shaarli', 'shaarli_o',
    'key_modern', 'xmpp', 'archive_org', 'freedombox', 'facebook_messenger',
    'mastodon_square', 'tipeee', 'react', 'dogmazic', 'zotero', 'nodejs',
    'nextcloud', 'nextcloud_square', 'hackaday', 'laravel', 'signalapp',
    'gnupg', 'php', 'ffmpeg', 'joplin', 'syncthing', 'inkscape', 'matrix_org',
    'pixelfed', 'bootstrap', 'dev_to', 'hashnode', 'jirafeau', 'emby',
    'wikidata', 'gimp', 'c', 'digitalocean', 'att', 'gitea', 'file_epub',
    'python', 'pleroma', 'unsplash', 'hackster', 'spell_check', 'moon', 'sun',
    'f_droid', 'biometric', 'wire', 'tor_onion', 'volume_mute', 'bell_ringing',
    'bell_ringing_o', 'hal', 'jupyter', 'julia', 'classicpress',
    'classicpress_circle', 'open_collective', 'orcid', 'researchgate',
    'funkwhale', 'askfm', 'blockstack', 'boardgamegeek', 'bunny',
    'buymeacoffee', 'cc_by', 'cc_cc', 'cc_nc_eu', 'cc_nc_jp', 'cc_nc',
    'cc_nd', 'cc_pd', 'cc_remix', 'cc_sa', 'cc_share', 'cc_zero',
    'conway_glider', 'csharp', 'email_bulk', 'email_bulk_o', 'gnu',
    'google_play', 'heroku', 'home_assistant', 'java', 'mariadb', 'markdown',
    'mysql', 'nordcast', 'plume', 'postgresql', 'sass_alt', 'sass', 'skate',
    'sketchfab', 'tex', 'textpattern', 'unity'
  ]);
end;

function IsKnownMangoHudNextIcon(const AName: string): Boolean;
var
  Cat: TNextIconArray;
  i: Integer;
begin
  Result := False;
  Cat := GetMangoHudNextIconCatalog;
  for i := 0 to High(Cat) do
    if Cat[i].Name = AName then
      Exit(True);
end;

end.
