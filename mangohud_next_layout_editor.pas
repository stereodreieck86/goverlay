unit mangohud_next_layout_editor;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, StdCtrls,
  Buttons, Spin, StrUtils, Math, Types,
  themeunit, mangohud_next_yaml, mangohud_next_metrics, mangohud_next_metrics_dialog;

type
  TPreviewHitCell = record
    RowIdx: Integer;
    CellIdx: Integer;
    Rect: TRect;
  end;

  { TNextLayoutEditorPanel }
  TNextLayoutEditorPanel = class(TPanel)
  private
    FConfig: TMangoHudNextConfig;
    FCatalog: TNextMetricCatalogArray;
    FUndoStack: TStringList;
    FRedoStack: TStringList;
    FSelectedWindowIdx: Integer;
    FSelectedRowIdx: Integer;
    FSelectedCellIdx: Integer;
    FUpdating: Boolean;
    FHitRects: array of TPreviewHitCell;

    FOnConfigChanged: TNotifyEvent;
    FOnPreviewRequest: TNotifyEvent;

    // Top Window Bar
    FTopBar: TPanel;
    FWindowCombo: TComboBox;
    FAddWinBtn: TBitBtn;
    FDupWinBtn: TBitBtn;
    FDelWinBtn: TBitBtn;
    FUndoBtn: TBitBtn;
    FRedoBtn: TBitBtn;
    FPreviewBtn: TBitBtn;

    // Properties + Anchor Card
    FPropsCard: TPanel;
    FBackgroundCheck: TCheckBox;
    FTrimBgCheck: TCheckBox;
    FDebugBoxesCheck: TCheckBox;
    FPosXSpin: TFloatSpinEdit;
    FPosYSpin: TFloatSpinEdit;
    FColsSpin: TSpinEdit;
    FPaddingSpin: TFloatSpinEdit;
    FColGapSpin: TFloatSpinEdit;
    FRowGapSpin: TFloatSpinEdit;
    FFontEdit: TEdit;
    FAnchorButtons: array[0..8] of TBitBtn;
    FAnchorNoticeLbl: TLabel;

    // Editor Columns (Rows | Cells | Schematic Preview)
    FWorkPanel: TPanel;
    FRowsPanel: TPanel;
    FRowsListBox: TListBox;
    FAddRowBtn: TBitBtn;
    FDelRowBtn: TBitBtn;
    FRowUpBtn: TBitBtn;
    FRowDownBtn: TBitBtn;

    FCellsPanel: TPanel;
    FCellsListBox: TListBox;
    FAddCellBtn: TBitBtn;
    FEditCellBtn: TBitBtn;
    FDelCellBtn: TBitBtn;
    FCellLeftBtn: TBitBtn;
    FCellRightBtn: TBitBtn;
    FSubTableBtn: TBitBtn;

    FPreviewCard: TPanel;
    FPreviewTitleLbl: TLabel;
    FPreviewPaintBox: TPaintBox;

    procedure BuildUi;
    procedure PushUndoSnapshot;
    procedure NotifyConfigChanged;
    function CurrentWindow: TMangoNextWindow;
    function CurrentTable: TMangoNextTable;
    procedure RefreshWindowCombo;
    procedure RefreshWindowProps;
    procedure RefreshRowsList;
    procedure RefreshCellsList;
    procedure RefreshUndoRedoButtons;

    procedure WindowComboChange(Sender: TObject);
    procedure AddWinBtnClick(Sender: TObject);
    procedure DupWinBtnClick(Sender: TObject);
    procedure DelWinBtnClick(Sender: TObject);
    procedure UndoBtnClick(Sender: TObject);
    procedure RedoBtnClick(Sender: TObject);
    procedure PreviewBtnClick(Sender: TObject);

    procedure PropControlChanged(Sender: TObject);
    procedure AnchorBtnClick(Sender: TObject);

    procedure RowsListClick(Sender: TObject);
    procedure AddRowBtnClick(Sender: TObject);
    procedure DelRowBtnClick(Sender: TObject);
    procedure RowUpBtnClick(Sender: TObject);
    procedure RowDownBtnClick(Sender: TObject);

    procedure CellsListClick(Sender: TObject);
    procedure CellsListDblClick(Sender: TObject);
    procedure AddCellBtnClick(Sender: TObject);
    procedure EditCellBtnClick(Sender: TObject);
    procedure DelCellBtnClick(Sender: TObject);
    procedure CellLeftBtnClick(Sender: TObject);
    procedure CellRightBtnClick(Sender: TObject);
    procedure SubTableBtnClick(Sender: TObject);

    procedure PreviewPaintBoxPaint(Sender: TObject);
    procedure PreviewPaintBoxMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;

    procedure LoadFromConfig(AConfig: TMangoHudNextConfig);
    function LoadFromYaml(const AYaml: string): Boolean;
    function ExportYaml: string;
    procedure SetCatalog(const ACatalog: TNextMetricCatalogArray);

    procedure AddWindow;
    procedure DuplicateSelectedWindow;
    procedure DeleteSelectedWindow;

    procedure AddRow;
    procedure DeleteSelectedRow;
    procedure MoveSelectedRow(ADelta: Integer);

    procedure AddCell(ACell: TMangoNextCell = nil);
    procedure EditSelectedCell;
    procedure DeleteSelectedCell;
    procedure MoveSelectedCell(ADelta: Integer);

    procedure ApplyScreenAnchor(AAnchorIdx: Integer;
      AScreenW: Integer = 1920; AScreenH: Integer = 1080);

    function CanUndo: Boolean;
    function CanRedo: Boolean;
    procedure Undo;
    procedure Redo;

    procedure UpdateTheme;
    procedure Reflow(AContentW, AContentH: Integer);

    property Config: TMangoHudNextConfig read FConfig;
    property SelectedWindowIdx: Integer read FSelectedWindowIdx;
    property SelectedRowIdx: Integer read FSelectedRowIdx;
    property SelectedCellIdx: Integer read FSelectedCellIdx;
    property RowsListBox: TListBox read FRowsListBox;
    property CellsListBox: TListBox read FCellsListBox;
    property WindowCombo: TComboBox read FWindowCombo;
    property BackgroundCheck: TCheckBox read FBackgroundCheck;
    property PosXSpin: TFloatSpinEdit read FPosXSpin;
    property PosYSpin: TFloatSpinEdit read FPosYSpin;
    property OnConfigChanged: TNotifyEvent read FOnConfigChanged write FOnConfigChanged;
    property OnPreviewRequest: TNotifyEvent read FOnPreviewRequest write FOnPreviewRequest;
  end;

function ParseNextHexColor(const AHex: string; ADefault: TColor): TColor;
function SummarizeNextCell(ACell: TMangoNextCell): string;

implementation

function ParseNextHexColor(const AHex: string; ADefault: TColor): TColor;
var
  S: string;
  R, G, B: Integer;
begin
  Result := ADefault;
  S := Trim(AHex);
  if (Length(S) > 0) and (S[1] = '#') then
    Delete(S, 1, 1);
  if (Length(S) <> 6) and (Length(S) <> 8) then
    Exit;
  R := StrToIntDef('$' + Copy(S, 1, 2), -1);
  G := StrToIntDef('$' + Copy(S, 3, 2), -1);
  B := StrToIntDef('$' + Copy(S, 5, 2), -1);
  if (R < 0) or (G < 0) or (B < 0) then
    Exit;
  Result := RGBToColor(Byte(R), Byte(G), Byte(B));
end;

