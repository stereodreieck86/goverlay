unit mangohud_next_presets;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, StrUtils, Math,
  {$IFDEF UNIX}
  BaseUnix,
  {$ENDIF}
  configmanager, mangohud_next_detect, mangohud_next_yaml;

type
  TMangoNextPresetInfo = record
    Id: string;
    Title: string;
    Subtitle: string;
    Description: string;
    Category: string;
  end;

  TMangoNextPresetArray = array of TMangoNextPresetInfo;

function GetMangoHudNextPresets: TMangoNextPresetArray;
function GenerateNextPresetYaml(const APresetId: string;
  ACoreCount: Integer = 8; AHasGpu0: Boolean = True): string;

function NextPerGameLimitationNotice: string;
function NextProfileSlug(const AName: string): string;
function ListNextAppProfiles(const ADirOverride: string = ''): TStringList;
function LoadNextAppProfile(const AName: string; out AYaml: string;
  const ADirOverride: string = ''): Boolean;
function SaveNextAppProfile(const AName, AYaml: string; out AErrMsg: string;
  const ADirOverride: string = ''): Boolean;
function DeleteNextAppProfile(const AName: string; out AErrMsg: string;
  const ADirOverride: string = ''): Boolean;
function ApplyNextAppProfileToGlobalYaml(const AName: string;
  out AErrMsg: string; const AYamlTargetOverride: string = '';
  const AProfilesDirOverride: string = ''): Boolean;

implementation

function NextPerGameLimitationNotice: string;
begin
  Result :=
    'Upstream MangoHud-next (mangohud-server) reads only global ' +
    '$XDG_CONFIG_HOME/MangoHud/MangoHud.yml and does not load per-game YAML files ' +
    'automatically. Saved per-app profiles here are managed manually by GOverlay ' +
    'and applied to MangoHud.yml on demand.';
end;

function GetMangoHudNextPresets: TMangoNextPresetArray;
begin
  SetLength(Result, 9);

  Result[0].Id := 'upstream_default';
  Result[0].Title := 'Upstream Default';
  Result[0].Subtitle := 'hud_table (stock)';
  Result[0].Description := 'Official MangoHud-next default hud_table configuration.';
  Result[0].Category := 'Standard';

  Result[1].Id := 'minimal_fps';
  Result[1].Title := 'Minimal FPS';
  Result[1].Subtitle := 'FPS + Frametime';
  Result[1].Description := 'Ultra-compact corner overlay with FPS, frametime and graphics API.';
  Result[1].Category := 'Gaming';

  Result[2].Id := 'compact_gaming';
  Result[2].Title := 'Compact Gaming';
  Result[2].Subtitle := 'GPU / CPU / RAM / FPS';
  Result[2].Description := 'Balanced gaming HUD with GPU, CPU, RAM, FPS and frametime graph.';
  Result[2].Category := 'Gaming';

  Result[3].Id := 'benchmark_transparent_compact';
  Result[3].Title := 'Benchmark Transparent Compact';
  Result[3].Subtitle := 'background: false + cell chips';
  Result[3].Description := 'Transparent outer window with semi-transparent cell backgrounds, crisp accents, untruncated CPU/Proton info, and frametime graph.';
  Result[3].Category := 'Benchmark';

  Result[4].Id := 'gpu_benchmark';
  Result[4].Title := 'GPU Benchmark';
  Result[4].Subtitle := 'All GPU + fdinfo';
  Result[4].Description := 'Complete GPU0 telemetry including junction/VRAM temp, fan RPM, power limit, voltage, clocks, VRAM/GTT, and per-process fdinfo load.';
  Result[4].Category := 'Benchmark';

  Result[5].Id := 'cpu_benchmark';
  Result[5].Title := 'CPU Benchmark';
  Result[5].Subtitle := 'Aggregate + per-core';
  Result[5].Description := 'CPU model, governor, aggregate load/temp/freq/power/uncore plus dynamic per-core load & clock grid.';
  Result[5].Category := 'Benchmark';

  Result[6].Id := 'cooling_thermals';
  Result[6].Title := 'Cooling & Thermals';
  Result[6].Subtitle := 'Temps, Fan, Power, Voltage';
  Result[6].Description := 'Focused thermal and power monitoring for GPU and CPU cooling validation.';
  Result[6].Category := 'Diagnostics';

  Result[7].Id := 'full_hardware_monitoring';
  Result[7].Title := 'Full Hardware Monitoring';
  Result[7].Subtitle := 'All implemented metrics';
  Result[7].Description := 'Comprehensive multi-section hardware & frame profile avoiding unimplemented [RAM, TEMP].';
  Result[7].Category := 'Benchmark';

  Result[8].Id := 'diagnostics_exec';
  Result[8].Title := 'Diagnostics & Exec';
  Result[8].Subtitle := 'OS, Kernel, Wine, Layers';
  Result[8].Description := 'System, kernel, OS, Wine/Proton, winesync, GameMode, vkBasalt, client binary and power profile inspection.';
  Result[8].Category := 'Diagnostics';
