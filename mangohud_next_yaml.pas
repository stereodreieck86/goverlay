unit mangohud_next_yaml;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, StrUtils, Math,
  {$IFDEF UNIX}
  BaseUnix,
  {$ENDIF}
  configmanager;

type
  TYamlNodeKind = (
    ynkNull,
    ynkBool,
    ynkInt,
    ynkFloat,
    ynkString,
    ynkSequence,
    ynkMapping
  );

  TYamlQuoteStyle = (
    yqsNone,
    yqsSingle,
    yqsDouble
  );

  TYamlNode = class
  public
    Kind: TYamlNodeKind;
    ScalarText: string;
    QuoteStyle: TYamlQuoteStyle;
    IsFlow: Boolean;
    LeadingComments: TStringList;
    InlineComment: string;
    Items: TFPList;   // of TYamlNode
    Keys: TStringList;
    Values: TFPList;  // of TYamlNode
    constructor Create(AKind: TYamlNodeKind = ynkNull);
    destructor Destroy; override;
    function Clone: TYamlNode;
    procedure ClearChildren;
    function AddItem(ANode: TYamlNode): Integer;
    function IndexOfKey(const AKey: string): Integer;
    function FindKey(const AKey: string): TYamlNode;
    procedure SetKey(const AKey: string; ANode: TYamlNode);
    procedure DeleteKey(const AKey: string);
    function AsString(const ADefault: string = ''): string;
    function AsBool(ADefault: Boolean = False): Boolean;
    function AsInt(ADefault: Integer = 0): Integer;
    function AsFloat(ADefault: Double = 0.0): Double;
  end;

  TMangoNextCellKind = (
    nckNull,
    nckText,
    nckValue,
    nckFormat,
    nckProgress,
    nckGraph,
    nckExec,
    nckIcon,
    nckTable
  );

  TMangoNextCellStyle = record
    Padding: Double;            // < 0 means unset (-1.0)
    HasSeparatorBool: Boolean;
    SeparatorBool: Boolean;
    HasSeparatorText: Boolean;
    SeparatorText: string;
    SeparatorColor: string;
    SeparatorThickness: Double; // default 1.0
    BackgroundColor: string;
    FontSize: Double;           // 0 means unset
    FontScale: Double;          // 1.0 default
    Colspan: Integer;           // 1 default
    Truncate: Integer;          // 0 means unset
    Wrap: Integer;              // 0 means unset
    HasValueReserve: Boolean;
    ValueReserve: Integer;
    Align: string;              // '', 'left', 'center', 'right'
  end;

  TMangoNextMetricRef = record
    TokenCount: Integer; // 1: MetricKey, 2: [Scope, MetricKey], 3: [Scope, IndexStr, MetricKey]
    Scope: string;
    IndexStr: string;
    MetricKey: string;
  end;

  TMangoNextTable = class;

  TMangoNextCell = class
  public
    Kind: TMangoNextCellKind;
    Text: string;
    Color: string;
    Ref: TMangoNextMetricRef;
    UnitText: string;
    HasUnit: Boolean;
    UnitBoolFalse: Boolean;
    UnitBoolTrue: Boolean;
    Precision: Integer;
    HasPrecision: Boolean;

    // FormatCell
    FormatTemplate: string;
    FormatValues: array of TMangoNextMetricRef;

    // ProgressCell
    ProgressMinIsRef: Boolean;
    ProgressMinVal: Double;
    ProgressMinRef: TMangoNextMetricRef;
    HasProgressMin: Boolean;
    ProgressMaxIsRef: Boolean;
    ProgressMaxVal: Double;
    ProgressMaxRef: TMangoNextMetricRef;
    HasProgressMax: Boolean;
    ProgressBgColor: string;

    // GraphCell (unused upstream fields preserved if present)
    HasGraphExtra: Boolean;
    GraphWidth: Integer;
    GraphHeight: Integer;
    GraphMin: Integer;
    GraphMax: Integer;
    GraphColor: string;

    // ExecCell
    ExecCommand: string;

    // IconCell
    IconName: string;

    // TableCell
    SubTable: TMangoNextTable;

    Style: TMangoNextCellStyle;
    RawAst: TYamlNode;

    constructor Create(AKind: TMangoNextCellKind = nckNull);
    destructor Destroy; override;
    function Clone: TMangoNextCell;
  end;

  TMangoNextRow = class
  public
    Cells: TFPList; // of TMangoNextCell
    constructor Create;
    destructor Destroy; override;
    function Count: Integer;
    function Cell(AIdx: Integer): TMangoNextCell;
    procedure AddCell(ACell: TMangoNextCell);
    function Clone: TMangoNextRow;
  end;

  TMangoNextTable = class
  public
    Font: string;
    HasPadding: Boolean;
    Padding: Double;
    HasCols: Boolean;
    Cols: Integer;
    HasColGap: Boolean;
    ColGap: Double;
    HasRowGap: Boolean;
    RowGap: Double;
    HasDebugCellBoxes: Boolean;
    DebugCellBoxes: Boolean;
    HasTrimBackground: Boolean;
    TrimBackground: Boolean;
    Rows: TFPList; // of TMangoNextRow
    RawAst: TYamlNode;
    constructor Create;
    destructor Destroy; override;
    function RowCount: Integer;
    function Row(AIdx: Integer): TMangoNextRow;
    procedure AddRow(ARow: TMangoNextRow);
    function EffectiveColCount: Integer;
    function Clone: TMangoNextTable;
  end;

  TMangoNextWindow = class
  public
    HasBackground: Boolean;
    Background: Boolean;
    HasPosition: Boolean;
    PositionX: Double;
    PositionY: Double;
    Table: TMangoNextTable;
    RawAst: TYamlNode;
    constructor Create;
    destructor Destroy; override;
    function Clone: TMangoNextWindow;
  end;

  TMangoNextOptions = record
    HasOptionsBlock: Boolean;
    Blacklist: TStringList;
    HasBlacklist: Boolean;
    Allowlist: TStringList;
    HasAllowlist: Boolean;
    AllowlistOnly: Boolean;
    HasAllowlistOnly: Boolean;
    DesktopBlacklist: Boolean;
    HasDesktopBlacklist: Boolean;
    Font: string;
    HasFont: Boolean;
    FontSize: Integer;
    HasFontSize: Boolean;
    FpsLimit: Double;
    HasFpsLimit: Boolean;
    HudPosition: string;
    HasHudPosition: Boolean;
    IncludeUnverifiedSensors: Boolean;
    HasIncludeUnverifiedSensors: Boolean;
    IncludeUnverifiedInStats: Boolean;
    HasIncludeUnverifiedInStats: Boolean;
    NoDisplay: Boolean;
    HasNoDisplay: Boolean;
    Output: string;
    HasOutput: Boolean;
    RememberFocus: Boolean;
    HasRememberFocus: Boolean;
    Sensors: TStringList;
    HasSensors: Boolean;
    SensorDiagnostics: Boolean;
    HasSensorDiagnostics: Boolean;
    SensorStatsPaused: Boolean;
    HasSensorStatsPaused: Boolean;
    SensorAvgWindowMs: Integer;
    HasSensorAvgWindowMs: Boolean;
    Benchmark: Boolean;
    HasBenchmark: Boolean;
    BenchmarkPaused: Boolean;
    HasBenchmarkPaused: Boolean;
    LogDirectory: string;
    HasLogDirectory: Boolean;
    LogHardwareCsv: Boolean;
    HasLogHardwareCsv: Boolean;
    LogFrameCsv: Boolean;
    HasLogFrameCsv: Boolean;
    LogHardwareIntervalMs: Integer;
    HasLogHardwareIntervalMs: Boolean;
    LogDurationS: Integer;
    HasLogDurationS: Boolean;
    HotkeyToggleHud: string;
    HasHotkeyToggleHud: Boolean;
    HotkeyToggleHudPosition: string;
    HasHotkeyToggleHudPosition: Boolean;
    HotkeyToggleLogging: string;
    HasHotkeyToggleLogging: Boolean;
    HotkeyResetStats: string;
    HasHotkeyResetStats: Boolean;
    HotkeyResetSensorMetrics: string;
    HasHotkeyResetSensorMetrics: Boolean;
    HotkeyResetFpsMetrics: string;
    HasHotkeyResetFpsMetrics: Boolean;
    HotkeyPauseStats: string;
    HasHotkeyPauseStats: Boolean;
    HotkeyReloadCfg: string;
    HasHotkeyReloadCfg: Boolean;
    MarginX: Integer;
    HasMarginX: Boolean;
    MarginY: Integer;
    HasMarginY: Boolean;
    BlockSpacing: Integer;
    HasBlockSpacing: Boolean;
    BlockArrangement: string;
    HasBlockArrangement: Boolean;
    ShowHardwareBlock: Boolean;
    HasShowHardwareBlock: Boolean;
    ShowLiveBlock: Boolean;
    HasShowLiveBlock: Boolean;
    HardwareFontSize: Integer;
    HasHardwareFontSize: Boolean;
    LiveFontSize: Integer;
    HasLiveFontSize: Boolean;
    Aliases: TStringList; // Key=Value pairs from options.aliases
    HasAliases: Boolean;
    // Future upstream PR #2229 hook (preserved cleanly if present)
    CpuCustomTempSensor: string;
    HasCpuCustomTempSensor: Boolean;
  end;

  TMangoHudNextConfig = class
  public
    Options: TMangoNextOptions;
    UseLegacyHudTable: Boolean;
    Windows: TFPList; // of TMangoNextWindow
    RootAst: TYamlNode;
    ParseWarnings: TStringList;
    FileHeaderComments: TStringList;
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    procedure ResetToDefault;
    function WindowCount: Integer;
    function Window(AIdx: Integer): TMangoNextWindow;
    function AddWindow: TMangoNextWindow;
    function Clone: TMangoHudNextConfig;
  end;

  TMangoNextDiagSeverity = (ndsInfo, ndsWarning, ndsError);

  TMangoNextDiagnostic = record
    Severity: TMangoNextDiagSeverity;
    Code: string;
    Path: string;
    Message: string;
  end;

  TMangoNextDiagnosticArray = array of TMangoNextDiagnostic;

function DefaultCellStyle: TMangoNextCellStyle;
function IsValidHudPositionStr(const S: string): Boolean;
function MakeMetricRef1(const AKey: string): TMangoNextMetricRef;
function MakeMetricRef2(const AScope, AKey: string): TMangoNextMetricRef;
function MakeMetricRef3(const AScope, AIdx, AKey: string): TMangoNextMetricRef;
function MetricRefToDisplayStr(const ARef: TMangoNextMetricRef): string;
function MetricRefToYamlNode(const ARef: TMangoNextMetricRef): TYamlNode;

function ParseYamlDocument(const AText: string; out ARoot: TYamlNode;
  out AErrors: TStringList): Boolean;
function EmitYamlDocument(ARoot: TYamlNode;
  AHeaderComments: TStrings = nil): string;

function ParseMangoHudNextYaml(const AYamlText: string;
  out AConfig: TMangoHudNextConfig; out AErrors: TStringList): Boolean;
function EmitMangoHudNextYaml(AConfig: TMangoHudNextConfig): string;

function LoadMangoHudNextConfigFromFile(const AFilePath: string;
  out AConfig: TMangoHudNextConfig; out AErrors: TStringList): Boolean;
function SaveMangoHudNextYamlAtomic(const AFilePath, AYamlText: string;
  AValidate: Boolean; out AErrMsg: string): Boolean;
function RollbackMangoHudNextYaml(const AFilePath: string;
  out ARestoredFrom, AErrMsg: string): Boolean;

function ValidateMangoHudNextConfig(AConfig: TMangoHudNextConfig): TMangoNextDiagnosticArray;
function HasValidationErrors(const ADiags: TMangoNextDiagnosticArray): Boolean;
function CollectExecCommands(AConfig: TMangoHudNextConfig): TStringList;
function IsValidHexColorString(const AColor: string): Boolean;

function BuiltInDefaultMangoHudNextYaml: string;

implementation

const
  DEFAULT_CELL_COLOR = 'FFFFFFFF';

function DefaultCellStyle: TMangoNextCellStyle;
begin
  Result := Default(TMangoNextCellStyle);
  Result.Padding := -1.0;
  Result.SeparatorThickness := 1.0;
  Result.FontScale := 1.0;
  Result.Colspan := 1;
end;

function MakeMetricRef1(const AKey: string): TMangoNextMetricRef;
begin
  Result := Default(TMangoNextMetricRef);
  Result.TokenCount := 1;
  Result.Scope := 'GLOBAL';
  Result.MetricKey := Trim(AKey);
end;

function MakeMetricRef2(const AScope, AKey: string): TMangoNextMetricRef;
begin
  Result := Default(TMangoNextMetricRef);
  Result.TokenCount := 2;
  Result.Scope := Trim(AScope);
  Result.MetricKey := Trim(AKey);
end;

function MakeMetricRef3(const AScope, AIdx, AKey: string): TMangoNextMetricRef;
begin
  Result := Default(TMangoNextMetricRef);
  Result.TokenCount := 3;
  Result.Scope := Trim(AScope);
  Result.IndexStr := Trim(AIdx);
  Result.MetricKey := Trim(AKey);
end;

function MetricRefToDisplayStr(const ARef: TMangoNextMetricRef): string;
begin
  case ARef.TokenCount of
    2: Result := '[' + ARef.Scope + ', ' + ARef.MetricKey + ']';
    3: Result := '[' + ARef.Scope + ', ' + ARef.IndexStr + ', ' + ARef.MetricKey + ']';
  else
    Result := ARef.MetricKey;
  end;
end;

function MakeScalarNode(AKind: TYamlNodeKind; const AText: string;
  AQuote: TYamlQuoteStyle = yqsNone): TYamlNode;
begin
  Result := TYamlNode.Create(AKind);
  Result.ScalarText := AText;
  Result.QuoteStyle := AQuote;
end;

function IsHexLikeScientificConflict(const S: string): Boolean;
var
  i, EPos: Integer;
  AllHex: Boolean;
begin
  Result := False;
  if (Length(S) <> 6) and (Length(S) <> 8) then
    Exit;
  AllHex := True;
  EPos := 0;
  for i := 1 to Length(S) do
  begin
    if not (S[i] in ['0'..'9', 'a'..'f', 'A'..'F']) then
    begin
      AllHex := False;
      Break;
    end;
    if (S[i] in ['e', 'E']) and (EPos = 0) then
      EPos := i;
  end;
  if AllHex and (EPos > 1) and (EPos < Length(S)) then
  begin
    // Strings like 2e9762 are valid YAML floats (overflow) if unquoted!
    Result := True;
    for i := 1 to EPos - 1 do
      if not (S[i] in ['0'..'9']) then
        Result := False;
    for i := EPos + 1 to Length(S) do
      if not (S[i] in ['0'..'9']) then
        Result := False;
  end;
end;

function MakeColorScalarNode(const AColor: string): TYamlNode;
begin
  Result := MakeScalarNode(ynkString, AColor, yqsDouble);
end;

function MetricRefToYamlNode(const ARef: TMangoNextMetricRef): TYamlNode;
begin
  if ARef.TokenCount = 2 then
  begin
    Result := TYamlNode.Create(ynkSequence);
    Result.IsFlow := True;
    Result.AddItem(MakeScalarNode(ynkString, ARef.Scope));
    Result.AddItem(MakeScalarNode(ynkString, ARef.MetricKey));
  end
  else if ARef.TokenCount = 3 then
  begin
    Result := TYamlNode.Create(ynkSequence);
    Result.IsFlow := True;
    Result.AddItem(MakeScalarNode(ynkString, ARef.Scope));
    if StrToIntDef(ARef.IndexStr, -1) >= 0 then
      Result.AddItem(MakeScalarNode(ynkInt, ARef.IndexStr))
    else
      Result.AddItem(MakeScalarNode(ynkString, ARef.IndexStr));
    Result.AddItem(MakeScalarNode(ynkString, ARef.MetricKey));
  end
  else
  begin
    Result := MakeScalarNode(ynkString, ARef.MetricKey);
  end;
end;

{ TYamlNode }

constructor TYamlNode.Create(AKind: TYamlNodeKind);
begin
  inherited Create;
  Kind := AKind;
  QuoteStyle := yqsNone;
  IsFlow := False;
  LeadingComments := TStringList.Create;
  Items := TFPList.Create;
  Keys := TStringList.Create;
  Values := TFPList.Create;
end;

destructor TYamlNode.Destroy;
begin
  ClearChildren;
  LeadingComments.Free;
  Items.Free;
  Keys.Free;
  Values.Free;
  inherited Destroy;
end;

procedure TYamlNode.ClearChildren;
var
  i: Integer;
begin
  for i := 0 to Items.Count - 1 do
    TYamlNode(Items[i]).Free;
  Items.Clear;
  for i := 0 to Values.Count - 1 do
    TYamlNode(Values[i]).Free;
  Values.Clear;
  Keys.Clear;
end;

function TYamlNode.Clone: TYamlNode;
var
  i: Integer;
begin
  Result := TYamlNode.Create(Kind);
  Result.ScalarText := ScalarText;
  Result.QuoteStyle := QuoteStyle;
  Result.IsFlow := IsFlow;
  Result.LeadingComments.Assign(LeadingComments);
  Result.InlineComment := InlineComment;
  for i := 0 to Items.Count - 1 do
    Result.Items.Add(TYamlNode(Items[i]).Clone);
  for i := 0 to Keys.Count - 1 do
  begin
    Result.Keys.Add(Keys[i]);
    Result.Values.Add(TYamlNode(Values[i]).Clone);
  end;
end;

function TYamlNode.AddItem(ANode: TYamlNode): Integer;
begin
  Result := Items.Add(ANode);
end;

function TYamlNode.IndexOfKey(const AKey: string): Integer;
var
  i: Integer;
begin
  for i := 0 to Keys.Count - 1 do
    if Keys[i] = AKey then
      Exit(i);
  Result := -1;
end;

function TYamlNode.FindKey(const AKey: string): TYamlNode;
var
  Idx: Integer;
begin
  Idx := IndexOfKey(AKey);
  if Idx >= 0 then
    Result := TYamlNode(Values[Idx])
  else
    Result := nil;
end;

procedure TYamlNode.SetKey(const AKey: string; ANode: TYamlNode);
var
  Idx: Integer;
begin
  Idx := IndexOfKey(AKey);
  if Idx >= 0 then
  begin
    if TYamlNode(Values[Idx]) <> ANode then
    begin
      if TYamlNode(Values[Idx]) <> nil then
        ANode.LeadingComments.Assign(TYamlNode(Values[Idx]).LeadingComments);
      TYamlNode(Values[Idx]).Free;
      Values[Idx] := ANode;
    end;
  end
  else
  begin
    Keys.Add(AKey);
    Values.Add(ANode);
  end;
end;

procedure TYamlNode.DeleteKey(const AKey: string);
var
  Idx: Integer;
begin
  Idx := IndexOfKey(AKey);
  if Idx >= 0 then
  begin
    TYamlNode(Values[Idx]).Free;
    Values.Delete(Idx);
    Keys.Delete(Idx);
  end;
end;

function TYamlNode.AsString(const ADefault: string): string;
begin
  if Kind = ynkNull then
    Result := ADefault
  else if Kind in [ynkString, ynkInt, ynkFloat, ynkBool] then
    Result := ScalarText
  else
    Result := ADefault;
end;

function TYamlNode.AsBool(ADefault: Boolean): Boolean;
var
  S: string;
begin
  if Kind = ynkNull then
    Exit(ADefault);
  S := LowerCase(Trim(ScalarText));
  if (S = 'true') or (S = '1') or (S = 'yes') or (S = 'on') then
    Result := True
  else if (S = 'false') or (S = '0') or (S = 'no') or (S = 'off') then
    Result := False
  else
    Result := ADefault;
end;

function TYamlNode.AsInt(ADefault: Integer): Integer;
begin
  if Kind in [ynkInt, ynkString, ynkFloat] then
    Result := StrToIntDef(Trim(ScalarText), ADefault)
  else
    Result := ADefault;
end;

function TYamlNode.AsFloat(ADefault: Double): Double;
var
  FS: TFormatSettings;
  V: Double;
begin
  FS := DefaultFormatSettings;
  FS.DecimalSeparator := '.';
  if (Kind in [ynkFloat, ynkInt, ynkString]) and
     TryStrToFloat(Trim(ScalarText), V, FS) then
    Result := V
  else
    Result := ADefault;