function SummarizeNextCell(ACell: TMangoNextCell): string;
begin
  if ACell = nil then
    Exit('(nil)');
  case ACell.Kind of
    nckNull:     Result := 'null';
    nckText:     Result := '"' + ACell.Text + '"';
    nckValue:    Result := MetricRefToDisplayStr(ACell.Ref);
    nckFormat:   Result := 'fmt: ' + ACell.FormatTemplate;
    nckProgress: Result := 'bar: ' + MetricRefToDisplayStr(ACell.Ref);
    nckGraph:    Result := 'graph: ' + MetricRefToDisplayStr(ACell.Ref);
    nckIcon:     Result := 'icon: ' + ACell.IconName;
    nckExec:     Result := 'exec: ' + ACell.ExecCommand;
    nckTable:    Result := '[TableCell (' + IntToStr(ACell.SubTable.RowCount) + ' rows)]';
  else
    Result := '?';
  end;
  if ACell.Style.Colspan > 1 then
    Result := Result + ' (x' + IntToStr(ACell.Style.Colspan) + ')';
end;

{ TNextLayoutEditorPanel }

constructor TNextLayoutEditorPanel.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  BevelOuter := bvNone;
  Caption := '';
  FConfig := TMangoHudNextConfig.Create;
  FConfig.ResetToDefault;
  FCatalog := GetStaticMangoHudNextMetricCatalog;
  FUndoStack := TStringList.Create;
  FRedoStack := TStringList.Create;
  FSelectedWindowIdx := 0;
  FSelectedRowIdx := 0;
  FSelectedCellIdx := 0;

  BuildUi;
  LoadFromConfig(FConfig);
end;

destructor TNextLayoutEditorPanel.Destroy;
begin
  FreeAndNil(FUndoStack);
  FreeAndNil(FRedoStack);
  FreeAndNil(FConfig);
  inherited Destroy;
end;

procedure TNextLayoutEditorPanel.BuildUi;
const
  ANCHOR_CAPS: array[0..8] of string = (
    'TL', 'TC', 'TR',
    'ML', 'MC', 'MR',
    'BL', 'BC', 'BR'
  );
var
  i, Col, Row: Integer;
  Lbl: TLabel;
  RowsHdr, CellsHdr: TPanel;

  function MkBtn(AParent: TWinControl; const ACap: string;
    AX, AY, AW, AH: Integer; AClick: TNotifyEvent): TBitBtn;
  begin
    Result := TBitBtn.Create(Self);
    Result.Parent := AParent;
    Result.Caption := ACap;
    Result.SetBounds(AX, AY, AW, AH);
    Result.Cursor := crHandPoint;
    Result.OnClick := AClick;
  end;

  function MkLbl(AParent: TWinControl; const ACap: string;
    AX, AY: Integer; ARole: TUiLabelRole = lrControlLabel): TLabel;
  begin
    Result := TLabel.Create(Self);
    Result.Parent := AParent;
    Result.Caption := ACap;
    Result.Left := AX;
    Result.Top := AY;
    Result.AutoSize := True;
    StyleLabel(Result, ARole);
  end;