end;

function MkText(const AText: string; const AColor: string = 'FFFFFFFF';
  const ABgColor: string = ''; AColspan: Integer = 1;
  ASeparator: Boolean = False; const ASepColor: string = '';
  const AAlign: string = ''): TMangoNextCell;
begin
  Result := TMangoNextCell.Create(nckText);
  Result.Text := AText;
  Result.Color := AColor;
  Result.Style.BackgroundColor := ABgColor;
  Result.Style.Colspan := AColspan;
  if ASeparator then
  begin
    Result.Style.HasSeparatorBool := True;
    Result.Style.SeparatorBool := True;
  end;
  if ASepColor <> '' then
    Result.Style.SeparatorColor := ASepColor;
  if AAlign <> '' then
    Result.Style.Align := AAlign;
end;

function MkVal1(const AKey: string; const AColor: string = 'FFFFFFFF';
  const AUnit: string = ''; APrecision: Integer = -1;
  const ABgColor: string = ''; AColspan: Integer = 1;
  const AAlign: string = ''): TMangoNextCell;
begin
  Result := TMangoNextCell.Create(nckValue);
  Result.Ref := MakeMetricRef1(AKey);
  Result.Color := AColor;
  if AUnit <> '' then
  begin
    Result.HasUnit := True;
    Result.UnitText := AUnit;
  end;
  if APrecision >= 0 then
  begin
    Result.HasPrecision := True;
    Result.Precision := APrecision;
  end;
  Result.Style.BackgroundColor := ABgColor;
  Result.Style.Colspan := AColspan;
  if AAlign <> '' then
    Result.Style.Align := AAlign;
end;

function MkVal2(const AScope, AKey: string; const AColor: string = 'FFFFFFFF';
  const AUnit: string = ''; APrecision: Integer = -1;
  const ABgColor: string = ''; AColspan: Integer = 1;
  const AAlign: string = ''): TMangoNextCell;
begin
  Result := TMangoNextCell.Create(nckValue);
  Result.Ref := MakeMetricRef2(AScope, AKey);
  Result.Color := AColor;
  if AUnit <> '' then
  begin
    Result.HasUnit := True;
    Result.UnitText := AUnit;
  end;
  if APrecision >= 0 then
  begin
    Result.HasPrecision := True;
    Result.Precision := APrecision;
  end;
  Result.Style.BackgroundColor := ABgColor;
  Result.Style.Colspan := AColspan;
  if AAlign <> '' then
    Result.Style.Align := AAlign;
end;

function MkVal3(const AScope, AIdx, AKey: string; const AColor: string = 'FFFFFFFF';
  const AUnit: string = ''; APrecision: Integer = -1;
  const ABgColor: string = ''; AColspan: Integer = 1;
  const AAlign: string = ''): TMangoNextCell;
begin
  Result := TMangoNextCell.Create(nckValue);
  Result.Ref := MakeMetricRef3(AScope, AIdx, AKey);
  Result.Color := AColor;
  if AUnit <> '' then
  begin
    Result.HasUnit := True;
    Result.UnitText := AUnit;
  end;
  if APrecision >= 0 then
  begin
    Result.HasPrecision := True;
    Result.Precision := APrecision;
  end;
  Result.Style.BackgroundColor := ABgColor;
  Result.Style.Colspan := AColspan;
  if AAlign <> '' then
    Result.Style.Align := AAlign;
end;

function MkGraph(const AKey: string; const AColor: string = 'EB5B5B';
  const ABgColor: string = ''; AColspan: Integer = 1): TMangoNextCell;
begin
  Result := TMangoNextCell.Create(nckGraph);
  Result.Ref := MakeMetricRef1(AKey);
  Result.Color := AColor;
  Result.Style.BackgroundColor := ABgColor;
  Result.Style.Colspan := AColspan;
end;

function MkProgress3(const AScope, AIdx, AKey: string; AMinVal, AMaxVal: Double;
  const AColor, AProgressBg: string; const ABgColor: string = '';
  AColspan: Integer = 1): TMangoNextCell;
begin
  Result := TMangoNextCell.Create(nckProgress);
  Result.Ref := MakeMetricRef3(AScope, AIdx, AKey);
  Result.HasProgressMin := True;
  Result.ProgressMinIsRef := False;
  Result.ProgressMinVal := AMinVal;
  Result.HasProgressMax := True;
  Result.ProgressMaxIsRef := False;
  Result.ProgressMaxVal := AMaxVal;
  Result.Color := AColor;
  Result.ProgressBgColor := AProgressBg;
  Result.Style.BackgroundColor := ABgColor;
  Result.Style.Colspan := AColspan;