end;

{ TMangoNextCell }

constructor TMangoNextCell.Create(AKind: TMangoNextCellKind);
begin
  inherited Create;
  Kind := AKind;
  Color := '';
  Precision := 1;
  Style := DefaultCellStyle;
  SubTable := nil;
  RawAst := nil;
end;

destructor TMangoNextCell.Destroy;
begin
  FreeAndNil(SubTable);
  FreeAndNil(RawAst);
  inherited Destroy;
end;

function TMangoNextCell.Clone: TMangoNextCell;
var
  i: Integer;
begin
  Result := TMangoNextCell.Create(Kind);
  Result.Text := Text;
  Result.Color := Color;
  Result.Ref := Ref;
  Result.UnitText := UnitText;
  Result.HasUnit := HasUnit;
  Result.UnitBoolFalse := UnitBoolFalse;
  Result.UnitBoolTrue := UnitBoolTrue;
  Result.Precision := Precision;
  Result.HasPrecision := HasPrecision;
  Result.FormatTemplate := FormatTemplate;
  SetLength(Result.FormatValues, Length(FormatValues));
  for i := 0 to High(FormatValues) do
    Result.FormatValues[i] := FormatValues[i];
  Result.ProgressMinIsRef := ProgressMinIsRef;
  Result.ProgressMinVal := ProgressMinVal;
  Result.ProgressMinRef := ProgressMinRef;
  Result.HasProgressMin := HasProgressMin;
  Result.ProgressMaxIsRef := ProgressMaxIsRef;
  Result.ProgressMaxVal := ProgressMaxVal;
  Result.ProgressMaxRef := ProgressMaxRef;
  Result.HasProgressMax := HasProgressMax;
  Result.ProgressBgColor := ProgressBgColor;
  Result.HasGraphExtra := HasGraphExtra;
  Result.GraphWidth := GraphWidth;
  Result.GraphHeight := GraphHeight;
  Result.GraphMin := GraphMin;
  Result.GraphMax := GraphMax;
  Result.GraphColor := GraphColor;
  Result.ExecCommand := ExecCommand;
  Result.IconName := IconName;
  Result.Style := Style;
  if SubTable <> nil then
    Result.SubTable := SubTable.Clone;
  if RawAst <> nil then
    Result.RawAst := RawAst.Clone;
end;

{ TMangoNextRow }

constructor TMangoNextRow.Create;
begin
  inherited Create;
  Cells := TFPList.Create;
end;

destructor TMangoNextRow.Destroy;
var
  i: Integer;
begin
  for i := 0 to Cells.Count - 1 do
    TMangoNextCell(Cells[i]).Free;
  Cells.Free;
  inherited Destroy;
end;

function TMangoNextRow.Count: Integer;
begin
  Result := Cells.Count;
end;

function TMangoNextRow.Cell(AIdx: Integer): TMangoNextCell;
begin
  Result := TMangoNextCell(Cells[AIdx]);
end;

procedure TMangoNextRow.AddCell(ACell: TMangoNextCell);
begin
  Cells.Add(ACell);
end;

function TMangoNextRow.Clone: TMangoNextRow;
var
  i: Integer;
begin
  Result := TMangoNextRow.Create;
  for i := 0 to Cells.Count - 1 do
    Result.AddCell(Cell(i).Clone);
end;

{ TMangoNextTable }

constructor TMangoNextTable.Create;
begin
  inherited Create;
  Rows := TFPList.Create;
  ColGap := 8.0;
  RowGap := -2.0;
  Padding := 0.0;
  RawAst := nil;
end;

destructor TMangoNextTable.Destroy;
var
  i: Integer;
begin
  for i := 0 to Rows.Count - 1 do
    TMangoNextRow(Rows[i]).Free;
  Rows.Free;
  FreeAndNil(RawAst);
  inherited Destroy;
end;

function TMangoNextTable.RowCount: Integer;
begin
  Result := Rows.Count;
end;

function TMangoNextTable.Row(AIdx: Integer): TMangoNextRow;
begin
  Result := TMangoNextRow(Rows[AIdx]);
end;

procedure TMangoNextTable.AddRow(ARow: TMangoNextRow);
begin
  Rows.Add(ARow);
end;

function TMangoNextTable.EffectiveColCount: Integer;
var
  r, c, RowCols, Span: Integer;
  RRow: TMangoNextRow;
begin
  Result := 0;
  for r := 0 to Rows.Count - 1 do
  begin
    RRow := Row(r);
    RowCols := 0;
    for c := 0 to RRow.Count - 1 do
    begin
      Span := Max(1, RRow.Cell(c).Style.Colspan);
      Inc(RowCols, Span);
    end;
    if RowCols > Result then
      Result := RowCols;
  end;
end;

function TMangoNextTable.Clone: TMangoNextTable;
var
  i: Integer;
begin
  Result := TMangoNextTable.Create;
  Result.Font := Font;
  Result.HasPadding := HasPadding;
  Result.Padding := Padding;
  Result.HasCols := HasCols;
  Result.Cols := Cols;
  Result.HasColGap := HasColGap;
  Result.ColGap := ColGap;
  Result.HasRowGap := HasRowGap;
  Result.RowGap := RowGap;
  Result.HasDebugCellBoxes := HasDebugCellBoxes;
  Result.DebugCellBoxes := DebugCellBoxes;
  Result.HasTrimBackground := HasTrimBackground;
  Result.TrimBackground := TrimBackground;
  for i := 0 to Rows.Count - 1 do
    Result.AddRow(Row(i).Clone);
  if RawAst <> nil then
    Result.RawAst := RawAst.Clone;
end;

{ TMangoNextWindow }

constructor TMangoNextWindow.Create;
begin
  inherited Create;
  Background := True;
  PositionX := 10.0;
  PositionY := 10.0;
  Table := TMangoNextTable.Create;
  RawAst := nil;
end;

destructor TMangoNextWindow.Destroy;
begin
  Table.Free;
  FreeAndNil(RawAst);
  inherited Destroy;
end;

function TMangoNextWindow.Clone: TMangoNextWindow;
begin
  Result := TMangoNextWindow.Create;
  Result.HasBackground := HasBackground;
  Result.Background := Background;
  Result.HasPosition := HasPosition;
  Result.PositionX := PositionX;
  Result.PositionY := PositionY;
  Result.Table.Free;
  Result.Table := Table.Clone;
  if RawAst <> nil then
    Result.RawAst := RawAst.Clone;
end;

{ TMangoHudNextConfig }

constructor TMangoHudNextConfig.Create;
begin
  inherited Create;
  Options.Blacklist := TStringList.Create;
  Options.Allowlist := TStringList.Create;
  Options.Sensors := TStringList.Create;
  Options.Aliases := TStringList.Create;
  Options.DesktopBlacklist := True;
  Options.Font := 'default';
  Options.FontSize := 24;
  Options.FpsLimit := 0.0;
  Options.NoDisplay := False;
  Options.Output := 'app';
  Options.RememberFocus := False;
  Options.LogHardwareIntervalMs := 1000;
  Options.HotkeyToggleHud := 'Shift_R+F12';
  Options.HotkeyToggleHudPosition := 'Shift_R+F11';
  Options.HotkeyToggleLogging := 'Ctrl+Shift+F12';
  Options.HotkeyResetStats := 'Ctrl+Shift+F11';
  Options.HotkeyPauseStats := 'Ctrl+Shift+F10';
  Options.MarginX := 10;
  Options.MarginY := 10;
  Options.BlockSpacing := 12;
  Options.BlockArrangement := 'horizontal';
  Options.ShowHardwareBlock := True;
  Options.ShowLiveBlock := True;
  Options.HardwareFontSize := 0;
  Options.LiveFontSize := 0;
  Windows := TFPList.Create;
  RootAst := nil;
  ParseWarnings := TStringList.Create;
  FileHeaderComments := TStringList.Create;
end;

destructor TMangoHudNextConfig.Destroy;
begin
  Clear;
  Options.Blacklist.Free;
  Options.Allowlist.Free;
  Options.Sensors.Free;
  Options.Aliases.Free;
  Windows.Free;
  ParseWarnings.Free;
  FileHeaderComments.Free;
  inherited Destroy;
end;

procedure TMangoHudNextConfig.Clear;
var
  i: Integer;
begin
  for i := 0 to Windows.Count - 1 do
    TMangoNextWindow(Windows[i]).Free;
  Windows.Clear;
  FreeAndNil(RootAst);
  Options.Blacklist.Clear;
  Options.Allowlist.Clear;
  Options.Sensors.Clear;
  Options.Aliases.Clear;
  Options.HasOptionsBlock := False;
  Options.HasBlacklist := False;
  Options.HasAllowlist := False;
  Options.HasAllowlistOnly := False;
  Options.AllowlistOnly := False;
  Options.HasDesktopBlacklist := False;
  Options.DesktopBlacklist := True;
  Options.HasFont := False;
  Options.Font := 'default';
  Options.HasFontSize := False;
  Options.FontSize := 24;
  Options.HasFpsLimit := False;
  Options.FpsLimit := 0.0;
  Options.HasHudPosition := False;
  Options.HudPosition := '';
  Options.HasIncludeUnverifiedSensors := False;
  Options.IncludeUnverifiedSensors := False;
  Options.HasIncludeUnverifiedInStats := False;
  Options.IncludeUnverifiedInStats := False;
  Options.HasNoDisplay := False;
  Options.NoDisplay := False;
  Options.HasOutput := False;
  Options.Output := 'app';
  Options.HasRememberFocus := False;
  Options.RememberFocus := False;
  Options.HasSensors := False;
  Options.HasSensorDiagnostics := False;
  Options.SensorDiagnostics := False;
  Options.HasSensorStatsPaused := False;
  Options.SensorStatsPaused := False;
  Options.HasSensorAvgWindowMs := False;
  Options.SensorAvgWindowMs := 0;
  Options.HasBenchmark := False;
  Options.Benchmark := False;
  Options.HasBenchmarkPaused := False;
  Options.BenchmarkPaused := False;
  Options.HasLogDirectory := False;
  Options.LogDirectory := '';
  Options.HasLogHardwareCsv := False;
  Options.LogHardwareCsv := False;
  Options.HasLogFrameCsv := False;
  Options.LogFrameCsv := False;
  Options.HasLogHardwareIntervalMs := False;
  Options.LogHardwareIntervalMs := 1000;
  Options.HasLogDurationS := False;
  Options.LogDurationS := 0;
  Options.HasHotkeyToggleHud := False;
  Options.HotkeyToggleHud := 'Shift_R+F12';
  Options.HasHotkeyToggleHudPosition := False;
  Options.HotkeyToggleHudPosition := 'Shift_R+F11';
  Options.HasHotkeyToggleLogging := False;
  Options.HotkeyToggleLogging := 'Ctrl+Shift+F12';
  Options.HasHotkeyResetStats := False;
  Options.HotkeyResetStats := 'Ctrl+Shift+F11';
  Options.HasHotkeyResetSensorMetrics := False;
  Options.HotkeyResetSensorMetrics := '';
  Options.HasHotkeyResetFpsMetrics := False;
  Options.HotkeyResetFpsMetrics := '';
  Options.HasHotkeyPauseStats := False;
  Options.HotkeyPauseStats := 'Ctrl+Shift+F10';
  Options.HasHotkeyReloadCfg := False;
  Options.HotkeyReloadCfg := '';
  Options.HasMarginX := False;
  Options.MarginX := 10;
  Options.HasMarginY := False;
  Options.MarginY := 10;
  Options.HasBlockSpacing := False;
  Options.BlockSpacing := 12;
  Options.HasBlockArrangement := False;
  Options.BlockArrangement := 'horizontal';
  Options.HasShowHardwareBlock := False;
  Options.ShowHardwareBlock := True;
  Options.HasShowLiveBlock := False;
  Options.ShowLiveBlock := True;
  Options.HasHardwareFontSize := False;
  Options.HardwareFontSize := 0;
  Options.HasLiveFontSize := False;
  Options.LiveFontSize := 0;
  Options.HasAliases := False;
  Options.HasCpuCustomTempSensor := False;
  Options.CpuCustomTempSensor := '';
  UseLegacyHudTable := False;
  ParseWarnings.Clear;
  FileHeaderComments.Clear;
end;

function TMangoHudNextConfig.WindowCount: Integer;
begin
  Result := Windows.Count;
end;

function TMangoHudNextConfig.Window(AIdx: Integer): TMangoNextWindow;
begin
  Result := TMangoNextWindow(Windows[AIdx]);
end;

function TMangoHudNextConfig.AddWindow: TMangoNextWindow;
begin
  Result := TMangoNextWindow.Create;
  Windows.Add(Result);
end;

procedure TMangoHudNextConfig.ResetToDefault;
var
  DefYaml: string;
  Parsed: TMangoHudNextConfig;
  Errs: TStringList;
begin
  Clear;
  DefYaml := BuiltInDefaultMangoHudNextYaml;
  if ParseMangoHudNextYaml(DefYaml, Parsed, Errs) then
  begin
    try
      Options.HasOptionsBlock := Parsed.Options.HasOptionsBlock;
      Options.Blacklist.Assign(Parsed.Options.Blacklist);
      Options.HasBlacklist := Parsed.Options.HasBlacklist;
      Options.Allowlist.Assign(Parsed.Options.Allowlist);
      Options.HasAllowlist := Parsed.Options.HasAllowlist;
      Options.AllowlistOnly := Parsed.Options.AllowlistOnly;
      Options.HasAllowlistOnly := Parsed.Options.HasAllowlistOnly;
      Options.DesktopBlacklist := Parsed.Options.DesktopBlacklist;
      Options.HasDesktopBlacklist := Parsed.Options.HasDesktopBlacklist;
      Options.Font := Parsed.Options.Font;
      Options.HasFont := Parsed.Options.HasFont;
      Options.FontSize := Parsed.Options.FontSize;
      Options.HasFontSize := Parsed.Options.HasFontSize;
      Options.FpsLimit := Parsed.Options.FpsLimit;
      Options.HasFpsLimit := Parsed.Options.HasFpsLimit;
      Options.HudPosition := Parsed.Options.HudPosition;
      Options.HasHudPosition := Parsed.Options.HasHudPosition;
      Options.IncludeUnverifiedSensors := Parsed.Options.IncludeUnverifiedSensors;
      Options.HasIncludeUnverifiedSensors := Parsed.Options.HasIncludeUnverifiedSensors;
      Options.IncludeUnverifiedInStats := Parsed.Options.IncludeUnverifiedInStats;
      Options.HasIncludeUnverifiedInStats := Parsed.Options.HasIncludeUnverifiedInStats;
      Options.NoDisplay := Parsed.Options.NoDisplay;
      Options.HasNoDisplay := Parsed.Options.HasNoDisplay;
      Options.Output := Parsed.Options.Output;
      Options.HasOutput := Parsed.Options.HasOutput;
      Options.RememberFocus := Parsed.Options.RememberFocus;
      Options.HasRememberFocus := Parsed.Options.HasRememberFocus;
      Options.Sensors.Assign(Parsed.Options.Sensors);
      Options.HasSensors := Parsed.Options.HasSensors;
      Options.SensorDiagnostics := Parsed.Options.SensorDiagnostics;
      Options.HasSensorDiagnostics := Parsed.Options.HasSensorDiagnostics;
      Options.SensorStatsPaused := Parsed.Options.SensorStatsPaused;
      Options.HasSensorStatsPaused := Parsed.Options.HasSensorStatsPaused;
      Options.SensorAvgWindowMs := Parsed.Options.SensorAvgWindowMs;
      Options.HasSensorAvgWindowMs := Parsed.Options.HasSensorAvgWindowMs;
      Options.Benchmark := Parsed.Options.Benchmark;
      Options.HasBenchmark := Parsed.Options.HasBenchmark;
      Options.BenchmarkPaused := Parsed.Options.BenchmarkPaused;
      Options.HasBenchmarkPaused := Parsed.Options.HasBenchmarkPaused;
      Options.LogDirectory := Parsed.Options.LogDirectory;
      Options.HasLogDirectory := Parsed.Options.HasLogDirectory;
      Options.LogHardwareCsv := Parsed.Options.LogHardwareCsv;
      Options.HasLogHardwareCsv := Parsed.Options.HasLogHardwareCsv;
      Options.LogFrameCsv := Parsed.Options.LogFrameCsv;
      Options.HasLogFrameCsv := Parsed.Options.HasLogFrameCsv;
      Options.LogHardwareIntervalMs := Parsed.Options.LogHardwareIntervalMs;
      Options.HasLogHardwareIntervalMs := Parsed.Options.HasLogHardwareIntervalMs;
      Options.LogDurationS := Parsed.Options.LogDurationS;
      Options.HasLogDurationS := Parsed.Options.HasLogDurationS;
      Options.HotkeyToggleHud := Parsed.Options.HotkeyToggleHud;
      Options.HasHotkeyToggleHud := Parsed.Options.HasHotkeyToggleHud;
      Options.HotkeyToggleHudPosition := Parsed.Options.HotkeyToggleHudPosition;
      Options.HasHotkeyToggleHudPosition := Parsed.Options.HasHotkeyToggleHudPosition;
      Options.HotkeyToggleLogging := Parsed.Options.HotkeyToggleLogging;
      Options.HasHotkeyToggleLogging := Parsed.Options.HasHotkeyToggleLogging;
      Options.HotkeyResetStats := Parsed.Options.HotkeyResetStats;
      Options.HasHotkeyResetStats := Parsed.Options.HasHotkeyResetStats;
      Options.HotkeyResetSensorMetrics := Parsed.Options.HotkeyResetSensorMetrics;
      Options.HasHotkeyResetSensorMetrics := Parsed.Options.HasHotkeyResetSensorMetrics;
      Options.HotkeyResetFpsMetrics := Parsed.Options.HotkeyResetFpsMetrics;
      Options.HasHotkeyResetFpsMetrics := Parsed.Options.HasHotkeyResetFpsMetrics;
      Options.HotkeyPauseStats := Parsed.Options.HotkeyPauseStats;
      Options.HasHotkeyPauseStats := Parsed.Options.HasHotkeyPauseStats;
      Options.HotkeyReloadCfg := Parsed.Options.HotkeyReloadCfg;
      Options.HasHotkeyReloadCfg := Parsed.Options.HasHotkeyReloadCfg;
      Options.Aliases.Assign(Parsed.Options.Aliases);
      Options.HasAliases := Parsed.Options.HasAliases;
      UseLegacyHudTable := Parsed.UseLegacyHudTable;
      while Parsed.Windows.Count > 0 do
      begin
        Windows.Add(Parsed.Windows[0]);
        Parsed.Windows.Delete(0);
      end;
      RootAst := Parsed.RootAst;
      Parsed.RootAst := nil;
    finally
      Parsed.Free;
      Errs.Free;
    end;
  end
  else
  begin
    Errs.Free;
    AddWindow;
  end;
end;

function TMangoHudNextConfig.Clone: TMangoHudNextConfig;
var
  i: Integer;