begin
  // Top window & undo/redo bar
  FTopBar := TPanel.Create(Self);
  FTopBar.Parent := Self;
  FTopBar.Align := alTop;
  FTopBar.Top := 0;
  FTopBar.Height := 40;
  FTopBar.BevelOuter := bvNone;
  FTopBar.Caption := '';

  MkLbl(FTopBar, 'Window:', 8, 11, lrSectionTitle);
  FWindowCombo := TComboBox.Create(Self);
  FWindowCombo.Parent := FTopBar;
  FWindowCombo.Style := csDropDownList;
  FWindowCombo.SetBounds(72, 7, 150, 26);
  FWindowCombo.OnChange := @WindowComboChange;

  FAddWinBtn := MkBtn(FTopBar, '+ Win', 228, 7, 56, 26, @AddWinBtnClick);
  FDupWinBtn := MkBtn(FTopBar, 'Dup', 288, 7, 48, 26, @DupWinBtnClick);
  FDelWinBtn := MkBtn(FTopBar, '- Win', 340, 7, 56, 26, @DelWinBtnClick);

  FUndoBtn := MkBtn(FTopBar, 'Undo', 410, 7, 64, 26, @UndoBtnClick);
  FRedoBtn := MkBtn(FTopBar, 'Redo', 478, 7, 64, 26, @RedoBtnClick);
  FPreviewBtn := MkBtn(FTopBar, 'Preview in Cube', 554, 7, 130, 26, @PreviewBtnClick);

  // Properties + Screen Anchor Helper Card
  FPropsCard := TPanel.Create(Self);
  FPropsCard.Parent := Self;
  FPropsCard.Align := alTop;
  FPropsCard.Top := 42;
  FPropsCard.Height := 124;
  FPropsCard.BevelOuter := bvNone;
  FPropsCard.Caption := '';

  FBackgroundCheck := TCheckBox.Create(Self);
  FBackgroundCheck.Parent := FPropsCard;
  FBackgroundCheck.SetBounds(10, 8, 152, 22);
  FBackgroundCheck.Caption := 'Window background';
  FBackgroundCheck.OnClick := @PropControlChanged;

  FTrimBgCheck := TCheckBox.Create(Self);
  FTrimBgCheck.Parent := FPropsCard;
  FTrimBgCheck.SetBounds(170, 8, 134, 22);
  FTrimBgCheck.Caption := 'trim_background';
  FTrimBgCheck.OnClick := @PropControlChanged;

  FDebugBoxesCheck := TCheckBox.Create(Self);
  FDebugBoxesCheck.Parent := FPropsCard;
  FDebugBoxesCheck.SetBounds(312, 8, 140, 22);
  FDebugBoxesCheck.Caption := 'debug_cell_boxes';
  FDebugBoxesCheck.OnClick := @PropControlChanged;

  Lbl := MkLbl(FPropsCard, 'Pos X:', 10, 42);
  Lbl.AutoSize := False; Lbl.WordWrap := False; Lbl.SetBounds(10, 42, 46, 20);
  FPosXSpin := TFloatSpinEdit.Create(Self);
  FPosXSpin.Parent := FPropsCard;
  FPosXSpin.SetBounds(58, 38, 74, 26);
  FPosXSpin.MinValue := 0;
  FPosXSpin.MaxValue := 7680;
  FPosXSpin.DecimalPlaces := 0;
  FPosXSpin.OnChange := @PropControlChanged;

  Lbl := MkLbl(FPropsCard, 'Pos Y:', 142, 42);
  Lbl.AutoSize := False; Lbl.WordWrap := False; Lbl.SetBounds(142, 42, 46, 20);
  FPosYSpin := TFloatSpinEdit.Create(Self);
  FPosYSpin.Parent := FPropsCard;
  FPosYSpin.SetBounds(190, 38, 74, 26);
  FPosYSpin.MinValue := 0;
  FPosYSpin.MaxValue := 4320;
  FPosYSpin.DecimalPlaces := 0;
  FPosYSpin.OnChange := @PropControlChanged;

  Lbl := MkLbl(FPropsCard, 'Cols:', 274, 42);
  Lbl.AutoSize := False; Lbl.WordWrap := False; Lbl.SetBounds(274, 42, 38, 20);
  FColsSpin := TSpinEdit.Create(Self);
  FColsSpin.Parent := FPropsCard;
  FColsSpin.SetBounds(314, 38, 64, 26);
  FColsSpin.MinValue := 0;
  FColsSpin.MaxValue := 16;
  FColsSpin.OnChange := @PropControlChanged;

  Lbl := MkLbl(FPropsCard, 'Pad:', 10, 80);
  Lbl.AutoSize := False; Lbl.WordWrap := False; Lbl.SetBounds(10, 80, 34, 20);
  FPaddingSpin := TFloatSpinEdit.Create(Self);
  FPaddingSpin.Parent := FPropsCard;
  FPaddingSpin.SetBounds(46, 76, 66, 26);
  FPaddingSpin.MinValue := 0;
  FPaddingSpin.MaxValue := 64;
  FPaddingSpin.DecimalPlaces := 1;
  FPaddingSpin.OnChange := @PropControlChanged;

  Lbl := MkLbl(FPropsCard, 'ColGap:', 120, 80);
  Lbl.AutoSize := False; Lbl.WordWrap := False; Lbl.SetBounds(120, 80, 54, 20);
  FColGapSpin := TFloatSpinEdit.Create(Self);
  FColGapSpin.Parent := FPropsCard;
  FColGapSpin.SetBounds(176, 76, 66, 26);
  FColGapSpin.MinValue := 0;
  FColGapSpin.MaxValue := 64;
  FColGapSpin.DecimalPlaces := 1;
  FColGapSpin.OnChange := @PropControlChanged;

  Lbl := MkLbl(FPropsCard, 'RowGap:', 250, 80);
  Lbl.AutoSize := False; Lbl.WordWrap := False; Lbl.SetBounds(250, 80, 58, 20);
  FRowGapSpin := TFloatSpinEdit.Create(Self);
  FRowGapSpin.Parent := FPropsCard;
  FRowGapSpin.SetBounds(310, 76, 66, 26);
  FRowGapSpin.MinValue := 0;
  FRowGapSpin.MaxValue := 64;
  FRowGapSpin.DecimalPlaces := 1;
  FRowGapSpin.OnChange := @PropControlChanged;

  Lbl := MkLbl(FPropsCard, 'Font:', 384, 80);
  Lbl.AutoSize := False; Lbl.WordWrap := False; Lbl.SetBounds(384, 80, 38, 20);
  FFontEdit := TEdit.Create(Self);
  FFontEdit.Parent := FPropsCard;
  FFontEdit.SetBounds(424, 76, 110, 26);
  FFontEdit.TextHint := 'table font';
  FFontEdit.OnEditingDone := @PropControlChanged;

  // 9-Position Anchor Helper on right side of FPropsCard
  for i := 0 to 8 do
  begin
    Col := i mod 3;
    Row := i div 3;
    FAnchorButtons[i] := MkBtn(FPropsCard, ANCHOR_CAPS[i],
      544 + Col * 36, 8 + Row * 25, 34, 23, @AnchorBtnClick);
    FAnchorButtons[i].Tag := i;
  end;

  FAnchorNoticeLbl := MkLbl(FPropsCard,
    'Calculated [x, y] approximation (not a native Next position enum)',
    544, 86, lrMutedHint);
  FAnchorNoticeLbl.AutoSize := False;
  FAnchorNoticeLbl.WordWrap := True;
  FAnchorNoticeLbl.SetBounds(544, 86, 236, 34);

  // Work area: Rows | Cells | Schematic Preview
  FWorkPanel := TPanel.Create(Self);
  FWorkPanel.Parent := Self;
  FWorkPanel.Align := alClient;
  FWorkPanel.BevelOuter := bvNone;
  FWorkPanel.Caption := '';

  FRowsPanel := TPanel.Create(Self);
  FRowsPanel.Parent := FWorkPanel;
  FRowsPanel.BevelOuter := bvNone;
  FRowsPanel.Caption := '';

  RowsHdr := TPanel.Create(Self);
  RowsHdr.Parent := FRowsPanel;
  RowsHdr.Align := alTop;
  RowsHdr.Height := 58;
  RowsHdr.BevelOuter := bvNone;
  RowsHdr.Caption := '';
  MkLbl(RowsHdr, 'Rows', 6, 4, lrSectionTitle);
  FAddRowBtn := MkBtn(RowsHdr, '+ Row', 6, 26, 56, 26, @AddRowBtnClick);
  FDelRowBtn := MkBtn(RowsHdr, '- Row', 66, 26, 54, 26, @DelRowBtnClick);
  FRowUpBtn := MkBtn(RowsHdr, 'Up', 124, 26, 38, 26, @RowUpBtnClick);
  FRowDownBtn := MkBtn(RowsHdr, 'Dn', 166, 26, 38, 26, @RowDownBtnClick);

  FRowsListBox := TListBox.Create(Self);
  FRowsListBox.Parent := FRowsPanel;
  FRowsListBox.Align := alClient;
  FRowsListBox.OnClick := @RowsListClick;

  FCellsPanel := TPanel.Create(Self);
  FCellsPanel.Parent := FWorkPanel;
  FCellsPanel.BevelOuter := bvNone;
  FCellsPanel.Caption := '';

  CellsHdr := TPanel.Create(Self);
  CellsHdr.Parent := FCellsPanel;
  CellsHdr.Align := alTop;
  CellsHdr.Height := 58;
  CellsHdr.BevelOuter := bvNone;
  CellsHdr.Caption := '';
  MkLbl(CellsHdr, 'Cells in Selected Row', 6, 4, lrSectionTitle);
  FAddCellBtn := MkBtn(CellsHdr, '+ Cell', 6, 26, 52, 26, @AddCellBtnClick);
  FEditCellBtn := MkBtn(CellsHdr, 'Edit', 60, 26, 42, 26, @EditCellBtnClick);
  FDelCellBtn := MkBtn(CellsHdr, '- Cell', 104, 26, 48, 26, @DelCellBtnClick);
  FCellLeftBtn := MkBtn(CellsHdr, '<', 154, 26, 26, 26, @CellLeftBtnClick);
  FCellRightBtn := MkBtn(CellsHdr, '>', 182, 26, 26, 26, @CellRightBtnClick);
  FSubTableBtn := MkBtn(CellsHdr, 'Subtable', 210, 26, 64, 26, @SubTableBtnClick);
  FSubTableBtn.Enabled := False;

  FCellsListBox := TListBox.Create(Self);
  FCellsListBox.Parent := FCellsPanel;
  FCellsListBox.Align := alClient;
  FCellsListBox.OnClick := @CellsListClick;
  FCellsListBox.OnDblClick := @CellsListDblClick;

  FPreviewCard := TPanel.Create(Self);
  FPreviewCard.Parent := FWorkPanel;
  FPreviewCard.BevelOuter := bvNone;
  FPreviewCard.Caption := '';

  FPreviewTitleLbl := MkLbl(FPreviewCard, 'Schematic Table Preview (click a cell to select)',
    8, 6, lrSectionTitle);

  FPreviewPaintBox := TPaintBox.Create(Self);
  FPreviewPaintBox.Parent := FPreviewCard;
  FPreviewPaintBox.Align := alClient;
  FPreviewPaintBox.BorderSpacing.Top := 28;
  FPreviewPaintBox.BorderSpacing.Left := 6;
  FPreviewPaintBox.BorderSpacing.Right := 6;
  FPreviewPaintBox.BorderSpacing.Bottom := 6;
  FPreviewPaintBox.OnPaint := @PreviewPaintBoxPaint;
  FPreviewPaintBox.OnMouseDown := @PreviewPaintBoxMouseDown;

  Lbl := FPreviewTitleLbl;
  if Lbl = nil then ;
end;

procedure TNextLayoutEditorPanel.PushUndoSnapshot;
begin
  if not Assigned(FConfig) then
    Exit;
  FUndoStack.Add(EmitMangoHudNextYaml(FConfig));
  while FUndoStack.Count > 40 do
    FUndoStack.Delete(0);
  FRedoStack.Clear;
  RefreshUndoRedoButtons;
end;

procedure TNextLayoutEditorPanel.NotifyConfigChanged;
begin
  RefreshUndoRedoButtons;
  FPreviewPaintBox.Invalidate;
  if Assigned(FOnConfigChanged) then
    FOnConfigChanged(Self);
end;

function TNextLayoutEditorPanel.CurrentWindow: TMangoNextWindow;
begin
  if (FSelectedWindowIdx >= 0) and (FSelectedWindowIdx < FConfig.WindowCount) then
    Result := FConfig.Window(FSelectedWindowIdx)
  else
    Result := nil;
end;