end;

function MkNull(AColspan: Integer = 1; const ABgColor: string = ''): TMangoNextCell;
begin
  Result := TMangoNextCell.Create(nckNull);
  Result.Style.Colspan := AColspan;
  Result.Style.BackgroundColor := ABgColor;
end;

function MkRow(const ACells: array of TMangoNextCell): TMangoNextRow;
var
  i: Integer;
begin
  Result := TMangoNextRow.Create;
  for i := Low(ACells) to High(ACells) do
    Result.AddCell(ACells[i]);
end;

function NewWindowConfig(ABackground: Boolean; AX, AY: Double;
  ACols: Integer; APad, AColGap, ARowGap: Double;
  ATrimBg: Boolean = True): TMangoHudNextConfig;
var
  W: TMangoNextWindow;
begin
  Result := TMangoHudNextConfig.Create;
  Result.Options.HasOptionsBlock := True;
  Result.Options.HasFontSize := True;
  Result.Options.FontSize := 20;
  Result.Options.HasRememberFocus := True;
  Result.Options.RememberFocus := True;

  W := Result.AddWindow;
  W.HasBackground := True;
  W.Background := ABackground;
  W.HasPosition := True;
  W.PositionX := AX;
  W.PositionY := AY;
  W.Table.HasCols := True;
  W.Table.Cols := ACols;
  W.Table.HasPadding := True;
  W.Table.Padding := APad;
  W.Table.HasColGap := True;
  W.Table.ColGap := AColGap;
  W.Table.HasRowGap := True;
  W.Table.RowGap := ARowGap;
  W.Table.HasTrimBackground := True;
  W.Table.TrimBackground := ATrimBg;
end;

function GenerateNextPresetYaml(const APresetId: string;
  ACoreCount: Integer = 8; AHasGpu0: Boolean = True): string;
const
  CLR_GPU   = '2E9762';
  CLR_VRAM  = 'AD64C1';
  CLR_CPU   = '2E97CB';
  CLR_RAM   = 'C26693';
  CLR_FPS   = 'EB5B5B';
  CLR_CYAN  = '46B8E8';
  CLR_MUTED = 'B8C4D4';
  CLR_TEXT  = 'F2F5FA';
  BG_CHIP   = '141820B8';
var
  Cfg: TMangoHudNextConfig;
  T: TMangoNextTable;
  i, CoreLimit: Integer;
  FmtCell: TMangoNextCell;