begin
  Result := TMangoHudNextConfig.Create;
  Result.Options.HasOptionsBlock := Options.HasOptionsBlock;
  Result.Options.Blacklist.Assign(Options.Blacklist);
  Result.Options.HasBlacklist := Options.HasBlacklist;
  Result.Options.Allowlist.Assign(Options.Allowlist);
  Result.Options.HasAllowlist := Options.HasAllowlist;
  Result.Options.AllowlistOnly := Options.AllowlistOnly;
  Result.Options.HasAllowlistOnly := Options.HasAllowlistOnly;
  Result.Options.DesktopBlacklist := Options.DesktopBlacklist;
  Result.Options.HasDesktopBlacklist := Options.HasDesktopBlacklist;
  Result.Options.Font := Options.Font;
  Result.Options.HasFont := Options.HasFont;
  Result.Options.FontSize := Options.FontSize;
  Result.Options.HasFontSize := Options.HasFontSize;
  Result.Options.FpsLimit := Options.FpsLimit;
  Result.Options.HasFpsLimit := Options.HasFpsLimit;
  Result.Options.HudPosition := Options.HudPosition;
  Result.Options.HasHudPosition := Options.HasHudPosition;
  Result.Options.IncludeUnverifiedSensors := Options.IncludeUnverifiedSensors;
  Result.Options.HasIncludeUnverifiedSensors := Options.HasIncludeUnverifiedSensors;
  Result.Options.IncludeUnverifiedInStats := Options.IncludeUnverifiedInStats;
  Result.Options.HasIncludeUnverifiedInStats := Options.HasIncludeUnverifiedInStats;
  Result.Options.NoDisplay := Options.NoDisplay;
  Result.Options.HasNoDisplay := Options.HasNoDisplay;
  Result.Options.Output := Options.Output;
  Result.Options.HasOutput := Options.HasOutput;
  Result.Options.RememberFocus := Options.RememberFocus;
  Result.Options.HasRememberFocus := Options.HasRememberFocus;
  Result.Options.Sensors.Assign(Options.Sensors);
  Result.Options.HasSensors := Options.HasSensors;
  Result.Options.SensorDiagnostics := Options.SensorDiagnostics;
  Result.Options.HasSensorDiagnostics := Options.HasSensorDiagnostics;
  Result.Options.SensorStatsPaused := Options.SensorStatsPaused;
  Result.Options.HasSensorStatsPaused := Options.HasSensorStatsPaused;
  Result.Options.SensorAvgWindowMs := Options.SensorAvgWindowMs;
  Result.Options.HasSensorAvgWindowMs := Options.HasSensorAvgWindowMs;
  Result.Options.Benchmark := Options.Benchmark;
  Result.Options.HasBenchmark := Options.HasBenchmark;
  Result.Options.BenchmarkPaused := Options.BenchmarkPaused;
  Result.Options.HasBenchmarkPaused := Options.HasBenchmarkPaused;
  Result.Options.LogDirectory := Options.LogDirectory;
  Result.Options.HasLogDirectory := Options.HasLogDirectory;
  Result.Options.LogHardwareCsv := Options.LogHardwareCsv;
  Result.Options.HasLogHardwareCsv := Options.HasLogHardwareCsv;
  Result.Options.LogFrameCsv := Options.LogFrameCsv;
  Result.Options.HasLogFrameCsv := Options.HasLogFrameCsv;
  Result.Options.LogHardwareIntervalMs := Options.LogHardwareIntervalMs;
  Result.Options.HasLogHardwareIntervalMs := Options.HasLogHardwareIntervalMs;
  Result.Options.LogDurationS := Options.LogDurationS;
  Result.Options.HasLogDurationS := Options.HasLogDurationS;
  Result.Options.HotkeyToggleHud := Options.HotkeyToggleHud;
  Result.Options.HasHotkeyToggleHud := Options.HasHotkeyToggleHud;
  Result.Options.HotkeyToggleHudPosition := Options.HotkeyToggleHudPosition;
  Result.Options.HasHotkeyToggleHudPosition := Options.HasHotkeyToggleHudPosition;
  Result.Options.HotkeyToggleLogging := Options.HotkeyToggleLogging;
  Result.Options.HasHotkeyToggleLogging := Options.HasHotkeyToggleLogging;
  Result.Options.HotkeyResetStats := Options.HotkeyResetStats;
  Result.Options.HasHotkeyResetStats := Options.HasHotkeyResetStats;
  Result.Options.HotkeyResetSensorMetrics := Options.HotkeyResetSensorMetrics;
  Result.Options.HasHotkeyResetSensorMetrics := Options.HasHotkeyResetSensorMetrics;
  Result.Options.HotkeyResetFpsMetrics := Options.HotkeyResetFpsMetrics;
  Result.Options.HasHotkeyResetFpsMetrics := Options.HasHotkeyResetFpsMetrics;
  Result.Options.HotkeyPauseStats := Options.HotkeyPauseStats;
  Result.Options.HasHotkeyPauseStats := Options.HasHotkeyPauseStats;
  Result.Options.HotkeyReloadCfg := Options.HotkeyReloadCfg;
  Result.Options.HasHotkeyReloadCfg := Options.HasHotkeyReloadCfg;
  Result.Options.Aliases.Assign(Options.Aliases);
  Result.Options.HasAliases := Options.HasAliases;
  Result.Options.CpuCustomTempSensor := Options.CpuCustomTempSensor;
  Result.Options.HasCpuCustomTempSensor := Options.HasCpuCustomTempSensor;
  Result.UseLegacyHudTable := UseLegacyHudTable;
  Result.ParseWarnings.Assign(ParseWarnings);
  Result.FileHeaderComments.Assign(FileHeaderComments);
  for i := 0 to Windows.Count - 1 do
    Result.Windows.Add(Window(i).Clone);
  if RootAst <> nil then
    Result.RootAst := RootAst.Clone;
end;

{ ============================================================================
  PURE-FPC YAML 1.2 PARSER
  Supports:
  - Block mappings & sequences with arbitrary indentation
  - Multi-line flow sequences [ ... ] and flow mappings { ... }
  - Nested flow constructs (e.g. [[RAM, USED], [RAM, TOTAL]])
  - Single-quoted and double-quoted scalars with escape sequences
  - Comment preservation (leading + inline comments)
  - Document markers (--- / ...)
  ============================================================================ }

type
  TYamlParser = class
  private
    FSrc: string;
    FLen: Integer;
    FPos: Integer;
    FLine: Integer;
    FCol: Integer;
    FErrors: TStringList;
    FPendingComments: TStringList;

    function EOF: Boolean;
    function Peek(AOffset: Integer = 0): Char;
    procedure Advance(ACount: Integer = 1);
    procedure AddError(const AMsg: string);
    procedure SkipHorizontalSpaces;
    procedure ConsumeInlineWhitespaceAndComment(out AInlineComment: string);
    procedure SkipBlankAndCommentLines(ACaptureComments: Boolean = True);
    function CurrentIndent: Integer;
    function LookAheadAtLineStartIsSeqDash: Boolean;
    function FindColonSeparatorOnLine(AInFlow: Boolean): Integer;
    function ParseQuotedDouble: string;
    function ParseQuotedSingle: string;
    function ClassifyUnquotedScalar(const S: string; AWasQuoted: Boolean;
      AQuote: TYamlQuoteStyle): TYamlNode;
    function ParseFlowSequence: TYamlNode;
    function ParseFlowMapping: TYamlNode;
    function ParseFlowScalar(AStopOnComma, AStopOnBracket, AStopOnBrace: Boolean): TYamlNode;
    function ParseFlowValue: TYamlNode;
    function ParseBlockNode(AMinIndent: Integer): TYamlNode;
    function ParseBlockSequence(ASeqIndent: Integer): TYamlNode;
    function ParseBlockMapping(AMapIndent: Integer): TYamlNode;
    procedure AttachPendingComments(ANode: TYamlNode);
  public
    constructor Create(const AText: string; AErrors: TStringList);
    destructor Destroy; override;
    function ParseRoot(out ARoot: TYamlNode): Boolean;
  end;