function TNextLayoutEditorPanel.CurrentTable: TMangoNextTable;
var
  W: TMangoNextWindow;
begin
  W := CurrentWindow;
  if Assigned(W) then
    Result := W.Table
  else
    Result := nil;
end;

procedure TNextLayoutEditorPanel.RefreshWindowCombo;
var
  i: Integer;
begin
  FUpdating := True;
  try
    FWindowCombo.Items.Clear;
    for i := 0 to FConfig.WindowCount - 1 do
      FWindowCombo.Items.Add('Window ' + IntToStr(i));
    if FConfig.WindowCount = 0 then
      FSelectedWindowIdx := -1
    else
    begin
      if FSelectedWindowIdx < 0 then FSelectedWindowIdx := 0;
      if FSelectedWindowIdx >= FConfig.WindowCount then
        FSelectedWindowIdx := FConfig.WindowCount - 1;
      FWindowCombo.ItemIndex := FSelectedWindowIdx;
    end;
  finally
    FUpdating := False;
  end;
end;

procedure TNextLayoutEditorPanel.RefreshWindowProps;
var
  W: TMangoNextWindow;
  T: TMangoNextTable;
begin
  FUpdating := True;
  try
    W := CurrentWindow;
    T := CurrentTable;
    if (W = nil) or (T = nil) then
    begin
      FBackgroundCheck.Enabled := False;
      FTrimBgCheck.Enabled := False;
      FDebugBoxesCheck.Enabled := False;
      FPosXSpin.Enabled := False;
      FPosYSpin.Enabled := False;
      FColsSpin.Enabled := False;
      FPaddingSpin.Enabled := False;
      FColGapSpin.Enabled := False;
      FRowGapSpin.Enabled := False;
      FFontEdit.Enabled := False;
      Exit;
    end;

    FBackgroundCheck.Enabled := True;
    FTrimBgCheck.Enabled := True;
    FDebugBoxesCheck.Enabled := True;
    FPosXSpin.Enabled := True;
    FPosYSpin.Enabled := True;
    FColsSpin.Enabled := True;
    FPaddingSpin.Enabled := True;
    FColGapSpin.Enabled := True;
    FRowGapSpin.Enabled := True;
    FFontEdit.Enabled := True;

    if W.HasBackground then FBackgroundCheck.Checked := W.Background
    else FBackgroundCheck.Checked := True;
    if T.HasTrimBackground then FTrimBgCheck.Checked := T.TrimBackground
    else FTrimBgCheck.Checked := False;
    if T.HasDebugCellBoxes then FDebugBoxesCheck.Checked := T.DebugCellBoxes
    else FDebugBoxesCheck.Checked := False;

    if W.HasPosition then
    begin
      FPosXSpin.Value := W.PositionX;
      FPosYSpin.Value := W.PositionY;
    end
    else
    begin
      FPosXSpin.Value := 0;
      FPosYSpin.Value := 0;
    end;

    if T.HasCols then FColsSpin.Value := T.Cols
    else FColsSpin.Value := T.EffectiveColCount;
    if T.HasPadding then FPaddingSpin.Value := T.Padding
    else FPaddingSpin.Value := 8;
    if T.HasColGap then FColGapSpin.Value := T.ColGap
    else FColGapSpin.Value := 8;
    if T.HasRowGap then FRowGapSpin.Value := T.RowGap
    else FRowGapSpin.Value := 4;
    FFontEdit.Text := T.Font;
  finally
    FUpdating := False;
  end;
end;

procedure TNextLayoutEditorPanel.RefreshRowsList;
var
  T: TMangoNextTable;
  R: TMangoNextRow;
  i, j: Integer;
  S: string;
begin
  FRowsListBox.Items.BeginUpdate;
  try
    FRowsListBox.Items.Clear;
    T := CurrentTable;
    if Assigned(T) then
    begin
      for i := 0 to T.RowCount - 1 do
      begin
        R := T.Row(i);
        S := 'Row ' + IntToStr(i) + ': ';
        for j := 0 to Min(R.Count - 1, 3) do
        begin
          if j > 0 then S := S + ' | ';
          S := S + SummarizeNextCell(R.Cell(j));
        end;
        if R.Count > 4 then
          S := S + ' ...';
        FRowsListBox.Items.Add(S);
      end;
      if T.RowCount = 0 then
        FSelectedRowIdx := -1
      else
      begin
        if FSelectedRowIdx < 0 then FSelectedRowIdx := 0;
        if FSelectedRowIdx >= T.RowCount then FSelectedRowIdx := T.RowCount - 1;
        FRowsListBox.ItemIndex := FSelectedRowIdx;
      end;
    end
    else
      FSelectedRowIdx := -1;
  finally
    FRowsListBox.Items.EndUpdate;
  end;
  RefreshCellsList;
end;

procedure TNextLayoutEditorPanel.RefreshCellsList;
var
  T: TMangoNextTable;
  R: TMangoNextRow;
  C: TMangoNextCell;
  i: Integer;
begin
  FCellsListBox.Items.BeginUpdate;
  try
    FCellsListBox.Items.Clear;
    T := CurrentTable;
    if Assigned(T) and (FSelectedRowIdx >= 0) and (FSelectedRowIdx < T.RowCount) then
    begin
      R := T.Row(FSelectedRowIdx);
      for i := 0 to R.Count - 1 do
      begin
        C := R.Cell(i);
        FCellsListBox.Items.Add(IntToStr(i) + ': ' + SummarizeNextCell(C));
      end;
      if R.Count = 0 then
        FSelectedCellIdx := -1
      else
      begin
        if FSelectedCellIdx < 0 then FSelectedCellIdx := 0;
        if FSelectedCellIdx >= R.Count then FSelectedCellIdx := R.Count - 1;
        FCellsListBox.ItemIndex := FSelectedCellIdx;
      end;
    end
    else
      FSelectedCellIdx := -1;
  finally
    FCellsListBox.Items.EndUpdate;
  end;

  FSubTableBtn.Enabled := False;
  if Assigned(T) and (FSelectedRowIdx >= 0) and (FSelectedRowIdx < T.RowCount) then
  begin
    R := T.Row(FSelectedRowIdx);
    if (FSelectedCellIdx >= 0) and (FSelectedCellIdx < R.Count) then
      FSubTableBtn.Enabled := R.Cell(FSelectedCellIdx).Kind = nckTable;
  end;
  FPreviewPaintBox.Invalidate;
end;

procedure TNextLayoutEditorPanel.RefreshUndoRedoButtons;
begin
  FUndoBtn.Enabled := CanUndo;
  FRedoBtn.Enabled := CanRedo;
end;

procedure TNextLayoutEditorPanel.LoadFromConfig(AConfig: TMangoHudNextConfig);
var
  NewCfg: TMangoHudNextConfig;
begin
  if Assigned(AConfig) then
    NewCfg := AConfig.Clone
  else
  begin
    NewCfg := TMangoHudNextConfig.Create;
    NewCfg.ResetToDefault;
  end;
  FreeAndNil(FConfig);
  FConfig := NewCfg;
  if FConfig.WindowCount = 0 then
    FConfig.AddWindow;
  FUndoStack.Clear;
  FRedoStack.Clear;
  FSelectedWindowIdx := 0;
  FSelectedRowIdx := 0;
  FSelectedCellIdx := 0;
  RefreshWindowCombo;
  RefreshWindowProps;
  RefreshRowsList;
  RefreshUndoRedoButtons;
  FPreviewPaintBox.Invalidate;
end;

function TNextLayoutEditorPanel.LoadFromYaml(const AYaml: string): Boolean;
var
  Parsed: TMangoHudNextConfig;
  Errs: TStringList;
begin
  Result := ParseMangoHudNextYaml(AYaml, Parsed, Errs);
  try
    if Result and Assigned(Parsed) then
      LoadFromConfig(Parsed);
  finally
    Errs.Free;
    Parsed.Free;
  end;