begin
  if SameText(APresetId, 'upstream_default') then
  begin
    Result := BuiltInDefaultMangoHudNextYaml;
    Exit;
  end;

  CoreLimit := Max(1, Min(ACoreCount, 32));
  Cfg := nil;
  try
    if SameText(APresetId, 'minimal_fps') then
    begin
      Cfg := NewWindowConfig(True, 16, 16, 4, 8, 8, 4);
      Cfg.Options.FontSize := 22;
      T := Cfg.Window(0).Table;
      T.AddRow(MkRow([
        MkVal1('ENGINE_NAME', CLR_FPS),
        MkVal1('FPS', CLR_FPS, 'FPS', 0),
        MkVal1('FRAMETIME', CLR_TEXT, 'ms', 1),
        MkGraph('FRAMETIMES', CLR_FPS)
      ]));
    end
    else if SameText(APresetId, 'compact_gaming') then
    begin
      Cfg := NewWindowConfig(True, 16, 16, 4, 10, 10, 4);
      Cfg.Options.FontSize := 20;
      T := Cfg.Window(0).Table;
      if AHasGpu0 then
      begin
        T.AddRow(MkRow([
          MkText('GPU', CLR_GPU),
          MkVal3('GPU', '0', 'LOAD', CLR_TEXT, '%', 0),
          MkVal3('GPU', '0', 'TEMP', CLR_TEXT, '°C', 0),
          MkVal3('GPU', '0', 'CORE_CLOCK', CLR_MUTED, 'MHz', 0)
        ]));
        T.AddRow(MkRow([
          MkText('VRAM', CLR_VRAM),
          MkVal3('GPU', '0', 'VRAM_USED', CLR_TEXT, 'GiB', 1),
          MkVal3('GPU', '0', 'VRAM_TOTAL', CLR_MUTED, 'GiB', 1),
          MkVal3('GPU', '0', 'POWER', CLR_MUTED, 'W', 0)
        ]));
      end;
      T.AddRow(MkRow([
        MkText('CPU', CLR_CPU),
        MkVal2('CPU', 'LOAD', CLR_TEXT, '%', 0),
        MkVal2('CPU', 'TEMP', CLR_TEXT, '°C', 0),
        MkVal2('CPU', 'FREQ', CLR_MUTED, 'MHz', 0)
      ]));
      T.AddRow(MkRow([
        MkText('RAM', CLR_RAM),
        MkVal2('RAM', 'USED', CLR_TEXT, 'GiB', 1),
        MkVal2('RAM', 'TOTAL', CLR_MUTED, 'GiB', 1),
        MkNull
      ]));
      T.AddRow(MkRow([
        MkVal1('ENGINE_NAME', CLR_FPS),
        MkVal1('FPS', CLR_FPS, 'FPS', 0),
        MkVal1('FRAMETIME', CLR_TEXT, 'ms', 1),
        MkGraph('FRAMETIMES', CLR_FPS)
      ]));
    end
    else if SameText(APresetId, 'benchmark_transparent_compact') then
    begin
      // Transparent outer window with semi-transparent cell chips and zero truncation on CPU_NAME / WINE_VERSION
      Cfg := NewWindowConfig(False, 16, 16, 4, 6, 4, 3, True);
      Cfg.Options.FontSize := 19;
      T := Cfg.Window(0).Table;

      // Header: GPU name & Vulkan driver
      if AHasGpu0 then
      begin
        T.AddRow(MkRow([
          MkText('GPU', CLR_GPU, BG_CHIP, 1, True, '38465C'),
          MkVal3('GPU', '0', 'NAME', CLR_TEXT, '', -1, BG_CHIP, 2),
          MkVal1('VULKAN_DRIVER', CLR_CYAN, '', -1, BG_CHIP, 1, 'right')
        ]));
        T.AddRow(MkRow([
          MkText('GPU0', CLR_GPU, BG_CHIP),
          MkVal3('GPU', '0', 'LOAD', CLR_TEXT, '%', 0, BG_CHIP),
          MkVal3('GPU', '0', 'TEMP', CLR_TEXT, '°C', 0, BG_CHIP),
          MkVal3('GPU', '0', 'POWER', CLR_MUTED, 'W', 0, BG_CHIP)
        ]));
        T.AddRow(MkRow([
          MkText('VRAM', CLR_VRAM, BG_CHIP),
          MkVal3('GPU', '0', 'VRAM_USED', CLR_TEXT, 'GiB', 2, BG_CHIP),
          MkVal3('GPU', '0', 'CORE_CLOCK', CLR_MUTED, 'MHz', 0, BG_CHIP),
          MkVal3('GPU', '0', 'VRAM_CLOCK', CLR_MUTED, 'MHz', 0, BG_CHIP)
        ]));
      end;

      // CPU model (untruncated) + aggregate telemetry
      T.AddRow(MkRow([
        MkText('CPU', CLR_CPU, BG_CHIP, 1, True, '38465C'),
        MkVal1('CPU_NAME', CLR_TEXT, '', -1, BG_CHIP, 3)
      ]));
      T.AddRow(MkRow([
        MkText('LOAD', CLR_CPU, BG_CHIP),
        MkVal2('CPU', 'LOAD', CLR_TEXT, '%', 0, BG_CHIP),
        MkVal2('CPU', 'TEMP', CLR_TEXT, '°C', 0, BG_CHIP),
        MkVal2('CPU', 'POWER', CLR_MUTED, 'W', 0, BG_CHIP)
      ]));

      // Memory
      T.AddRow(MkRow([
        MkText('RAM', CLR_RAM, BG_CHIP),
        MkVal2('RAM', 'USED', CLR_TEXT, 'GiB', 2, BG_CHIP),
        MkVal2('RAM', 'TOTAL', CLR_MUTED, 'GiB', 1, BG_CHIP),
        MkVal2('RAM', 'SWAP_USED', CLR_MUTED, 'GiB', 1, BG_CHIP)
      ]));

      // Runtime / Proton (untruncated)
      T.AddRow(MkRow([
        MkText('WINE', CLR_CYAN, BG_CHIP, 1, True, '38465C'),
        MkVal1('WINE_VERSION', CLR_TEXT, '', -1, BG_CHIP, 2),
        MkVal1('WINESYNC', CLR_CYAN, '', -1, BG_CHIP, 1, 'right')
      ]));

      // Frame & API + Frametimes graph
      T.AddRow(MkRow([
        MkVal1('ENGINE_NAME', CLR_FPS, '', -1, BG_CHIP),
        MkVal1('FPS', CLR_FPS, 'FPS', 1, BG_CHIP),
        MkVal1('FRAMETIME', CLR_TEXT, 'ms', 1, BG_CHIP),
        MkVal1('FRAMETIME_MAX', CLR_MUTED, 'ms', 1, BG_CHIP)
      ]));
      T.AddRow(MkRow([
        MkText('FRAME', CLR_FPS, BG_CHIP),
        MkGraph('FRAMETIMES', CLR_FPS, BG_CHIP, 3)
      ]));
    end
    else if SameText(APresetId, 'gpu_benchmark') then
    begin
      Cfg := NewWindowConfig(True, 16, 16, 4, 10, 10, 4);
      Cfg.Options.FontSize := 19;
      T := Cfg.Window(0).Table;
      T.AddRow(MkRow([
        MkText('GPU0', CLR_GPU, '', 1, True, '38465C'),
        MkVal3('GPU', '0', 'NAME', CLR_TEXT, '', -1, '', 2),
        MkVal1('VULKAN_DRIVER', CLR_CYAN)
      ]));
      T.AddRow(MkRow([
        MkText('Util / Bar', CLR_GPU),
        MkVal3('GPU', '0', 'LOAD', CLR_TEXT, '%', 0),
        MkProgress3('GPU', '0', 'LOAD', 0, 100, CLR_GPU, '303030FF', '', 2)
      ]));
      T.AddRow(MkRow([
        MkText('Proc fdinfo', CLR_GPU),
        MkVal3('GPU', '0', 'PROCESS_LOAD', CLR_TEXT, '%', 0),
        MkVal3('GPU', '0', 'PROCESS_VRAM_USED', CLR_VRAM, 'GiB', 2),
        MkVal3('GPU', '0', 'PROCESS_GTT_USED', CLR_MUTED, 'GiB', 2)
      ]));
      T.AddRow(MkRow([
        MkText('Thermals', CLR_GPU),
        MkVal3('GPU', '0', 'TEMP', CLR_TEXT, '°C', 0),
        MkVal3('GPU', '0', 'JUNCTION_TEMP', CLR_FPS, '°C', 0),
        MkVal3('GPU', '0', 'VRAM_TEMP', CLR_VRAM, '°C', 0)
      ]));
      T.AddRow(MkRow([
        MkText('Clocks', CLR_GPU),
        MkVal3('GPU', '0', 'CORE_CLOCK', CLR_TEXT, 'MHz', 0),
        MkVal3('GPU', '0', 'VRAM_CLOCK', CLR_VRAM, 'MHz', 0),
        MkVal3('GPU', '0', 'FAN_SPEED', CLR_CYAN, 'RPM', 0)
      ]));
      T.AddRow(MkRow([
        MkText('Power / Volt', CLR_GPU),
        MkVal3('GPU', '0', 'POWER', CLR_TEXT, 'W', 0),
        MkVal3('GPU', '0', 'POWER_LIMIT', CLR_MUTED, 'W', 0),
        MkVal3('GPU', '0', 'VOLTAGE', CLR_MUTED, 'mV', 0)
      ]));
      T.AddRow(MkRow([
        MkText('VRAM / GTT', CLR_VRAM),
        MkVal3('GPU', '0', 'VRAM_USED', CLR_TEXT, 'GiB', 2),
        MkVal3('GPU', '0', 'VRAM_TOTAL', CLR_MUTED, 'GiB', 1),
        MkVal3('GPU', '0', 'GTT_USED', CLR_MUTED, 'GiB', 2)
      ]));
      T.AddRow(MkRow([
        MkVal1('ENGINE_NAME', CLR_FPS),
        MkVal1('FPS', CLR_FPS, 'FPS', 1),
        MkVal1('FRAMETIME', CLR_TEXT, 'ms', 2),
        MkGraph('FRAMETIMES', CLR_FPS)
      ]));
    end
    else if SameText(APresetId, 'cpu_benchmark') then
    begin
      Cfg := NewWindowConfig(True, 16, 16, 4, 10, 10, 4);
      Cfg.Options.FontSize := 19;
      T := Cfg.Window(0).Table;
      T.AddRow(MkRow([
        MkText('CPU', CLR_CPU, '', 1, True, '38465C'),
        MkVal1('CPU_NAME', CLR_TEXT, '', -1, '', 2),
        MkVal1('CPU_GOVERNOR', CLR_CYAN)
      ]));
      T.AddRow(MkRow([
        MkText('Aggregate', CLR_CPU),
        MkVal2('CPU', 'LOAD', CLR_TEXT, '%', 0),
        MkVal2('CPU', 'MAX_LOAD', CLR_FPS, '%', 0),
        MkVal2('CPU', 'FREQ', CLR_MUTED, 'MHz', 0)
      ]));
      T.AddRow(MkRow([
        MkText('Thermal/Pwr', CLR_CPU),
        MkVal2('CPU', 'TEMP', CLR_TEXT, '°C', 0),
        MkVal2('CPU', 'POWER', CLR_TEXT, 'W', 0),
        MkVal2('CPU', 'UNCORE_POWER', CLR_MUTED, 'W', 0)
      ]));
      for i := 0 to CoreLimit - 1 do
      begin
        FmtCell := TMangoNextCell.Create(nckFormat);
        FmtCell.Color := CLR_TEXT;
        FmtCell.FormatTemplate := 'C' + IntToStr(i) + ': %d%% %dMHz';
        SetLength(FmtCell.FormatValues, 2);
        FmtCell.FormatValues[0] := MakeMetricRef3('CPU', IntToStr(i), 'LOAD');
        FmtCell.FormatValues[1] := MakeMetricRef3('CPU', IntToStr(i), 'FREQ');
        if (i mod 2) = 0 then
          T.AddRow(MkRow([FmtCell]))
        else
          T.Row(T.RowCount - 1).AddCell(FmtCell);
      end;
      // Pad odd core row and append FPS row
      if (T.RowCount > 0) and (T.Row(T.RowCount - 1).Count = 1) then
        T.Row(T.RowCount - 1).AddCell(MkNull(3))
      else if (T.RowCount > 0) and (T.Row(T.RowCount - 1).Count = 2) then
      begin
        T.Row(T.RowCount - 1).AddCell(MkNull);
        T.Row(T.RowCount - 1).AddCell(MkNull);
      end;
      T.AddRow(MkRow([
        MkVal1('ENGINE_NAME', CLR_FPS),
        MkVal1('FPS', CLR_FPS, 'FPS', 1),
        MkVal1('FRAMETIME', CLR_TEXT, 'ms', 1),
        MkGraph('FRAMETIMES', CLR_FPS)
      ]));
    end
    else if SameText(APresetId, 'cooling_thermals') then
    begin
      Cfg := NewWindowConfig(True, 16, 16, 4, 10, 10, 4);
      Cfg.Options.FontSize := 20;
      T := Cfg.Window(0).Table;
      T.AddRow(MkRow([
        MkText('GPU Therm', CLR_GPU, '', 1, True, '38465C'),
        MkVal3('GPU', '0', 'TEMP', CLR_TEXT, '°C', 0),
        MkVal3('GPU', '0', 'JUNCTION_TEMP', CLR_FPS, '°C', 0),
        MkVal3('GPU', '0', 'VRAM_TEMP', CLR_VRAM, '°C', 0)
      ]));
      T.AddRow(MkRow([
        MkText('GPU Cooling', CLR_GPU),
        MkVal3('GPU', '0', 'FAN_SPEED', CLR_CYAN, 'RPM', 0),
        MkVal3('GPU', '0', 'POWER', CLR_TEXT, 'W', 0),
        MkVal3('GPU', '0', 'POWER_LIMIT', CLR_MUTED, 'W', 0)
      ]));
      T.AddRow(MkRow([
        MkText('GPU Volt/Clk', CLR_GPU),
        MkVal3('GPU', '0', 'VOLTAGE', CLR_TEXT, 'mV', 0),
        MkVal3('GPU', '0', 'CORE_CLOCK', CLR_MUTED, 'MHz', 0),
        MkVal3('GPU', '0', 'LOAD', CLR_MUTED, '%', 0)
      ]));
      T.AddRow(MkRow([
        MkText('CPU Therm', CLR_CPU),
        MkVal2('CPU', 'TEMP', CLR_TEXT, '°C', 0),
        MkVal2('CPU', 'POWER', CLR_TEXT, 'W', 0),
        MkVal2('CPU', 'FREQ', CLR_MUTED, 'MHz', 0)
      ]));
      T.AddRow(MkRow([
        MkText('Power Prof', CLR_CYAN),
        MkVal1('POWER_PROFILE', CLR_TEXT, '', -1, '', 2),
        MkVal1('FPS', CLR_FPS, 'FPS', 0)
      ]));
    end
    else if SameText(APresetId, 'full_hardware_monitoring') then
    begin
      Cfg := NewWindowConfig(True, 16, 16, 4, 10, 10, 4);
      Cfg.Options.FontSize := 18;
      T := Cfg.Window(0).Table;
      if AHasGpu0 then
      begin
        T.AddRow(MkRow([
          MkText('GPU0', CLR_GPU, '', 1, True, '38465C'),
          MkVal3('GPU', '0', 'NAME', CLR_TEXT, '', -1, '', 2),
          MkVal1('VULKAN_DRIVER', CLR_CYAN)
        ]));
        T.AddRow(MkRow([
          MkText('GPU Core', CLR_GPU),
          MkVal3('GPU', '0', 'LOAD', CLR_TEXT, '%', 0),
          MkVal3('GPU', '0', 'TEMP', CLR_TEXT, '°C', 0),
          MkVal3('GPU', '0', 'JUNCTION_TEMP', CLR_FPS, '°C', 0)
        ]));
        T.AddRow(MkRow([
          MkText('GPU Pwr/Fan', CLR_GPU),
          MkVal3('GPU', '0', 'POWER', CLR_TEXT, 'W', 0),
          MkVal3('GPU', '0', 'FAN_SPEED', CLR_CYAN, 'RPM', 0),
          MkVal3('GPU', '0', 'VOLTAGE', CLR_MUTED, 'mV', 0)
        ]));
        T.AddRow(MkRow([
          MkText('VRAM / Clk', CLR_VRAM),
          MkVal3('GPU', '0', 'VRAM_USED', CLR_TEXT, 'GiB', 2),
          MkVal3('GPU', '0', 'VRAM_TOTAL', CLR_MUTED, 'GiB', 1),
          MkVal3('GPU', '0', 'CORE_CLOCK', CLR_MUTED, 'MHz', 0)
        ]));
      end;
      T.AddRow(MkRow([
        MkText('CPU', CLR_CPU, '', 1, True, '38465C'),
        MkVal1('CPU_NAME', CLR_TEXT, '', -1, '', 2),
        MkVal1('CPU_GOVERNOR', CLR_CYAN)
      ]));
      T.AddRow(MkRow([
        MkText('CPU Load', CLR_CPU),
        MkVal2('CPU', 'LOAD', CLR_TEXT, '%', 0),
        MkVal2('CPU', 'MAX_LOAD', CLR_FPS, '%', 0),
        MkVal2('CPU', 'TEMP', CLR_TEXT, '°C', 0)
      ]));
      T.AddRow(MkRow([
        MkText('CPU Clk/Pwr', CLR_CPU),
        MkVal2('CPU', 'FREQ', CLR_TEXT, 'MHz', 0),
        MkVal2('CPU', 'POWER', CLR_TEXT, 'W', 0),
        MkVal2('CPU', 'UNCORE_POWER', CLR_MUTED, 'W', 0)
      ]));
      // Intentionally uses RAM.USED / RAM.TOTAL / RAM.SWAP_USED (avoids unimplemented [RAM, TEMP])
      T.AddRow(MkRow([
        MkText('Memory', CLR_RAM),
        MkVal2('RAM', 'USED', CLR_TEXT, 'GiB', 2),
        MkVal2('RAM', 'TOTAL', CLR_MUTED, 'GiB', 1),
        MkVal2('RAM', 'SWAP_USED', CLR_MUTED, 'GiB', 2)
      ]));
      T.AddRow(MkRow([
        MkText('Runtime', CLR_CYAN, '', 1, True, '38465C'),
        MkVal1('WINE_VERSION', CLR_TEXT, '', -1, '', 2),
        MkVal1('WINESYNC', CLR_CYAN)
      ]));
      T.AddRow(MkRow([
        MkText('Client', CLR_FPS),
        MkVal1('ENGINE_NAME', CLR_FPS),
        MkVal1('FPS', CLR_FPS, 'FPS', 1),
        MkVal1('FRAMETIME', CLR_TEXT, 'ms', 1)
      ]));
      T.AddRow(MkRow([
        MkText('Frametimes', CLR_FPS),
        MkGraph('FRAMETIMES', CLR_FPS, '', 2),
        MkVal1('RESOLUTION', CLR_MUTED)
      ]));
    end
    else if SameText(APresetId, 'diagnostics_exec') then
    begin
      Cfg := NewWindowConfig(True, 16, 16, 4, 10, 10, 4);
      Cfg.Options.FontSize := 18;
      T := Cfg.Window(0).Table;
      T.AddRow(MkRow([MkText('OS', CLR_CYAN), MkVal1('OS_NAME', CLR_TEXT, '', -1, '', 2), MkVal1('KERNEL', CLR_MUTED)]));
      T.AddRow(MkRow([MkText('CPU', CLR_CPU), MkVal1('CPU_NAME', CLR_TEXT, '', -1, '', 2), MkVal1('CPU_GOVERNOR', CLR_CYAN)]));
      T.AddRow(MkRow([MkText('Session', CLR_CYAN), MkVal1('DESKTOP_SESSION', CLR_TEXT), MkVal1('POWER_PROFILE', CLR_MUTED), MkVal1('ARCH', CLR_CYAN)]));
      T.AddRow(MkRow([MkText('Client', CLR_FPS), MkVal1('CLIENT_EXE', CLR_TEXT, '', -1, '', 2), MkVal1('ENGINE_NAME', CLR_FPS)]));
      T.AddRow(MkRow([MkText('Wine', CLR_CYAN), MkVal1('WINE_VERSION', CLR_TEXT, '', -1, '', 2), MkVal1('WINESYNC', CLR_CYAN)]));
      T.AddRow(MkRow([MkText('Layers', CLR_CYAN), MkVal1('GAMEMODE', CLR_TEXT), MkVal1('VKBASALT', CLR_TEXT), MkVal1('VULKAN_DRIVER', CLR_CYAN)]));
      T.AddRow(MkRow([MkText('Display', CLR_FPS), MkVal1('RESOLUTION', CLR_TEXT), MkVal1('HDR', CLR_CYAN), MkVal1('FPS', CLR_FPS, 'FPS', 1)]));
    end
    else
    begin
      Result := BuiltInDefaultMangoHudNextYaml;
      Exit;
    end;

    Result := EmitMangoHudNextYaml(Cfg);
  finally
    Cfg.Free;
  end;