constructor TYamlParser.Create(const AText: string; AErrors: TStringList);
begin
  inherited Create;
  // Normalize CRLF -> LF and strip UTF-8 BOM if present
  FSrc := StringReplace(AText, #13#10, #10, [rfReplaceAll]);
  FSrc := StringReplace(FSrc, #13, #10, [rfReplaceAll]);
  if (Length(FSrc) >= 3) and (FSrc[1] = #$EF) and (FSrc[2] = #$BB) and (FSrc[3] = #$BF) then
    Delete(FSrc, 1, 3);
  FLen := Length(FSrc);
  FPos := 1;
  FLine := 1;
  FCol := 1;
  FErrors := AErrors;
  FPendingComments := TStringList.Create;
end;

destructor TYamlParser.Destroy;
begin
  FPendingComments.Free;
  inherited Destroy;
end;

function TYamlParser.EOF: Boolean;
begin
  Result := FPos > FLen;
end;

function TYamlParser.Peek(AOffset: Integer): Char;
var
  Idx: Integer;
begin
  Idx := FPos + AOffset;
  if (Idx >= 1) and (Idx <= FLen) then
    Result := FSrc[Idx]
  else
    Result := #0;
end;

procedure TYamlParser.Advance(ACount: Integer);
var
  i: Integer;
begin
  for i := 1 to ACount do
  begin
    if FPos > FLen then
      Break;
    if FSrc[FPos] = #10 then
    begin
      Inc(FLine);
      FCol := 1;
    end
    else
      Inc(FCol);
    Inc(FPos);
  end;
end;

procedure TYamlParser.AddError(const AMsg: string);
begin
  FErrors.Add(Format('Line %d, Col %d: %s', [FLine, FCol, AMsg]));
end;

procedure TYamlParser.SkipHorizontalSpaces;
begin
  while (not EOF) and (Peek in [' ', #9]) do
    Advance;
end;

procedure TYamlParser.ConsumeInlineWhitespaceAndComment(out AInlineComment: string);
var
  StartPos: Integer;
begin
  AInlineComment := '';
  SkipHorizontalSpaces;
  if Peek = '#' then
  begin
    StartPos := FPos;
    while (not EOF) and (Peek <> #10) do
      Advance;
    AInlineComment := TrimRight(Copy(FSrc, StartPos, FPos - StartPos));
  end;
  if Peek = #10 then
    Advance;
end;

procedure TYamlParser.SkipBlankAndCommentLines(ACaptureComments: Boolean);
var
  SavePos, SaveLine, SaveCol, LineStart: Integer;
  LineText, Trimmed: string;
begin
  while not EOF do
  begin
    SavePos := FPos;
    SaveLine := FLine;
    SaveCol := FCol;
    LineStart := FPos;
    while (not EOF) and (Peek <> #10) do
      Advance;
    LineText := Copy(FSrc, LineStart, FPos - LineStart);
    Trimmed := Trim(LineText);
    if (Trimmed = '') or (Trimmed[1] = '#') or (Trimmed = '---') or (Trimmed = '...') then
    begin
      if ACaptureComments and (Trimmed <> '') and (Trimmed[1] = '#') then
        FPendingComments.Add(TrimLeft(LineText));
      if Peek = #10 then
        Advance;
    end
    else
    begin
      FPos := SavePos;
      FLine := SaveLine;
      FCol := SaveCol;
      Break;
    end;
  end;
end;

function TYamlParser.CurrentIndent: Integer;
var
  i: Integer;
begin
  Result := 0;
  i := FPos;
  while (i <= FLen) and (FSrc[i] = ' ') do
  begin
    Inc(Result);
    Inc(i);
  end;
end;

function TYamlParser.LookAheadAtLineStartIsSeqDash: Boolean;
var
  i: Integer;
begin
  i := FPos;
  while (i <= FLen) and (FSrc[i] = ' ') do
    Inc(i);
  Result := (i <= FLen) and (FSrc[i] = '-') and
    ((i = FLen) or (FSrc[i + 1] in [' ', #9, #10, #0]));
end;

function TYamlParser.FindColonSeparatorOnLine(AInFlow: Boolean): Integer;
var
  i: Integer;
  InSingle, InDouble: Boolean;
  FlowDepth: Integer;
  Ch, NextCh: Char;
begin
  Result := 0;
  i := FPos;
  InSingle := False;
  InDouble := False;
  FlowDepth := 0;
  while (i <= FLen) and (FSrc[i] <> #10) do
  begin
    Ch := FSrc[i];
    if InSingle then
    begin
      if Ch = '''' then
      begin
        if (i < FLen) and (FSrc[i + 1] = '''') then
          Inc(i)
        else
          InSingle := False;
      end;
    end
    else if InDouble then
    begin
      if (Ch = '\') and (i < FLen) then
        Inc(i)
      else if Ch = '"' then
        InDouble := False;
    end
    else
    begin
      if Ch = '''' then
        InSingle := True
      else if Ch = '"' then
        InDouble := True
      else if Ch in ['[', '{'] then
        Inc(FlowDepth)
      else if Ch in [']', '}'] then
      begin
        if FlowDepth > 0 then
          Dec(FlowDepth)
        else if AInFlow then
          Break;
      end
      else if (Ch = '#') and ((i = FPos) or (FSrc[i - 1] in [' ', #9])) then
        Break
      else if AInFlow and (FlowDepth = 0) and (Ch = ',') then
        Break
      else if (Ch = ':') and (FlowDepth = 0) then
      begin
        if i = FLen then
          NextCh := #0
        else
          NextCh := FSrc[i + 1];
        if (NextCh in [' ', #9, #10, #0]) or (AInFlow and (NextCh in [',', '}', ']'])) then
          Exit(i);
      end;
    end;
    Inc(i);
  end;
end;

function TYamlParser.ParseQuotedDouble: string;
var
  Ch: Char;
begin
  Result := '';
  Advance; // skip opening "
  while not EOF do
  begin
    Ch := Peek;
    if Ch = '"' then
    begin
      Advance;
      Exit;
    end;
    if Ch = '\' then
    begin
      Advance;
      if EOF then
      begin
        AddError('Unterminated escape in double-quoted string');
        Exit;
      end;
      Ch := Peek;
      Advance;
      case Ch of
        'n': Result := Result + #10;
        'r': Result := Result + #13;
        't': Result := Result + #9;
        '\': Result := Result + '\';
        '"': Result := Result + '"';
        '/': Result := Result + '/';
        '0': Result := Result + #0;
      else
        Result := Result + Ch;
      end;
    end
    else
    begin
      Result := Result + Ch;
      Advance;
    end;
  end;
  AddError('Unterminated double-quoted string');
end;

function TYamlParser.ParseQuotedSingle: string;
var
  Ch: Char;
begin
  Result := '';
  Advance; // skip opening '
  while not EOF do
  begin
    Ch := Peek;
    if Ch = '''' then
    begin
      if Peek(1) = '''' then
      begin
        Result := Result + '''';
        Advance(2);
        Continue;
      end;
      Advance;
      Exit;
    end;
    Result := Result + Ch;
    Advance;
  end;
  AddError('Unterminated single-quoted string');
end;

function TYamlParser.ClassifyUnquotedScalar(const S: string; AWasQuoted: Boolean;
  AQuote: TYamlQuoteStyle): TYamlNode;
var
  LowS: string;
  IVal: Int64;
  FVal: Double;
  FS: TFormatSettings;
  HasDotOrExp: Boolean;
  i: Integer;
begin
  if AWasQuoted then
  begin
    Result := MakeScalarNode(ynkString, S, AQuote);
    Exit;
  end;

  LowS := LowerCase(Trim(S));
  if (LowS = '') or (LowS = 'null') or (LowS = '~') then
  begin
    Result := MakeScalarNode(ynkNull, 'null', yqsNone);
    Exit;
  end;
  if (LowS = 'true') or (LowS = 'false') then
  begin
    Result := MakeScalarNode(ynkBool, LowS, yqsNone);
    Exit;
  end;
  if TryStrToInt64(Trim(S), IVal) then
  begin
    Result := MakeScalarNode(ynkInt, Trim(S), yqsNone);
    Exit;
  end;

  HasDotOrExp := False;
  for i := 1 to Length(S) do
    if S[i] in ['.', 'e', 'E'] then
    begin
      HasDotOrExp := True;
      Break;
    end;
  FS := DefaultFormatSettings;
  FS.DecimalSeparator := '.';
  if HasDotOrExp and TryStrToFloat(Trim(S), FVal, FS) and (not IsNan(FVal)) and (not IsInfinite(FVal)) then
  begin
    Result := MakeScalarNode(ynkFloat, Trim(S), yqsNone);
    Exit;
  end;

  Result := MakeScalarNode(ynkString, S, yqsNone);
end;

procedure TYamlParser.AttachPendingComments(ANode: TYamlNode);
begin
  if (ANode <> nil) and (FPendingComments.Count > 0) then
  begin
    ANode.LeadingComments.AddStrings(FPendingComments);
    FPendingComments.Clear;
  end;
end;

function TYamlParser.ParseFlowScalar(AStopOnComma, AStopOnBracket,
  AStopOnBrace: Boolean): TYamlNode;
var
  Ch: Char;
  Raw: string;
begin
  SkipBlankAndCommentLines(False);
  SkipHorizontalSpaces;

  if Peek = '"' then
  begin
    Raw := ParseQuotedDouble;
    Result := ClassifyUnquotedScalar(Raw, True, yqsDouble);
    Exit;
  end;
  if Peek = '''' then
  begin
    Raw := ParseQuotedSingle;
    Result := ClassifyUnquotedScalar(Raw, True, yqsSingle);
    Exit;
  end;

  Raw := '';
  while not EOF do
  begin
    Ch := Peek;
    if Ch in [#10, #13] then
      Break;
    if AStopOnComma and (Ch = ',') then
      Break;
    if AStopOnBracket and (Ch = ']') then
      Break;
    if AStopOnBrace and (Ch = '}') then
      Break;
    if (Ch = '#') and ((Raw = '') or (Raw[Length(Raw)] in [' ', #9])) then
      Break;
    Raw := Raw + Ch;
    Advance;
  end;
  Result := ClassifyUnquotedScalar(Trim(Raw), False, yqsNone);
end;

function TYamlParser.ParseFlowSequence: TYamlNode;
var
  Item: TYamlNode;
begin
  Result := TYamlNode.Create(ynkSequence);
  Result.IsFlow := True;
  Advance; // skip [

  while not EOF do
  begin
    // Skip whitespace, newlines and comments inside multi-line flow sequence
    while not EOF do
    begin
      SkipHorizontalSpaces;
      if Peek = '#' then
      begin
        while (not EOF) and (Peek <> #10) do
          Advance;
      end;
      if Peek = #10 then
        Advance
      else
        Break;
    end;

    if Peek = ']' then
    begin
      Advance;
      Exit;
    end;

    Item := ParseFlowValue;
    Result.AddItem(Item);

    while not EOF do
    begin
      SkipHorizontalSpaces;
      if Peek = '#' then
      begin
        while (not EOF) and (Peek <> #10) do
          Advance;
      end;
      if Peek = #10 then
        Advance
      else
        Break;
    end;

    if Peek = ',' then
    begin
      Advance;
      Continue;
    end
    else if Peek = ']' then
    begin
      Advance;
      Exit;
    end
    else
    begin
      AddError('Expected "," or "]" in flow sequence');
      Break;
    end;
  end;
  AddError('Unterminated flow sequence "["');
end;

function TYamlParser.ParseFlowMapping: TYamlNode;
var
  KeyNode, ValNode: TYamlNode;
  KeyStr: string;
begin
  Result := TYamlNode.Create(ynkMapping);
  Result.IsFlow := True;
  Advance; // skip {

  while not EOF do
  begin
    while not EOF do
    begin
      SkipHorizontalSpaces;
      if Peek = '#' then
      begin
        while (not EOF) and (Peek <> #10) do
          Advance;
      end;
      if Peek = #10 then
        Advance
      else
        Break;
    end;

    if Peek = '}' then
    begin
      Advance;
      Exit;
    end;

    if Peek = '"' then
      KeyStr := ParseQuotedDouble
    else if Peek = '''' then
      KeyStr := ParseQuotedSingle
    else
    begin
      KeyStr := '';
      while (not EOF) and not (Peek in [':', ',', '}', #10]) do
      begin
        KeyStr := KeyStr + Peek;
        Advance;
      end;
      KeyStr := Trim(KeyStr);
    end;

    SkipHorizontalSpaces;
    if Peek <> ':' then
    begin
      AddError('Expected ":" after key "' + KeyStr + '" in flow mapping');
      KeyNode := TYamlNode.Create(ynkNull);
      Result.SetKey(KeyStr, KeyNode);
      if Peek = ',' then
      begin
        Advance;
        Continue;
      end;
      Break;
    end;
    Advance; // skip :

    while not EOF do
    begin
      SkipHorizontalSpaces;
      if Peek = #10 then
        Advance
      else
        Break;
    end;

    if Peek in [',', '}'] then
      ValNode := MakeScalarNode(ynkNull, 'null')
    else
      ValNode := ParseFlowValue;

    Result.SetKey(KeyStr, ValNode);

    while not EOF do
    begin
      SkipHorizontalSpaces;
      if Peek = '#' then
      begin
        while (not EOF) and (Peek <> #10) do
          Advance;
      end;
      if Peek = #10 then
        Advance
      else
        Break;
    end;

    if Peek = ',' then
    begin
      Advance;
      Continue;
    end
    else if Peek = '}' then
    begin
      Advance;
      Exit;
    end
    else
    begin
      AddError('Expected "," or "}" in flow mapping');
      Break;
    end;
  end;
  AddError('Unterminated flow mapping "{"');
end;

function TYamlParser.ParseFlowValue: TYamlNode;
begin
  SkipHorizontalSpaces;
  if Peek = '[' then
    Result := ParseFlowSequence
  else if Peek = '{' then
    Result := ParseFlowMapping
  else
    Result := ParseFlowScalar(True, True, True);
end;

function TYamlParser.ParseBlockSequence(ASeqIndent: Integer): TYamlNode;

  function ParseOneSequenceItem(ACurSeqIndent: Integer): TYamlNode;
  var
    Item, SubMap, InnerSeq: TYamlNode;
    InlineCmt, KeyStr: string;
    ItemCol, ColonPos: Integer;
  begin
    Advance; // skip '-'
    ItemCol := ACurSeqIndent + 1;
    while (not EOF) and (Peek in [' ', #9]) do
    begin
      Advance;
      Inc(ItemCol);
    end;

    if (Peek = #10) or (Peek = '#') or EOF then
    begin
      ConsumeInlineWhitespaceAndComment(InlineCmt);
      SkipBlankAndCommentLines(True);
      if (not EOF) and (CurrentIndent > ACurSeqIndent) then
      begin
        Item := ParseBlockNode(CurrentIndent);
        if (InlineCmt <> '') and (Item.InlineComment = '') then
          Item.InlineComment := InlineCmt;
      end
      else
        Item := MakeScalarNode(ynkNull, 'null');
      AttachPendingComments(Item);
      Exit(Item);
    end;

    if (Peek = '-') and (Peek(1) in [' ', #9, #10, #0]) then
    begin
      InnerSeq := TYamlNode.Create(ynkSequence);
      AttachPendingComments(InnerSeq);
      InnerSeq.AddItem(ParseOneSequenceItem(ItemCol));
      while not EOF do
      begin
        SkipBlankAndCommentLines(True);
        if EOF or (CurrentIndent <> ItemCol) or (not LookAheadAtLineStartIsSeqDash) then
          Break;
        Advance(ItemCol);
        InnerSeq.AddItem(ParseOneSequenceItem(ItemCol));
      end;
      Exit(InnerSeq);
    end;

    if Peek = '[' then
    begin
      Item := ParseFlowSequence;
      ConsumeInlineWhitespaceAndComment(InlineCmt);
      Item.InlineComment := InlineCmt;
      AttachPendingComments(Item);
      Exit(Item);
    end;

    if Peek = '{' then
    begin
      Item := ParseFlowMapping;
      ConsumeInlineWhitespaceAndComment(InlineCmt);
      Item.InlineComment := InlineCmt;
      AttachPendingComments(Item);
      Exit(Item);
    end;

    // Inline mapping starting right after '- ' (e.g. "- position: [10, 10]")
    ColonPos := FindColonSeparatorOnLine(False);
    if ColonPos > 0 then
    begin
      SubMap := TYamlNode.Create(ynkMapping);
      AttachPendingComments(SubMap);
      // Parse the first key-value at ItemCol
      KeyStr := Trim(Copy(FSrc, FPos, ColonPos - FPos));
      if (Length(KeyStr) >= 2) and
         (((KeyStr[1] = '"') and (KeyStr[Length(KeyStr)] = '"')) or
          ((KeyStr[1] = '''') and (KeyStr[Length(KeyStr)] = ''''))) then
        KeyStr := Copy(KeyStr, 2, Length(KeyStr) - 2);
      Advance(ColonPos - FPos + 1);
      SkipHorizontalSpaces;
      if (Peek = #10) or (Peek = '#') or EOF then
      begin
        ConsumeInlineWhitespaceAndComment(InlineCmt);
        SkipBlankAndCommentLines(True);
        if (not EOF) and (CurrentIndent > ItemCol) then
          Item := ParseBlockNode(CurrentIndent)
        else
          Item := MakeScalarNode(ynkNull, 'null');
        if InlineCmt <> '' then
          Item.InlineComment := InlineCmt;
      end
      else if Peek = '[' then
      begin
        Item := ParseFlowSequence;
        ConsumeInlineWhitespaceAndComment(InlineCmt);
        Item.InlineComment := InlineCmt;
      end
      else if Peek = '{' then
      begin
        Item := ParseFlowMapping;
        ConsumeInlineWhitespaceAndComment(InlineCmt);
        Item.InlineComment := InlineCmt;
      end
      else
      begin
        Item := ParseFlowScalar(False, False, False);
        ConsumeInlineWhitespaceAndComment(InlineCmt);
        Item.InlineComment := InlineCmt;
      end;
      SubMap.SetKey(KeyStr, Item);

      // Parse remaining keys belonging to this mapping at ItemCol
      while not EOF do
      begin
        SkipBlankAndCommentLines(True);
        if EOF or (CurrentIndent <> ItemCol) or LookAheadAtLineStartIsSeqDash then
          Break;
        // Reuse ParseBlockMapping on remaining pairs at ItemCol by merging
        Item := ParseBlockMapping(ItemCol);
        try
          while Item.Keys.Count > 0 do
          begin
            SubMap.SetKey(Item.Keys[0], TYamlNode(Item.Values[0]));
            Item.Values[0] := nil;
            Item.Values.Delete(0);
            Item.Keys.Delete(0);
          end;
        finally
          Item.Free;
        end;
        Break;
      end;
      Exit(SubMap);
    end;

    // Scalar item in sequence
    Item := ParseFlowScalar(False, False, False);
    ConsumeInlineWhitespaceAndComment(InlineCmt);
    Item.InlineComment := InlineCmt;
    AttachPendingComments(Item);
    Result := Item;
  end;

begin
  Result := TYamlNode.Create(ynkSequence);
  while not EOF do
  begin
    SkipBlankAndCommentLines(True);
    if EOF then
      Break;
    if CurrentIndent <> ASeqIndent then
      Break;
    if not LookAheadAtLineStartIsSeqDash then
      Break;

    Advance(ASeqIndent);
    Result.AddItem(ParseOneSequenceItem(ASeqIndent));
  end;
end;

function TYamlParser.ParseBlockMapping(AMapIndent: Integer): TYamlNode;
var
  ColonPos, NextIndent: Integer;
  KeyStr, InlineCmt: string;
  ValNode: TYamlNode;
  PendingForPair: TStringList;
begin
  Result := TYamlNode.Create(ynkMapping);
  PendingForPair := TStringList.Create;
  try
    while not EOF do
    begin
      SkipBlankAndCommentLines(True);
      if EOF then
        Break;
      if CurrentIndent <> AMapIndent then
        Break;
      if LookAheadAtLineStartIsSeqDash then
        Break;

      PendingForPair.Assign(FPendingComments);
      FPendingComments.Clear;

      Advance(AMapIndent);
      ColonPos := FindColonSeparatorOnLine(False);
      if ColonPos <= 0 then
      begin
        AddError('Expected ":" in mapping entry');
        while (not EOF) and (Peek <> #10) do
          Advance;
        if Peek = #10 then
          Advance;
        Continue;
      end;

      KeyStr := Trim(Copy(FSrc, FPos, ColonPos - FPos));
      if (Length(KeyStr) >= 2) and
         (((KeyStr[1] = '"') and (KeyStr[Length(KeyStr)] = '"')) or
          ((KeyStr[1] = '''') and (KeyStr[Length(KeyStr)] = ''''))) then
        KeyStr := Copy(KeyStr, 2, Length(KeyStr) - 2);

      Advance(ColonPos - FPos + 1); // move past ':'
      SkipHorizontalSpaces;

      if (Peek = #10) or (Peek = '#') or EOF then
      begin
        ConsumeInlineWhitespaceAndComment(InlineCmt);
        SkipBlankAndCommentLines(True);
        NextIndent := CurrentIndent;
        if (not EOF) and
           ((NextIndent > AMapIndent) or
            ((NextIndent = AMapIndent) and LookAheadAtLineStartIsSeqDash)) then
          ValNode := ParseBlockNode(NextIndent)
        else
          ValNode := MakeScalarNode(ynkNull, 'null');
        if (InlineCmt <> '') and (ValNode.InlineComment = '') then
          ValNode.InlineComment := InlineCmt;
      end
      else if Peek = '[' then
      begin
        ValNode := ParseFlowSequence;
        ConsumeInlineWhitespaceAndComment(InlineCmt);
        ValNode.InlineComment := InlineCmt;
      end
      else if Peek = '{' then
      begin
        ValNode := ParseFlowMapping;
        ConsumeInlineWhitespaceAndComment(InlineCmt);
        ValNode.InlineComment := InlineCmt;
      end
      else
      begin
        ValNode := ParseFlowScalar(False, False, False);
        ConsumeInlineWhitespaceAndComment(InlineCmt);
        ValNode.InlineComment := InlineCmt;
      end;

      if PendingForPair.Count > 0 then
      begin
        ValNode.LeadingComments.Insert(0, ''); // dummy skipped
        ValNode.LeadingComments.Delete(0);
        PendingForPair.AddStrings(ValNode.LeadingComments);
        ValNode.LeadingComments.Assign(PendingForPair);
      end;
      Result.SetKey(KeyStr, ValNode);
    end;
  finally
    PendingForPair.Free;
  end;
end;

function TYamlParser.ParseBlockNode(AMinIndent: Integer): TYamlNode;
begin
  SkipBlankAndCommentLines(True);
  if EOF then
  begin
    Result := TYamlNode.Create(ynkMapping);
    Exit;
  end;

  if LookAheadAtLineStartIsSeqDash then
  begin
    Result := ParseBlockSequence(CurrentIndent);
    AttachPendingComments(Result);
    Exit;
  end;

  if FindColonSeparatorOnLine(False) > 0 then
  begin
    Result := ParseBlockMapping(CurrentIndent);
    Exit;
  end;

  Advance(CurrentIndent);
  if Peek = '[' then
    Result := ParseFlowSequence
  else if Peek = '{' then
    Result := ParseFlowMapping
  else
    Result := ParseFlowScalar(False, False, False);
end;

function TYamlParser.ParseRoot(out ARoot: TYamlNode): Boolean;
begin
  ARoot := nil;
  SkipBlankAndCommentLines(True);
  if EOF then
  begin
    ARoot := TYamlNode.Create(ynkMapping);
    AttachPendingComments(ARoot);
    Result := FErrors.Count = 0;
    Exit;
  end;
  ARoot := ParseBlockNode(0);
  if ARoot <> nil then
    AttachPendingComments(ARoot);
  Result := FErrors.Count = 0;
end;

function ParseYamlDocument(const AText: string; out ARoot: TYamlNode;
  out AErrors: TStringList): Boolean;
var
  Parser: TYamlParser;
begin
  AErrors := TStringList.Create;
  Parser := TYamlParser.Create(AText, AErrors);
  try
    Result := Parser.ParseRoot(ARoot);
  finally
    Parser.Free;
  end;
end;

{ ============================================================================
  YAML EMITTER (Lossless comments & flow style preservation)
  ============================================================================ }

function NeedsDoubleQuotes(const S: string): Boolean;
var
  LowS: string;
  i: Integer;
begin
  if S = '' then
    Exit(True);
  LowS := LowerCase(S);
  if (LowS = 'true') or (LowS = 'false') or (LowS = 'null') or (LowS = '~') then
    Exit(True);
  if IsHexLikeScientificConflict(S) then
    Exit(True);
  if (S[1] in [' ', '-', '?', ':', '[', ']', '{', '}', '#', '&', '*', '!', '|', '>', '''', '"', '%', '@', '`']) or
     (S[Length(S)] in [' ', ':']) then
    Exit(True);
  for i := 1 to Length(S) do
  begin
    if S[i] in [#0..#31, ':', '#', ',', '{', '}', '[', ']', '"'] then
      Exit(True);
  end;
  Result := False;
end;

function EscapeDoubleQuoted(const S: string): string;
var
  i: Integer;
begin
  Result := '"';
  for i := 1 to Length(S) do
  begin
    case S[i] of
      '\': Result := Result + '\\';
      '"': Result := Result + '\"';
      #10: Result := Result + '\n';
      #13: Result := Result + '\r';
      #9:  Result := Result + '\t';
    else
      Result := Result + S[i];
    end;
  end;
  Result := Result + '"';
end;

function EmitScalarText(ANode: TYamlNode): string;
var
  S: string;
begin
  if ANode = nil then
    Exit('null');
  case ANode.Kind of
    ynkNull: Exit('null');
    ynkBool, ynkInt, ynkFloat: Exit(ANode.ScalarText);
  end;
  S := ANode.ScalarText;
  if (ANode.QuoteStyle = yqsDouble) or NeedsDoubleQuotes(S) then
    Result := EscapeDoubleQuoted(S)
  else if ANode.QuoteStyle = yqsSingle then
    Result := '''' + StringReplace(S, '''', '''''', [rfReplaceAll]) + ''''
  else
    Result := S;
end;

function EmitFlowNode(ANode: TYamlNode): string;
var
  i: Integer;
begin
  if ANode = nil then
    Exit('null');
  case ANode.Kind of
    ynkSequence:
      begin
        Result := '[';
        for i := 0 to ANode.Items.Count - 1 do
        begin
          if i > 0 then
            Result := Result + ', ';
          Result := Result + EmitFlowNode(TYamlNode(ANode.Items[i]));
        end;
        Result := Result + ']';
      end;
    ynkMapping:
      begin
        Result := '{';
        for i := 0 to ANode.Keys.Count - 1 do
        begin
          if i > 0 then
            Result := Result + ', ';
          Result := Result + ANode.Keys[i] + ': ' + EmitFlowNode(TYamlNode(ANode.Values[i]));
        end;
        Result := Result + '}';
      end;
  else
    Result := EmitScalarText(ANode);
  end;
end;

function IsSimpleScalarOrShortFlowSeq(ANode: TYamlNode): Boolean;
var
  i: Integer;
  Item: TYamlNode;
begin
  if ANode = nil then
    Exit(True);
  if ANode.Kind in [ynkNull, ynkBool, ynkInt, ynkFloat, ynkString] then
    Exit(True);
  if (ANode.Kind = ynkSequence) and ANode.IsFlow then
  begin
    for i := 0 to ANode.Items.Count - 1 do
    begin
      Item := TYamlNode(ANode.Items[i]);
      if Item.Kind = ynkMapping then
        Exit(False);
      if (Item.Kind = ynkSequence) and (Item.Items.Count > 4) then
        Exit(False);
    end;
    Exit(True);
  end;
  Result := False;
end;

procedure EmitNodeLines(ANode: TYamlNode; AIndent: Integer; ALines: TStringList);
var
  Pad: string;
  i, j: Integer;
  KeyStr: string;
  ValNode, ItemNode, SubCell: TYamlNode;
  InlineStr, RowLine: string;
  HasComplexCells: Boolean;
begin
  if ANode = nil then
    Exit;
  Pad := StringOfChar(' ', AIndent);

  case ANode.Kind of
    ynkMapping:
      begin
        for i := 0 to ANode.Keys.Count - 1 do
        begin
          KeyStr := ANode.Keys[i];
          ValNode := TYamlNode(ANode.Values[i]);
          if ValNode <> nil then
          begin
            for j := 0 to ValNode.LeadingComments.Count - 1 do
              ALines.Add(Pad + ValNode.LeadingComments[j]);
          end;

          if (ValNode = nil) or (ValNode.Kind = ynkNull) then
          begin
            InlineStr := '';
            if (ValNode <> nil) and (ValNode.InlineComment <> '') then
              InlineStr := ' ' + ValNode.InlineComment;
            ALines.Add(Pad + KeyStr + ': null' + InlineStr);
          end
          else if ValNode.Kind in [ynkBool, ynkInt, ynkFloat, ynkString] then
          begin
            InlineStr := '';
            if ValNode.InlineComment <> '' then
              InlineStr := ' ' + ValNode.InlineComment;
            ALines.Add(Pad + KeyStr + ': ' + EmitScalarText(ValNode) + InlineStr);
          end
          else if ValNode.IsFlow and IsSimpleScalarOrShortFlowSeq(ValNode) then
          begin
            InlineStr := '';
            if ValNode.InlineComment <> '' then
              InlineStr := ' ' + ValNode.InlineComment;
            ALines.Add(Pad + KeyStr + ': ' + EmitFlowNode(ValNode) + InlineStr);
          end
          else if (ValNode.Kind = ynkSequence) and (ValNode.Items.Count = 0) then
          begin
            ALines.Add(Pad + KeyStr + ': []');
          end
          else if (ValNode.Kind = ynkMapping) and (ValNode.Keys.Count = 0) then
          begin
            ALines.Add(Pad + KeyStr + ': {}');
          end
          else
          begin
            InlineStr := '';
            if ValNode.InlineComment <> '' then
              InlineStr := ' ' + ValNode.InlineComment;
            ALines.Add(Pad + KeyStr + ':' + InlineStr);
            EmitNodeLines(ValNode, AIndent + 2, ALines);
          end;
        end;
      end;
    ynkSequence:
      begin
        for i := 0 to ANode.Items.Count - 1 do
        begin
          ItemNode := TYamlNode(ANode.Items[i]);
          if ItemNode <> nil then
          begin
            for j := 0 to ItemNode.LeadingComments.Count - 1 do
              ALines.Add(Pad + ItemNode.LeadingComments[j]);
          end;

          if (ItemNode = nil) or (ItemNode.Kind = ynkNull) then
            ALines.Add(Pad + '- null')
          else if ItemNode.Kind in [ynkBool, ynkInt, ynkFloat, ynkString] then
            ALines.Add(Pad + '- ' + EmitScalarText(ItemNode))
          else if ItemNode.Kind = ynkSequence then
          begin
            if ItemNode.IsFlow then
            begin
              HasComplexCells := False;
              for j := 0 to ItemNode.Items.Count - 1 do
              begin
                SubCell := TYamlNode(ItemNode.Items[j]);
                if (SubCell <> nil) and (SubCell.Kind = ynkMapping) and (SubCell.Keys.Count > 0) then
                begin
                  HasComplexCells := True;
                  Break;
                end;
              end;
              if (not HasComplexCells) or (ItemNode.Items.Count <= 1) then
              begin
                ALines.Add(Pad + '- ' + EmitFlowNode(ItemNode));
              end
              else
              begin
                // Pretty multi-line flow row:
                // - [ {text: GPU, color: "2e9762"},
                //     {value: [GPU, 0, LOAD]},
                //     {value: [GPU, 0, TEMP]}
                //   ]
                for j := 0 to ItemNode.Items.Count - 1 do
                begin
                  RowLine := EmitFlowNode(TYamlNode(ItemNode.Items[j]));
                  if j = 0 then
                    RowLine := Pad + '- [ ' + RowLine + ','
                  else if j < ItemNode.Items.Count - 1 then
                    RowLine := Pad + '    ' + RowLine + ','
                  else
                    RowLine := Pad + '    ' + RowLine;
                  ALines.Add(RowLine);
                end;
                ALines.Add(Pad + '  ]');
              end;
            end
            else
            begin
              ALines.Add(Pad + '-');
              EmitNodeLines(ItemNode, AIndent + 2, ALines);
            end;
          end
          else if ItemNode.Kind = ynkMapping then
          begin
            if ItemNode.IsFlow or (ItemNode.Keys.Count = 0) then
              ALines.Add(Pad + '- ' + EmitFlowNode(ItemNode))
            else
            begin
              // Block sequence item that is a map: put first key after "- "
              for j := 0 to ItemNode.Keys.Count - 1 do
              begin
                KeyStr := ItemNode.Keys[j];
                ValNode := TYamlNode(ItemNode.Values[j]);
                if j = 0 then
                begin
                  if (ValNode = nil) or (ValNode.Kind in [ynkNull, ynkBool, ynkInt, ynkFloat, ynkString]) or
                     (ValNode.IsFlow and IsSimpleScalarOrShortFlowSeq(ValNode)) then
                    ALines.Add(Pad + '- ' + KeyStr + ': ' + EmitFlowNode(ValNode))
                  else
                  begin
                    ALines.Add(Pad + '- ' + KeyStr + ':');
                    EmitNodeLines(ValNode, AIndent + 4, ALines);
                  end;
                end
                else
                begin
                  if (ValNode = nil) or (ValNode.Kind in [ynkNull, ynkBool, ynkInt, ynkFloat, ynkString]) or
                     (ValNode.IsFlow and IsSimpleScalarOrShortFlowSeq(ValNode)) then
                    ALines.Add(Pad + '  ' + KeyStr + ': ' + EmitFlowNode(ValNode))
                  else
                  begin
                    ALines.Add(Pad + '  ' + KeyStr + ':');
                    EmitNodeLines(ValNode, AIndent + 4, ALines);
                  end;
                end;
              end;
            end;
          end;
        end;
      end;
  else
    ALines.Add(Pad + EmitScalarText(ANode));
  end;
end;

function EmitYamlDocument(ARoot: TYamlNode; AHeaderComments: TStrings): string;
var
  Lines: TStringList;
  i: Integer;
begin
  Lines := TStringList.Create;
  try
    if AHeaderComments <> nil then
      for i := 0 to AHeaderComments.Count - 1 do
        Lines.Add(AHeaderComments[i]);
    if ARoot <> nil then
    begin
      for i := 0 to ARoot.LeadingComments.Count - 1 do
        Lines.Add(ARoot.LeadingComments[i]);
      EmitNodeLines(ARoot, 0, Lines);
    end;
    Result := Lines.Text;
  finally
    Lines.Free;
  end;
end;

{ ============================================================================
  AST <-> TYPED CONFIG MAPPING
  ============================================================================ }

function ParseMetricRefNode(ANode: TYamlNode; out ARef: TMangoNextMetricRef): Boolean;
begin
  Result := False;
  ARef := Default(TMangoNextMetricRef);
  if ANode = nil then
    Exit;
  if ANode.Kind in [ynkString, ynkInt, ynkFloat, ynkBool] then
  begin
    ARef := MakeMetricRef1(ANode.AsString);
    Result := ARef.MetricKey <> '';
  end
  else if ANode.Kind = ynkSequence then
  begin
    if ANode.Items.Count = 2 then
    begin
      ARef := MakeMetricRef2(
        TYamlNode(ANode.Items[0]).AsString,
        TYamlNode(ANode.Items[1]).AsString);
      Result := (ARef.Scope <> '') and (ARef.MetricKey <> '');
    end
    else if ANode.Items.Count = 3 then
    begin
      ARef := MakeMetricRef3(
        TYamlNode(ANode.Items[0]).AsString,
        TYamlNode(ANode.Items[1]).AsString,
        TYamlNode(ANode.Items[2]).AsString);
      Result := (ARef.Scope <> '') and (ARef.IndexStr <> '') and (ARef.MetricKey <> '');
    end;
  end;
end;

function ParseCellStyleNode(ACellMap: TYamlNode): TMangoNextCellStyle;
var
  N: TYamlNode;
  SepStr: string;
begin
  Result := DefaultCellStyle;
  if ACellMap = nil then
    Exit;

  N := ACellMap.FindKey('padding');
  if N <> nil then
    Result.Padding := N.AsFloat(-1.0);

  N := ACellMap.FindKey('separator');
  if N <> nil then
  begin
    if N.Kind = ynkBool then
    begin
      Result.HasSeparatorBool := True;
      Result.SeparatorBool := N.AsBool(False);
    end
    else
    begin
      SepStr := N.AsString;
      if (N.QuoteStyle = yqsNone) and (LowerCase(SepStr) = 'true') then
      begin
        Result.HasSeparatorBool := True;
        Result.SeparatorBool := True;
      end
      else if (N.QuoteStyle = yqsNone) and (LowerCase(SepStr) = 'false') then
      begin
        Result.HasSeparatorBool := True;
        Result.SeparatorBool := False;
      end
      else
      begin
        Result.HasSeparatorText := True;
        Result.SeparatorText := SepStr;
      end;
    end;
  end;

  N := ACellMap.FindKey('separator_color');
  if N <> nil then
    Result.SeparatorColor := N.AsString;

  N := ACellMap.FindKey('separator_thickness');
  if N <> nil then
    Result.SeparatorThickness := Max(1.0, N.AsFloat(1.0));

  N := ACellMap.FindKey('background_color');
  if N <> nil then
    Result.BackgroundColor := N.AsString;

  N := ACellMap.FindKey('font_size');
  if N <> nil then
    Result.FontSize := N.AsFloat(0.0);

  N := ACellMap.FindKey('font_scale');
  if N <> nil then
    Result.FontScale := N.AsFloat(1.0);

  N := ACellMap.FindKey('colspan');
  if N <> nil then
    Result.Colspan := Max(1, N.AsInt(1));

  N := ACellMap.FindKey('truncate');
  if N <> nil then
    Result.Truncate := Max(0, N.AsInt(0));

  N := ACellMap.FindKey('wrap');
  if N <> nil then
    Result.Wrap := Max(0, N.AsInt(0));

  N := ACellMap.FindKey('value_reserve');
  if (N <> nil) and ((ACellMap.FindKey('value') <> nil) or (ACellMap.FindKey('format') <> nil)) then
  begin
    Result.HasValueReserve := True;
    Result.ValueReserve := Max(0, N.AsInt(0));
  end;

  N := ACellMap.FindKey('align');
  if N <> nil then
    Result.Align := LowerCase(Trim(N.AsString));
end;

procedure ParseUnitNode(ACellMap: TYamlNode; ACell: TMangoNextCell);
var
  U: TYamlNode;
begin
  U := ACellMap.FindKey('unit');
  if U = nil then
    Exit;
  ACell.HasUnit := True;
  if U.Kind = ynkBool then
  begin
    if U.AsBool(True) then
      ACell.UnitBoolTrue := True
    else
      ACell.UnitBoolFalse := True;
  end
  else
    ACell.UnitText := U.AsString;
end;

function ParseTableNode(ATableMap: TYamlNode; AWarnings: TStringList): TMangoNextTable; forward;

function ParseCellNode(ANode: TYamlNode; AWarnings: TStringList): TMangoNextCell;
var
  N, Vals, SubT, BoundN: TYamlNode;
  i: Integer;
  FVal: Double;
  FS: TFormatSettings;
  RefTmp: TMangoNextMetricRef;
begin
  FS := DefaultFormatSettings;
  FS.DecimalSeparator := '.';

  if (ANode = nil) or (ANode.Kind = ynkNull) then
  begin
    Result := TMangoNextCell.Create(nckNull);
    Exit;
  end;

  if ANode.Kind <> ynkMapping then
  begin
    AWarnings.Add('Invalid non-map cell encountered; coerced to null');
    Result := TMangoNextCell.Create(nckNull);
    Exit;
  end;

  if ANode.FindKey('progress') <> nil then
  begin
    Result := TMangoNextCell.Create(nckProgress);
    ParseMetricRefNode(ANode.FindKey('progress'), Result.Ref);
    BoundN := ANode.FindKey('min');
    if BoundN <> nil then
    begin
      Result.HasProgressMin := True;
      if (BoundN.Kind in [ynkInt, ynkFloat]) or
         ((BoundN.Kind = ynkString) and TryStrToFloat(BoundN.ScalarText, FVal, FS)) then
      begin
        Result.ProgressMinIsRef := False;
        Result.ProgressMinVal := BoundN.AsFloat(0.0);
      end
      else
      begin
        Result.ProgressMinIsRef := True;
        ParseMetricRefNode(BoundN, Result.ProgressMinRef);
      end;
    end;
    BoundN := ANode.FindKey('max');
    if BoundN <> nil then
    begin
      Result.HasProgressMax := True;
      if (BoundN.Kind in [ynkInt, ynkFloat]) or
         ((BoundN.Kind = ynkString) and TryStrToFloat(BoundN.ScalarText, FVal, FS)) then
      begin
        Result.ProgressMaxIsRef := False;
        Result.ProgressMaxVal := BoundN.AsFloat(100.0);
      end
      else
      begin
        Result.ProgressMaxIsRef := True;
        ParseMetricRefNode(BoundN, Result.ProgressMaxRef);
      end;
    end;
    ParseUnitNode(ANode, Result);
    N := ANode.FindKey('text');
    if N <> nil then Result.Text := N.AsString;
    N := ANode.FindKey('color');
    if N <> nil then Result.Color := N.AsString;
    N := ANode.FindKey('background_color');
    if N <> nil then Result.ProgressBgColor := N.AsString;
    N := ANode.FindKey('precision');
    if N <> nil then
    begin
      Result.HasPrecision := True;
      Result.Precision := N.AsInt(1);
    end;
    Result.Style := ParseCellStyleNode(ANode);
    Result.RawAst := ANode.Clone;
    Exit;
  end;

  if ANode.FindKey('format') <> nil then
  begin
    Result := TMangoNextCell.Create(nckFormat);
    Result.FormatTemplate := ANode.FindKey('format').AsString;
    N := ANode.FindKey('unit');
    if N <> nil then
    begin
      Result.HasUnit := True;
      Result.UnitText := N.AsString;
    end;
    Vals := ANode.FindKey('values');
    if (Vals <> nil) and (Vals.Kind = ynkSequence) then
    begin
      SetLength(Result.FormatValues, Vals.Items.Count);
      for i := 0 to Vals.Items.Count - 1 do
      begin
        ParseMetricRefNode(TYamlNode(Vals.Items[i]), RefTmp);
        Result.FormatValues[i] := RefTmp;
      end;
    end;
    N := ANode.FindKey('color');
    if N <> nil then Result.Color := N.AsString;
    Result.Style := ParseCellStyleNode(ANode);
    Result.RawAst := ANode.Clone;
    Exit;
  end;

  if ANode.FindKey('text') <> nil then
  begin
    Result := TMangoNextCell.Create(nckText);
    Result.Text := ANode.FindKey('text').AsString;
    N := ANode.FindKey('color');
    if N <> nil then Result.Color := N.AsString;
    Result.Style := ParseCellStyleNode(ANode);
    Result.RawAst := ANode.Clone;
    Exit;
  end;

  if ANode.FindKey('value') <> nil then
  begin
    Result := TMangoNextCell.Create(nckValue);
    ParseMetricRefNode(ANode.FindKey('value'), Result.Ref);
    ParseUnitNode(ANode, Result);
    N := ANode.FindKey('color');
    if N <> nil then Result.Color := N.AsString;
    N := ANode.FindKey('precision');
    if N <> nil then
    begin
      Result.HasPrecision := True;
      Result.Precision := N.AsInt(1);
    end;
    Result.Style := ParseCellStyleNode(ANode);
    Result.RawAst := ANode.Clone;
    Exit;
  end;

  if ANode.FindKey('graph') <> nil then
  begin
    Result := TMangoNextCell.Create(nckGraph);
    ParseMetricRefNode(ANode.FindKey('graph'), Result.Ref);
    Result.Style := ParseCellStyleNode(ANode);
    if (ANode.FindKey('width') <> nil) or (ANode.FindKey('height') <> nil) or
       (ANode.FindKey('min') <> nil) or (ANode.FindKey('max') <> nil) or
       (ANode.FindKey('color') <> nil) then
    begin
      Result.HasGraphExtra := True;
      if ANode.FindKey('width') <> nil then Result.GraphWidth := ANode.FindKey('width').AsInt(0);
      if ANode.FindKey('height') <> nil then Result.GraphHeight := ANode.FindKey('height').AsInt(0);
      if ANode.FindKey('min') <> nil then Result.GraphMin := ANode.FindKey('min').AsInt(0);
      if ANode.FindKey('max') <> nil then Result.GraphMax := ANode.FindKey('max').AsInt(0);
      if ANode.FindKey('color') <> nil then Result.GraphColor := ANode.FindKey('color').AsString;
    end;
    Result.RawAst := ANode.Clone;
    Exit;
  end;

  if ANode.FindKey('exec') <> nil then
  begin
    Result := TMangoNextCell.Create(nckExec);
    Result.ExecCommand := ANode.FindKey('exec').AsString;
    N := ANode.FindKey('unit');
    if N <> nil then
    begin
      Result.HasUnit := True;
      Result.UnitText := N.AsString;
    end;
    N := ANode.FindKey('color');
    if N <> nil then Result.Color := N.AsString;
    Result.Style := ParseCellStyleNode(ANode);
    Result.RawAst := ANode.Clone;
    Exit;
  end;

  if ANode.FindKey('table') <> nil then
  begin
    Result := TMangoNextCell.Create(nckTable);
    SubT := ANode.FindKey('table');
    Result.SubTable := ParseTableNode(SubT, AWarnings);
    Result.Style := ParseCellStyleNode(ANode);
    Result.RawAst := ANode.Clone;
    Exit;
  end;

  if ANode.FindKey('icon') <> nil then
  begin
    Result := TMangoNextCell.Create(nckIcon);
    Result.IconName := ANode.FindKey('icon').AsString;
    N := ANode.FindKey('color');
    if N <> nil then Result.Color := N.AsString;
    Result.Style := ParseCellStyleNode(ANode);
    Result.RawAst := ANode.Clone;
    Exit;
  end;

  AWarnings.Add('Unknown cell object preserved as raw AST null placeholder');
  Result := TMangoNextCell.Create(nckNull);
  Result.RawAst := ANode.Clone;
end;

function ParseTableNode(ATableMap: TYamlNode; AWarnings: TStringList): TMangoNextTable;
var
  RowsN, RowN, CellN, N: TYamlNode;
  r, c: Integer;
  RowObj: TMangoNextRow;
begin
  Result := TMangoNextTable.Create;
  if (ATableMap = nil) or (ATableMap.Kind <> ynkMapping) then
    Exit;

  Result.RawAst := ATableMap.Clone;
  N := ATableMap.FindKey('font');
  if N <> nil then Result.Font := N.AsString;
  N := ATableMap.FindKey('padding');
  if N <> nil then
  begin
    Result.HasPadding := True;
    Result.Padding := N.AsFloat(0.0);
  end;
  N := ATableMap.FindKey('cols');
  if N <> nil then
  begin
    Result.HasCols := True;
    Result.Cols := N.AsInt(0);
  end;
  N := ATableMap.FindKey('col_gap');
  if N <> nil then
  begin
    Result.HasColGap := True;
    Result.ColGap := Max(0.0, N.AsFloat(8.0));
  end;
  N := ATableMap.FindKey('row_gap');
  if N <> nil then
  begin
    Result.HasRowGap := True;
    Result.RowGap := N.AsFloat(-2.0);
  end;
  N := ATableMap.FindKey('debug_cell_boxes');
  if N <> nil then
  begin
    Result.HasDebugCellBoxes := True;
    Result.DebugCellBoxes := N.AsBool(False);
  end;
  N := ATableMap.FindKey('trim_background');
  if N <> nil then
  begin
    Result.HasTrimBackground := True;
    Result.TrimBackground := N.AsBool(False);
  end;

  RowsN := ATableMap.FindKey('rows');
  if (RowsN <> nil) and (RowsN.Kind = ynkSequence) then
  begin
    for r := 0 to RowsN.Items.Count - 1 do
    begin
      RowN := TYamlNode(RowsN.Items[r]);
      RowObj := TMangoNextRow.Create;
      if (RowN <> nil) and (RowN.Kind = ynkSequence) then
      begin
        for c := 0 to RowN.Items.Count - 1 do
        begin
          CellN := TYamlNode(RowN.Items[c]);
          RowObj.AddCell(ParseCellNode(CellN, AWarnings));
        end;
      end;
      Result.AddRow(RowObj);
    end;
  end;
end;

function ParseMangoHudNextYaml(const AYamlText: string;
  out AConfig: TMangoHudNextConfig; out AErrors: TStringList): Boolean;
var
  Root, Opts, Blk, HudN, WinsN, WinN, PosN, BgN, TblN, N: TYamlNode;
  i: Integer;
  WinObj: TMangoNextWindow;
begin
  AConfig := TMangoHudNextConfig.Create;
  Result := ParseYamlDocument(AYamlText, Root, AErrors);
  if Root = nil then
    Root := TYamlNode.Create(ynkMapping);
  AConfig.RootAst := Root;

  if Root.Kind <> ynkMapping then
  begin
    AErrors.Add('Top-level YAML document must be a mapping');
    Exit(False);
  end;

  // options
  Opts := Root.FindKey('options');
  if (Opts <> nil) and (Opts.Kind = ynkMapping) then
  begin
    AConfig.Options.HasOptionsBlock := True;
    Blk := Opts.FindKey('blacklist');
    if (Blk <> nil) and (Blk.Kind = ynkSequence) then
    begin
      AConfig.Options.HasBlacklist := True;
      for i := 0 to Blk.Items.Count - 1 do
        AConfig.Options.Blacklist.Add(TYamlNode(Blk.Items[i]).AsString);
    end;
    Blk := Opts.FindKey('allowlist');
    if (Blk <> nil) and (Blk.Kind = ynkSequence) then
    begin
      AConfig.Options.HasAllowlist := True;
      for i := 0 to Blk.Items.Count - 1 do
        AConfig.Options.Allowlist.Add(TYamlNode(Blk.Items[i]).AsString);
    end;
    N := Opts.FindKey('allowlist_only');
    if N <> nil then
    begin
      AConfig.Options.HasAllowlistOnly := True;
      AConfig.Options.AllowlistOnly := N.AsBool(False);
    end;
    N := Opts.FindKey('desktop_blacklist');
    if N <> nil then
    begin
      AConfig.Options.HasDesktopBlacklist := True;
      AConfig.Options.DesktopBlacklist := N.AsBool(True);
    end;
    N := Opts.FindKey('font');
    if N <> nil then
    begin
      AConfig.Options.HasFont := True;
      AConfig.Options.Font := N.AsString('default');
    end;
    N := Opts.FindKey('font_size');
    if N <> nil then
    begin
      AConfig.Options.HasFontSize := True;
      AConfig.Options.FontSize := N.AsInt(24);
    end;
    N := Opts.FindKey('fps_limit');
    if N <> nil then
    begin
      AConfig.Options.HasFpsLimit := True;
      AConfig.Options.FpsLimit := N.AsFloat(0.0);
    end;
    N := Opts.FindKey('hud_position');
    if N = nil then N := Opts.FindKey('position');
    if N <> nil then
    begin
      AConfig.Options.HasHudPosition := True;
      AConfig.Options.HudPosition := LowerCase(Trim(N.AsString('')));
    end;
    N := Opts.FindKey('include_unverified_sensors');
    if N <> nil then
    begin
      AConfig.Options.HasIncludeUnverifiedSensors := True;
      AConfig.Options.IncludeUnverifiedSensors := N.AsBool(False);
    end;
    N := Opts.FindKey('include_unverified_in_stats');
    if N <> nil then
    begin
      AConfig.Options.HasIncludeUnverifiedInStats := True;
      AConfig.Options.IncludeUnverifiedInStats := N.AsBool(False);
    end;
    N := Opts.FindKey('no_display');
    if N <> nil then
    begin
      AConfig.Options.HasNoDisplay := True;
      AConfig.Options.NoDisplay := N.AsBool(False);
    end;
    N := Opts.FindKey('output');
    if N <> nil then
    begin
      AConfig.Options.HasOutput := True;
      AConfig.Options.Output := N.AsString('app');
    end;
    N := Opts.FindKey('remember_focus');
    if N <> nil then
    begin
      AConfig.Options.HasRememberFocus := True;
      AConfig.Options.RememberFocus := N.AsBool(False);
    end;
    Blk := Opts.FindKey('sensors');
    if (Blk <> nil) and (Blk.Kind = ynkSequence) then
    begin
      AConfig.Options.HasSensors := True;
      for i := 0 to Blk.Items.Count - 1 do
        AConfig.Options.Sensors.Add(TYamlNode(Blk.Items[i]).AsString);
    end;
    N := Opts.FindKey('sensor_diagnostics');
    if N <> nil then
    begin
      AConfig.Options.HasSensorDiagnostics := True;
      AConfig.Options.SensorDiagnostics := N.AsBool(False);
    end;
    N := Opts.FindKey('sensor_stats_paused');
    if N <> nil then
    begin
      AConfig.Options.HasSensorStatsPaused := True;
      AConfig.Options.SensorStatsPaused := N.AsBool(False);
    end;
    N := Opts.FindKey('sensor_avg_window_ms');
    if N <> nil then
    begin
      AConfig.Options.HasSensorAvgWindowMs := True;
      AConfig.Options.SensorAvgWindowMs := N.AsInt(0);
    end;
    N := Opts.FindKey('benchmark');
    if N <> nil then
    begin
      AConfig.Options.HasBenchmark := True;
      AConfig.Options.Benchmark := N.AsBool(False);
    end;
    N := Opts.FindKey('benchmark_paused');
    if N <> nil then
    begin
      AConfig.Options.HasBenchmarkPaused := True;
      AConfig.Options.BenchmarkPaused := N.AsBool(False);
    end;
    N := Opts.FindKey('log_directory');
    if N = nil then N := Opts.FindKey('output_folder');
    if N <> nil then
    begin
      AConfig.Options.HasLogDirectory := True;
      AConfig.Options.LogDirectory := N.AsString('');
    end;
    N := Opts.FindKey('log_hardware_csv');
    if N <> nil then
    begin
      AConfig.Options.HasLogHardwareCsv := True;
      AConfig.Options.LogHardwareCsv := N.AsBool(False);
    end;
    N := Opts.FindKey('log_frame_csv');
    if N <> nil then
    begin
      AConfig.Options.HasLogFrameCsv := True;
      AConfig.Options.LogFrameCsv := N.AsBool(False);
    end;
    N := Opts.FindKey('log_hardware_interval_ms');
    if N <> nil then
    begin
      AConfig.Options.HasLogHardwareIntervalMs := True;
      AConfig.Options.LogHardwareIntervalMs := N.AsInt(1000);
    end;
    N := Opts.FindKey('log_duration_s');
    if N <> nil then
    begin
      AConfig.Options.HasLogDurationS := True;
      AConfig.Options.LogDurationS := N.AsInt(0);
    end;
    N := Opts.FindKey('hotkey_toggle_hud');
    if N = nil then N := Opts.FindKey('toggle_hud');
    if N <> nil then
    begin
      AConfig.Options.HasHotkeyToggleHud := True;
      AConfig.Options.HotkeyToggleHud := N.AsString('Shift_R+F12');
    end;
    N := Opts.FindKey('hotkey_toggle_hud_position');
    if N = nil then N := Opts.FindKey('toggle_hud_position');
    if N <> nil then
    begin
      AConfig.Options.HasHotkeyToggleHudPosition := True;
      AConfig.Options.HotkeyToggleHudPosition := N.AsString('Shift_R+F11');
    end;
    N := Opts.FindKey('hotkey_toggle_logging');
    if N = nil then N := Opts.FindKey('toggle_logging');
    if N <> nil then
    begin
      AConfig.Options.HasHotkeyToggleLogging := True;
      AConfig.Options.HotkeyToggleLogging := N.AsString('Ctrl+Shift+F12');
    end;
    N := Opts.FindKey('hotkey_reset_stats');
    if N = nil then N := Opts.FindKey('reset_stats');
    if N <> nil then
    begin
      AConfig.Options.HasHotkeyResetStats := True;
      AConfig.Options.HotkeyResetStats := N.AsString('Ctrl+Shift+F11');
    end;
    N := Opts.FindKey('hotkey_reset_sensor_metrics');
    if N = nil then N := Opts.FindKey('reset_sensor_metrics');
    if N <> nil then
    begin
      AConfig.Options.HasHotkeyResetSensorMetrics := True;
      AConfig.Options.HotkeyResetSensorMetrics := N.AsString('');
    end;
    N := Opts.FindKey('hotkey_reset_fps_metrics');
    if N = nil then N := Opts.FindKey('reset_fps_metrics');
    if N <> nil then
    begin
      AConfig.Options.HasHotkeyResetFpsMetrics := True;
      AConfig.Options.HotkeyResetFpsMetrics := N.AsString('');
    end;
    N := Opts.FindKey('hotkey_pause_stats');
    if N = nil then N := Opts.FindKey('pause_stats');
    if N <> nil then
    begin
      AConfig.Options.HasHotkeyPauseStats := True;
      AConfig.Options.HotkeyPauseStats := N.AsString('Ctrl+Shift+F10');
    end;
    N := Opts.FindKey('hotkey_reload_cfg');
    if N = nil then N := Opts.FindKey('reload_cfg');
    if N <> nil then
    begin
      AConfig.Options.HasHotkeyReloadCfg := True;
      AConfig.Options.HotkeyReloadCfg := N.AsString('');
    end;
    N := Opts.FindKey('margin_x');
    if N = nil then N := Opts.FindKey('offset_x');
    if N <> nil then
    begin
      AConfig.Options.HasMarginX := True;
      AConfig.Options.MarginX := N.AsInt(10);
    end;
    N := Opts.FindKey('margin_y');
    if N = nil then N := Opts.FindKey('offset_y');
    if N <> nil then
    begin
      AConfig.Options.HasMarginY := True;
      AConfig.Options.MarginY := N.AsInt(10);
    end;
    N := Opts.FindKey('block_spacing');
    if N = nil then N := Opts.FindKey('hud_spacing');
    if N <> nil then
    begin
      AConfig.Options.HasBlockSpacing := True;
      AConfig.Options.BlockSpacing := N.AsInt(12);
    end;
    N := Opts.FindKey('block_arrangement');
    if N = nil then N := Opts.FindKey('hud_arrangement');
    if N <> nil then
    begin
      AConfig.Options.HasBlockArrangement := True;
      AConfig.Options.BlockArrangement := N.AsString('horizontal');
    end;
    N := Opts.FindKey('show_hardware_block');
    if N = nil then N := Opts.FindKey('hardware_block');
    if N <> nil then
    begin
      AConfig.Options.HasShowHardwareBlock := True;
      AConfig.Options.ShowHardwareBlock := N.AsBool(True);
    end;
    N := Opts.FindKey('show_live_block');
    if N = nil then N := Opts.FindKey('live_block');
    if N <> nil then
    begin
      AConfig.Options.HasShowLiveBlock := True;
      AConfig.Options.ShowLiveBlock := N.AsBool(True);
    end;
    N := Opts.FindKey('hardware_font_size');
    if N <> nil then
    begin
      AConfig.Options.HasHardwareFontSize := True;
      AConfig.Options.HardwareFontSize := N.AsInt(0);
    end;
    N := Opts.FindKey('live_font_size');
    if N <> nil then
    begin
      AConfig.Options.HasLiveFontSize := True;
      AConfig.Options.LiveFontSize := N.AsInt(0);
    end;
    Blk := Opts.FindKey('aliases');
    if (Blk <> nil) and (Blk.Kind = ynkMapping) then
    begin
      AConfig.Options.HasAliases := True;
      for i := 0 to Blk.Keys.Count - 1 do
        AConfig.Options.Aliases.Add(Blk.Keys[i] + '=' + TYamlNode(Blk.Values[i]).AsString(''));
    end;
    N := Opts.FindKey('cpu_custom_temp_sensor');
    if N <> nil then
    begin
      AConfig.Options.HasCpuCustomTempSensor := True;
      AConfig.Options.CpuCustomTempSensor := N.AsString('');
    end;
  end;

  // hud.windows OR hud_table
  HudN := Root.FindKey('hud');
  if (HudN <> nil) and (HudN.Kind = ynkMapping) then
  begin
    AConfig.UseLegacyHudTable := False;
    WinsN := HudN.FindKey('windows');
    if (WinsN <> nil) and (WinsN.Kind = ynkSequence) then
    begin
      for i := 0 to WinsN.Items.Count - 1 do
      begin
        WinN := TYamlNode(WinsN.Items[i]);
        if (WinN = nil) or (WinN.Kind <> ynkMapping) then
          Continue;
        WinObj := AConfig.AddWindow;
        WinObj.RawAst := WinN.Clone;
        BgN := WinN.FindKey('background');
        if BgN <> nil then
        begin
          WinObj.HasBackground := True;
          WinObj.Background := BgN.AsBool(True);
        end;
        PosN := WinN.FindKey('position');
        if (PosN <> nil) and (PosN.Kind = ynkSequence) and (PosN.Items.Count >= 2) then
        begin
          WinObj.HasPosition := True;
          WinObj.PositionX := TYamlNode(PosN.Items[0]).AsFloat(10.0);
          WinObj.PositionY := TYamlNode(PosN.Items[1]).AsFloat(10.0);
        end;
        TblN := WinN.FindKey('table');
        if TblN <> nil then
        begin
          WinObj.Table.Free;
          WinObj.Table := ParseTableNode(TblN, AConfig.ParseWarnings);
        end;
      end;
    end;
  end
  else
  begin
    TblN := Root.FindKey('hud_table');
    if TblN <> nil then
    begin
      AConfig.UseLegacyHudTable := True;
      WinObj := AConfig.AddWindow;
      WinObj.Table.Free;
      WinObj.Table := ParseTableNode(TblN, AConfig.ParseWarnings);
    end;
  end;

  if AConfig.WindowCount = 0 then
    AConfig.AddWindow;
end;

function FormatNumClean(V: Double): string;
var
  FS: TFormatSettings;
begin
  FS := DefaultFormatSettings;
  FS.DecimalSeparator := '.';
  if Abs(V - Round(V)) < 1e-6 then
    Result := IntToStr(Round(V))
  else
  begin
    Result := FormatFloat('0.######', V, FS);
  end;
end;

procedure ApplyStyleToAst(const AStyle: TMangoNextCellStyle; AMap: TYamlNode;
  AIsProgress: Boolean);
begin
  if AStyle.Padding >= 0.0 then
    AMap.SetKey('padding', MakeScalarNode(ynkFloat, FormatNumClean(AStyle.Padding)))
  else
    AMap.DeleteKey('padding');

  if AStyle.HasSeparatorText then
    AMap.SetKey('separator', MakeScalarNode(ynkString, AStyle.SeparatorText, yqsDouble))
  else if AStyle.HasSeparatorBool then
    AMap.SetKey('separator', MakeScalarNode(ynkBool, IfThen(AStyle.SeparatorBool, 'true', 'false')))
  else
    AMap.DeleteKey('separator');

  if AStyle.SeparatorColor <> '' then
    AMap.SetKey('separator_color', MakeColorScalarNode(AStyle.SeparatorColor))
  else
    AMap.DeleteKey('separator_color');

  if Abs(AStyle.SeparatorThickness - 1.0) > 1e-6 then
    AMap.SetKey('separator_thickness', MakeScalarNode(ynkFloat, FormatNumClean(AStyle.SeparatorThickness)))
  else
    AMap.DeleteKey('separator_thickness');

  if not AIsProgress then
  begin
    if AStyle.BackgroundColor <> '' then
      AMap.SetKey('background_color', MakeColorScalarNode(AStyle.BackgroundColor))
    else
      AMap.DeleteKey('background_color');
  end;

  if AStyle.FontSize > 0.0 then
    AMap.SetKey('font_size', MakeScalarNode(ynkFloat, FormatNumClean(AStyle.FontSize)))
  else
    AMap.DeleteKey('font_size');

  if Abs(AStyle.FontScale - 1.0) > 1e-6 then
    AMap.SetKey('font_scale', MakeScalarNode(ynkFloat, FormatNumClean(AStyle.FontScale)))
  else
    AMap.DeleteKey('font_scale');

  if AStyle.Colspan > 1 then
    AMap.SetKey('colspan', MakeScalarNode(ynkInt, IntToStr(AStyle.Colspan)))
  else
    AMap.DeleteKey('colspan');

  if AStyle.Truncate > 0 then
    AMap.SetKey('truncate', MakeScalarNode(ynkInt, IntToStr(AStyle.Truncate)))
  else
    AMap.DeleteKey('truncate');

  if AStyle.Wrap > 0 then
    AMap.SetKey('wrap', MakeScalarNode(ynkInt, IntToStr(AStyle.Wrap)))
  else
    AMap.DeleteKey('wrap');

  if AStyle.HasValueReserve then
    AMap.SetKey('value_reserve', MakeScalarNode(ynkInt, IntToStr(AStyle.ValueReserve)))
  else
    AMap.DeleteKey('value_reserve');

  if AStyle.Align <> '' then
    AMap.SetKey('align', MakeScalarNode(ynkString, AStyle.Align))
  else
    AMap.DeleteKey('align');
end;

function TableToAst(ATable: TMangoNextTable): TYamlNode; forward;

function CellToAst(ACell: TMangoNextCell): TYamlNode;
var
  ValsN: TYamlNode;
  i: Integer;

  procedure ApplyCommonColor;
  begin
    if ACell.Color <> '' then
      Result.SetKey('color', MakeColorScalarNode(ACell.Color))
    else
      Result.DeleteKey('color');
  end;

  procedure ApplyUnit;
  var
    UnitQuote: TYamlQuoteStyle;
  begin
    if ACell.HasUnit then
    begin
      if ACell.UnitBoolFalse then
        Result.SetKey('unit', MakeScalarNode(ynkBool, 'false'))
      else if ACell.UnitBoolTrue then
        Result.SetKey('unit', MakeScalarNode(ynkBool, 'true'))
      else
      begin
        if ACell.UnitText = '%' then
          UnitQuote := yqsDouble
        else
          UnitQuote := yqsNone;
        Result.SetKey('unit', MakeScalarNode(ynkString, ACell.UnitText, UnitQuote));
      end;
    end
    else
      Result.DeleteKey('unit');
  end;

begin
  if (ACell = nil) or (ACell.Kind = nckNull) then
  begin
    if (ACell <> nil) and (ACell.RawAst <> nil) then
      Exit(ACell.RawAst.Clone);
    Exit(MakeScalarNode(ynkNull, 'null'));
  end;

  if ACell.RawAst <> nil then
    Result := ACell.RawAst.Clone
  else
    Result := TYamlNode.Create(ynkMapping);
  Result.Kind := ynkMapping;
  Result.IsFlow := True;

  case ACell.Kind of
    nckText:
      begin
        Result.SetKey('text', MakeScalarNode(ynkString, ACell.Text));
        ApplyCommonColor;
      end;
    nckValue:
      begin
        Result.SetKey('value', MetricRefToYamlNode(ACell.Ref));
        ApplyUnit;
        ApplyCommonColor;
        if ACell.HasPrecision then
          Result.SetKey('precision', MakeScalarNode(ynkInt, IntToStr(ACell.Precision)))
        else
          Result.DeleteKey('precision');
      end;
    nckFormat:
      begin
        Result.SetKey('format', MakeScalarNode(ynkString, ACell.FormatTemplate, yqsDouble));
        if ACell.HasUnit and (ACell.UnitText <> '') then
          Result.SetKey('unit', MakeScalarNode(ynkString, ACell.UnitText))
        else
          Result.DeleteKey('unit');
        ValsN := TYamlNode.Create(ynkSequence);
        ValsN.IsFlow := True;
        for i := 0 to High(ACell.FormatValues) do
          ValsN.AddItem(MetricRefToYamlNode(ACell.FormatValues[i]));
        Result.SetKey('values', ValsN);
        ApplyCommonColor;
      end;
    nckProgress:
      begin
        Result.SetKey('progress', MetricRefToYamlNode(ACell.Ref));
        if ACell.HasProgressMin then
        begin
          if ACell.ProgressMinIsRef then
            Result.SetKey('min', MetricRefToYamlNode(ACell.ProgressMinRef))
          else
            Result.SetKey('min', MakeScalarNode(ynkFloat, FormatNumClean(ACell.ProgressMinVal)));
        end;
        if ACell.HasProgressMax then
        begin
          if ACell.ProgressMaxIsRef then
            Result.SetKey('max', MetricRefToYamlNode(ACell.ProgressMaxRef))
          else
            Result.SetKey('max', MakeScalarNode(ynkFloat, FormatNumClean(ACell.ProgressMaxVal)));
        end;
        ApplyUnit;
        if ACell.Text <> '' then
          Result.SetKey('text', MakeScalarNode(ynkString, ACell.Text, yqsDouble))
        else
          Result.DeleteKey('text');
        ApplyCommonColor;
        if ACell.ProgressBgColor <> '' then
          Result.SetKey('background_color', MakeColorScalarNode(ACell.ProgressBgColor))
        else
          Result.DeleteKey('background_color');
        if ACell.HasPrecision then
          Result.SetKey('precision', MakeScalarNode(ynkInt, IntToStr(ACell.Precision)))
        else
          Result.DeleteKey('precision');
      end;
    nckGraph:
      begin
        Result.SetKey('graph', MetricRefToYamlNode(ACell.Ref));
        if ACell.HasGraphExtra then
        begin
          if ACell.GraphWidth > 0 then Result.SetKey('width', MakeScalarNode(ynkInt, IntToStr(ACell.GraphWidth)));
          if ACell.GraphHeight > 0 then Result.SetKey('height', MakeScalarNode(ynkInt, IntToStr(ACell.GraphHeight)));
          if ACell.GraphMin <> 0 then Result.SetKey('min', MakeScalarNode(ynkInt, IntToStr(ACell.GraphMin)));
          if ACell.GraphMax <> 0 then Result.SetKey('max', MakeScalarNode(ynkInt, IntToStr(ACell.GraphMax)));
          if ACell.GraphColor <> '' then Result.SetKey('color', MakeColorScalarNode(ACell.GraphColor));
        end;
      end;
    nckExec:
      begin
        Result.SetKey('exec', MakeScalarNode(ynkString, ACell.ExecCommand, yqsDouble));
        if ACell.HasUnit and (ACell.UnitText <> '') then
          Result.SetKey('unit', MakeScalarNode(ynkString, ACell.UnitText))
        else
          Result.DeleteKey('unit');
        ApplyCommonColor;
      end;
    nckIcon:
      begin
        Result.SetKey('icon', MakeScalarNode(ynkString, ACell.IconName));
        ApplyCommonColor;
      end;
    nckTable:
      begin
        Result.IsFlow := False;
        if ACell.SubTable <> nil then
          Result.SetKey('table', TableToAst(ACell.SubTable));
      end;
  end;

  ApplyStyleToAst(ACell.Style, Result, ACell.Kind = nckProgress);
end;

function TableToAst(ATable: TMangoNextTable): TYamlNode;
var
  RowsN, RowN: TYamlNode;
  r, c: Integer;
  RRow: TMangoNextRow;
begin
  if (ATable <> nil) and (ATable.RawAst <> nil) then
    Result := ATable.RawAst.Clone
  else
    Result := TYamlNode.Create(ynkMapping);
  Result.Kind := ynkMapping;
  Result.IsFlow := False;

  if ATable.Font <> '' then
    Result.SetKey('font', MakeScalarNode(ynkString, ATable.Font))
  else
    Result.DeleteKey('font');

  if ATable.HasPadding then
    Result.SetKey('padding', MakeScalarNode(ynkFloat, FormatNumClean(ATable.Padding)))
  else
    Result.DeleteKey('padding');

  if ATable.HasCols then
    Result.SetKey('cols', MakeScalarNode(ynkInt, IntToStr(ATable.Cols)))
  else
    Result.DeleteKey('cols');

  if ATable.HasColGap then
    Result.SetKey('col_gap', MakeScalarNode(ynkFloat, FormatNumClean(ATable.ColGap)))
  else
    Result.DeleteKey('col_gap');

  if ATable.HasRowGap then
    Result.SetKey('row_gap', MakeScalarNode(ynkFloat, FormatNumClean(ATable.RowGap)))
  else
    Result.DeleteKey('row_gap');

  if ATable.HasDebugCellBoxes then
    Result.SetKey('debug_cell_boxes', MakeScalarNode(ynkBool, IfThen(ATable.DebugCellBoxes, 'true', 'false')))
  else
    Result.DeleteKey('debug_cell_boxes');

  if ATable.HasTrimBackground then
    Result.SetKey('trim_background', MakeScalarNode(ynkBool, IfThen(ATable.TrimBackground, 'true', 'false')))
  else
    Result.DeleteKey('trim_background');

  RowsN := TYamlNode.Create(ynkSequence);
  RowsN.IsFlow := False;
  for r := 0 to ATable.RowCount - 1 do
  begin
    RRow := ATable.Row(r);
    RowN := TYamlNode.Create(ynkSequence);
    RowN.IsFlow := True;
    for c := 0 to RRow.Count - 1 do
      RowN.AddItem(CellToAst(RRow.Cell(c)));
    RowsN.AddItem(RowN);
  end;
  Result.SetKey('rows', RowsN);
end;

procedure SyncConfigToAst(AConfig: TMangoHudNextConfig);
var
  Root, Opts, BlkN, AliasN, HudN, WinsN, WinN, PosN: TYamlNode;
  i, EqPos: Integer;
  WinObj: TMangoNextWindow;
  HasAnyOption: Boolean;
  AK, AV: string;
begin
  if AConfig.RootAst = nil then
    AConfig.RootAst := TYamlNode.Create(ynkMapping);
  Root := AConfig.RootAst;

  HasAnyOption :=
    AConfig.Options.HasOptionsBlock or AConfig.Options.HasBlacklist or
    (AConfig.Options.Blacklist.Count > 0) or AConfig.Options.HasAllowlist or
    (AConfig.Options.Allowlist.Count > 0) or AConfig.Options.HasAllowlistOnly or
    AConfig.Options.HasDesktopBlacklist or AConfig.Options.HasFont or
    AConfig.Options.HasFontSize or AConfig.Options.HasFpsLimit or
    AConfig.Options.HasHudPosition or AConfig.Options.HasIncludeUnverifiedSensors or
    AConfig.Options.HasIncludeUnverifiedInStats or AConfig.Options.HasNoDisplay or
    AConfig.Options.HasOutput or AConfig.Options.HasRememberFocus or
    AConfig.Options.HasSensors or (AConfig.Options.Sensors.Count > 0) or
    AConfig.Options.HasSensorDiagnostics or AConfig.Options.HasSensorStatsPaused or
    AConfig.Options.HasSensorAvgWindowMs or AConfig.Options.HasBenchmark or
    AConfig.Options.HasBenchmarkPaused or AConfig.Options.HasLogDirectory or
    AConfig.Options.HasLogHardwareCsv or AConfig.Options.HasLogFrameCsv or
    AConfig.Options.HasLogHardwareIntervalMs or AConfig.Options.HasLogDurationS or
    AConfig.Options.HasHotkeyToggleHud or AConfig.Options.HasHotkeyToggleHudPosition or
    AConfig.Options.HasHotkeyToggleLogging or AConfig.Options.HasHotkeyResetStats or
    AConfig.Options.HasHotkeyResetSensorMetrics or AConfig.Options.HasHotkeyResetFpsMetrics or
    AConfig.Options.HasHotkeyPauseStats or AConfig.Options.HasHotkeyReloadCfg or
    AConfig.Options.HasAliases or (AConfig.Options.Aliases.Count > 0) or
    AConfig.Options.HasCpuCustomTempSensor;

  // options
  if HasAnyOption then
  begin
    Opts := Root.FindKey('options');
    if (Opts = nil) or (Opts.Kind <> ynkMapping) then
    begin
      Opts := TYamlNode.Create(ynkMapping);
      Root.SetKey('options', Opts);
    end;

    if AConfig.Options.HasFont then
      Opts.SetKey('font', MakeScalarNode(ynkString, AConfig.Options.Font))
    else
      Opts.DeleteKey('font');

    if AConfig.Options.HasFontSize then
      Opts.SetKey('font_size', MakeScalarNode(ynkInt, IntToStr(AConfig.Options.FontSize)))
    else
      Opts.DeleteKey('font_size');

    if AConfig.Options.HasFpsLimit then
      Opts.SetKey('fps_limit', MakeScalarNode(ynkFloat, FormatNumClean(AConfig.Options.FpsLimit)))
    else
      Opts.DeleteKey('fps_limit');

    if AConfig.Options.HasHudPosition then
    begin
      Opts.DeleteKey('position');
      Opts.SetKey('hud_position', MakeScalarNode(ynkString, AConfig.Options.HudPosition));
    end
    else
      Opts.DeleteKey('hud_position');

    if AConfig.Options.HasIncludeUnverifiedSensors then
      Opts.SetKey('include_unverified_sensors', MakeScalarNode(ynkBool, IfThen(AConfig.Options.IncludeUnverifiedSensors, 'true', 'false')))
    else
      Opts.DeleteKey('include_unverified_sensors');

    if AConfig.Options.HasIncludeUnverifiedInStats then
      Opts.SetKey('include_unverified_in_stats', MakeScalarNode(ynkBool, IfThen(AConfig.Options.IncludeUnverifiedInStats, 'true', 'false')))
    else
      Opts.DeleteKey('include_unverified_in_stats');

    if AConfig.Options.HasNoDisplay then
      Opts.SetKey('no_display', MakeScalarNode(ynkBool, IfThen(AConfig.Options.NoDisplay, 'true', 'false')))
    else
      Opts.DeleteKey('no_display');

    if AConfig.Options.HasOutput then
      Opts.SetKey('output', MakeScalarNode(ynkString, AConfig.Options.Output))
    else
      Opts.DeleteKey('output');

    if AConfig.Options.HasRememberFocus then
      Opts.SetKey('remember_focus', MakeScalarNode(ynkBool, IfThen(AConfig.Options.RememberFocus, 'true', 'false')))
    else
      Opts.DeleteKey('remember_focus');

    if AConfig.Options.HasDesktopBlacklist then
      Opts.SetKey('desktop_blacklist', MakeScalarNode(ynkBool, IfThen(AConfig.Options.DesktopBlacklist, 'true', 'false')))
    else
      Opts.DeleteKey('desktop_blacklist');

    if AConfig.Options.HasAllowlistOnly then
      Opts.SetKey('allowlist_only', MakeScalarNode(ynkBool, IfThen(AConfig.Options.AllowlistOnly, 'true', 'false')))
    else
      Opts.DeleteKey('allowlist_only');

    if AConfig.Options.HasSensorDiagnostics then
      Opts.SetKey('sensor_diagnostics', MakeScalarNode(ynkBool, IfThen(AConfig.Options.SensorDiagnostics, 'true', 'false')))
    else
      Opts.DeleteKey('sensor_diagnostics');

    if AConfig.Options.HasSensorStatsPaused then
      Opts.SetKey('sensor_stats_paused', MakeScalarNode(ynkBool, IfThen(AConfig.Options.SensorStatsPaused, 'true', 'false')))
    else
      Opts.DeleteKey('sensor_stats_paused');

    if AConfig.Options.HasSensorAvgWindowMs then
      Opts.SetKey('sensor_avg_window_ms', MakeScalarNode(ynkInt, IntToStr(AConfig.Options.SensorAvgWindowMs)))
    else
      Opts.DeleteKey('sensor_avg_window_ms');

    if AConfig.Options.HasBenchmark then
      Opts.SetKey('benchmark', MakeScalarNode(ynkBool, IfThen(AConfig.Options.Benchmark, 'true', 'false')))
    else
      Opts.DeleteKey('benchmark');

    if AConfig.Options.HasBenchmarkPaused then
      Opts.SetKey('benchmark_paused', MakeScalarNode(ynkBool, IfThen(AConfig.Options.BenchmarkPaused, 'true', 'false')))
    else
      Opts.DeleteKey('benchmark_paused');

    if AConfig.Options.HasLogDirectory then
    begin
      Opts.DeleteKey('output_folder');
      Opts.SetKey('log_directory', MakeScalarNode(ynkString, AConfig.Options.LogDirectory, yqsDouble));
    end
    else
      Opts.DeleteKey('log_directory');

    if AConfig.Options.HasLogHardwareCsv then
      Opts.SetKey('log_hardware_csv', MakeScalarNode(ynkBool, IfThen(AConfig.Options.LogHardwareCsv, 'true', 'false')))
    else
      Opts.DeleteKey('log_hardware_csv');

    if AConfig.Options.HasLogFrameCsv then
      Opts.SetKey('log_frame_csv', MakeScalarNode(ynkBool, IfThen(AConfig.Options.LogFrameCsv, 'true', 'false')))
    else
      Opts.DeleteKey('log_frame_csv');

    if AConfig.Options.HasLogHardwareIntervalMs then
      Opts.SetKey('log_hardware_interval_ms', MakeScalarNode(ynkInt, IntToStr(AConfig.Options.LogHardwareIntervalMs)))
    else
      Opts.DeleteKey('log_hardware_interval_ms');

    if AConfig.Options.HasLogDurationS then
      Opts.SetKey('log_duration_s', MakeScalarNode(ynkInt, IntToStr(AConfig.Options.LogDurationS)))
    else
      Opts.DeleteKey('log_duration_s');

    if AConfig.Options.HasHotkeyToggleHud then
    begin
      Opts.DeleteKey('toggle_hud');
      Opts.SetKey('hotkey_toggle_hud', MakeScalarNode(ynkString, AConfig.Options.HotkeyToggleHud));
    end
    else
      Opts.DeleteKey('hotkey_toggle_hud');

    if AConfig.Options.HasHotkeyToggleHudPosition then
    begin
      Opts.DeleteKey('toggle_hud_position');
      Opts.SetKey('hotkey_toggle_hud_position', MakeScalarNode(ynkString, AConfig.Options.HotkeyToggleHudPosition));
    end
    else
      Opts.DeleteKey('hotkey_toggle_hud_position');

    if AConfig.Options.HasMarginX then
      Opts.SetKey('margin_x', MakeScalarNode(ynkInt, IntToStr(AConfig.Options.MarginX)))
    else
      Opts.DeleteKey('margin_x');

    if AConfig.Options.HasMarginY then
      Opts.SetKey('margin_y', MakeScalarNode(ynkInt, IntToStr(AConfig.Options.MarginY)))
    else
      Opts.DeleteKey('margin_y');

    if AConfig.Options.HasBlockSpacing then
      Opts.SetKey('block_spacing', MakeScalarNode(ynkInt, IntToStr(AConfig.Options.BlockSpacing)))
    else
      Opts.DeleteKey('block_spacing');

    if AConfig.Options.HasBlockArrangement then
      Opts.SetKey('block_arrangement', MakeScalarNode(ynkString, AConfig.Options.BlockArrangement))
    else
      Opts.DeleteKey('block_arrangement');

    if AConfig.Options.HasShowHardwareBlock then
      Opts.SetKey('show_hardware_block', MakeScalarNode(ynkBool, IfThen(AConfig.Options.ShowHardwareBlock, 'true', 'false')))
    else
      Opts.DeleteKey('show_hardware_block');

    if AConfig.Options.HasShowLiveBlock then
      Opts.SetKey('show_live_block', MakeScalarNode(ynkBool, IfThen(AConfig.Options.ShowLiveBlock, 'true', 'false')))
    else
      Opts.DeleteKey('show_live_block');

    if AConfig.Options.HasHardwareFontSize then
      Opts.SetKey('hardware_font_size', MakeScalarNode(ynkInt, IntToStr(AConfig.Options.HardwareFontSize)))
    else
      Opts.DeleteKey('hardware_font_size');

    if AConfig.Options.HasLiveFontSize then
      Opts.SetKey('live_font_size', MakeScalarNode(ynkInt, IntToStr(AConfig.Options.LiveFontSize)))
    else
      Opts.DeleteKey('live_font_size');

    if AConfig.Options.HasHotkeyToggleLogging then
    begin
      Opts.DeleteKey('toggle_logging');
      Opts.SetKey('hotkey_toggle_logging', MakeScalarNode(ynkString, AConfig.Options.HotkeyToggleLogging));
    end
    else
      Opts.DeleteKey('hotkey_toggle_logging');

    if AConfig.Options.HasHotkeyResetStats then
    begin
      Opts.DeleteKey('reset_stats');
      Opts.SetKey('hotkey_reset_stats', MakeScalarNode(ynkString, AConfig.Options.HotkeyResetStats));
    end
    else
      Opts.DeleteKey('hotkey_reset_stats');

    if AConfig.Options.HasHotkeyResetSensorMetrics then
    begin
      Opts.DeleteKey('reset_sensor_metrics');
      Opts.SetKey('hotkey_reset_sensor_metrics', MakeScalarNode(ynkString, AConfig.Options.HotkeyResetSensorMetrics));
    end
    else
      Opts.DeleteKey('hotkey_reset_sensor_metrics');

    if AConfig.Options.HasHotkeyResetFpsMetrics then
    begin
      Opts.DeleteKey('reset_fps_metrics');
      Opts.SetKey('hotkey_reset_fps_metrics', MakeScalarNode(ynkString, AConfig.Options.HotkeyResetFpsMetrics));
    end
    else
      Opts.DeleteKey('hotkey_reset_fps_metrics');

    if AConfig.Options.HasHotkeyPauseStats then
    begin
      Opts.DeleteKey('pause_stats');
      Opts.SetKey('hotkey_pause_stats', MakeScalarNode(ynkString, AConfig.Options.HotkeyPauseStats));
    end
    else
      Opts.DeleteKey('hotkey_pause_stats');

    if AConfig.Options.HasHotkeyReloadCfg then
    begin
      Opts.DeleteKey('reload_cfg');
      Opts.SetKey('hotkey_reload_cfg', MakeScalarNode(ynkString, AConfig.Options.HotkeyReloadCfg));
    end
    else
      Opts.DeleteKey('hotkey_reload_cfg');

    if AConfig.Options.HasCpuCustomTempSensor and (Trim(AConfig.Options.CpuCustomTempSensor) <> '') then
      Opts.SetKey('cpu_custom_temp_sensor', MakeScalarNode(ynkString, AConfig.Options.CpuCustomTempSensor, yqsDouble))
    else
      Opts.DeleteKey('cpu_custom_temp_sensor');

    if AConfig.Options.HasBlacklist or (AConfig.Options.Blacklist.Count > 0) then
    begin
      BlkN := TYamlNode.Create(ynkSequence);
      BlkN.IsFlow := AConfig.Options.Blacklist.Count <= 4;
      for i := 0 to AConfig.Options.Blacklist.Count - 1 do
        BlkN.AddItem(MakeScalarNode(ynkString, AConfig.Options.Blacklist[i]));
      Opts.SetKey('blacklist', BlkN);
    end
    else
      Opts.DeleteKey('blacklist');

    if AConfig.Options.HasAllowlist or (AConfig.Options.Allowlist.Count > 0) then
    begin
      BlkN := TYamlNode.Create(ynkSequence);
      BlkN.IsFlow := AConfig.Options.Allowlist.Count <= 4;
      for i := 0 to AConfig.Options.Allowlist.Count - 1 do
        BlkN.AddItem(MakeScalarNode(ynkString, AConfig.Options.Allowlist[i]));
      Opts.SetKey('allowlist', BlkN);
    end
    else
      Opts.DeleteKey('allowlist');

    if AConfig.Options.HasSensors or (AConfig.Options.Sensors.Count > 0) then
    begin
      BlkN := TYamlNode.Create(ynkSequence);
      BlkN.IsFlow := False;
      for i := 0 to AConfig.Options.Sensors.Count - 1 do
        BlkN.AddItem(MakeScalarNode(ynkString, AConfig.Options.Sensors[i], yqsDouble));
      Opts.SetKey('sensors', BlkN);
    end
    else
      Opts.DeleteKey('sensors');

    if AConfig.Options.HasAliases or (AConfig.Options.Aliases.Count > 0) then
    begin
      AliasN := TYamlNode.Create(ynkMapping);
      AliasN.IsFlow := False;
      for i := 0 to AConfig.Options.Aliases.Count - 1 do
      begin
        EqPos := Pos('=', AConfig.Options.Aliases[i]);
        if EqPos > 1 then
        begin
          AK := Trim(Copy(AConfig.Options.Aliases[i], 1, EqPos - 1));
          AV := Copy(AConfig.Options.Aliases[i], EqPos + 1, MaxInt);
          if AK <> '' then
            AliasN.SetKey(AK, MakeScalarNode(ynkString, AV));
        end;
      end;
      Opts.SetKey('aliases', AliasN);
    end
    else
      Opts.DeleteKey('aliases');
  end;

  if AConfig.UseLegacyHudTable and (AConfig.WindowCount = 1) then
  begin
    Root.DeleteKey('hud');
    Root.SetKey('hud_table', TableToAst(AConfig.Window(0).Table));
  end
  else
  begin
    Root.DeleteKey('hud_table');
    HudN := Root.FindKey('hud');
    if (HudN = nil) or (HudN.Kind <> ynkMapping) then
    begin
      HudN := TYamlNode.Create(ynkMapping);
      Root.SetKey('hud', HudN);
    end;
    WinsN := TYamlNode.Create(ynkSequence);
    WinsN.IsFlow := False;
    for i := 0 to AConfig.WindowCount - 1 do
    begin
      WinObj := AConfig.Window(i);
      if WinObj.RawAst <> nil then
        WinN := WinObj.RawAst.Clone
      else
        WinN := TYamlNode.Create(ynkMapping);
      WinN.Kind := ynkMapping;
      WinN.IsFlow := False;

      if WinObj.HasPosition then
      begin
        PosN := TYamlNode.Create(ynkSequence);
        PosN.IsFlow := True;
        PosN.AddItem(MakeScalarNode(ynkFloat, FormatNumClean(WinObj.PositionX)));
        PosN.AddItem(MakeScalarNode(ynkFloat, FormatNumClean(WinObj.PositionY)));
        WinN.SetKey('position', PosN);
      end
      else
        WinN.DeleteKey('position');

      if WinObj.HasBackground then
        WinN.SetKey('background', MakeScalarNode(ynkBool, IfThen(WinObj.Background, 'true', 'false')))
      else
        WinN.DeleteKey('background');

      WinN.SetKey('table', TableToAst(WinObj.Table));
      WinsN.AddItem(WinN);
    end;
    HudN.SetKey('windows', WinsN);
  end;
end;

function EmitMangoHudNextYaml(AConfig: TMangoHudNextConfig): string;
begin
  if AConfig = nil then
    Exit('');
  SyncConfigToAst(AConfig);
  Result := EmitYamlDocument(AConfig.RootAst, AConfig.FileHeaderComments);
end;

function LoadMangoHudNextConfigFromFile(const AFilePath: string;
  out AConfig: TMangoHudNextConfig; out AErrors: TStringList): Boolean;
var
  SL: TStringList;
begin
  SL := TStringList.Create;
  try
    if not FileExists(AFilePath) then
    begin
      AErrors := TStringList.Create;
      AErrors.Add('File does not exist: ' + AFilePath);
      AConfig := TMangoHudNextConfig.Create;
      AConfig.ResetToDefault;
      Exit(False);
    end;
    SL.LoadFromFile(AFilePath);
    Result := ParseMangoHudNextYaml(SL.Text, AConfig, AErrors);
  finally
    SL.Free;
  end;
end;

function SaveMangoHudNextYamlAtomic(const AFilePath, AYamlText: string;
  AValidate: Boolean; out AErrMsg: string): Boolean;
var
  Dir, TmpPath, BakPath, LastValidPath: string;
  Parsed: TMangoHudNextConfig;
  Errs: TStringList;
  Diags: TMangoNextDiagnosticArray;
  SL: TStringList;
  ExistingSL: TStringList;
begin
  Result := False;
  AErrMsg := '';
  if Trim(AFilePath) = '' then
  begin
    AErrMsg := 'Empty destination file path';
    Exit;
  end;

  Parsed := nil;
  Errs := nil;
  if AValidate then
  begin
    try
      if not ParseMangoHudNextYaml(AYamlText, Parsed, Errs) then
      begin
        AErrMsg := 'YAML parse error: ' + Trim(Errs.Text);
        Exit;
      end;
      Diags := ValidateMangoHudNextConfig(Parsed);
      if HasValidationErrors(Diags) then
      begin
        AErrMsg := 'Validation error: ' + Diags[0].Path + ': ' + Diags[0].Message;
        Exit;
      end;
    finally
      Parsed.Free;
      Errs.Free;
    end;
  end;

  Dir := ExtractFilePath(AFilePath);
  if Dir <> '' then
    TConfigManager.EnsureDirectoryExists(Dir);

  BakPath := AFilePath + '.bak';
  LastValidPath := AFilePath + '.last_valid';
  TmpPath := AFilePath + '.tmp.' + IntToStr(GetProcessID);

  if FileExists(AFilePath) then
  begin
    ExistingSL := TStringList.Create;
    try
      try
        ExistingSL.LoadFromFile(AFilePath);
        ExistingSL.SaveToFile(BakPath);
        // Promote existing file to .last_valid if it parses cleanly
        if ParseMangoHudNextYaml(ExistingSL.Text, Parsed, Errs) then
        begin
          try
            if not HasValidationErrors(ValidateMangoHudNextConfig(Parsed)) then
              ExistingSL.SaveToFile(LastValidPath);
          finally
            FreeAndNil(Parsed);
            FreeAndNil(Errs);
          end;
        end
        else
        begin
          FreeAndNil(Parsed);
          FreeAndNil(Errs);
        end;
      except
      end;
    finally
      ExistingSL.Free;
    end;
  end;

  SL := TStringList.Create;
  try
    try
      SL.Text := AYamlText;
      SL.SaveToFile(TmpPath);
      {$IFDEF UNIX}
      if fpRename(PChar(TmpPath), PChar(AFilePath)) = 0 then
        Result := True
      else
      begin
        AErrMsg := 'Atomic rename failed (errno=' + IntToStr(fpgeterrno) + ')';
        DeleteFile(TmpPath);
      end;
      {$ELSE}
      if FileExists(AFilePath) then
        DeleteFile(AFilePath);
      Result := RenameFile(TmpPath, AFilePath);
      if not Result then
        AErrMsg := 'RenameFile failed';
      {$ENDIF}
    except
      on E: Exception do
      begin
        AErrMsg := E.Message;
        if FileExists(TmpPath) then
          DeleteFile(TmpPath);
        Result := False;
      end;
    end;
  finally
    SL.Free;
  end;
end;

function RollbackMangoHudNextYaml(const AFilePath: string;
  out ARestoredFrom, AErrMsg: string): Boolean;
var
  LastValidPath, BakPath, SrcPath: string;
  SL: TStringList;
begin
  Result := False;
  ARestoredFrom := '';
  AErrMsg := '';
  LastValidPath := AFilePath + '.last_valid';
  BakPath := AFilePath + '.bak';

  if FileExists(LastValidPath) then
    SrcPath := LastValidPath
  else if FileExists(BakPath) then
    SrcPath := BakPath
  else
  begin
    AErrMsg := 'No .last_valid or .bak rollback snapshot found';
    Exit;
  end;

  SL := TStringList.Create;
  try
    try
      SL.LoadFromFile(SrcPath);
      Result := SaveMangoHudNextYamlAtomic(AFilePath, SL.Text, False, AErrMsg);
      if Result then
        ARestoredFrom := SrcPath;
    except
      on E: Exception do
      begin
        AErrMsg := E.Message;
        Result := False;
      end;
    end;
  finally
    SL.Free;
  end;
end;

{ ============================================================================
  VALIDATOR
  ============================================================================ }

function IsValidHudPositionStr(const S: string): Boolean;
var
  P: string;
begin
  P := LowerCase(Trim(S));
  Result := (P = '') or (P = 'auto') or (P = 'custom') or
            (P = 'top-left') or (P = 'top-center') or (P = 'top-middle') or (P = 'top-right') or
            (P = 'middle-left') or (P = 'middle-right') or
            (P = 'bottom-left') or (P = 'bottom-center') or (P = 'bottom-middle') or (P = 'bottom-right');
end;

function IsValidHexColorString(const AColor: string): Boolean;
var
  S: string;
  i: Integer;
begin
  S := Trim(AColor);
  if S = '' then
    Exit(False);
  if S[1] = '#' then
    Delete(S, 1, 1);
  if (Length(S) <> 6) and (Length(S) <> 8) then
    Exit(False);
  for i := 1 to Length(S) do
    if not (S[i] in ['0'..'9', 'a'..'f', 'A'..'F']) then
      Exit(False);
  Result := True;
end;

function MetricExpectedFormatType(const ARef: TMangoNextMetricRef): string;
var
  K, Sc: string;
begin
  K := UpperCase(ARef.MetricKey);
  Sc := UpperCase(ARef.Scope);
  if (Sc = 'SENSOR_LABEL') or (Sc = 'SENSOR_STATUS') then
    Exit('string')
  else if (Sc = 'SENSOR') or (Sc = 'SENSOR_MIN') or (Sc = 'SENSOR_MAX') or (Sc = 'SENSOR_AVG') then
    Exit('float')
  else if (K = 'FRAME_COUNT') or (K = 'BENCHMARK_FRAMES') then
    Exit('uint64')
  else if (K = 'NAME') or (K = 'ENGINE_NAME') or (K = 'VULKAN_DRIVER') or
          (K = 'HDR') or (K = 'FOCUSED') or (K = 'FOCUSED_SEATS') or
          (K = 'RESOLUTION') or (K = 'KERNEL') or (K = 'OS_NAME') or
          (K = 'CPU_NAME') or (K = 'CPU_GOVERNOR') or (K = 'ARCH') or
          (K = 'DESKTOP_SESSION') or (K = 'GAMEMODE') or (K = 'VKBASALT') or
          (K = 'WINESYNC') or (K = 'WINE_VERSION') or (K = 'MEDIA_TITLE') or
          (K = 'MEDIA_ALBUM') or (K = 'MEDIA_ARTIST') or (K = 'CLIENT_EXE') or
          (K = 'POWER_PROFILE') or (K = 'BENCHMARK_PAUSED') or (K = 'PAUSED') then
    Exit('string')
  else if (K = 'LOAD') or (K = 'MAX_LOAD') or (K = 'FREQ') or
          (K = 'CORE_CLOCK') or (K = 'VRAM_CLOCK') or (K = 'TEMP') or
          (K = 'VRAM_TEMP') or (K = 'JUNCTION_TEMP') or (K = 'POWER') or
          (K = 'UNCORE_POWER') or (K = 'POWER_LIMIT') or (K = 'VOLTAGE') or
          (K = 'FAN_SPEED') or (K = 'PROCESS_LOAD') then
    Exit('int')
  else if (K = 'FPS') or (K = 'REFRESH_FPS') or (K = 'APP_FPS') or (K = 'HUD_FPS') or
          (K = 'FRAMETIME') or (K = 'REFRESH_FRAMETIME') or (K = 'APP_FRAMETIME') or (K = 'HUD_FRAMETIME') or
          (K = 'FRAMETIME_MIN') or (K = 'FRAMETIME_MAX') or
          (K = 'REFRESH_FRAMETIME_MIN') or (K = 'REFRESH_FRAMETIME_MAX') or
          (K = 'APP_FRAMETIME_MIN') or (K = 'APP_FRAMETIME_MAX') or
          (K = 'HUD_FRAMETIME_MIN') or (K = 'HUD_FRAMETIME_MAX') or
          (K = 'BENCHMARK_DURATION') or (K = 'BENCHMARK_FPS_AVG') or
          (K = 'BENCHMARK_FPS_MIN') or (K = 'BENCHMARK_FPS_MAX') or
          (K = 'BENCHMARK_FT_AVG') or (K = 'BENCHMARK_FT_MIN') or (K = 'BENCHMARK_FT_MAX') or
          (K = 'BENCHMARK_FPS_LOW_1') or (K = 'BENCHMARK_FPS_LOW_01') or
          (K = 'DURATION') or
          (K = 'VRAM_USED') or (K = 'VRAM_TOTAL') or (K = 'GTT_USED') or
          (K = 'PROCESS_VRAM_USED') or (K = 'PROCESS_GTT_USED') or
          (K = 'USED') or (K = 'TOTAL') or (K = 'SWAP_USED') then
    Exit('float')
  else
    Exit('unknown');
end;

function ExtractPrintfSpecs(const AFmt: string): TStringArray;
var
  i, Len: Integer;
  Spec: string;
begin
  SetLength(Result, 0);
  i := 1;
  Len := Length(AFmt);
  while i <= Len do
  begin
    if AFmt[i] = '%' then
    begin
      if (i < Len) and (AFmt[i + 1] = '%') then
      begin
        Inc(i, 2);
        Continue;
      end;
      Spec := '%';
      Inc(i);
      while (i <= Len) and (AFmt[i] in ['-', '+', ' ', '#', '0'..'9', '.', 'l', 'h', 'z', 'j', 't']) do
      begin
        Spec := Spec + AFmt[i];
        Inc(i);
      end;
      if i <= Len then
      begin
        Spec := Spec + AFmt[i];
        Inc(i);
      end;
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := Spec;
    end
    else
      Inc(i);
  end;
end;

function ValidateMangoHudNextConfig(AConfig: TMangoHudNextConfig): TMangoNextDiagnosticArray;
var
  OutList: array of TMangoNextDiagnostic;

  procedure AddDiag(ASev: TMangoNextDiagSeverity; const ACode, APath, AMsg: string);
  begin
    SetLength(OutList, Length(OutList) + 1);
    OutList[High(OutList)].Severity := ASev;
    OutList[High(OutList)].Code := ACode;
    OutList[High(OutList)].Path := APath;
    OutList[High(OutList)].Message := AMsg;
  end;

  procedure ValidateTable(ATbl: TMangoNextTable; const ABasePath: string);
  var
    r, c, s: Integer;
    RRow: TMangoNextRow;
    Cell: TMangoNextCell;
    CPath, ExpectedType, Spec: string;
    SpecConv: Char;
    Specs: TStringArray;
    IsIntSpec, IsUint64Spec, IsFloatSpec, IsStrSpec: Boolean;
  begin
    if ATbl = nil then
    begin
      AddDiag(ndsError, 'table_missing', ABasePath, 'Table definition is missing');
      Exit;
    end;
    if ATbl.RowCount = 0 then
      AddDiag(ndsWarning, 'empty_rows', ABasePath + '.rows', 'Table has no rows');
    if ATbl.HasPadding and (ATbl.Padding < 0) then
      AddDiag(ndsError, 'invalid_padding', ABasePath + '.padding', 'Table padding must be >= 0');
    if ATbl.HasColGap and (ATbl.ColGap < 0) then
      AddDiag(ndsError, 'invalid_col_gap', ABasePath + '.col_gap', 'Table col_gap must be >= 0');

    for r := 0 to ATbl.RowCount - 1 do
    begin
      RRow := ATbl.Row(r);
      for c := 0 to RRow.Count - 1 do
      begin
        Cell := RRow.Cell(c);
        CPath := Format('%s.rows[%d][%d]', [ABasePath, r, c]);
        if (Cell = nil) or (Cell.Kind = nckNull) then
          Continue;

        if (Cell.Color <> '') and (not IsValidHexColorString(Cell.Color)) then
          AddDiag(ndsError, 'invalid_color', CPath + '.color', 'Color must be 6 or 8 hex digits (RRGGBB or RRGGBBAA)');
        if (Cell.Style.BackgroundColor <> '') and (not IsValidHexColorString(Cell.Style.BackgroundColor)) then
          AddDiag(ndsError, 'invalid_bg_color', CPath + '.background_color', 'Background color must be 6 or 8 hex digits');
        if (Cell.ProgressBgColor <> '') and (not IsValidHexColorString(Cell.ProgressBgColor)) then
          AddDiag(ndsError, 'invalid_progress_bg', CPath + '.background_color', 'Progress background color must be 6 or 8 hex digits');
        if (Cell.Style.SeparatorColor <> '') and (not IsValidHexColorString(Cell.Style.SeparatorColor)) then
          AddDiag(ndsError, 'invalid_sep_color', CPath + '.separator_color', 'Separator color must be 6 or 8 hex digits');
        if (Cell.Style.Align <> '') and (Cell.Style.Align <> 'left') and
           (Cell.Style.Align <> 'center') and (Cell.Style.Align <> 'right') then
          AddDiag(ndsError, 'invalid_align', CPath + '.align', 'align must be left, center, or right');

        // Upstream GraphCell unused fields
        if (Cell.Kind = nckGraph) and Cell.HasGraphExtra then
          AddDiag(ndsWarning, 'graph_unused_fields', CPath,
            'Graph fields width/height/min/max/color exist in table_structs.h but are currently ignored by server/config.cpp.');

        // Exec cell security warning (never executed by GOverlay!)
        if Cell.Kind = nckExec then
          AddDiag(ndsWarning, 'exec_present', CPath + '.exec',
            'Custom exec command will only run inside mangohud-server (never executed by GOverlay): ' + Cell.ExecCommand);

        // FormatCell printf validation
        if Cell.Kind = nckFormat then
        begin
          Specs := ExtractPrintfSpecs(Cell.FormatTemplate);
          if Length(Specs) <> Length(Cell.FormatValues) then
            AddDiag(ndsError, 'format_arg_count_mismatch', CPath + '.format',
              Format('Format template expects %d specifier(s), but %d metric value(s) provided',
                [Length(Specs), Length(Cell.FormatValues)]))
          else
          begin
            for s := 0 to High(Specs) do
            begin
              Spec := Specs[s];
              if Length(Spec) > 0 then
                SpecConv := Spec[Length(Spec)]
              else
                SpecConv := #0;
              ExpectedType := MetricExpectedFormatType(Cell.FormatValues[s]);
              IsUint64Spec := (Pos('llu', Spec) > 0) or (Pos('lu', Spec) > 0) or (SpecConv = 'u');
              IsIntSpec := (SpecConv in ['d', 'i', 'x', 'X', 'o']) and (Pos('llu', Spec) = 0);
              IsFloatSpec := SpecConv in ['f', 'F', 'g', 'G', 'e', 'E'];
              IsStrSpec := SpecConv = 's';

              if (ExpectedType = 'uint64') and (not IsUint64Spec) then
                AddDiag(ndsWarning, 'format_type_uint64', CPath + '.format',
                  Format('Metric %s is uint64_t; prefer %%llu instead of %s',
                    [MetricRefToDisplayStr(Cell.FormatValues[s]), Spec]))
              else if (ExpectedType = 'int') and (not IsIntSpec) and (not IsUint64Spec) then
                AddDiag(ndsWarning, 'format_type_int', CPath + '.format',
                  Format('Metric %s is integer; specifier %s may cause [format error]',
                    [MetricRefToDisplayStr(Cell.FormatValues[s]), Spec]))
              else if (ExpectedType = 'float') and (not IsFloatSpec) then
                AddDiag(ndsWarning, 'format_type_float', CPath + '.format',
                  Format('Metric %s is float; specifier %s may cause [format error]',
                    [MetricRefToDisplayStr(Cell.FormatValues[s]), Spec]))
              else if (ExpectedType = 'string') and (not IsStrSpec) then
                AddDiag(ndsWarning, 'format_type_string', CPath + '.format',
                  Format('Metric %s is string; specifier %s may cause [format error]',
                    [MetricRefToDisplayStr(Cell.FormatValues[s]), Spec]));
            end;
          end;
        end;

        if (Cell.Kind = nckTable) and (Cell.SubTable <> nil) then
          ValidateTable(Cell.SubTable, CPath + '.table');
      end;
    end;
  end;

var
  i: Integer;
begin
  SetLength(OutList, 0);
  if AConfig = nil then
  begin
    AddDiag(ndsError, 'null_config', 'root', 'Configuration object is nil');
    Exit(OutList);
  end;

  for i := 0 to AConfig.ParseWarnings.Count - 1 do
    AddDiag(ndsWarning, 'parse_warning', 'yaml', AConfig.ParseWarnings[i]);

  if AConfig.Options.HasOutput and
     (AConfig.Options.Output <> 'app') and
     (AConfig.Options.Output <> 'layer') and
     (AConfig.Options.Output <> 'inject') then
    AddDiag(ndsError, 'invalid_output', 'options.output',
      'options.output must be one of: app, layer, inject');

  if AConfig.Options.HasHudPosition and
     (not IsValidHudPositionStr(AConfig.Options.HudPosition)) then
    AddDiag(ndsError, 'invalid_hud_position', 'options.hud_position',
      'options.hud_position must be auto, custom, top-left, top-center, top-right, middle-left, middle-right, bottom-left, bottom-center, or bottom-right');

  if AConfig.Options.HasFontSize and (AConfig.Options.FontSize <= 0) then
    AddDiag(ndsError, 'invalid_font_size', 'options.font_size',
      'options.font_size must be > 0');

  if AConfig.Options.HasFpsLimit and (AConfig.Options.FpsLimit < 0) then
    AddDiag(ndsError, 'invalid_fps_limit', 'options.fps_limit',
      'options.fps_limit must be >= 0');

  if AConfig.Options.HasSensorAvgWindowMs and (AConfig.Options.SensorAvgWindowMs < 0) then
    AddDiag(ndsError, 'invalid_sensor_avg_window_ms', 'options.sensor_avg_window_ms',
      'options.sensor_avg_window_ms must be >= 0');

  if AConfig.Options.HasLogHardwareIntervalMs and (AConfig.Options.LogHardwareIntervalMs < 0) then
    AddDiag(ndsError, 'invalid_log_hardware_interval_ms', 'options.log_hardware_interval_ms',
      'options.log_hardware_interval_ms must be >= 0');

  if AConfig.Options.HasLogDurationS and (AConfig.Options.LogDurationS < 0) then
    AddDiag(ndsError, 'invalid_log_duration_s', 'options.log_duration_s',
      'options.log_duration_s must be >= 0');

  if AConfig.Options.IncludeUnverifiedInStats then
    AddDiag(ndsWarning, 'unverified_stats_enabled', 'options.include_unverified_in_stats',
      'include_unverified_in_stats=true includes unverified hardware channels (e.g. raw IT8628E inputs) in hardware statistics.');

  if AConfig.Options.AllowlistOnly and (AConfig.Options.Allowlist.Count = 0) then
    AddDiag(ndsWarning, 'allowlist_only_empty', 'options.allowlist_only',
      'allowlist_only=true with an empty allowlist disables the HUD for all applications.');

  for i := 0 to AConfig.Options.Blacklist.Count - 1 do
    if Trim(AConfig.Options.Blacklist[i]) = '' then
      AddDiag(ndsError, 'empty_blacklist_entry', Format('options.blacklist[%d]', [i]),
        'Blacklist entry cannot be empty');

  for i := 0 to AConfig.Options.Allowlist.Count - 1 do
    if Trim(AConfig.Options.Allowlist[i]) = '' then
      AddDiag(ndsError, 'empty_allowlist_entry', Format('options.allowlist[%d]', [i]),
        'Allowlist entry cannot be empty');

  if AConfig.WindowCount = 0 then
    AddDiag(ndsError, 'no_windows', 'hud.windows', 'At least one HUD window is required')
  else
  begin
    for i := 0 to AConfig.WindowCount - 1 do
      ValidateTable(AConfig.Window(i).Table,
        IfThen(AConfig.UseLegacyHudTable, 'hud_table', Format('hud.windows[%d].table', [i])));
  end;

  Result := OutList;
end;

function HasValidationErrors(const ADiags: TMangoNextDiagnosticArray): Boolean;
var
  i: Integer;
begin
  Result := False;
  for i := 0 to High(ADiags) do
    if ADiags[i].Severity = ndsError then
      Exit(True);
end;

function CollectExecCommands(AConfig: TMangoHudNextConfig): TStringList;
  procedure ScanTable(ATbl: TMangoNextTable);
  var
    r, c: Integer;
    Cell: TMangoNextCell;
  begin
    if ATbl = nil then Exit;
    for r := 0 to ATbl.RowCount - 1 do
      for c := 0 to ATbl.Row(r).Count - 1 do
      begin
        Cell := ATbl.Row(r).Cell(c);
        if Cell = nil then Continue;
        if Cell.Kind = nckExec then
          Result.Add(Cell.ExecCommand)
        else if (Cell.Kind = nckTable) and (Cell.SubTable <> nil) then
          ScanTable(Cell.SubTable);
      end;
  end;
var
  w: Integer;
begin
  Result := TStringList.Create;
  if AConfig = nil then Exit;
  for w := 0 to AConfig.WindowCount - 1 do
    ScanTable(AConfig.Window(w).Table);
end;

function BuiltInDefaultMangoHudNextYaml: string;
begin
  Result :=
    'hud_table:' + LineEnding +
    '  rows:' + LineEnding +
    '    - [ {text: GPU, color: "2e9762"},' + LineEnding +
    '        {value: [GPU, 0, LOAD]},' + LineEnding +
    '        {value: [GPU, 0, TEMP]}' + LineEnding +
    '      ]' + LineEnding +
    '    - [ null,' + LineEnding +
    '        {value: [GPU, 0, CORE_CLOCK]},' + LineEnding +
    '        {value: [GPU, 0, POWER]}' + LineEnding +
    '      ]' + LineEnding +
    '    - [ {text: CPU, color: "2e97cb"},' + LineEnding +
    '        {value: [CPU, LOAD]},' + LineEnding +
    '        {value: [CPU, TEMP]}' + LineEnding +
    '      ]' + LineEnding +
    '    - [ null,' + LineEnding +
    '        {value: [CPU, FREQ]},' + LineEnding +
    '        {value: [CPU, POWER]}' + LineEnding +
    '      ]' + LineEnding +
    '    - [ {text: VRAM, color: "ad64c1"},' + LineEnding +
    '        {value: [GPU, 0, VRAM_USED]},' + LineEnding +
    '        {value: [GPU, 0, VRAM_CLOCK]}' + LineEnding +
    '      ]' + LineEnding +
    '    - [ {text: RAM, color: "c26693"},' + LineEnding +
    '        {value: [RAM, USED]},' + LineEnding +
    '        {value: [RAM, TOTAL]}' + LineEnding +
    '      ]' + LineEnding +
    '    - [ {value: ENGINE_NAME, color: "eb5b5b"},' + LineEnding +
    '        {value: FPS},' + LineEnding +
    '        {value: FRAMETIME}' + LineEnding +
    '      ]' + LineEnding +
    '    - [ {graph: FRAMETIMES, colspan: 3} ]' + LineEnding;
end;

end.