end;

function TNextLayoutEditorPanel.ExportYaml: string;
begin
  Result := EmitMangoHudNextYaml(FConfig);
end;

procedure TNextLayoutEditorPanel.SetCatalog(const ACatalog: TNextMetricCatalogArray);
begin
  if Length(ACatalog) > 0 then
    FCatalog := Copy(ACatalog, 0, Length(ACatalog));
end;

procedure TNextLayoutEditorPanel.AddWindow;
var
  W: TMangoNextWindow;
  R: TMangoNextRow;
  C: TMangoNextCell;
begin
  PushUndoSnapshot;
  FConfig.UseLegacyHudTable := False;
  W := FConfig.AddWindow;
  W.HasBackground := True;
  W.Background := True;
  W.HasPosition := True;
  W.PositionX := 16 + FConfig.WindowCount * 24;
  W.PositionY := 16 + FConfig.WindowCount * 24;
  W.Table.HasCols := True;
  W.Table.Cols := 2;
  R := TMangoNextRow.Create;
  C := TMangoNextCell.Create(nckText);
  C.Text := 'FPS';
  C.Color := 'EB5B5B';
  R.AddCell(C);
  C := TMangoNextCell.Create(nckValue);
  C.Ref := MakeMetricRef1('FPS');
  C.Color := 'FFFFFFFF';
  R.AddCell(C);
  W.Table.AddRow(R);

  FSelectedWindowIdx := FConfig.WindowCount - 1;
  FSelectedRowIdx := 0;
  FSelectedCellIdx := 0;
  RefreshWindowCombo;
  RefreshWindowProps;
  RefreshRowsList;
  NotifyConfigChanged;
end;

procedure TNextLayoutEditorPanel.DuplicateSelectedWindow;
var
  W: TMangoNextWindow;
  CloneW: TMangoNextWindow;
begin
  W := CurrentWindow;
  if W = nil then
    Exit;
  PushUndoSnapshot;
  FConfig.UseLegacyHudTable := False;
  CloneW := W.Clone;
  CloneW.HasPosition := True;
  CloneW.PositionX := CloneW.PositionX + 32;
  CloneW.PositionY := CloneW.PositionY + 32;
  FConfig.Windows.Add(CloneW);
  FSelectedWindowIdx := FConfig.WindowCount - 1;
  FSelectedRowIdx := 0;
  FSelectedCellIdx := 0;
  RefreshWindowCombo;
  RefreshWindowProps;
  RefreshRowsList;
  NotifyConfigChanged;
end;

procedure TNextLayoutEditorPanel.DeleteSelectedWindow;
var
  W: TMangoNextWindow;
begin
  if FConfig.WindowCount <= 1 then
    Exit;
  W := CurrentWindow;
  if W = nil then
    Exit;
  PushUndoSnapshot;
  FConfig.UseLegacyHudTable := False;
  FConfig.Windows.Delete(FSelectedWindowIdx);
  W.Free;
  if FSelectedWindowIdx >= FConfig.WindowCount then
    FSelectedWindowIdx := FConfig.WindowCount - 1;
  FSelectedRowIdx := 0;
  FSelectedCellIdx := 0;
  RefreshWindowCombo;
  RefreshWindowProps;
  RefreshRowsList;
  NotifyConfigChanged;
end;

procedure TNextLayoutEditorPanel.AddRow;
var
  T: TMangoNextTable;
  R: TMangoNextRow;
  C: TMangoNextCell;
begin
  T := CurrentTable;
  if T = nil then
    Exit;
  PushUndoSnapshot;
  R := TMangoNextRow.Create;
  C := TMangoNextCell.Create(nckText);
  C.Text := 'Label';
  C.Color := 'FFFFFFFF';
  R.AddCell(C);
  T.AddRow(R);
  FSelectedRowIdx := T.RowCount - 1;
  FSelectedCellIdx := 0;
  RefreshRowsList;
  NotifyConfigChanged;
end;

procedure TNextLayoutEditorPanel.DeleteSelectedRow;
var
  T: TMangoNextTable;
  R: TMangoNextRow;
begin
  T := CurrentTable;
  if (T = nil) or (FSelectedRowIdx < 0) or (FSelectedRowIdx >= T.RowCount) then
    Exit;
  PushUndoSnapshot;
  R := T.Row(FSelectedRowIdx);
  T.Rows.Delete(FSelectedRowIdx);
  R.Free;
  if FSelectedRowIdx >= T.RowCount then
    FSelectedRowIdx := T.RowCount - 1;
  FSelectedCellIdx := 0;
  RefreshRowsList;
  NotifyConfigChanged;
end;

procedure TNextLayoutEditorPanel.MoveSelectedRow(ADelta: Integer);
var
  T: TMangoNextTable;
  TargetIdx: Integer;
begin
  T := CurrentTable;
  if (T = nil) or (FSelectedRowIdx < 0) or (FSelectedRowIdx >= T.RowCount) then
    Exit;
  TargetIdx := FSelectedRowIdx + ADelta;
  if (TargetIdx < 0) or (TargetIdx >= T.RowCount) then
    Exit;
  PushUndoSnapshot;
  T.Rows.Exchange(FSelectedRowIdx, TargetIdx);
  FSelectedRowIdx := TargetIdx;
  RefreshRowsList;
  NotifyConfigChanged;
end;

procedure TNextLayoutEditorPanel.AddCell(ACell: TMangoNextCell = nil);
var
  T: TMangoNextTable;
  R: TMangoNextRow;
  Dlg: TNextMetricPickerDialog;
  NewCell: TMangoNextCell;
begin
  T := CurrentTable;
  if T = nil then
    Exit;
  if (FSelectedRowIdx < 0) or (FSelectedRowIdx >= T.RowCount) then
  begin
    AddRow;
    T := CurrentTable;
  end;
  R := T.Row(FSelectedRowIdx);

  if Assigned(ACell) then
    NewCell := ACell.Clone
  else
  begin
    Dlg := TNextMetricPickerDialog.Create(Self, FCatalog, nil);
    try
      if Dlg.ShowModal <> mrOk then
        Exit;
      NewCell := Dlg.BuildResultCell;
    finally
      Dlg.Free;
    end;
  end;

  PushUndoSnapshot;
  R.AddCell(NewCell);
  FSelectedCellIdx := R.Count - 1;
  RefreshRowsList;
  NotifyConfigChanged;
end;

procedure TNextLayoutEditorPanel.EditSelectedCell;
var
  T: TMangoNextTable;
  R: TMangoNextRow;
  OldCell, NewCell: TMangoNextCell;
  Dlg: TNextMetricPickerDialog;
begin
  T := CurrentTable;
  if (T = nil) or (FSelectedRowIdx < 0) or (FSelectedRowIdx >= T.RowCount) then
    Exit;
  R := T.Row(FSelectedRowIdx);
  if (FSelectedCellIdx < 0) or (FSelectedCellIdx >= R.Count) then
    Exit;
  OldCell := R.Cell(FSelectedCellIdx);
  if OldCell.Kind = nckTable then
  begin
    SubTableBtnClick(nil);
    Exit;
  end;

  Dlg := TNextMetricPickerDialog.Create(Self, FCatalog, OldCell);
  try
    if Dlg.ShowModal <> mrOk then
      Exit;
    NewCell := Dlg.BuildResultCell;
  finally
    Dlg.Free;
  end;

  PushUndoSnapshot;
  R.Cells[FSelectedCellIdx] := NewCell;
  OldCell.Free;
  RefreshRowsList;
  NotifyConfigChanged;
end;

procedure TNextLayoutEditorPanel.DeleteSelectedCell;
var
  T: TMangoNextTable;
  R: TMangoNextRow;
  C: TMangoNextCell;