end;

function NextProfileSlug(const AName: string): string;
var
  i: Integer;
  C: Char;
  Trimmed: string;
begin
  Result := '';
  Trimmed := Trim(AName);
  for i := 1 to Length(Trimmed) do
  begin
    C := Trimmed[i];
    if C in ['a'..'z', 'A'..'Z', '0'..'9', '-', '_'] then
      Result := Result + C
    else if C in [' ', '.', ':'] then
      Result := Result + '_';
  end;
  while Pos('__', Result) > 0 do
    Result := StringReplace(Result, '__', '_', [rfReplaceAll]);
  Result := Trim(Result);
  if (Result = '') or (Result = '.') or (Result = '..') then
    Result := 'profile';
end;

function ResolveProfilesDir(const ADirOverride: string): string;
begin
  if Trim(ADirOverride) <> '' then
    Result := IncludeTrailingPathDelimiter(ADirOverride)
  else
    Result := IncludeTrailingPathDelimiter(NextGetGoverlayNextProfilesDir);
end;

function ListNextAppProfiles(const ADirOverride: string = ''): TStringList;
var
  Dir: string;
  SR: TSearchRec;
begin
  Result := TStringList.Create;
  Result.Sorted := True;
  Result.Duplicates := dupIgnore;
  Dir := ResolveProfilesDir(ADirOverride);
  if not DirectoryExists(Dir) then
    Exit;
  if FindFirst(Dir + '*.yml', faAnyFile and not faDirectory, SR) = 0 then
  begin
    try
      repeat
        Result.Add(ChangeFileExt(SR.Name, ''));
      until FindNext(SR) <> 0;
    finally
      FindClose(SR);
    end;
  end;
