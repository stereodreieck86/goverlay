unit mangohud_next_metrics_dialog;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, StdCtrls,
  Buttons, Grids, Spin, ComCtrls, StrUtils, Math, LCLType,
  themeunit, mangohud_next_yaml, mangohud_next_metrics;

type
  { TNextMetricPickerDialog }
  TNextMetricPickerDialog = class(TForm)
  private
    FCatalog: TNextMetricCatalogArray;
    FFiltered: TNextMetricCatalogArray;
    FIconCatalog: TNextIconArray;
    FFilteredIcons: TNextIconArray;
    FUpdating: Boolean;

    // Top filter controls
    FSearchEdit: TEdit;
    FCatCombo: TComboBox;
    FAvailCombo: TComboBox;
    FMetricGrid: TStringGrid;
    FDescLabel: TLabel;
    FPrintfHintLabel: TLabel;

    // Cell Kind & Kind-specific editors
    FCellKindCombo: TComboBox;
    FScopeEdit: TEdit;
    FIndexEdit: TEdit;
    FKeyEdit: TEdit;
    FTextEdit: TEdit;
    FUnitEdit: TEdit;
    FUnitFalseCheck: TCheckBox;
    FPrecisionSpin: TSpinEdit;
    FFormatEdit: TEdit;
    FFormatRefsEdit: TEdit;
    FProgressMinEdit: TEdit;
    FProgressMaxEdit: TEdit;
    FProgressBgEdit: TEdit;
    FExecCmdEdit: TEdit;
    FExecWarningPanel: TPanel;
    FExecWarningLbl: TLabel;

    // Icon browser
    FIconSearchEdit: TEdit;
    FIconCatCombo: TComboBox;
    FIconListBox: TListBox;
    FIconNameEdit: TEdit;

    // CellStyle controls
    FColorEdit: TEdit;
    FBgColorEdit: TEdit;
    FPaddingSpin: TFloatSpinEdit;
    FSepModeCombo: TComboBox;
    FSepTextEdit: TEdit;
    FSepColorEdit: TEdit;
    FSepThickSpin: TFloatSpinEdit;
    FFontSizeSpin: TFloatSpinEdit;
    FFontScaleSpin: TFloatSpinEdit;
    FColspanSpin: TSpinEdit;
    FTruncateSpin: TSpinEdit;
    FWrapSpin: TSpinEdit;
    FValueReserveCheck: TCheckBox;
    FValueReserveSpin: TSpinEdit;
    FAlignCombo: TComboBox;

    // Right / Kind page control
    FDetailPages: TPageControl;
    FTabMetric: TTabSheet;
    FTabIcon: TTabSheet;
    FTabStyle: TTabSheet;

    FApplyBtn: TBitBtn;
    FCancelBtn: TBitBtn;

    procedure BuildUi;
    procedure ApplyDialogTheme;
    procedure RefreshMetricGrid;
    procedure RefreshIconList;
    procedure UpdateKindVisibility;
    procedure LoadFromInitialCell(ACell: TMangoNextCell);

    procedure FilterChanged(Sender: TObject);
    procedure MetricGridSelection(Sender: TObject; aCol, aRow: Integer);
    procedure MetricGridDblClick(Sender: TObject);
    procedure CellKindComboChange(Sender: TObject);
    procedure IconFilterChanged(Sender: TObject);
    procedure IconListClick(Sender: TObject);
    procedure IconListDblClick(Sender: TObject);
    procedure ApplyBtnClick(Sender: TObject);
    procedure CancelBtnClick(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
  public
    constructor Create(AOwner: TComponent; const ACatalog: TNextMetricCatalogArray;
      AInitialCell: TMangoNextCell = nil); reintroduce;
    function BuildResultCell: TMangoNextCell;
    property SearchEdit: TEdit read FSearchEdit;
    property CatCombo: TComboBox read FCatCombo;
    property AvailCombo: TComboBox read FAvailCombo;
    property MetricGrid: TStringGrid read FMetricGrid;
    property CellKindCombo: TComboBox read FCellKindCombo;
    property IconListBox: TListBox read FIconListBox;
    property ExecWarningPanel: TPanel read FExecWarningPanel;
    property WrapSpin: TSpinEdit read FWrapSpin;
  end;

function FilterMetricCatalog(const ACatalog: TNextMetricCatalogArray;
  const ASearch: string; ACatFilter: Integer;
  AAvailFilter: Integer): TNextMetricCatalogArray;

function FilterIconCatalog(const AIcons: TNextIconArray;
  const ASearch, ACat: string): TNextIconArray;

function ParseMetricRefFromText(const AToken: string): TMangoNextMetricRef;
function FormatMetricRefList(const ARefs: array of TMangoNextMetricRef): string;

procedure StyleNextBitBtn(ABtn: TBitBtn; ATextColor: TColor; ABgColor: TColor);
procedure StyleNextInput(ACtrl: TControl);
procedure StyleNextCheckBox(AChk: TCheckBox);
procedure StyleNextListBox(AListBox: TListBox; AIsDark: Boolean);
procedure StyleNextMemo(AMemo: TMemo; AIsDark: Boolean; ADarkBgRgb: string = 'rgb(38,46,72)');
procedure StyleNextScrollBar(AWinCtrl: TWinControl; AIsDark: Boolean);

implementation

uses
  {$IFDEF LCLqt6} qt6, {$ELSE} qt5, {$ENDIF} qtwidgets;

function NextScrollBarQss(AIsDark: Boolean): string;
begin
  if AIsDark then
    Result := string(GetModernScrollBarStylesheet)
  else
    Result :=
      'QScrollBar:vertical { border: none; background: transparent; width: 6px; margin: 0px; } ' +
      'QScrollBar::handle:vertical { background: rgba(0, 0, 0, 0.25); min-height: 20px; border-radius: 3px; } ' +
      'QScrollBar::handle:vertical:hover { background: rgba(0, 0, 0, 0.45); } ' +
      'QScrollBar::handle:vertical:pressed { background: rgba(0, 0, 0, 0.65); } ' +
      'QScrollBar::sub-line:vertical, QScrollBar::add-line:vertical { border: none; background: none; height: 0px; } ' +
      'QScrollBar::add-page:vertical, QScrollBar::sub-page:vertical { background: none; } ' +
      'QScrollBar:horizontal { border: none; background: transparent; height: 6px; margin: 0px; } ' +
      'QScrollBar::handle:horizontal { background: rgba(0, 0, 0, 0.25); min-width: 20px; border-radius: 3px; } ' +
      'QScrollBar::handle:horizontal:hover { background: rgba(0, 0, 0, 0.45); } ' +
      'QScrollBar::sub-line:horizontal, QScrollBar::add-line:horizontal { border: none; background: none; width: 0px; } ' +
      'QScrollBar::add-page:horizontal, QScrollBar::sub-page:horizontal { background: none; } ' +
      'QScrollBar::corner { background: transparent; border: none; }';
end;

function NextColorRgbStr(AColor: TColor): string;
var
  C: Longint;
begin
  C := ColorToRGB(AColor);
  Result := Format('rgb(%d,%d,%d)', [Red(C), Green(C), Blue(C)]);
end;

procedure StyleNextScrollBar(AWinCtrl: TWinControl; AIsDark: Boolean);
var
  SS: WideString;
begin
  if (AWinCtrl = nil) or not AWinCtrl.HandleAllocated then
    Exit;
  SS := WideString(NextScrollBarQss(AIsDark));
  QWidget_setStyleSheet(TQtWidget(AWinCtrl.Handle).Widget, @SS);
end;

procedure StyleNextBitBtn(ABtn: TBitBtn; ATextColor: TColor; ABgColor: TColor);
var
  Wdgt: QWidgetH;
  Pal: QPaletteH;
  QC, QCDis: TQColor;
  CR: Longint;
  SS: WideString;
  BgStr, TxtStr: string;
begin
  if ABtn = nil then
    Exit;
  StyleBitBtnTheme(ABtn, ATextColor, ABgColor);
  if (CurrentTheme = tmLight) and ABtn.HandleAllocated then
  begin
    Wdgt := TQtWidget(ABtn.Handle).Widget;
    if Wdgt <> nil then
    begin
      BgStr := NextColorRgbStr(ABgColor);
      TxtStr := NextColorRgbStr(ATextColor);
      SS := WideString(
        'QPushButton, QToolButton { background-color: ' + BgStr + '; color: ' + TxtStr +
        '; border: 1px solid rgb(205,205,205); border-radius: 6px; padding: 2px 8px; font-weight: 500; } ' +
        'QPushButton:hover, QToolButton:hover { background-color: rgb(225,225,225); } ' +
        'QPushButton:pressed, QToolButton:pressed { background-color: rgb(210,210,210); } ' +
        'QPushButton:disabled, QToolButton:disabled { background-color: rgb(245,245,245); color: rgb(150,150,150); border: 1px solid rgb(225,225,225); }'
      );
      QWidget_setStyleSheet(Wdgt, @SS);

      // Re-sync QPalette after QWidget_setStyleSheet (Qt6 resets QPalette on stylesheet change)
      CR := ColorToRGB(ATextColor);
      QColor_fromRgb(@QC, Red(CR), Green(CR), Blue(CR));
      QColor_fromRgb(@QCDis, 150, 150, 150);
      Pal := QWidget_palette(Wdgt);
      if Pal <> nil then
      begin
        QPalette_setColor(Pal, QPaletteActive, QPaletteButtonText, @QC);
        QPalette_setColor(Pal, QPaletteActive, QPaletteWindowText, @QC);
        QPalette_setColor(Pal, QPaletteActive, QPaletteText, @QC);
        QPalette_setColor(Pal, QPaletteInactive, QPaletteButtonText, @QC);
        QPalette_setColor(Pal, QPaletteInactive, QPaletteWindowText, @QC);
        QPalette_setColor(Pal, QPaletteInactive, QPaletteText, @QC);
        QPalette_setColor(Pal, QPaletteDisabled, QPaletteButtonText, @QCDis);
        QPalette_setColor(Pal, QPaletteDisabled, QPaletteWindowText, @QCDis);
        QPalette_setColor(Pal, QPaletteDisabled, QPaletteText, @QCDis);
        QWidget_setPalette(Wdgt, Pal);
      end;
    end;
  end;
end;

procedure StyleNextInput(ACtrl: TControl);
var
  SS: WideString;
  IsDark: Boolean;
begin
  if ACtrl = nil then
    Exit;
  StyleInputControl(ACtrl);
  if not (ACtrl is TWinControl) or not TWinControl(ACtrl).HandleAllocated then
    Exit;
  IsDark := CurrentTheme = tmDark;
  if IsDark then
    SS := WideString(
      GetComboBoxStyleSheet(True) + ' ' + GetSpinBoxStyleSheet(True) + ' ' +
      'QLineEdit { background-color: rgb(38,46,72); color: rgb(255,255,255); border: 1px solid rgb(55,70,108); border-radius: 4px; padding: 2px 6px; } ' +
      'QLineEdit:disabled { background-color: rgb(28,34,54); color: rgb(100,110,130); }'
    )
  else
    SS := WideString(
      GetComboBoxStyleSheet(False) + ' ' +
      'QComboBox QAbstractItemView { background-color: rgb(255,255,255); color: rgb(0,0,0); selection-background-color: rgb(0,120,215); selection-color: rgb(255,255,255); border: 1px solid rgb(200,200,200); } ' +
      'QSpinBox, QDoubleSpinBox, QAbstractSpinBox { background-color: rgb(255,255,255); color: rgb(0,0,0); border: 1px solid rgb(200,200,200); border-radius: 4px; padding: 2px 6px; } ' +
      'QSpinBox:disabled, QDoubleSpinBox:disabled, QAbstractSpinBox:disabled { background-color: rgb(245,245,245); color: rgb(145,145,145); } ' +
      'QLineEdit { background-color: rgb(255,255,255); color: rgb(0,0,0); border: 1px solid rgb(200,200,200); border-radius: 4px; padding: 2px 6px; } ' +
      'QLineEdit:disabled { background-color: rgb(245,245,245); color: rgb(145,145,145); }'
    );
  QWidget_setStyleSheet(TQtWidget(TWinControl(ACtrl).Handle).Widget, @SS);
end;

procedure StyleNextCheckBox(AChk: TCheckBox);
var
  SS: WideString;
begin
  if AChk = nil then
    Exit;
  StyleToggleControl(AChk);
  if AChk.HandleAllocated then
  begin
    if CurrentTheme = tmDark then
      SS := 'QCheckBox { color: rgb(255,255,255); background-color: transparent; }'
    else
      SS := 'QCheckBox { color: rgb(0,0,0); background-color: transparent; }';
    QWidget_setStyleSheet(TQtWidget(AChk.Handle).Widget, @SS);
  end;
end;

procedure StyleNextListBox(AListBox: TListBox; AIsDark: Boolean);
var
  SS: WideString;
begin
  if AListBox = nil then
    Exit;
  if AIsDark then
  begin
    AListBox.Color := DARK_INPUT_BG;
    AListBox.Font.Color := clWhite;
  end
  else
  begin
    AListBox.Color := clWhite;
    AListBox.Font.Color := clBlack;
  end;
  if AListBox.HandleAllocated then
  begin
    if AIsDark then
      SS := WideString(
        'QListWidget { background-color: rgb(38,46,72); color: rgb(255,255,255); border: 1px solid rgb(55,70,108); border-radius: 4px; } ' +
        'QListWidget::item { color: rgb(255,255,255); padding: 2px 4px; } ' +
        'QListWidget::item:selected { background-color: rgb(50,90,175); color: rgb(255,255,255); } ' +
        NextScrollBarQss(True)
      )
    else
      SS := WideString(
        'QListWidget { background-color: rgb(255,255,255); color: rgb(0,0,0); border: 1px solid rgb(208,208,208); border-radius: 4px; } ' +
        'QListWidget::item { color: rgb(0,0,0); padding: 2px 4px; } ' +
        'QListWidget::item:selected { background-color: rgb(0,120,215); color: rgb(255,255,255); } ' +
        NextScrollBarQss(False)
      );
    QWidget_setStyleSheet(TQtWidget(AListBox.Handle).Widget, @SS);
  end;
end;

procedure StyleNextMemo(AMemo: TMemo; AIsDark: Boolean; ADarkBgRgb: string = 'rgb(38,46,72)');
var
  SS: WideString;
begin
  if AMemo = nil then
    Exit;
  if AIsDark then
    AMemo.Font.Color := clWhite
  else
  begin
    AMemo.Color := clWhite;
    AMemo.Font.Color := clBlack;
  end;
  if AMemo.HandleAllocated then
  begin
    if AIsDark then
      SS := WideString(
        'QPlainTextEdit, QTextEdit { background-color: ' + ADarkBgRgb + '; color: rgb(255,255,255); border: 1px solid rgb(55,70,108); border-radius: 4px; } ' +
        NextScrollBarQss(True)
      )
    else
      SS := WideString(
        'QPlainTextEdit, QTextEdit { background-color: rgb(255,255,255); color: rgb(0,0,0); border: 1px solid rgb(208,208,208); border-radius: 4px; } ' +
        NextScrollBarQss(False)
      );
    QWidget_setStyleSheet(TQtWidget(AMemo.Handle).Widget, @SS);
  end;
end;

function ParseMetricRefFromText(const AToken: string): TMangoNextMetricRef;
var
  Cleaned: string;
  Parts: TStringArray;
begin
  Cleaned := Trim(AToken);
  if (Length(Cleaned) >= 2) and (Cleaned[1] = '[') and (Cleaned[Length(Cleaned)] = ']') then
    Cleaned := Copy(Cleaned, 2, Length(Cleaned) - 2);
  Cleaned := StringReplace(Cleaned, ',', '.', [rfReplaceAll]);
  Parts := SplitString(Cleaned, '.');
  if Length(Parts) >= 3 then
    Result := MakeMetricRef3(Trim(Parts[0]), Trim(Parts[1]), Trim(Parts[2]))
  else if Length(Parts) = 2 then
    Result := MakeMetricRef2(Trim(Parts[0]), Trim(Parts[1]))
  else
    Result := MakeMetricRef1(Trim(Cleaned));
end;

function FormatMetricRefList(const ARefs: array of TMangoNextMetricRef): string;
var
  i: Integer;
  Item: string;
begin
  Result := '';
  for i := Low(ARefs) to High(ARefs) do
  begin
    case ARefs[i].TokenCount of
      2: Item := ARefs[i].Scope + '.' + ARefs[i].MetricKey;
      3: Item := ARefs[i].Scope + '.' + ARefs[i].IndexStr + '.' + ARefs[i].MetricKey;
    else
      Item := ARefs[i].MetricKey;
    end;
    if Result <> '' then
      Result := Result + ', ';
    Result := Result + Item;
  end;
end;

function FilterMetricCatalog(const ACatalog: TNextMetricCatalogArray;
  const ASearch: string; ACatFilter: Integer;
  AAvailFilter: Integer): TNextMetricCatalogArray;
var
  i, Count: Integer;
  Q: string;
  MatchesCat, MatchesAvail, MatchesSearch: Boolean;
begin
  SetLength(Result, 0);
  Count := 0;
  Q := LowerCase(Trim(ASearch));

  for i := Low(ACatalog) to High(ACatalog) do
  begin
    MatchesCat := (ACatFilter <= 0) or (Ord(ACatalog[i].Category) = ACatFilter - 1);
    if not MatchesCat then
      Continue;

    case AAvailFilter of
      1: MatchesAvail := ACatalog[i].Availability = nasAvailableNow;
      2: MatchesAvail := ACatalog[i].Availability = nasImplemented;
      3: MatchesAvail := ACatalog[i].Availability = nasAppRuntimeOnly;
      4: MatchesAvail := ACatalog[i].Availability = nasUnsupportedHardware;
      5: MatchesAvail := ACatalog[i].Availability = nasTemporarilyMissing;
      6: MatchesAvail := ACatalog[i].Availability = nasNotYetImplemented;
      7: MatchesAvail := ACatalog[i].Availability = nasUnverified;
    else
      MatchesAvail := True;
    end;
    if not MatchesAvail then
      Continue;

    if Q = '' then
      MatchesSearch := True
    else
      MatchesSearch := (Pos(Q, LowerCase(ACatalog[i].Id)) > 0) or
                       (Pos(Q, LowerCase(ACatalog[i].DisplayName)) > 0) or
                       (Pos(Q, LowerCase(ACatalog[i].Description)) > 0) or
                       (Pos(Q, LowerCase(ACatalog[i].Ref.MetricKey)) > 0) or
                       (Pos(Q, LowerCase(ACatalog[i].LiveValueText)) > 0);
    if not MatchesSearch then
      Continue;

    SetLength(Result, Count + 1);
    Result[Count] := ACatalog[i];
    Inc(Count);
  end;
end;

function FilterIconCatalog(const AIcons: TNextIconArray;
  const ASearch, ACat: string): TNextIconArray;
var
  i, Count: Integer;
  Q, C: string;
begin
  SetLength(Result, 0);
  Count := 0;
  Q := LowerCase(Trim(ASearch));
  C := Trim(ACat);

  for i := Low(AIcons) to High(AIcons) do
  begin
    if (C <> '') and (not SameText(C, 'All')) and (not SameText(AIcons[i].Category, C)) then
      Continue;
    if (Q <> '') and (Pos(Q, LowerCase(AIcons[i].Name)) = 0) and
       (Pos(Q, LowerCase(AIcons[i].Category)) = 0) then
      Continue;
    SetLength(Result, Count + 1);
    Result[Count] := AIcons[i];
    Inc(Count);
  end;
end;

{ TNextMetricPickerDialog }

constructor TNextMetricPickerDialog.Create(AOwner: TComponent;
  const ACatalog: TNextMetricCatalogArray; AInitialCell: TMangoNextCell = nil);
begin
  inherited CreateNew(AOwner);
  if Length(ACatalog) > 0 then
    FCatalog := Copy(ACatalog, 0, Length(ACatalog))
  else
    FCatalog := GetStaticMangoHudNextMetricCatalog;
  FIconCatalog := GetMangoHudNextIconCatalog;

  Position := poMainFormCenter;
  Width := 920;
  Height := 640;
  Constraints.MinWidth := 780;
  Constraints.MinHeight := 540;
  BorderStyle := bsSizeable;
  Caption := 'MangoHud-next — Metric, Icon & Cell Editor';
  KeyPreview := True;
  OnKeyDown := @FormKeyDown;

  BuildUi;
  ApplyDialogTheme;

  FUpdating := True;
  try
    RefreshMetricGrid;
    RefreshIconList;
    if Assigned(AInitialCell) then
      LoadFromInitialCell(AInitialCell)
    else
    begin
      FCellKindCombo.ItemIndex := 1; // value
      FColorEdit.Text := 'FFFFFFFF';
      FFontScaleSpin.Value := 1.0;
      FColspanSpin.Value := 1;
      FTruncateSpin.Value := 0;
      FWrapSpin.Value := 0;
      FSepThickSpin.Value := 1.0;
      if FMetricGrid.RowCount > 1 then
      begin
        FMetricGrid.Row := 1;
        MetricGridSelection(FMetricGrid, 0, 1);
      end;
    end;
    UpdateKindVisibility;
  finally
    FUpdating := False;
  end;
end;

procedure TNextMetricPickerDialog.BuildUi;
var
  LeftPanel, RightPanel, FilterPanel, BottomPanel: TPanel;
  Lbl: TLabel;
  Y: Integer;

  function MkLbl(AParent: TWinControl; const ACaption: string;
    AX, AY: Integer; ARole: TUiLabelRole = lrControlLabel): TLabel;
  begin
    Result := TLabel.Create(Self);
    Result.Parent := AParent;
    Result.Caption := ACaption;
    Result.Left := AX;
    Result.Top := AY;
    Result.AutoSize := True;
    StyleLabel(Result, ARole);
  end;

begin
  // Bottom bar
  BottomPanel := TPanel.Create(Self);
  BottomPanel.Parent := Self;
  BottomPanel.Align := alBottom;
  BottomPanel.Height := 50;
  BottomPanel.BevelOuter := bvNone;
  BottomPanel.Caption := '';

  FApplyBtn := TBitBtn.Create(Self);
  FApplyBtn.Parent := BottomPanel;
  FApplyBtn.Caption := 'Apply Cell';
  FApplyBtn.Width := 120;
  FApplyBtn.Height := 32;
  FApplyBtn.Top := 9;
  FApplyBtn.Anchors := [akTop, akRight];
  FApplyBtn.Left := BottomPanel.Width - 134;
  FApplyBtn.OnClick := @ApplyBtnClick;

  FCancelBtn := TBitBtn.Create(Self);
  FCancelBtn.Parent := BottomPanel;
  FCancelBtn.Caption := 'Cancel';
  FCancelBtn.Width := 100;
  FCancelBtn.Height := 32;
  FCancelBtn.Top := 9;
  FCancelBtn.Anchors := [akTop, akRight];
  FCancelBtn.Left := BottomPanel.Width - 244;
  FCancelBtn.OnClick := @CancelBtnClick;

  // Left: Metric Catalog & Live Values
  LeftPanel := TPanel.Create(Self);
  LeftPanel.Parent := Self;
  LeftPanel.Align := alClient;
  LeftPanel.BevelOuter := bvNone;
  LeftPanel.Caption := '';

  FilterPanel := TPanel.Create(Self);
  FilterPanel.Parent := LeftPanel;
  FilterPanel.Align := alTop;
  FilterPanel.Height := 94;
  FilterPanel.BevelOuter := bvNone;
  FilterPanel.Caption := '';

  MkLbl(FilterPanel, 'Metric Catalog (Static + Live D-Bus)', 12, 8, lrCardTitle);

  FSearchEdit := TEdit.Create(Self);
  FSearchEdit.Parent := FilterPanel;
  FSearchEdit.Left := 12;
  FSearchEdit.Top := 34;
  FSearchEdit.Width := 230;
  FSearchEdit.Height := 26;
  FSearchEdit.TextHint := 'Search metric, key, live value...';
  FSearchEdit.OnChange := @FilterChanged;

  FCatCombo := TComboBox.Create(Self);
  FCatCombo.Parent := FilterPanel;
  FCatCombo.Style := csDropDownList;
  FCatCombo.Left := 12;
  FCatCombo.Top := 64;
  FCatCombo.Width := 168;
  FCatCombo.Items.Add('All Categories');
  FCatCombo.Items.Add('GPU System');
  FCatCombo.Items.Add('GPU Per-Process');
  FCatCombo.Items.Add('CPU Aggregate');
  FCatCombo.Items.Add('CPU Per-Core');
  FCatCombo.Items.Add('RAM / Swap');
  FCatCombo.Items.Add('App / Frame / HUD');
  FCatCombo.Items.Add('System / Wine / Exec');
  FCatCombo.Items.Add('Hardware Sensors (Catalog)');
  FCatCombo.Items.Add('Future / Upstream PR');
  FCatCombo.ItemIndex := 0;
  FCatCombo.OnChange := @FilterChanged;

  FAvailCombo := TComboBox.Create(Self);
  FAvailCombo.Parent := FilterPanel;
  FAvailCombo.Style := csDropDownList;
  FAvailCombo.Left := 188;
  FAvailCombo.Top := 64;
  FAvailCombo.Width := 180;
  FAvailCombo.Items.Add('All Availability States');
  FAvailCombo.Items.Add('Available Now');
  FAvailCombo.Items.Add('Implemented (static)');
  FAvailCombo.Items.Add('App Runtime Only');
  FAvailCombo.Items.Add('Unsupported Hardware');
  FAvailCombo.Items.Add('Temporarily Missing');
  FAvailCombo.Items.Add('Not Yet Implemented');
  FAvailCombo.Items.Add('Unverified (opt-in)');
  FAvailCombo.ItemIndex := 0;
  FAvailCombo.OnChange := @FilterChanged;

  FMetricGrid := TStringGrid.Create(Self);
  FMetricGrid.Parent := LeftPanel;
  FMetricGrid.Align := alClient;
  FMetricGrid.BorderSpacing.Left := 12;
  FMetricGrid.BorderSpacing.Right := 6;
  FMetricGrid.BorderSpacing.Bottom := 6;
  FMetricGrid.ColCount := 5;
  FMetricGrid.FixedCols := 0;
  FMetricGrid.FixedRows := 1;
  FMetricGrid.RowCount := 2;
  FMetricGrid.DefaultRowHeight := 24;
  FMetricGrid.Options := FMetricGrid.Options + [goRowSelect, goThumbTracking] - [goRangeSelect];
  FMetricGrid.Cells[0, 0] := 'Metric';
  FMetricGrid.Cells[1, 0] := 'YAML Ref';
  FMetricGrid.Cells[2, 0] := 'Status';
  FMetricGrid.Cells[3, 0] := 'Live Value';
  FMetricGrid.Cells[4, 0] := 'Unit';
  FMetricGrid.ColWidths[0] := 130;
  FMetricGrid.ColWidths[1] := 130;
  FMetricGrid.ColWidths[2] := 115;
  FMetricGrid.ColWidths[3] := 95;
  FMetricGrid.ColWidths[4] := 48;
  FMetricGrid.OnSelection := @MetricGridSelection;
  FMetricGrid.OnDblClick := @MetricGridDblClick;

  FDescLabel := TLabel.Create(Self);
  FDescLabel.Parent := LeftPanel;
  FDescLabel.Align := alBottom;
  FDescLabel.Height := 36;
  FDescLabel.WordWrap := True;
  FDescLabel.BorderSpacing.Left := 12;
  FDescLabel.BorderSpacing.Right := 8;
  FDescLabel.Caption := 'Select a metric from the catalog to populate Value / Progress / Graph / Format fields.';
  StyleLabel(FDescLabel, lrMutedHint);

  // Right: Cell Builder & Style
  RightPanel := TPanel.Create(Self);
  RightPanel.Parent := Self;
  RightPanel.Align := alRight;
  RightPanel.Width := 380;
  RightPanel.BevelOuter := bvNone;
  RightPanel.Caption := '';

  MkLbl(RightPanel, 'Cell Kind:', 10, 12);
  FCellKindCombo := TComboBox.Create(Self);
  FCellKindCombo.Parent := RightPanel;
  FCellKindCombo.Style := csDropDownList;
  FCellKindCombo.Left := 90;
  FCellKindCombo.Top := 8;
  FCellKindCombo.Width := 274;
  FCellKindCombo.Items.Add('text (TextCell)');
  FCellKindCombo.Items.Add('value (ValueCell)');
  FCellKindCombo.Items.Add('format (FormatCell)');
  FCellKindCombo.Items.Add('progress (ProgressCell)');
  FCellKindCombo.Items.Add('graph (GraphCell)');
  FCellKindCombo.Items.Add('icon (IconCell)');
  FCellKindCombo.Items.Add('exec (ExecCell)');
  FCellKindCombo.Items.Add('null (Empty Spacer)');
  FCellKindCombo.ItemIndex := 1;
  FCellKindCombo.OnChange := @CellKindComboChange;

  FDetailPages := TPageControl.Create(Self);
  FDetailPages.Parent := RightPanel;
  FDetailPages.Left := 8;
  FDetailPages.Top := 42;
  FDetailPages.Width := 364;
  FDetailPages.Height := 536;
  FDetailPages.Anchors := [akLeft, akTop, akRight, akBottom];

  FTabMetric := TTabSheet.Create(FDetailPages);
  FTabMetric.PageControl := FDetailPages;
  FTabMetric.Caption := 'Content';

  FTabIcon := TTabSheet.Create(FDetailPages);
  FTabIcon.PageControl := FDetailPages;
  FTabIcon.Caption := 'Icon (~580)';

  FTabStyle := TTabSheet.Create(FDetailPages);
  FTabStyle.PageControl := FDetailPages;
  FTabStyle.Caption := 'CellStyle';

  // --- Tab 1: Content ---
  Y := 10;
  MkLbl(FTabMetric, 'Metric Reference (Scope / Index / Key):', 10, Y, lrSectionTitle);
  Inc(Y, 20);
  FScopeEdit := TEdit.Create(Self);
  FScopeEdit.Parent := FTabMetric;
  FScopeEdit.SetBounds(10, Y, 86, 26);
  FScopeEdit.TextHint := 'GPU / CPU';
  FIndexEdit := TEdit.Create(Self);
  FIndexEdit.Parent := FTabMetric;
  FIndexEdit.SetBounds(102, Y, 60, 26);
  FIndexEdit.TextHint := '0';
  FKeyEdit := TEdit.Create(Self);
  FKeyEdit.Parent := FTabMetric;
  FKeyEdit.SetBounds(168, Y, 178, 26);
  FKeyEdit.TextHint := 'LOAD / FPS';
  Inc(Y, 34);

  MkLbl(FTabMetric, 'Text (TextCell):', 10, Y);
  FTextEdit := TEdit.Create(Self);
  FTextEdit.Parent := FTabMetric;
  FTextEdit.SetBounds(120, Y - 3, 226, 26);
  Inc(Y, 32);

  MkLbl(FTabMetric, 'Unit:', 10, Y);
  FUnitEdit := TEdit.Create(Self);
  FUnitEdit.Parent := FTabMetric;
  FUnitEdit.SetBounds(60, Y - 3, 95, 26);
  FUnitFalseCheck := TCheckBox.Create(Self);
  FUnitFalseCheck.Parent := FTabMetric;
  FUnitFalseCheck.SetBounds(164, Y, 90, 22);
  FUnitFalseCheck.Caption := 'unit: false';
  MkLbl(FTabMetric, 'Prec:', 260, Y);
  FPrecisionSpin := TSpinEdit.Create(Self);
  FPrecisionSpin.Parent := FTabMetric;
  FPrecisionSpin.SetBounds(296, Y - 3, 50, 26);
  FPrecisionSpin.MinValue := -1;
  FPrecisionSpin.MaxValue := 6;
  FPrecisionSpin.Value := -1;
  Inc(Y, 34);

  MkLbl(FTabMetric, 'Format template (FormatCell):', 10, Y, lrSectionTitle);
  Inc(Y, 18);
  FFormatEdit := TEdit.Create(Self);
  FFormatEdit.Parent := FTabMetric;
  FFormatEdit.SetBounds(10, Y, 336, 26);
  FFormatEdit.TextHint := 'e.g. %d%% %dMHz';
  Inc(Y, 28);
  FPrintfHintLabel := MkLbl(FTabMetric, 'Printf hint: %.1f (float) | %d (int) | %s (string)', 10, Y, lrMutedHint);
  Inc(Y, 20);
  MkLbl(FTabMetric, 'Format values (comma-separated):', 10, Y);
  Inc(Y, 18);
  FFormatRefsEdit := TEdit.Create(Self);
  FFormatRefsEdit.Parent := FTabMetric;
  FFormatRefsEdit.SetBounds(10, Y, 336, 26);
  FFormatRefsEdit.TextHint := 'e.g. CPU.0.LOAD, CPU.0.FREQ';
  Inc(Y, 34);

  MkLbl(FTabMetric, 'Progress bar (min / max / bg):', 10, Y, lrSectionTitle);
  Inc(Y, 20);
  FProgressMinEdit := TEdit.Create(Self);
  FProgressMinEdit.Parent := FTabMetric;
  FProgressMinEdit.SetBounds(10, Y, 95, 26);
  FProgressMinEdit.Text := '0';
  FProgressMaxEdit := TEdit.Create(Self);
  FProgressMaxEdit.Parent := FTabMetric;
  FProgressMaxEdit.SetBounds(112, Y, 110, 26);
  FProgressMaxEdit.Text := '100';
  FProgressBgEdit := TEdit.Create(Self);
  FProgressBgEdit.Parent := FTabMetric;
  FProgressBgEdit.SetBounds(228, Y, 118, 26);
  FProgressBgEdit.Text := '303030FF';
  Inc(Y, 34);

  MkLbl(FTabMetric, 'Exec command (ExecCell):', 10, Y, lrSectionTitle);
  Inc(Y, 18);
  FExecCmdEdit := TEdit.Create(Self);
  FExecCmdEdit.Parent := FTabMetric;
  FExecCmdEdit.SetBounds(10, Y, 336, 26);
  FExecCmdEdit.TextHint := 'e.g. uname -r';
  Inc(Y, 30);

  FExecWarningPanel := TPanel.Create(Self);
  FExecWarningPanel.Parent := FTabMetric;
  FExecWarningPanel.Tag := 9999;
  FExecWarningPanel.BevelOuter := bvNone;
  FExecWarningPanel.Color := $001A2433;
  FExecWarningPanel.SetBounds(10, Y, 336, 48);
  FExecWarningLbl := TLabel.Create(Self);
  FExecWarningLbl.Parent := FExecWarningPanel;
  FExecWarningLbl.Tag := 9999;
  FExecWarningLbl.WordWrap := True;
  FExecWarningLbl.SetBounds(8, 6, 320, 36);
  FExecWarningLbl.Font.Size := 8;
  FExecWarningLbl.Font.Color := $0066CCFF;
  FExecWarningLbl.Caption := 'Security notice: exec: runs shell commands inside mangohud-server. Only enter trusted commands; GOverlay never executes exec: itself.';

  // --- Tab 2: Icon Browser ---
  FIconSearchEdit := TEdit.Create(Self);
  FIconSearchEdit.Parent := FTabIcon;
  FIconSearchEdit.SetBounds(10, 10, 195, 26);
  FIconSearchEdit.TextHint := 'Search ~580 icons...';
  FIconSearchEdit.OnChange := @IconFilterChanged;

  FIconCatCombo := TComboBox.Create(Self);
  FIconCatCombo.Parent := FTabIcon;
  FIconCatCombo.Style := csDropDownList;
  FIconCatCombo.SetBounds(212, 10, 134, 26);
  FIconCatCombo.Items.Add('All');
  FIconCatCombo.Items.Add('Distro / OS');
  FIconCatCombo.Items.Add('DE / WM');
  FIconCatCombo.Items.Add('App / Tool');
  FIconCatCombo.Items.Add('Hardware / UI');
  FIconCatCombo.ItemIndex := 0;
  FIconCatCombo.OnChange := @IconFilterChanged;

  FIconListBox := TListBox.Create(Self);
  FIconListBox.Parent := FTabIcon;
  FIconListBox.SetBounds(10, 44, 336, 370);
  FIconListBox.Anchors := [akLeft, akTop, akRight, akBottom];
  FIconListBox.OnClick := @IconListClick;
  FIconListBox.OnDblClick := @IconListDblClick;

  MkLbl(FTabIcon, 'Selected icon key:', 10, 424);
  FIconNameEdit := TEdit.Create(Self);
  FIconNameEdit.Parent := FTabIcon;
  FIconNameEdit.SetBounds(125, 420, 221, 26);
  FIconNameEdit.Anchors := [akLeft, akRight, akBottom];

  // --- Tab 3: CellStyle ---
  Y := 10;
  MkLbl(FTabStyle, 'Text Color (hex):', 10, Y);
  FColorEdit := TEdit.Create(Self);
  FColorEdit.Parent := FTabStyle;
  FColorEdit.SetBounds(150, Y - 3, 196, 26);
  FColorEdit.Text := 'FFFFFFFF';
  Inc(Y, 32);

  MkLbl(FTabStyle, 'Background Color:', 10, Y);
  FBgColorEdit := TEdit.Create(Self);
  FBgColorEdit.Parent := FTabStyle;
  FBgColorEdit.SetBounds(150, Y - 3, 196, 26);
  FBgColorEdit.TextHint := 'empty or e.g. 141820B8';
  Inc(Y, 32);

  MkLbl(FTabStyle, 'Padding (-1 = unset):', 10, Y);
  FPaddingSpin := TFloatSpinEdit.Create(Self);
  FPaddingSpin.Parent := FTabStyle;
  FPaddingSpin.SetBounds(150, Y - 3, 85, 26);
  FPaddingSpin.MinValue := -1;
  FPaddingSpin.MaxValue := 64;
  FPaddingSpin.DecimalPlaces := 1;
  FPaddingSpin.Value := -1;

  MkLbl(FTabStyle, 'Colspan:', 244, Y);
  FColspanSpin := TSpinEdit.Create(Self);
  FColspanSpin.Parent := FTabStyle;
  FColspanSpin.SetBounds(296, Y - 3, 50, 26);
  FColspanSpin.MinValue := 1;
  FColspanSpin.MaxValue := 16;
  FColspanSpin.Value := 1;
  Inc(Y, 32);

  MkLbl(FTabStyle, 'Separator:', 10, Y);
  FSepModeCombo := TComboBox.Create(Self);
  FSepModeCombo.Parent := FTabStyle;
  FSepModeCombo.Style := csDropDownList;
  FSepModeCombo.SetBounds(150, Y - 3, 196, 26);
  FSepModeCombo.Items.Add('Unset');
  FSepModeCombo.Items.Add('true (line)');
  FSepModeCombo.Items.Add('false');
  FSepModeCombo.Items.Add('Custom text');
  FSepModeCombo.ItemIndex := 0;
  Inc(Y, 32);

  MkLbl(FTabStyle, 'Separator Text:', 10, Y);
  FSepTextEdit := TEdit.Create(Self);
  FSepTextEdit.Parent := FTabStyle;
  FSepTextEdit.SetBounds(150, Y - 3, 196, 26);
  Inc(Y, 32);

  MkLbl(FTabStyle, 'Sep Color / Thick:', 10, Y);
  FSepColorEdit := TEdit.Create(Self);
  FSepColorEdit.Parent := FTabStyle;
  FSepColorEdit.SetBounds(150, Y - 3, 110, 26);
  FSepColorEdit.TextHint := 'RRGGBB';
  FSepThickSpin := TFloatSpinEdit.Create(Self);
  FSepThickSpin.Parent := FTabStyle;
  FSepThickSpin.SetBounds(266, Y - 3, 80, 26);
  FSepThickSpin.MinValue := 0.5;
  FSepThickSpin.MaxValue := 16;
  FSepThickSpin.DecimalPlaces := 1;
  FSepThickSpin.Value := 1.0;
  Inc(Y, 32);

  MkLbl(FTabStyle, 'Font Size / Scale:', 10, Y);
  FFontSizeSpin := TFloatSpinEdit.Create(Self);
  FFontSizeSpin.Parent := FTabStyle;
  FFontSizeSpin.SetBounds(150, Y - 3, 92, 26);
  FFontSizeSpin.MinValue := 0;
  FFontSizeSpin.MaxValue := 96;
  FFontSizeSpin.DecimalPlaces := 1;
  FFontSizeSpin.Value := 0;
  FFontScaleSpin := TFloatSpinEdit.Create(Self);
  FFontScaleSpin.Parent := FTabStyle;
  FFontScaleSpin.SetBounds(248, Y - 3, 98, 26);
  FFontScaleSpin.MinValue := 0.1;
  FFontScaleSpin.MaxValue := 4.0;
  FFontScaleSpin.Increment := 0.1;
  FFontScaleSpin.DecimalPlaces := 2;
  FFontScaleSpin.Value := 1.0;
  Inc(Y, 32);

  MkLbl(FTabStyle, 'Truncate (0=off):', 10, Y);
  FTruncateSpin := TSpinEdit.Create(Self);
  FTruncateSpin.Parent := FTabStyle;
  FTruncateSpin.SetBounds(150, Y - 3, 75, 26);
  FTruncateSpin.MinValue := 0;
  FTruncateSpin.MaxValue := 128;
  FTruncateSpin.Value := 0;

  MkLbl(FTabStyle, 'Align:', 232, Y);
  FAlignCombo := TComboBox.Create(Self);
  FAlignCombo.Parent := FTabStyle;
  FAlignCombo.Style := csDropDownList;
  FAlignCombo.SetBounds(272, Y - 3, 74, 26);
  FAlignCombo.Items.Add('');
  FAlignCombo.Items.Add('left');
  FAlignCombo.Items.Add('center');
  FAlignCombo.Items.Add('right');
  FAlignCombo.ItemIndex := 0;
  Inc(Y, 32);

  FValueReserveCheck := TCheckBox.Create(Self);
  FValueReserveCheck.Parent := FTabStyle;
  FValueReserveCheck.SetBounds(10, Y, 136, 22);
  FValueReserveCheck.Caption := 'value_reserve:';
  FValueReserveSpin := TSpinEdit.Create(Self);
  FValueReserveSpin.Parent := FTabStyle;
  FValueReserveSpin.SetBounds(150, Y - 3, 85, 26);
  FValueReserveSpin.MinValue := 0;
  FValueReserveSpin.MaxValue := 32;
  FValueReserveSpin.Value := 0;
  Inc(Y, 32);

  MkLbl(FTabStyle, 'Wrap (0=off):', 10, Y);
  FWrapSpin := TSpinEdit.Create(Self);
  FWrapSpin.Parent := FTabStyle;
  FWrapSpin.SetBounds(150, Y - 3, 85, 26);
  FWrapSpin.MinValue := 0;
  FWrapSpin.MaxValue := 256;
  FWrapSpin.Value := 0;

  // Placeholder label reference suppression
  Lbl := FDescLabel;
  if Lbl = nil then ;
end;

procedure TNextMetricPickerDialog.ApplyDialogTheme;
var
  IsDark: Boolean;
begin
  IsDark := CurrentTheme = tmDark;
  ApplyTheme(Self, CurrentTheme);
  if IsDark then
  begin
    Color := DARK_TAB_BG;
    FMetricGrid.Color := DARK_CARD_BG;
    FMetricGrid.FixedColor := DARK_INPUT_BG;
    FMetricGrid.Font.Color := clWhite;
    FMetricGrid.GridLineColor := DARK_CARD_BORDER;
    FExecWarningPanel.Color := $001A2433;
    FExecWarningLbl.Font.Color := $0066CCFF;
    StyleNextBitBtn(FApplyBtn, clWhite, DARK_INPUT_BG);
    StyleNextBitBtn(FCancelBtn, clWhite, DARK_INPUT_BG);
  end
  else
  begin
    Color := clWhite;
    FMetricGrid.Color := clWhite;
    FMetricGrid.FixedColor := $00EAEAEA;
    FMetricGrid.Font.Color := clBlack;
    FMetricGrid.GridLineColor := $00D0D0D0;
    FExecWarningPanel.Color := $00DDF4FF;
    FExecWarningLbl.Font.Color := $00104080;
    StyleNextBitBtn(FApplyBtn, clBlack, LightButtonColor);
    StyleNextBitBtn(FCancelBtn, clBlack, LightButtonColor);
  end;
  StyleNextInput(FSearchEdit);
  StyleNextInput(FCatCombo);
  StyleNextInput(FAvailCombo);
  StyleNextInput(FCellKindCombo);
  StyleNextInput(FScopeEdit);
  StyleNextInput(FIndexEdit);
  StyleNextInput(FKeyEdit);
  StyleNextInput(FTextEdit);
  StyleNextInput(FUnitEdit);
  StyleNextInput(FPrecisionSpin);
  StyleNextInput(FFormatEdit);
  StyleNextInput(FFormatRefsEdit);
  StyleNextInput(FProgressMinEdit);
  StyleNextInput(FProgressMaxEdit);
  StyleNextInput(FProgressBgEdit);
  StyleNextInput(FIconSearchEdit);
  StyleNextInput(FIconCatCombo);
  StyleNextInput(FIconNameEdit);
  StyleNextInput(FExecCmdEdit);
  StyleNextInput(FColorEdit);
  StyleNextInput(FBgColorEdit);
  StyleNextInput(FPaddingSpin);
  StyleNextInput(FSepModeCombo);
  StyleNextInput(FSepTextEdit);
  StyleNextInput(FSepColorEdit);
  StyleNextInput(FSepThickSpin);
  StyleNextInput(FFontSizeSpin);
  StyleNextInput(FFontScaleSpin);
  StyleNextInput(FColspanSpin);
  StyleNextInput(FTruncateSpin);
  StyleNextInput(FWrapSpin);
  StyleNextInput(FValueReserveSpin);
  StyleNextInput(FAlignCombo);
  StyleNextCheckBox(FUnitFalseCheck);
  StyleNextCheckBox(FValueReserveCheck);
  StyleNextListBox(FIconListBox, IsDark);
  ApplyTabBarStyleSheet(FDetailPages, IsDark);
  StyleNextScrollBar(FMetricGrid, IsDark);
end;

procedure TNextMetricPickerDialog.RefreshMetricGrid;
var
  i: Integer;
begin
  FFiltered := FilterMetricCatalog(FCatalog, FSearchEdit.Text,
    FCatCombo.ItemIndex, FAvailCombo.ItemIndex);

  FMetricGrid.BeginUpdate;
  try
    if Length(FFiltered) = 0 then
    begin
      FMetricGrid.RowCount := 2;
      FMetricGrid.Cells[0, 1] := '(no matching metrics)';
      FMetricGrid.Cells[1, 1] := '';
      FMetricGrid.Cells[2, 1] := '';
      FMetricGrid.Cells[3, 1] := '';
      FMetricGrid.Cells[4, 1] := '';
    end
    else
    begin
      FMetricGrid.RowCount := Length(FFiltered) + 1;
      for i := 0 to High(FFiltered) do
      begin
        FMetricGrid.Cells[0, i + 1] := FFiltered[i].DisplayName;
        FMetricGrid.Cells[1, i + 1] := MetricRefToDisplayStr(FFiltered[i].Ref);
        FMetricGrid.Cells[2, i + 1] := MetricAvailabilityToStr(FFiltered[i].Availability);
        if FFiltered[i].LiveValueText <> '' then
          FMetricGrid.Cells[3, i + 1] := FFiltered[i].LiveValueText
        else
          FMetricGrid.Cells[3, i + 1] := '—';
        FMetricGrid.Cells[4, i + 1] := FFiltered[i].DefaultUnit;
      end;
    end;
  finally
    FMetricGrid.EndUpdate;
  end;
end;

procedure TNextMetricPickerDialog.RefreshIconList;
var
  i: Integer;
  CatStr: string;
begin
  if FIconCatCombo.ItemIndex > 0 then
    CatStr := FIconCatCombo.Text
  else
    CatStr := 'All';

  FFilteredIcons := FilterIconCatalog(FIconCatalog, FIconSearchEdit.Text, CatStr);
  FIconListBox.Items.BeginUpdate;
  try
    FIconListBox.Items.Clear;
    for i := 0 to High(FFilteredIcons) do
      FIconListBox.Items.Add(FFilteredIcons[i].Name + '  [' + FFilteredIcons[i].Category + ']');
  finally
    FIconListBox.Items.EndUpdate;
  end;
end;

procedure TNextMetricPickerDialog.UpdateKindVisibility;
var
  Idx: Integer;
begin
  Idx := FCellKindCombo.ItemIndex;
  FScopeEdit.Enabled := Idx in [1, 3, 4];
  FIndexEdit.Enabled := Idx in [1, 3, 4];
  FKeyEdit.Enabled := Idx in [1, 3, 4];
  FTextEdit.Enabled := Idx = 0;
  FUnitEdit.Enabled := (Idx = 1) and (not FUnitFalseCheck.Checked);
  FUnitFalseCheck.Enabled := Idx = 1;
  FPrecisionSpin.Enabled := Idx = 1;
  FFormatEdit.Enabled := Idx = 2;
  FFormatRefsEdit.Enabled := Idx = 2;
  FProgressMinEdit.Enabled := Idx = 3;
  FProgressMaxEdit.Enabled := Idx = 3;
  FProgressBgEdit.Enabled := Idx = 3;
  FExecCmdEdit.Enabled := Idx = 6;
  FExecWarningPanel.Visible := Idx = 6;

  if Idx = 5 then
    FDetailPages.ActivePage := FTabIcon
  else if FDetailPages.ActivePage = FTabIcon then
    FDetailPages.ActivePage := FTabMetric;
end;

procedure TNextMetricPickerDialog.LoadFromInitialCell(ACell: TMangoNextCell);
begin
  if ACell = nil then
    Exit;
  case ACell.Kind of
    nckText:     FCellKindCombo.ItemIndex := 0;
    nckValue:    FCellKindCombo.ItemIndex := 1;
    nckFormat:   FCellKindCombo.ItemIndex := 2;
    nckProgress: FCellKindCombo.ItemIndex := 3;
    nckGraph:    FCellKindCombo.ItemIndex := 4;
    nckIcon:     FCellKindCombo.ItemIndex := 5;
    nckExec:     FCellKindCombo.ItemIndex := 6;
  else
    FCellKindCombo.ItemIndex := 7;
  end;

  if ACell.Ref.TokenCount >= 2 then
    FScopeEdit.Text := ACell.Ref.Scope
  else
    FScopeEdit.Text := '';
  if ACell.Ref.TokenCount = 3 then
    FIndexEdit.Text := ACell.Ref.IndexStr
  else
    FIndexEdit.Text := '';
  FKeyEdit.Text := ACell.Ref.MetricKey;

  FTextEdit.Text := ACell.Text;
  FUnitFalseCheck.Checked := ACell.UnitBoolFalse;
  if ACell.HasUnit then
    FUnitEdit.Text := ACell.UnitText
  else
    FUnitEdit.Text := '';
  if ACell.HasPrecision then
    FPrecisionSpin.Value := ACell.Precision
  else
    FPrecisionSpin.Value := -1;

  FFormatEdit.Text := ACell.FormatTemplate;
  FFormatRefsEdit.Text := FormatMetricRefList(ACell.FormatValues);

  if ACell.HasProgressMin then
  begin
    if ACell.ProgressMinIsRef then
      FProgressMinEdit.Text := MetricRefToDisplayStr(ACell.ProgressMinRef)
    else
      FProgressMinEdit.Text := FloatToStr(ACell.ProgressMinVal);
  end;
  if ACell.HasProgressMax then
  begin
    if ACell.ProgressMaxIsRef then
      FProgressMaxEdit.Text := MetricRefToDisplayStr(ACell.ProgressMaxRef)
    else
      FProgressMaxEdit.Text := FloatToStr(ACell.ProgressMaxVal);
  end;
  if ACell.ProgressBgColor <> '' then
    FProgressBgEdit.Text := ACell.ProgressBgColor;

  FExecCmdEdit.Text := ACell.ExecCommand;
  FIconNameEdit.Text := ACell.IconName;

  if ACell.Color <> '' then
    FColorEdit.Text := ACell.Color
  else
    FColorEdit.Text := 'FFFFFFFF';
  FBgColorEdit.Text := ACell.Style.BackgroundColor;
  FPaddingSpin.Value := ACell.Style.Padding;
  if ACell.Style.HasSeparatorBool then
  begin
    if ACell.Style.SeparatorBool then FSepModeCombo.ItemIndex := 1
    else FSepModeCombo.ItemIndex := 2;
  end
  else if ACell.Style.HasSeparatorText then
  begin
    FSepModeCombo.ItemIndex := 3;
    FSepTextEdit.Text := ACell.Style.SeparatorText;
  end
  else
    FSepModeCombo.ItemIndex := 0;
  FSepColorEdit.Text := ACell.Style.SeparatorColor;
  FSepThickSpin.Value := Max(0.5, ACell.Style.SeparatorThickness);
  FFontSizeSpin.Value := ACell.Style.FontSize;
  FFontScaleSpin.Value := Max(0.1, ACell.Style.FontScale);
  FColspanSpin.Value := Max(1, ACell.Style.Colspan);
  FTruncateSpin.Value := Max(0, ACell.Style.Truncate);
  FWrapSpin.Value := Max(0, ACell.Style.Wrap);
  FValueReserveCheck.Checked := ACell.Style.HasValueReserve;
  FValueReserveSpin.Value := Max(0, ACell.Style.ValueReserve);
  if SameText(ACell.Style.Align, 'left') then FAlignCombo.ItemIndex := 1
  else if SameText(ACell.Style.Align, 'center') then FAlignCombo.ItemIndex := 2
  else if SameText(ACell.Style.Align, 'right') then FAlignCombo.ItemIndex := 3
  else FAlignCombo.ItemIndex := 0;
end;

procedure TNextMetricPickerDialog.FilterChanged(Sender: TObject);
begin
  RefreshMetricGrid;
end;

procedure TNextMetricPickerDialog.MetricGridSelection(Sender: TObject; aCol, aRow: Integer);
var
  Idx: Integer;
  E: TNextMetricCatalogEntry;
begin
  Idx := aRow - 1;
  if (Idx < 0) or (Idx >= Length(FFiltered)) then
    Exit;
  E := FFiltered[Idx];
  FDescLabel.Caption := E.Description;
  if E.Notes <> '' then
    FDescLabel.Caption := FDescLabel.Caption + ' [' + E.Notes + ']';
  FPrintfHintLabel.Caption := 'Printf hint (' + E.Id + '): ' + MetricValueTypeToPrintfHint(E.ValueType);

  if FUpdating then
    Exit;

  case E.SuggestedCellKind of
    nckGraph:    FCellKindCombo.ItemIndex := 4;
    nckProgress: FCellKindCombo.ItemIndex := 3;
    nckExec:     FCellKindCombo.ItemIndex := 6;
    nckIcon:     FCellKindCombo.ItemIndex := 5;
  else
    FCellKindCombo.ItemIndex := 1;
  end;

  if E.Ref.TokenCount >= 2 then
    FScopeEdit.Text := E.Ref.Scope
  else
    FScopeEdit.Text := '';
  if E.Ref.TokenCount = 3 then
    FIndexEdit.Text := E.Ref.IndexStr
  else
    FIndexEdit.Text := '';
  FKeyEdit.Text := E.Ref.MetricKey;

  if E.DefaultUnit <> '' then
  begin
    FUnitFalseCheck.Checked := False;
    FUnitEdit.Text := E.DefaultUnit;
  end
  else
    FUnitEdit.Text := '';

  if E.SuggestedColor <> '' then
    FColorEdit.Text := E.SuggestedColor;
  UpdateKindVisibility;
end;

procedure TNextMetricPickerDialog.MetricGridDblClick(Sender: TObject);
begin
  if (FMetricGrid.Row >= 1) and (FMetricGrid.Row - 1 < Length(FFiltered)) then
    ModalResult := mrOk;
end;

procedure TNextMetricPickerDialog.CellKindComboChange(Sender: TObject);
begin
  UpdateKindVisibility;
end;

procedure TNextMetricPickerDialog.IconFilterChanged(Sender: TObject);
begin
  RefreshIconList;
end;

procedure TNextMetricPickerDialog.IconListClick(Sender: TObject);
var
  Idx: Integer;
begin
  Idx := FIconListBox.ItemIndex;
  if (Idx >= 0) and (Idx < Length(FFilteredIcons)) then
  begin
    FIconNameEdit.Text := FFilteredIcons[Idx].Name;
    FCellKindCombo.ItemIndex := 5;
  end;
end;

procedure TNextMetricPickerDialog.IconListDblClick(Sender: TObject);
begin
  IconListClick(Sender);
  if Trim(FIconNameEdit.Text) <> '' then
    ModalResult := mrOk;
end;

procedure TNextMetricPickerDialog.ApplyBtnClick(Sender: TObject);
begin
  ModalResult := mrOk;
end;

procedure TNextMetricPickerDialog.CancelBtnClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

procedure TNextMetricPickerDialog.FormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if Key = VK_ESCAPE then
    ModalResult := mrCancel;
end;

function TNextMetricPickerDialog.BuildResultCell: TMangoNextCell;
var
  ScopeTxt, IdxTxt, KeyTxt: string;
  Parts: TStringArray;
  i: Integer;
  FS: TFormatSettings;
  NumVal: Double;
begin
  FS := DefaultFormatSettings;
  FS.DecimalSeparator := '.';

  case FCellKindCombo.ItemIndex of
    0: Result := TMangoNextCell.Create(nckText);
    1: Result := TMangoNextCell.Create(nckValue);
    2: Result := TMangoNextCell.Create(nckFormat);
    3: Result := TMangoNextCell.Create(nckProgress);
    4: Result := TMangoNextCell.Create(nckGraph);
    5: Result := TMangoNextCell.Create(nckIcon);
    6: Result := TMangoNextCell.Create(nckExec);
  else
    Result := TMangoNextCell.Create(nckNull);
  end;

  ScopeTxt := Trim(FScopeEdit.Text);
  IdxTxt := Trim(FIndexEdit.Text);
  KeyTxt := Trim(FKeyEdit.Text);
  if (ScopeTxt <> '') and (IdxTxt <> '') then
    Result.Ref := MakeMetricRef3(ScopeTxt, IdxTxt, KeyTxt)
  else if ScopeTxt <> '' then
    Result.Ref := MakeMetricRef2(ScopeTxt, KeyTxt)
  else
    Result.Ref := MakeMetricRef1(KeyTxt);

  Result.Text := FTextEdit.Text;

  if FUnitFalseCheck.Checked then
  begin
    Result.HasUnit := True;
    Result.UnitBoolFalse := True;
    Result.UnitText := '';
  end
  else if Trim(FUnitEdit.Text) <> '' then
  begin
    Result.HasUnit := True;
    Result.UnitBoolFalse := False;
    Result.UnitText := Trim(FUnitEdit.Text);
  end;

  if FPrecisionSpin.Value >= 0 then
  begin
    Result.HasPrecision := True;
    Result.Precision := FPrecisionSpin.Value;
  end;

  if Result.Kind = nckFormat then
  begin
    Result.FormatTemplate := FFormatEdit.Text;
    Parts := SplitString(FFormatRefsEdit.Text, ',');
    SetLength(Result.FormatValues, 0);
    for i := Low(Parts) to High(Parts) do
    begin
      if Trim(Parts[i]) <> '' then
      begin
        SetLength(Result.FormatValues, Length(Result.FormatValues) + 1);
        Result.FormatValues[High(Result.FormatValues)] := ParseMetricRefFromText(Parts[i]);
      end;
    end;
  end;

  if Result.Kind = nckProgress then
  begin
    if Trim(FProgressMinEdit.Text) <> '' then
    begin
      Result.HasProgressMin := True;
      if TryStrToFloat(Trim(FProgressMinEdit.Text), NumVal, FS) then
      begin
        Result.ProgressMinIsRef := False;
        Result.ProgressMinVal := NumVal;
      end
      else
      begin
        Result.ProgressMinIsRef := True;
        Result.ProgressMinRef := ParseMetricRefFromText(FProgressMinEdit.Text);
      end;
    end;
    if Trim(FProgressMaxEdit.Text) <> '' then
    begin
      Result.HasProgressMax := True;
      if TryStrToFloat(Trim(FProgressMaxEdit.Text), NumVal, FS) then
      begin
        Result.ProgressMaxIsRef := False;
        Result.ProgressMaxVal := NumVal;
      end
      else
      begin
        Result.ProgressMaxIsRef := True;
        Result.ProgressMaxRef := ParseMetricRefFromText(FProgressMaxEdit.Text);
      end;
    end;
    Result.ProgressBgColor := Trim(FProgressBgEdit.Text);
  end;

  if Result.Kind = nckExec then
    Result.ExecCommand := FExecCmdEdit.Text;

  if Result.Kind = nckIcon then
    Result.IconName := Trim(FIconNameEdit.Text);

  Result.Color := Trim(FColorEdit.Text);
  if Result.Color = '' then
    Result.Color := 'FFFFFFFF';
  Result.Style.BackgroundColor := Trim(FBgColorEdit.Text);
  Result.Style.Padding := FPaddingSpin.Value;

  case FSepModeCombo.ItemIndex of
    1:
    begin
      Result.Style.HasSeparatorBool := True;
      Result.Style.SeparatorBool := True;
    end;
    2:
    begin
      Result.Style.HasSeparatorBool := True;
      Result.Style.SeparatorBool := False;
    end;
    3:
    begin
      Result.Style.HasSeparatorText := True;
      Result.Style.SeparatorText := FSepTextEdit.Text;
    end;
  end;

  Result.Style.SeparatorColor := Trim(FSepColorEdit.Text);
  Result.Style.SeparatorThickness := FSepThickSpin.Value;
  Result.Style.FontSize := FFontSizeSpin.Value;
  Result.Style.FontScale := FFontScaleSpin.Value;
  Result.Style.Colspan := FColspanSpin.Value;
  Result.Style.Truncate := FTruncateSpin.Value;
  Result.Style.Wrap := FWrapSpin.Value;
  Result.Style.HasValueReserve := FValueReserveCheck.Checked;
  Result.Style.ValueReserve := FValueReserveSpin.Value;
  if FAlignCombo.ItemIndex > 0 then
    Result.Style.Align := FAlignCombo.Text;
end;

end.