begin
  T := CurrentTable;
  if (T = nil) or (FSelectedRowIdx < 0) or (FSelectedRowIdx >= T.RowCount) then
    Exit;
  R := T.Row(FSelectedRowIdx);
  if (FSelectedCellIdx < 0) or (FSelectedCellIdx >= R.Count) then
    Exit;
  PushUndoSnapshot;
  C := R.Cell(FSelectedCellIdx);
  R.Cells.Delete(FSelectedCellIdx);
  C.Free;
  if FSelectedCellIdx >= R.Count then
    FSelectedCellIdx := R.Count - 1;
  RefreshRowsList;
  NotifyConfigChanged;
end;

procedure TNextLayoutEditorPanel.MoveSelectedCell(ADelta: Integer);
var
  T: TMangoNextTable;
  R: TMangoNextRow;
  TargetIdx: Integer;
begin
  T := CurrentTable;
  if (T = nil) or (FSelectedRowIdx < 0) or (FSelectedRowIdx >= T.RowCount) then
    Exit;
  R := T.Row(FSelectedRowIdx);
  if (FSelectedCellIdx < 0) or (FSelectedCellIdx >= R.Count) then
    Exit;
  TargetIdx := FSelectedCellIdx + ADelta;
  if (TargetIdx < 0) or (TargetIdx >= R.Count) then
    Exit;
  PushUndoSnapshot;
  R.Cells.Exchange(FSelectedCellIdx, TargetIdx);
  FSelectedCellIdx := TargetIdx;
  RefreshRowsList;
  NotifyConfigChanged;
end;

procedure TNextLayoutEditorPanel.ApplyScreenAnchor(AAnchorIdx: Integer;
  AScreenW: Integer = 1920; AScreenH: Integer = 1080);
var
  W: TMangoNextWindow;
  EstW, EstH, X, Y: Integer;
  Col, Row: Integer;
begin
  W := CurrentWindow;
  if W = nil then
    Exit;
  EstW := Max(220, W.Table.EffectiveColCount * 92);
  EstH := Max(64, W.Table.RowCount * 26);

  Col := AAnchorIdx mod 3;
  Row := AAnchorIdx div 3;
  case Col of
    0: X := 16;
    1: X := Max(16, (AScreenW - EstW) div 2);
  else
    X := Max(16, AScreenW - EstW - 16);
  end;
  case Row of
    0: Y := 16;
    1: Y := Max(16, (AScreenH - EstH) div 2);
  else
    Y := Max(16, AScreenH - EstH - 16);
  end;

  PushUndoSnapshot;
  W.HasPosition := True;
  W.PositionX := X;
  W.PositionY := Y;
  RefreshWindowProps;
  NotifyConfigChanged;
end;

function TNextLayoutEditorPanel.CanUndo: Boolean;
begin
  Result := FUndoStack.Count > 0;
end;

function TNextLayoutEditorPanel.CanRedo: Boolean;
begin
  Result := FRedoStack.Count > 0;
end;

procedure TNextLayoutEditorPanel.Undo;
var
  Snap: string;
  Parsed: TMangoHudNextConfig;
  Errs: TStringList;
begin
  if not CanUndo then
    Exit;
  Snap := FUndoStack[FUndoStack.Count - 1];
  FUndoStack.Delete(FUndoStack.Count - 1);
  FRedoStack.Add(EmitMangoHudNextYaml(FConfig));

  if ParseMangoHudNextYaml(Snap, Parsed, Errs) then
  begin
    try
      FreeAndNil(FConfig);
      FConfig := Parsed;
      Parsed := nil;
    finally
      Errs.Free;
      Parsed.Free;
    end;
    RefreshWindowCombo;
    RefreshWindowProps;
    RefreshRowsList;
    NotifyConfigChanged;
  end
  else
  begin
    Errs.Free;
    Parsed.Free;
  end;
end;

procedure TNextLayoutEditorPanel.Redo;
var
  Snap: string;
  Parsed: TMangoHudNextConfig;
  Errs: TStringList;
begin
  if not CanRedo then
    Exit;
  Snap := FRedoStack[FRedoStack.Count - 1];
  FRedoStack.Delete(FRedoStack.Count - 1);
  FUndoStack.Add(EmitMangoHudNextYaml(FConfig));

  if ParseMangoHudNextYaml(Snap, Parsed, Errs) then
  begin
    try
      FreeAndNil(FConfig);
      FConfig := Parsed;
      Parsed := nil;
    finally
      Errs.Free;
      Parsed.Free;
    end;
    RefreshWindowCombo;
    RefreshWindowProps;
    RefreshRowsList;
    NotifyConfigChanged;
  end
  else
  begin
    Errs.Free;
    Parsed.Free;
  end;
end;

procedure TNextLayoutEditorPanel.WindowComboChange(Sender: TObject);
begin
  if FUpdating then
    Exit;
  FSelectedWindowIdx := FWindowCombo.ItemIndex;
  FSelectedRowIdx := 0;
  FSelectedCellIdx := 0;
  RefreshWindowProps;
  RefreshRowsList;
end;

procedure TNextLayoutEditorPanel.AddWinBtnClick(Sender: TObject);
begin
  AddWindow;
end;

procedure TNextLayoutEditorPanel.DupWinBtnClick(Sender: TObject);
begin
  DuplicateSelectedWindow;
end;

procedure TNextLayoutEditorPanel.DelWinBtnClick(Sender: TObject);
begin
  DeleteSelectedWindow;
end;

procedure TNextLayoutEditorPanel.UndoBtnClick(Sender: TObject);
begin
  Undo;
end;

procedure TNextLayoutEditorPanel.RedoBtnClick(Sender: TObject);
begin
  Redo;
end;

procedure TNextLayoutEditorPanel.PreviewBtnClick(Sender: TObject);
begin
  if Assigned(FOnPreviewRequest) then
    FOnPreviewRequest(Self);
end;

procedure TNextLayoutEditorPanel.PropControlChanged(Sender: TObject);
var
  W: TMangoNextWindow;
  T: TMangoNextTable;
begin
  if FUpdating then
    Exit;
  W := CurrentWindow;
  T := CurrentTable;
  if (W = nil) or (T = nil) then
    Exit;

  PushUndoSnapshot;
  W.HasBackground := True;
  W.Background := FBackgroundCheck.Checked;
  W.HasPosition := True;
  W.PositionX := FPosXSpin.Value;
  W.PositionY := FPosYSpin.Value;

  T.HasTrimBackground := True;
  T.TrimBackground := FTrimBgCheck.Checked;
  T.HasDebugCellBoxes := True;
  T.DebugCellBoxes := FDebugBoxesCheck.Checked;
  T.HasCols := FColsSpin.Value > 0;
  T.Cols := FColsSpin.Value;
  T.HasPadding := True;
  T.Padding := FPaddingSpin.Value;
  T.HasColGap := True;
  T.ColGap := FColGapSpin.Value;
  T.HasRowGap := True;
  T.RowGap := FRowGapSpin.Value;
  T.Font := Trim(FFontEdit.Text);

  NotifyConfigChanged;
end;

procedure TNextLayoutEditorPanel.AnchorBtnClick(Sender: TObject);
begin
  if Sender is TControl then
    ApplyScreenAnchor(TControl(Sender).Tag);
end;

procedure TNextLayoutEditorPanel.RowsListClick(Sender: TObject);
begin
  if FRowsListBox.ItemIndex >= 0 then
  begin
    FSelectedRowIdx := FRowsListBox.ItemIndex;
    FSelectedCellIdx := 0;
    RefreshCellsList;
  end;
end;

procedure TNextLayoutEditorPanel.AddRowBtnClick(Sender: TObject);
begin
  AddRow;
end;

procedure TNextLayoutEditorPanel.DelRowBtnClick(Sender: TObject);
begin
  DeleteSelectedRow;