end;

function LoadNextAppProfile(const AName: string; out AYaml: string;
  const ADirOverride: string = ''): Boolean;
var
  Path: string;
  SL: TStringList;
begin
  Result := False;
  AYaml := '';
  Path := ResolveProfilesDir(ADirOverride) + NextProfileSlug(AName) + '.yml';
  if not FileExists(Path) then
    Exit;
  SL := TStringList.Create;
  try
    SL.LoadFromFile(Path);
    AYaml := SL.Text;
    Result := True;
  finally
    SL.Free;
  end;
end;

function SaveNextAppProfile(const AName, AYaml: string; out AErrMsg: string;
  const ADirOverride: string = ''): Boolean;
var
  Dir, Path: string;
begin
  Dir := ResolveProfilesDir(ADirOverride);
  TConfigManager.EnsureDirectoryExists(Dir);
  Path := Dir + NextProfileSlug(AName) + '.yml';
  Result := SaveMangoHudNextYamlAtomic(Path, AYaml, True, AErrMsg);
end;

function DeleteNextAppProfile(const AName: string; out AErrMsg: string;
  const ADirOverride: string = ''): Boolean;
var
  Path: string;
begin
  AErrMsg := '';
  Path := ResolveProfilesDir(ADirOverride) + NextProfileSlug(AName) + '.yml';
  if not FileExists(Path) then
  begin
    AErrMsg := 'Profile not found: ' + Path;
    Exit(False);
  end;
  Result := DeleteFile(Path);
  if not Result then
    AErrMsg := 'Failed to delete profile: ' + Path;
end;

function ApplyNextAppProfileToGlobalYaml(const AName: string;
  out AErrMsg: string; const AYamlTargetOverride: string = '';
  const AProfilesDirOverride: string = ''): Boolean;
var
  YamlText, TargetPath: string;
begin
  Result := False;
  AErrMsg := '';
  if not LoadNextAppProfile(AName, YamlText, AProfilesDirOverride) then
  begin
    AErrMsg := 'Profile not found: ' + AName;
    Exit(False);
  end;
  if Trim(AYamlTargetOverride) <> '' then
    TargetPath := AYamlTargetOverride
  else
    TargetPath := NextGetMangoHudYmlPath;
  Result := SaveMangoHudNextYamlAtomic(TargetPath, YamlText, True, AErrMsg);
end;

end.