end;

procedure TNextLayoutEditorPanel.RowUpBtnClick(Sender: TObject);
begin
  MoveSelectedRow(-1);
end;

procedure TNextLayoutEditorPanel.RowDownBtnClick(Sender: TObject);
begin
  MoveSelectedRow(1);
end;

procedure TNextLayoutEditorPanel.CellsListClick(Sender: TObject);
var
  T: TMangoNextTable;
  R: TMangoNextRow;
begin
  if FCellsListBox.ItemIndex >= 0 then
  begin
    FSelectedCellIdx := FCellsListBox.ItemIndex;
    T := CurrentTable;
    FSubTableBtn.Enabled := False;
    if Assigned(T) and (FSelectedRowIdx >= 0) and (FSelectedRowIdx < T.RowCount) then
    begin
      R := T.Row(FSelectedRowIdx);
      if (FSelectedCellIdx >= 0) and (FSelectedCellIdx < R.Count) then
        FSubTableBtn.Enabled := R.Cell(FSelectedCellIdx).Kind = nckTable;
    end;
    FPreviewPaintBox.Invalidate;
  end;
end;

procedure TNextLayoutEditorPanel.CellsListDblClick(Sender: TObject);
begin
  EditSelectedCell;
end;

procedure TNextLayoutEditorPanel.AddCellBtnClick(Sender: TObject);
begin
  AddCell(nil);
end;

procedure TNextLayoutEditorPanel.EditCellBtnClick(Sender: TObject);
begin
  EditSelectedCell;
end;

procedure TNextLayoutEditorPanel.DelCellBtnClick(Sender: TObject);
begin
  DeleteSelectedCell;
end;

procedure TNextLayoutEditorPanel.CellLeftBtnClick(Sender: TObject);
begin
  MoveSelectedCell(-1);
end;

procedure TNextLayoutEditorPanel.CellRightBtnClick(Sender: TObject);
begin
  MoveSelectedCell(1);
end;

procedure TNextLayoutEditorPanel.SubTableBtnClick(Sender: TObject);
var
  T: TMangoNextTable;
  R: TMangoNextRow;
  C: TMangoNextCell;
  Dlg: TForm;
  Memo: TMemo;
  SubNode: TYamlNode;
  SubCfg, Parsed: TMangoHudNextConfig;
  SubWin: TMangoNextWindow;
  Errs: TStringList;
begin
  T := CurrentTable;
  if (T = nil) or (FSelectedRowIdx < 0) or (FSelectedRowIdx >= T.RowCount) then
    Exit;
  R := T.Row(FSelectedRowIdx);
  if (FSelectedCellIdx < 0) or (FSelectedCellIdx >= R.Count) then
    Exit;
  C := R.Cell(FSelectedCellIdx);
  if (C.Kind <> nckTable) or (C.SubTable = nil) then
    Exit;

  SubCfg := TMangoHudNextConfig.Create;
  try
    SubWin := SubCfg.AddWindow;
    SubWin.Table.Free;
    SubWin.Table := C.SubTable.Clone;

    Dlg := TForm.CreateNew(Self);
    try
      Dlg.Position := poMainFormCenter;
      Dlg.Width := 540;
      Dlg.Height := 380;
      Dlg.Caption := 'Nested TableCell Inspector (YAML)';
      Memo := TMemo.Create(Dlg);
      Memo.Parent := Dlg;
      Memo.Align := alClient;
      Memo.ScrollBars := ssBoth;
      Memo.Font.Name := 'DejaVu Sans Mono';
      Memo.Text := EmitMangoHudNextYaml(SubCfg);
      Memo.ReadOnly := True;
      Dlg.ShowModal;
    finally
      Dlg.Free;
    end;
    SubNode := nil;
    Parsed := nil;
    Errs := nil;
    if (SubNode = nil) and (Parsed = nil) and (Errs = nil) then ;
  finally
    SubCfg.Free;
  end;
end;

procedure TNextLayoutEditorPanel.PreviewPaintBoxPaint(Sender: TObject);
var
  C: TCanvas;
  W: TMangoNextWindow;
  T: TMangoNextTable;
  R: TMangoNextRow;
  Cell: TMangoNextCell;
  ColCount, RowIdx, CellIdx, ColCursor, Span: Integer;
  AreaRect, WinRect, CellRect: TRect;
  PadPx, ColW, RowH, X0, Y0, HitCount: Integer;
  CellBg, TextClr, WinBg, BorderClr: TColor;
  LabelTxt: string;
begin
  C := FPreviewPaintBox.Canvas;
  AreaRect := FPreviewPaintBox.ClientRect;
  SetLength(FHitRects, 0);
  HitCount := 0;

  if CurrentTheme = tmDark then
  begin
    C.Brush.Color := $00201612;
    WinBg := $002E221D;
    BorderClr := $005A483E;
  end
  else
  begin
    C.Brush.Color := $00EFEFEF;
    WinBg := $00242834;
    BorderClr := $00B8B8C0;
  end;
  C.FillRect(AreaRect);

  W := CurrentWindow;
  T := CurrentTable;
  if (W = nil) or (T = nil) then
    Exit;

  ColCount := Max(1, T.EffectiveColCount);
  PadPx := 12;
  RowH := 26;
  WinRect := Rect(10, 10, AreaRect.Right - 10,
    Min(AreaRect.Bottom - 10, 10 + PadPx * 2 + Max(1, T.RowCount) * (RowH + 4)));

  if W.HasBackground and (not W.Background) then
  begin
    C.Brush.Style := bsClear;
    C.Pen.Style := psDash;
    C.Pen.Color := CLR_TEXT_HIGHLIGHT;
    C.Rectangle(WinRect);
    C.Pen.Style := psSolid;
  end
  else
  begin
    C.Brush.Color := WinBg;
    C.Pen.Color := BorderClr;
    C.RoundRect(WinRect.Left, WinRect.Top, WinRect.Right, WinRect.Bottom, 8, 8);
  end;

  ColW := Max(36, (WinRect.Right - WinRect.Left - PadPx * 2) div ColCount);

  for RowIdx := 0 to T.RowCount - 1 do
  begin
    Y0 := WinRect.Top + PadPx + RowIdx * (RowH + 4);
    if Y0 + RowH > WinRect.Bottom - 4 then
      Break;
    R := T.Row(RowIdx);
    ColCursor := 0;
    for CellIdx := 0 to R.Count - 1 do
    begin
      Cell := R.Cell(CellIdx);
      Span := Max(1, Cell.Style.Colspan);
      if ColCursor >= ColCount then
        Break;
      if ColCursor + Span > ColCount then
        Span := ColCount - ColCursor;

      X0 := WinRect.Left + PadPx + ColCursor * ColW;
      CellRect := Rect(X0 + 2, Y0, X0 + Span * ColW - 2, Y0 + RowH);

      if Cell.Style.BackgroundColor <> '' then
        CellBg := ParseNextHexColor(Cell.Style.BackgroundColor, $001E242E)
      else
        CellBg := $00242A36;

      C.Brush.Color := CellBg;
      if (RowIdx = FSelectedRowIdx) and (CellIdx = FSelectedCellIdx) then
      begin
        C.Pen.Color := CLR_TEXT_HIGHLIGHT;
        C.Pen.Width := 2;
      end
      else
      begin
        C.Pen.Color := $00404C60;
        C.Pen.Width := 1;
      end;
      C.RoundRect(CellRect.Left, CellRect.Top, CellRect.Right, CellRect.Bottom, 4, 4);
      C.Pen.Width := 1;

      TextClr := ParseNextHexColor(Cell.Color, clWhite);
      C.Font.Color := TextClr;
      C.Font.Size := 8;
      C.Brush.Style := bsClear;
      LabelTxt := SummarizeNextCell(Cell);
      C.TextRect(CellRect, CellRect.Left + 5, CellRect.Top + 5, LabelTxt);

      if (Cell.Style.HasSeparatorBool and Cell.Style.SeparatorBool) or
         Cell.Style.HasSeparatorText then
      begin
        C.Pen.Color := ParseNextHexColor(Cell.Style.SeparatorColor, $005A6B84);
        C.Line(CellRect.Left + 2, CellRect.Bottom - 1, CellRect.Right - 2, CellRect.Bottom - 1);
      end;

      SetLength(FHitRects, HitCount + 1);
      FHitRects[HitCount].RowIdx := RowIdx;
      FHitRects[HitCount].CellIdx := CellIdx;
      FHitRects[HitCount].Rect := CellRect;
      Inc(HitCount);

      Inc(ColCursor, Span);
    end;
  end;
end;

procedure TNextLayoutEditorPanel.PreviewPaintBoxMouseDown(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  i: Integer;
begin
  if Button <> mbLeft then
    Exit;
  for i := 0 to High(FHitRects) do
  begin
    if PtInRect(FHitRects[i].Rect, Point(X, Y)) then
    begin
      FSelectedRowIdx := FHitRects[i].RowIdx;
      FSelectedCellIdx := FHitRects[i].CellIdx;
      if (FSelectedRowIdx >= 0) and (FSelectedRowIdx < FRowsListBox.Items.Count) then
        FRowsListBox.ItemIndex := FSelectedRowIdx;
      RefreshCellsList;
      Exit;
    end;
  end;
end;

procedure TNextLayoutEditorPanel.UpdateTheme;
var
  IsDark: Boolean;
  i: Integer;
  CardBg, ListBg, TxtClr: TColor;
begin
  IsDark := CurrentTheme = tmDark;
  if IsDark then
  begin
    Color := DARK_TAB_BG;
    CardBg := DARK_CARD_BG;
    ListBg := DARK_INPUT_BG;
    TxtClr := clWhite;
  end
  else
  begin
    Color := LightBackgroundColor;
    CardBg := LighterBackgroundColor;
    ListBg := clWhite;
    TxtClr := clBlack;
  end;

  FTopBar.Color := CardBg;
  FPropsCard.Color := CardBg;
  FWorkPanel.Color := Color;
  FRowsPanel.Color := CardBg;
  FCellsPanel.Color := CardBg;
  FPreviewCard.Color := CardBg;
  FRowsListBox.Color := ListBg;
  FRowsListBox.Font.Color := TxtClr;
  FCellsListBox.Color := ListBg;
  FCellsListBox.Font.Color := TxtClr;

  if (Parent = nil) and not HandleAllocated then
  begin
    FPreviewPaintBox.Invalidate;
    Exit;
  end;

  ApplyTheme(Self, CurrentTheme);

  FTopBar.Color := CardBg;
  FPropsCard.Color := CardBg;
  FWorkPanel.Color := Color;
  FRowsPanel.Color := CardBg;
  FCellsPanel.Color := CardBg;
  FPreviewCard.Color := CardBg;

  StyleNextCheckBox(FBackgroundCheck);
  StyleNextCheckBox(FTrimBgCheck);
  StyleNextCheckBox(FDebugBoxesCheck);
  StyleNextInput(FWindowCombo);
  StyleNextInput(FPosXSpin);
  StyleNextInput(FPosYSpin);
  StyleNextInput(FColsSpin);
  StyleNextInput(FPaddingSpin);
  StyleNextInput(FColGapSpin);
  StyleNextInput(FRowGapSpin);
  StyleNextInput(FFontEdit);

  if IsDark then
  begin
    StyleNextBitBtn(FAddWinBtn, clWhite, DARK_INPUT_BG);
    StyleNextBitBtn(FDupWinBtn, clWhite, DARK_INPUT_BG);
    StyleNextBitBtn(FDelWinBtn, clWhite, DARK_INPUT_BG);
    StyleNextBitBtn(FUndoBtn, clWhite, DARK_INPUT_BG);
    StyleNextBitBtn(FRedoBtn, clWhite, DARK_INPUT_BG);
    StyleNextBitBtn(FPreviewBtn, clWhite, $005A3E20);
    StyleNextBitBtn(FAddRowBtn, clWhite, DARK_INPUT_BG);
    StyleNextBitBtn(FDelRowBtn, clWhite, DARK_INPUT_BG);
    StyleNextBitBtn(FRowUpBtn, clWhite, DARK_INPUT_BG);
    StyleNextBitBtn(FRowDownBtn, clWhite, DARK_INPUT_BG);
    StyleNextBitBtn(FAddCellBtn, clWhite, DARK_INPUT_BG);
    StyleNextBitBtn(FEditCellBtn, clWhite, DARK_INPUT_BG);
    StyleNextBitBtn(FDelCellBtn, clWhite, DARK_INPUT_BG);
    StyleNextBitBtn(FCellLeftBtn, clWhite, DARK_INPUT_BG);
    StyleNextBitBtn(FCellRightBtn, clWhite, DARK_INPUT_BG);
    StyleNextBitBtn(FSubTableBtn, clWhite, DARK_INPUT_BG);
    for i := 0 to 8 do
      StyleNextBitBtn(FAnchorButtons[i], clWhite, DARK_INPUT_BG);
  end
  else
  begin
    StyleNextBitBtn(FAddWinBtn, clBlack, LightButtonColor);
    StyleNextBitBtn(FDupWinBtn, clBlack, LightButtonColor);
    StyleNextBitBtn(FDelWinBtn, clBlack, LightButtonColor);
    StyleNextBitBtn(FUndoBtn, clBlack, LightButtonColor);
    StyleNextBitBtn(FRedoBtn, clBlack, LightButtonColor);
    StyleNextBitBtn(FPreviewBtn, clBlack, $00E8D4B8);
    StyleNextBitBtn(FAddRowBtn, clBlack, LightButtonColor);
    StyleNextBitBtn(FDelRowBtn, clBlack, LightButtonColor);
    StyleNextBitBtn(FRowUpBtn, clBlack, LightButtonColor);
    StyleNextBitBtn(FRowDownBtn, clBlack, LightButtonColor);
    StyleNextBitBtn(FAddCellBtn, clBlack, LightButtonColor);
    StyleNextBitBtn(FEditCellBtn, clBlack, LightButtonColor);
    StyleNextBitBtn(FDelCellBtn, clBlack, LightButtonColor);
    StyleNextBitBtn(FCellLeftBtn, clBlack, LightButtonColor);
    StyleNextBitBtn(FCellRightBtn, clBlack, LightButtonColor);
    StyleNextBitBtn(FSubTableBtn, clBlack, LightButtonColor);
    for i := 0 to 8 do
      StyleNextBitBtn(FAnchorButtons[i], clBlack, LightButtonColor);
  end;

  StyleNextListBox(FRowsListBox, IsDark);
  StyleNextListBox(FCellsListBox, IsDark);
  FPreviewPaintBox.Invalidate;
end;

procedure TNextLayoutEditorPanel.Reflow(AContentW, AContentH: Integer);
var
  WorkW, WorkH, RowW, CellW, PrevW: Integer;
begin
  WorkW := Max(620, AContentW - 16);
  WorkH := Max(220, FWorkPanel.ClientHeight);
  RowW := Max(200, Min(240, WorkW div 4));
  CellW := Max(280, Min(320, WorkW div 3));
  PrevW := Max(200, WorkW - RowW - CellW - 16);

  FRowsPanel.SetBounds(4, 4, RowW, Max(180, WorkH - 8));
  FCellsPanel.SetBounds(RowW + 10, 4, CellW, Max(180, WorkH - 8));
  FPreviewCard.SetBounds(RowW + CellW + 16, 4, PrevW, Max(180, WorkH - 8));
end;

end.
