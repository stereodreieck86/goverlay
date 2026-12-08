unit mangohud_next_ui;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, StdCtrls,
  Buttons, ComCtrls, Grids, Spin, StrUtils, Math, Clipbrd,
  themeunit, constants, apputils, configmanager, overlay_utils,
  mangohud_next_detect, mangohud_next_yaml, mangohud_next_dbus,
  mangohud_next_metrics, mangohud_next_activation, mangohud_next_presets,
  mangohud_next_metrics_dialog, mangohud_next_layout_editor;

type
  TNextBackendChangedEvent = procedure(ABackend: TMangoHudBackend) of object;

  { TMangoHudNextUiHelper }
  TMangoHudNextUiHelper = class
  private
    FForm: TForm;
    FBackend: TMangoHudBackend;
    FCurrentYaml: string;
    FConfig: TMangoHudNextConfig;
    FInstallInfo: TMangoNextInstallInfo;
    FSysSnap: TNextSystemSnapshot;
    FClientsSnap: TNextClientsSnapshot;
    FStatsState: TNextStatsState;
    FSensors: TNextHardwareSensorArray;
    FHasSysSnap: Boolean;
    FHasClientsSnap: Boolean;
    FHasStatsState: Boolean;
    FHasSensors: Boolean;
    FCatalog: TNextMetricCatalogArray;
    FFilteredCatalog: TNextMetricCatalogArray;
    FPresets: TMangoNextPresetArray;
    FSyncing: Boolean;

    FOnBackendChanged: TNextBackendChangedEvent;
    FOnPreviewRequest: TNotifyEvent;

    FMangoNextTabSheet: TTabSheet;
    FHeaderPanel: TPanel;
    FHeaderTitleLbl: TLabel;
    FHeaderStatusLbl: TLabel;
    FHeaderClassicBtn: TBitBtn;
    FHeaderNextBtn: TBitBtn;
    FHeaderSaveBtn: TBitBtn;
    FHeaderPreviewBtn: TBitBtn;

    // Companion pill placed in Classic Presets tab wrapper
    FPresetsPillPanel: TPanel;
    FPresetsClassicBtn: TBitBtn;
    FPresetsNextBtn: TBitBtn;

    FSubPageControl: TPageControl;
    FTabOverview: TTabSheet;
    FTabPresets: TTabSheet;
    FTabEditor: TTabSheet;
    FTabMetrics: TTabSheet;
    FTabRawYaml: TTabSheet;

    // Overview & Control
    FOverviewScroll: TScrollBox;
    FInstallCard: TPanel;
    FInstallSummaryLbl: TLabel;
    FLayerDetailLbl: TLabel;
    FGlobalCard: TPanel;
    FEnvDStatusLbl: TLabel;
    FSystemdStatusLbl: TLabel;
    FSyncSystemdCheck: TCheckBox;
    FActivateNextBtn: TBitBtn;
    FActivateClassicBtn: TBitBtn;
    FDisableGlobalBtn: TBitBtn;
    FFixConflictBtn: TBitBtn;
    FDBusCard: TPanel;
    FDBusStatusLbl: TLabel;
    FRefreshDBusBtn: TBitBtn;
    FToggleHudBtn: TBitBtn;
    FHideHudBtn: TBitBtn;
    FShowHudBtn: TBitBtn;
    FHudPositionCombo: TComboBox;
    FApplyHudPosBtn: TBitBtn;
    FCycleHudPosBtn: TBitBtn;
    FReloadCfgDBusBtn: TBitBtn;
    FFpsLimitSpin: TSpinEdit;
    FApplyFpsLimitBtn: TBitBtn;
    FFontSizeSpin: TSpinEdit;
    FApplyFontSizeBtn: TBitBtn;
    FRememberFocusCheck: TCheckBox;
    FNoDisplayCheck: TCheckBox;
    FApplyBoolOptsBtn: TBitBtn;
    FClientsMemo: TMemo;

    // Card 4: Statistics Pause / Resume / Reset
    FStatsCard: TPanel;
    FStatsStateLbl: TLabel;
    FPauseAllStatsBtn: TBitBtn;
    FResumeAllStatsBtn: TBitBtn;
    FPauseSensorsBtn: TBitBtn;
    FResumeSensorsBtn: TBitBtn;
    FPauseBenchBtn: TBitBtn;
    FResumeBenchBtn: TBitBtn;
    FResetAllStatsBtn: TBitBtn;
    FResetSensorsBtn: TBitBtn;
    FResetFpsBtn: TBitBtn;

    // Card 5: CSV Logging & Benchmark Accumulators
    FCsvCard: TPanel;
    FCsvStatusLbl: TLabel;
    FBenchmarkCheck: TCheckBox;
    FLogHwCsvCheck: TCheckBox;
    FLogFrameCsvCheck: TCheckBox;
    FLogDirEdit: TEdit;
    FLogHwIntervalSpin: TSpinEdit;
    FLogDurationSpin: TSpinEdit;
    FSensorAvgWindowSpin: TSpinEdit;
    FStartLoggingBtn: TBitBtn;
    FStopLoggingBtn: TBitBtn;
    FToggleLoggingBtn: TBitBtn;
    FApplyCsvConfigBtn: TBitBtn;

    // Card 6: Desktop Filter, Hotkeys & Label Aliases
    FHotkeysFilterCard: TPanel;
    FDesktopBlacklistCheck: TCheckBox;
    FAllowlistOnlyCheck: TCheckBox;
    FBlacklistMemo: TMemo;
    FAllowlistMemo: TMemo;
    FAliasesMemo: TMemo;
    FHotkeyToggleHudEdit: TEdit;
    FHotkeyTogglePosEdit: TEdit;
    FHotkeyToggleLogEdit: TEdit;
    FHotkeyResetStatsEdit: TEdit;
    FHotkeyResetSensorsEdit: TEdit;
    FHotkeyResetFpsEdit: TEdit;
    FHotkeyPauseStatsEdit: TEdit;
    FHotkeyReloadCfgEdit: TEdit;
    FApplyOptionsCardBtn: TBitBtn;

    // Presets & Profiles
    FPresetListBox: TListBox;
    FPresetDescLbl: TLabel;
    FApplyPresetBtn: TBitBtn;
    FApplyAndPreviewPresetBtn: TBitBtn;
    FProfileNoticePanel: TPanel;
    FProfileNoticeLbl: TLabel;
    FProfileListBox: TListBox;
    FProfileNameEdit: TEdit;
    FSaveProfileBtn: TBitBtn;
    FApplyProfileBtn: TBitBtn;
    FDeleteProfileBtn: TBitBtn;

    // Visual HUD Editor
    FLayoutEditor: TNextLayoutEditorPanel;
    FEditorBottomBar: TPanel;
    FEditorSaveBtn: TBitBtn;
    FEditorRevertBtn: TBitBtn;

    // Metrics & Icons
    FMetricSearchEdit: TEdit;
    FMetricCatCombo: TComboBox;
    FMetricAvailCombo: TComboBox;
    FMetricRefreshBtn: TBitBtn;
    FMetricPickerBtn: TBitBtn;
    FMetricAddToEditorBtn: TBitBtn;
    FMetricCopyRefBtn: TBitBtn;
    FDiscoverSensorsBtn: TBitBtn;
    FToggleSensorSelectBtn: TBitBtn;
    FIncludeUnverifiedCheck: TCheckBox;
    FIncludeUnverifiedStatsCheck: TCheckBox;
    FUnverifiedWarnLbl: TLabel;
    FMetricGrid: TStringGrid;
    FMetricDetailLbl: TLabel;

    // Raw YAML & Diagnostics
    FYamlToolbar: TPanel;
    FYamlReloadBtn: TBitBtn;
    FYamlValidateBtn: TBitBtn;
    FYamlFormatBtn: TBitBtn;
    FYamlSaveBtn: TBitBtn;
    FYamlRollbackBtn: TBitBtn;
    FYamlImportBtn: TBitBtn;
    FYamlExportBtn: TBitBtn;
    FYamlSyncBlacklistBtn: TBitBtn;
    FYamlMemo: TMemo;
    FDiagListBox: TListBox;
    FGapsPanel: TPanel;
    FGapsLbl: TLabel;

    procedure BuildOverviewTab;
    procedure BuildPresetsTab;
    procedure BuildEditorTab;
    procedure BuildMetricsTab;
    procedure BuildRawYamlTab;

    procedure UpdateBackendPillVisuals;
    procedure UpdateGlobalStatusLabels;
    procedure UpdateYamlAndDiagnosticsFromConfig(AReformat: Boolean);
    procedure RefreshPresetsList;
    procedure RefreshProfilesList;
    procedure RefreshCatalogGrid;
    procedure RunValidationIntoListBox(const AYamlText: string);

    procedure HeaderClassicBtnClick(Sender: TObject);
    procedure HeaderNextBtnClick(Sender: TObject);
    procedure HeaderSaveBtnClick(Sender: TObject);
    procedure HeaderPreviewBtnClick(Sender: TObject);
    procedure SubPageControlChange(Sender: TObject);

    procedure ActivateNextBtnClick(Sender: TObject);
    procedure ActivateClassicBtnClick(Sender: TObject);
    procedure DisableGlobalBtnClick(Sender: TObject);
    procedure FixConflictBtnClick(Sender: TObject);
    procedure RefreshDBusBtnClick(Sender: TObject);
    procedure ToggleHudBtnClick(Sender: TObject);
    procedure HideHudBtnClick(Sender: TObject);
    procedure ShowHudBtnClick(Sender: TObject);
    procedure ApplyFpsLimitBtnClick(Sender: TObject);
    procedure ApplyFontSizeBtnClick(Sender: TObject);
    procedure ApplyBoolOptsBtnClick(Sender: TObject);
    procedure ApplyHudPosBtnClick(Sender: TObject);
    procedure CycleHudPosBtnClick(Sender: TObject);
    procedure ReloadCfgDBusBtnClick(Sender: TObject);
    procedure PauseAllStatsBtnClick(Sender: TObject);
    procedure ResumeAllStatsBtnClick(Sender: TObject);
    procedure PauseSensorsBtnClick(Sender: TObject);
    procedure ResumeSensorsBtnClick(Sender: TObject);
    procedure PauseBenchBtnClick(Sender: TObject);
    procedure ResumeBenchBtnClick(Sender: TObject);
    procedure ResetAllStatsBtnClick(Sender: TObject);
    procedure ResetSensorsBtnClick(Sender: TObject);
    procedure ResetFpsBtnClick(Sender: TObject);
    procedure StartLoggingBtnClick(Sender: TObject);
    procedure StopLoggingBtnClick(Sender: TObject);
    procedure ToggleLoggingBtnClick(Sender: TObject);
    procedure ApplyOptionsAndSaveBtnClick(Sender: TObject);

    procedure PresetListBoxClick(Sender: TObject);
    procedure ApplyPresetBtnClick(Sender: TObject);
    procedure ApplyAndPreviewPresetBtnClick(Sender: TObject);
    procedure ProfileListBoxClick(Sender: TObject);
    procedure SaveProfileBtnClick(Sender: TObject);
    procedure ApplyProfileBtnClick(Sender: TObject);
    procedure DeleteProfileBtnClick(Sender: TObject);

    procedure LayoutEditorConfigChanged(Sender: TObject);
    procedure LayoutEditorPreviewRequest(Sender: TObject);
    procedure EditorSaveBtnClick(Sender: TObject);
    procedure EditorRevertBtnClick(Sender: TObject);

    procedure MetricFilterChanged(Sender: TObject);
    procedure MetricPickerBtnClick(Sender: TObject);
    procedure MetricAddToEditorBtnClick(Sender: TObject);
    procedure MetricCopyRefBtnClick(Sender: TObject);
    procedure DiscoverSensorsBtnClick(Sender: TObject);
    procedure ToggleSensorSelectBtnClick(Sender: TObject);
    procedure IncludeUnverifiedCheckClick(Sender: TObject);
    procedure MetricGridSelection(Sender: TObject; aCol, aRow: Integer);

    procedure YamlReloadBtnClick(Sender: TObject);
    procedure YamlValidateBtnClick(Sender: TObject);
    procedure YamlFormatBtnClick(Sender: TObject);
    procedure YamlSaveBtnClick(Sender: TObject);
    procedure YamlRollbackBtnClick(Sender: TObject);
    procedure YamlImportBtnClick(Sender: TObject);
    procedure YamlExportBtnClick(Sender: TObject);
    procedure YamlSyncBlacklistBtnClick(Sender: TObject);
  public
    constructor Create(AForm: TForm);
    destructor Destroy; override;

    procedure InitNextTab(APageControl: TPageControl; AInsertAfterTab: TTabSheet);
    procedure BuildBackendPillInPresets(AParent: TWinControl; AX, AY: Integer);
    procedure SwitchBackend(ABackend: TMangoHudBackend; ASavePref: Boolean = True);
    procedure LoadFromDiskOrDefault;
    procedure ApplyUiOptionsToConfig;
    function SaveCurrentYamlAtomic(out AErrMsg: string): Boolean;
    function ApplyPresetById(const APresetId: string;
      ASaveToDisk: Boolean = True): Boolean;
    procedure RefreshDetectionAndStatus(ACheckDBus: Boolean = False;
      ACheckSystemd: Boolean = False);
    procedure RefreshLiveDBusData;
    procedure SyncClassicBlacklistToNext(const ABlacklist: TStrings);
    procedure UpdateTheme;
    procedure Reflow(AContentW, AContentH: Integer);

    property Backend: TMangoHudBackend read FBackend;
    property Config: TMangoHudNextConfig read FConfig;
    property NextTabSheet: TTabSheet read FMangoNextTabSheet;
    property SubPageControl: TPageControl read FSubPageControl;
    property LayoutEditor: TNextLayoutEditorPanel read FLayoutEditor;
    property YamlMemo: TMemo read FYamlMemo;
    property DiagListBox: TListBox read FDiagListBox;
    property PresetListBox: TListBox read FPresetListBox;
    property ProfileListBox: TListBox read FProfileListBox;
    property MetricGrid: TStringGrid read FMetricGrid;
    property MetricCatCombo: TComboBox read FMetricCatCombo;
    property MetricAvailCombo: TComboBox read FMetricAvailCombo;
    property IncludeUnverifiedCheck: TCheckBox read FIncludeUnverifiedCheck;
    property IncludeUnverifiedStatsCheck: TCheckBox read FIncludeUnverifiedStatsCheck;
    property DiscoverSensorsBtn: TBitBtn read FDiscoverSensorsBtn;
    property ToggleSensorSelectBtn: TBitBtn read FToggleSensorSelectBtn;
    property StatsStateLbl: TLabel read FStatsStateLbl;
    property BenchmarkCheck: TCheckBox read FBenchmarkCheck;
    property LogHwCsvCheck: TCheckBox read FLogHwCsvCheck;
    property LogFrameCsvCheck: TCheckBox read FLogFrameCsvCheck;
    property LogDirEdit: TEdit read FLogDirEdit;
    property HudPositionCombo: TComboBox read FHudPositionCombo;
    property DesktopBlacklistCheck: TCheckBox read FDesktopBlacklistCheck;
    property AllowlistOnlyCheck: TCheckBox read FAllowlistOnlyCheck;
    property BlacklistMemo: TMemo read FBlacklistMemo;
    property AllowlistMemo: TMemo read FAllowlistMemo;
    property AliasesMemo: TMemo read FAliasesMemo;
    property HeaderClassicBtn: TBitBtn read FHeaderClassicBtn;
    property HeaderNextBtn: TBitBtn read FHeaderNextBtn;
    property PresetsClassicBtn: TBitBtn read FPresetsClassicBtn;
    property PresetsNextBtn: TBitBtn read FPresetsNextBtn;
    property GlobalStatusEnvLbl: TLabel read FEnvDStatusLbl;
    property GlobalStatusSystemdLbl: TLabel read FSystemdStatusLbl;
    property OnBackendChanged: TNextBackendChangedEvent read FOnBackendChanged write FOnBackendChanged;
    property OnPreviewRequest: TNotifyEvent read FOnPreviewRequest write FOnPreviewRequest;
  end;

implementation

{ TMangoHudNextUiHelper }

constructor TMangoHudNextUiHelper.Create(AForm: TForm);
begin
  inherited Create;
  FForm := AForm;
  FBackend := LoadMangoHudBackendPreference;
  FConfig := TMangoHudNextConfig.Create;
  FConfig.ResetToDefault;
  FCurrentYaml := BuiltInDefaultMangoHudNextYaml;
  FCatalog := GetStaticMangoHudNextMetricCatalog;
  FPresets := GetMangoHudNextPresets;
end;

destructor TMangoHudNextUiHelper.Destroy;
begin
  FreeAndNil(FConfig);
  inherited Destroy;
end;

procedure TMangoHudNextUiHelper.InitNextTab(APageControl: TPageControl;
  AInsertAfterTab: TTabSheet);
var
  Idx: Integer;
begin
  FMangoNextTabSheet := TTabSheet.Create(APageControl);
  FMangoNextTabSheet.PageControl := APageControl;
  FMangoNextTabSheet.Caption := 'MangoHud-next';
  FMangoNextTabSheet.TabVisible := False;
  if Assigned(AInsertAfterTab) then
  begin
    Idx := AInsertAfterTab.PageIndex + 1;
    if (Idx >= 0) and (Idx < APageControl.PageCount) then
      FMangoNextTabSheet.PageIndex := Idx;
  end;

  // Header bar inside MangoHud-next tab
  FHeaderPanel := TPanel.Create(FForm);
  FHeaderPanel.Parent := FMangoNextTabSheet;
  FHeaderPanel.Align := alTop;
  FHeaderPanel.Height := 46;
  FHeaderPanel.BevelOuter := bvNone;
  FHeaderPanel.Caption := '';

  FHeaderTitleLbl := TLabel.Create(FForm);
  FHeaderTitleLbl.Parent := FHeaderPanel;
  FHeaderTitleLbl.Caption := 'MangoHud-next (YAML + D-Bus)';
  FHeaderTitleLbl.Left := 14;
  FHeaderTitleLbl.Top := 6;
  StyleLabel(FHeaderTitleLbl, lrCardTitle);

  FHeaderStatusLbl := TLabel.Create(FForm);
  FHeaderStatusLbl.Parent := FHeaderPanel;
  FHeaderStatusLbl.Caption := 'Config: ~/.config/MangoHud/MangoHud.yml';
  FHeaderStatusLbl.Left := 14;
  FHeaderStatusLbl.Top := 26;
  StyleLabel(FHeaderStatusLbl, lrMutedHint);

  FHeaderClassicBtn := TBitBtn.Create(FForm);
  FHeaderClassicBtn.Parent := FHeaderPanel;
  FHeaderClassicBtn.Caption := 'Classic';
  FHeaderClassicBtn.SetBounds(360, 9, 86, 28);
  FHeaderClassicBtn.Anchors := [akTop, akLeft];
  FHeaderClassicBtn.Cursor := crHandPoint;
  FHeaderClassicBtn.OnClick := @HeaderClassicBtnClick;

  FHeaderNextBtn := TBitBtn.Create(FForm);
  FHeaderNextBtn.Parent := FHeaderPanel;
  FHeaderNextBtn.Caption := 'MangoHud-next';
  FHeaderNextBtn.SetBounds(448, 9, 126, 28);
  FHeaderNextBtn.Anchors := [akTop, akLeft];
  FHeaderNextBtn.Cursor := crHandPoint;
  FHeaderNextBtn.OnClick := @HeaderNextBtnClick;

  FHeaderSaveBtn := TBitBtn.Create(FForm);
  FHeaderSaveBtn.Parent := FHeaderPanel;
  FHeaderSaveBtn.Caption := 'Save YAML';
  FHeaderSaveBtn.SetBounds(584, 9, 96, 28);
  FHeaderSaveBtn.Anchors := [akTop, akLeft];
  FHeaderSaveBtn.Cursor := crHandPoint;
  FHeaderSaveBtn.OnClick := @HeaderSaveBtnClick;

  FHeaderPreviewBtn := TBitBtn.Create(FForm);
  FHeaderPreviewBtn.Parent := FHeaderPanel;
  FHeaderPreviewBtn.Caption := 'Preview';
  FHeaderPreviewBtn.SetBounds(686, 9, 88, 28);
  FHeaderPreviewBtn.Anchors := [akTop, akLeft];
  FHeaderPreviewBtn.Cursor := crHandPoint;
  FHeaderPreviewBtn.OnClick := @HeaderPreviewBtnClick;

  // Sub-tabs
  FSubPageControl := TPageControl.Create(FForm);
  FSubPageControl.Parent := FMangoNextTabSheet;
  FSubPageControl.Align := alClient;
  FSubPageControl.OnChange := @SubPageControlChange;

  FTabOverview := TTabSheet.Create(FSubPageControl);
  FTabOverview.PageControl := FSubPageControl;
  FTabOverview.Caption := 'Overview & Control';

  FTabPresets := TTabSheet.Create(FSubPageControl);
  FTabPresets.PageControl := FSubPageControl;
  FTabPresets.Caption := 'Presets & Profiles';

  FTabEditor := TTabSheet.Create(FSubPageControl);
  FTabEditor.PageControl := FSubPageControl;
  FTabEditor.Caption := 'Visual HUD Editor';

  FTabMetrics := TTabSheet.Create(FSubPageControl);
  FTabMetrics.PageControl := FSubPageControl;
  FTabMetrics.Caption := 'Metrics & Icons';

  FTabRawYaml := TTabSheet.Create(FSubPageControl);
  FTabRawYaml.PageControl := FSubPageControl;
  FTabRawYaml.Caption := 'Raw YAML & Diagnostics';

  BuildOverviewTab;
  BuildPresetsTab;
  BuildEditorTab;
  BuildMetricsTab;
  BuildRawYamlTab;

  LoadFromDiskOrDefault;
  RefreshDetectionAndStatus(False, False);
  RefreshPresetsList;
  RefreshProfilesList;
  RefreshCatalogGrid;
  UpdateBackendPillVisuals;
  UpdateTheme;
end;

procedure TMangoHudNextUiHelper.BuildBackendPillInPresets(AParent: TWinControl;
  AX, AY: Integer);
begin
  if not Assigned(AParent) then
    Exit;
  if Assigned(FPresetsPillPanel) then
    Exit;

  FPresetsPillPanel := TPanel.Create(FForm);
  FPresetsPillPanel.Parent := AParent;
  FPresetsPillPanel.Tag := 9999;
  FPresetsPillPanel.BevelOuter := bvNone;
  FPresetsPillPanel.Caption := '';
  FPresetsPillPanel.SetBounds(AX, AY, 224, 30);

  FPresetsClassicBtn := TBitBtn.Create(FForm);
  FPresetsClassicBtn.Parent := FPresetsPillPanel;
  FPresetsClassicBtn.Tag := 9999;
  FPresetsClassicBtn.Caption := 'Classic';
  FPresetsClassicBtn.SetBounds(2, 2, 92, 26);
  FPresetsClassicBtn.Cursor := crHandPoint;
  FPresetsClassicBtn.OnClick := @HeaderClassicBtnClick;

  FPresetsNextBtn := TBitBtn.Create(FForm);
  FPresetsNextBtn.Parent := FPresetsPillPanel;
  FPresetsNextBtn.Tag := 9999;
  FPresetsNextBtn.Caption := 'MangoHud-next';
  FPresetsNextBtn.SetBounds(96, 2, 126, 26);
  FPresetsNextBtn.Cursor := crHandPoint;
  FPresetsNextBtn.OnClick := @HeaderNextBtnClick;

  UpdateBackendPillVisuals;
end;

procedure TMangoHudNextUiHelper.BuildOverviewTab;
var
  CardW: Integer;
  FpsLbl, FontLbl: TLabel;

  function MkCard(AY, AH: Integer; const ATitle: string): TPanel;
  var
    TitleLbl: TLabel;
  begin
    Result := TPanel.Create(FForm);
    Result.Parent := FOverviewScroll;
    Result.BevelOuter := bvNone;
    Result.Caption := '';
    Result.SetBounds(12, AY, CardW, AH);
    Result.Anchors := [akLeft, akTop, akRight];
    TitleLbl := TLabel.Create(FForm);
    TitleLbl.Parent := Result;
    TitleLbl.Left := 14;
    TitleLbl.Top := 10;
    StyleMainCard(Result, TitleLbl, ATitle);
  end;

  function MkBtn(AParent: TWinControl; const ACap: string;
    AX, AY, AW, AH: Integer; AClick: TNotifyEvent): TBitBtn;
  begin
    Result := TBitBtn.Create(FForm);
    Result.Parent := AParent;
    Result.Caption := ACap;
    Result.SetBounds(AX, AY, AW, AH);
    Result.Cursor := crHandPoint;
    Result.OnClick := AClick;
  end;

begin
  CardW := 780;
  FOverviewScroll := TScrollBox.Create(FForm);
  FOverviewScroll.Parent := FTabOverview;
  FOverviewScroll.Align := alClient;
  FOverviewScroll.BorderStyle := bsNone;

  // Card 1: Installation & Layer Verification
  FInstallCard := MkCard(10, 126, 'Installation & Vulkan Layer Status');
  FInstallSummaryLbl := TLabel.Create(FForm);
  FInstallSummaryLbl.Parent := FInstallCard;
  FInstallSummaryLbl.SetBounds(14, 38, 740, 20);
  StyleLabel(FInstallSummaryLbl, lrHighlight);

  FLayerDetailLbl := TLabel.Create(FForm);
  FLayerDetailLbl.Parent := FInstallCard;
  FLayerDetailLbl.SetBounds(14, 62, 740, 54);
  FLayerDetailLbl.WordWrap := True;
  StyleLabel(FLayerDetailLbl, lrControlLabel);

  // Card 2: Mutually-Exclusive Global Activation & Systemd Conflict Repair
  FGlobalCard := MkCard(146, 152, 'Global Activation (Classic vs MangoHud-next Mutual Exclusion)');
  FEnvDStatusLbl := TLabel.Create(FForm);
  FEnvDStatusLbl.Parent := FGlobalCard;
  FEnvDStatusLbl.SetBounds(14, 38, 740, 18);
  StyleLabel(FEnvDStatusLbl, lrControlLabel);

  FSystemdStatusLbl := TLabel.Create(FForm);
  FSystemdStatusLbl.Parent := FGlobalCard;
  FSystemdStatusLbl.SetBounds(14, 60, 740, 20);
  StyleLabel(FSystemdStatusLbl, lrMutedHint);

  FSyncSystemdCheck := TCheckBox.Create(FForm);
  FSyncSystemdCheck.Parent := FGlobalCard;
  FSyncSystemdCheck.SetBounds(14, 84, 360, 22);
  FSyncSystemdCheck.Caption := 'Apply immediately to systemd --user session environment';
  FSyncSystemdCheck.Checked := True;

  FActivateNextBtn := MkBtn(FGlobalCard, 'Activate MangoHud-next Globally', 14, 112, 224, 28, @ActivateNextBtnClick);
  FActivateClassicBtn := MkBtn(FGlobalCard, 'Activate Classic Globally', 246, 112, 184, 28, @ActivateClassicBtnClick);
  FDisableGlobalBtn := MkBtn(FGlobalCard, 'Disable Global', 438, 112, 128, 28, @DisableGlobalBtnClick);
  FFixConflictBtn := MkBtn(FGlobalCard, 'Fix Systemd Conflict', 574, 112, 160, 28, @FixConflictBtnClick);

  // Card 3: Live D-Bus Control & Runtime Options
  FDBusCard := MkCard(308, 298, 'Live D-Bus Control (io.mangohud.socket, <= 800 ms timeout)');
  FDBusStatusLbl := TLabel.Create(FForm);
  FDBusStatusLbl.Parent := FDBusCard;
  FDBusStatusLbl.SetBounds(14, 38, 740, 18);
  StyleLabel(FDBusStatusLbl, lrMutedHint);

  FRefreshDBusBtn := MkBtn(FDBusCard, 'Refresh Live', 14, 62, 118, 28, @RefreshDBusBtnClick);
  FToggleHudBtn := MkBtn(FDBusCard, 'Toggle HUD', 140, 62, 102, 28, @ToggleHudBtnClick);
  FHideHudBtn := MkBtn(FDBusCard, 'Hide HUD', 248, 62, 88, 28, @HideHudBtnClick);
  FShowHudBtn := MkBtn(FDBusCard, 'Show HUD', 342, 62, 88, 28, @ShowHudBtnClick);
  FCycleHudPosBtn := MkBtn(FDBusCard, 'Cycle Pos', 438, 62, 92, 28, @CycleHudPosBtnClick);
  FReloadCfgDBusBtn := MkBtn(FDBusCard, 'Reload Cfg', 536, 62, 96, 28, @ReloadCfgDBusBtnClick);

  FpsLbl := TLabel.Create(FForm);
  FpsLbl.Parent := FDBusCard;
  FpsLbl.Caption := 'FPS Limit:';
  FpsLbl.Left := 14;
  FpsLbl.Top := 104;
  StyleLabel(FpsLbl, lrControlLabel);

  FFpsLimitSpin := TSpinEdit.Create(FForm);
  FFpsLimitSpin.Parent := FDBusCard;
  FFpsLimitSpin.SetBounds(88, 100, 74, 26);
  FFpsLimitSpin.MinValue := 0;
  FFpsLimitSpin.MaxValue := 1000;
  FApplyFpsLimitBtn := MkBtn(FDBusCard, 'Set fps_limit', 168, 99, 104, 28, @ApplyFpsLimitBtnClick);

  FontLbl := TLabel.Create(FForm);
  FontLbl.Parent := FDBusCard;
  FontLbl.Caption := 'Font Size:';
  FontLbl.Left := 286;
  FontLbl.Top := 104;
  StyleLabel(FontLbl, lrControlLabel);
  FFontSizeSpin := TSpinEdit.Create(FForm);
  FFontSizeSpin.Parent := FDBusCard;
  FFontSizeSpin.SetBounds(358, 100, 68, 26);
  FFontSizeSpin.MinValue := 8;
  FFontSizeSpin.MaxValue := 72;
  FFontSizeSpin.Value := 20;
  FApplyFontSizeBtn := MkBtn(FDBusCard, 'Set font_size', 432, 99, 110, 28, @ApplyFontSizeBtnClick);

  FpsLbl := TLabel.Create(FForm);
  FpsLbl.Parent := FDBusCard;
  FpsLbl.Caption := 'HUD Pos:';
  FpsLbl.Left := 14;
  FpsLbl.Top := 138;
  StyleLabel(FpsLbl, lrControlLabel);
  FHudPositionCombo := TComboBox.Create(FForm);
  FHudPositionCombo.Parent := FDBusCard;
  FHudPositionCombo.Style := csDropDownList;
  FHudPositionCombo.SetBounds(88, 134, 150, 26);
  FHudPositionCombo.Items.Add('auto');
  FHudPositionCombo.Items.Add('custom');
  FHudPositionCombo.Items.Add('top-left');
  FHudPositionCombo.Items.Add('top-center');
  FHudPositionCombo.Items.Add('top-right');
  FHudPositionCombo.Items.Add('middle-left');
  FHudPositionCombo.Items.Add('middle-center');
  FHudPositionCombo.Items.Add('middle-right');
  FHudPositionCombo.Items.Add('bottom-left');
  FHudPositionCombo.Items.Add('bottom-center');
  FHudPositionCombo.Items.Add('bottom-right');
  FHudPositionCombo.ItemIndex := 0;
  FApplyHudPosBtn := MkBtn(FDBusCard, 'Apply Pos', 244, 133, 92, 28, @ApplyHudPosBtnClick);

  FRememberFocusCheck := TCheckBox.Create(FForm);
  FRememberFocusCheck.Parent := FDBusCard;
  FRememberFocusCheck.SetBounds(348, 137, 136, 22);
  FRememberFocusCheck.Caption := 'remember_focus';
  FRememberFocusCheck.Checked := True;

  FNoDisplayCheck := TCheckBox.Create(FForm);
  FNoDisplayCheck.Parent := FDBusCard;
  FNoDisplayCheck.SetBounds(490, 137, 102, 22);
  FNoDisplayCheck.Caption := 'no_display';

  FApplyBoolOptsBtn := MkBtn(FDBusCard, 'Apply Focus / Display',
    598, 133, 156, 28, @ApplyBoolOptsBtnClick);

  FClientsMemo := TMemo.Create(FForm);
  FClientsMemo.Parent := FDBusCard;
  FClientsMemo.SetBounds(14, 170, 748, 116);
  FClientsMemo.Anchors := [akLeft, akTop, akRight, akBottom];
  FClientsMemo.ReadOnly := True;
  FClientsMemo.ScrollBars := ssVertical;
  FClientsMemo.Font.Name := 'DejaVu Sans Mono';
  FClientsMemo.Font.Size := 8;
  FClientsMemo.Text := 'Click "Refresh Live" to query get_system, get_clients and get_stats_state via D-Bus.';

  // Card 4: Statistics Control (Pause / Resume / Reset)
  FStatsCard := MkCard(616, 146, 'Statistics Control (Hardware & Benchmark Pause / Resume / Reset)');
  FStatsStateLbl := TLabel.Create(FForm);
  FStatsStateLbl.Parent := FStatsCard;
  FStatsStateLbl.SetBounds(14, 38, 740, 34);
  FStatsStateLbl.WordWrap := True;
  StyleLabel(FStatsStateLbl, lrMutedHint);

  FPauseAllStatsBtn := MkBtn(FStatsCard, 'Pause All', 14, 76, 94, 26, @PauseAllStatsBtnClick);
  FResumeAllStatsBtn := MkBtn(FStatsCard, 'Resume All', 114, 76, 102, 26, @ResumeAllStatsBtnClick);
  FPauseSensorsBtn := MkBtn(FStatsCard, 'Pause Sensors', 224, 76, 114, 26, @PauseSensorsBtnClick);
  FResumeSensorsBtn := MkBtn(FStatsCard, 'Resume Sensors', 344, 76, 126, 26, @ResumeSensorsBtnClick);
  FPauseBenchBtn := MkBtn(FStatsCard, 'Pause Bench', 478, 76, 106, 26, @PauseBenchBtnClick);
  FResumeBenchBtn := MkBtn(FStatsCard, 'Resume Bench', 590, 76, 118, 26, @ResumeBenchBtnClick);

  FResetAllStatsBtn := MkBtn(FStatsCard, 'Reset All Stats', 14, 108, 130, 26, @ResetAllStatsBtnClick);
  FResetSensorsBtn := MkBtn(FStatsCard, 'Reset Sensor Metrics', 152, 108, 162, 26, @ResetSensorsBtnClick);
  FResetFpsBtn := MkBtn(FStatsCard, 'Reset FPS / Benchmark', 322, 108, 174, 26, @ResetFpsBtnClick);

  // Card 5: CSV Logging & Benchmark Accumulators
  FCsvCard := MkCard(772, 172, 'CSV Logging & Benchmark Accumulators (YAML + D-Bus)');
  FCsvStatusLbl := TLabel.Create(FForm);
  FCsvStatusLbl.Parent := FCsvCard;
  FCsvStatusLbl.SetBounds(14, 36, 740, 18);
  StyleLabel(FCsvStatusLbl, lrMutedHint);

  FBenchmarkCheck := TCheckBox.Create(FForm);
  FBenchmarkCheck.Parent := FCsvCard;
  FBenchmarkCheck.SetBounds(14, 58, 160, 22);
  FBenchmarkCheck.Caption := 'benchmark accumulators';

  FLogHwCsvCheck := TCheckBox.Create(FForm);
  FLogHwCsvCheck.Parent := FCsvCard;
  FLogHwCsvCheck.SetBounds(184, 58, 160, 22);
  FLogHwCsvCheck.Caption := 'log_hardware_csv';

  FLogFrameCsvCheck := TCheckBox.Create(FForm);
  FLogFrameCsvCheck.Parent := FCsvCard;
  FLogFrameCsvCheck.SetBounds(354, 58, 150, 22);
  FLogFrameCsvCheck.Caption := 'log_frame_csv';

  FpsLbl := TLabel.Create(FForm);
  FpsLbl.Parent := FCsvCard;
  FpsLbl.Caption := 'log_directory:';
  FpsLbl.Left := 14;
  FpsLbl.Top := 90;
  StyleLabel(FpsLbl, lrControlLabel);
  FLogDirEdit := TEdit.Create(FForm);
  FLogDirEdit.Parent := FCsvCard;
  FLogDirEdit.SetBounds(112, 86, 220, 26);
  FLogDirEdit.TextHint := '~/Documents/MangoHud-Logs';

  FpsLbl := TLabel.Create(FForm);
  FpsLbl.Parent := FCsvCard;
  FpsLbl.Caption := 'HW ms:';
  FpsLbl.Left := 340;
  FpsLbl.Top := 90;
  StyleLabel(FpsLbl, lrControlLabel);
  FLogHwIntervalSpin := TSpinEdit.Create(FForm);
  FLogHwIntervalSpin.Parent := FCsvCard;
  FLogHwIntervalSpin.SetBounds(392, 86, 72, 26);
  FLogHwIntervalSpin.MinValue := 100;
  FLogHwIntervalSpin.MaxValue := 60000;
  FLogHwIntervalSpin.Value := 1000;

  FpsLbl := TLabel.Create(FForm);
  FpsLbl.Parent := FCsvCard;
  FpsLbl.Caption := 'Dur(s):';
  FpsLbl.Left := 472;
  FpsLbl.Top := 90;
  StyleLabel(FpsLbl, lrControlLabel);
  FLogDurationSpin := TSpinEdit.Create(FForm);
  FLogDurationSpin.Parent := FCsvCard;
  FLogDurationSpin.SetBounds(522, 86, 66, 26);
  FLogDurationSpin.MinValue := 0;
  FLogDurationSpin.MaxValue := 86400;

  FpsLbl := TLabel.Create(FForm);
  FpsLbl.Parent := FCsvCard;
  FpsLbl.Caption := 'Win(ms):';
  FpsLbl.Left := 594;
  FpsLbl.Top := 90;
  StyleLabel(FpsLbl, lrControlLabel);
  FSensorAvgWindowSpin := TSpinEdit.Create(FForm);
  FSensorAvgWindowSpin.Parent := FCsvCard;
  FSensorAvgWindowSpin.SetBounds(654, 86, 86, 26);
  FSensorAvgWindowSpin.MinValue := 0;
  FSensorAvgWindowSpin.MaxValue := 600000;

  FStartLoggingBtn := MkBtn(FCsvCard, 'Start Logging', 14, 126, 118, 28, @StartLoggingBtnClick);
  FStopLoggingBtn := MkBtn(FCsvCard, 'Stop Logging', 138, 126, 118, 28, @StopLoggingBtnClick);
  FToggleLoggingBtn := MkBtn(FCsvCard, 'Toggle Logging', 262, 126, 126, 28, @ToggleLoggingBtnClick);
  FApplyCsvConfigBtn := MkBtn(FCsvCard, 'Save CSV/Options to YAML & Reload', 396, 126, 250, 28, @ApplyOptionsAndSaveBtnClick);

  // Card 6: Desktop Filter, Hotkeys & Label Aliases
  FHotkeysFilterCard := MkCard(954, 344, 'Desktop Filter, Hotkeys (8) & Label Aliases (MangoHud.yml)');
  FDesktopBlacklistCheck := TCheckBox.Create(FForm);
  FDesktopBlacklistCheck.Parent := FHotkeysFilterCard;
  FDesktopBlacklistCheck.SetBounds(14, 36, 260, 22);
  FDesktopBlacklistCheck.Caption := 'desktop_blacklist (exclude desktop apps)';
  FDesktopBlacklistCheck.Checked := True;

  FAllowlistOnlyCheck := TCheckBox.Create(FForm);
  FAllowlistOnlyCheck.Parent := FHotkeysFilterCard;
  FAllowlistOnlyCheck.SetBounds(290, 36, 250, 22);
  FAllowlistOnlyCheck.Caption := 'allowlist_only (strict allowlist mode)';

  FpsLbl := TLabel.Create(FForm);
  FpsLbl.Parent := FHotkeysFilterCard;
  FpsLbl.Caption := 'Custom Blacklist (lines/commas):';
  FpsLbl.Left := 14; FpsLbl.Top := 64;
  StyleLabel(FpsLbl, lrControlLabel);
  FBlacklistMemo := TMemo.Create(FForm);
  FBlacklistMemo.Parent := FHotkeysFilterCard;
  FBlacklistMemo.SetBounds(14, 84, 236, 76);
  FBlacklistMemo.ScrollBars := ssVertical;

  FpsLbl := TLabel.Create(FForm);
  FpsLbl.Parent := FHotkeysFilterCard;
  FpsLbl.Caption := 'Allowlist (games/exceptions):';
  FpsLbl.Left := 262; FpsLbl.Top := 64;
  StyleLabel(FpsLbl, lrControlLabel);
  FAllowlistMemo := TMemo.Create(FForm);
  FAllowlistMemo.Parent := FHotkeysFilterCard;
  FAllowlistMemo.SetBounds(262, 84, 236, 76);
  FAllowlistMemo.ScrollBars := ssVertical;

  FpsLbl := TLabel.Create(FForm);
  FpsLbl.Parent := FHotkeysFilterCard;
  FpsLbl.Caption := 'Label Aliases (Key=Value):';
  FpsLbl.Left := 510; FpsLbl.Top := 64;
  StyleLabel(FpsLbl, lrControlLabel);
  FAliasesMemo := TMemo.Create(FForm);
  FAliasesMemo.Parent := FHotkeysFilterCard;
  FAliasesMemo.SetBounds(510, 84, 246, 76);
  FAliasesMemo.ScrollBars := ssVertical;

  FpsLbl := TLabel.Create(FForm);
  FpsLbl.Parent := FHotkeysFilterCard; FpsLbl.Caption := 'toggle_hud:';
  FpsLbl.Left := 14; FpsLbl.Top := 172; StyleLabel(FpsLbl, lrControlLabel);
  FHotkeyToggleHudEdit := TEdit.Create(FForm);
  FHotkeyToggleHudEdit.Parent := FHotkeysFilterCard;
  FHotkeyToggleHudEdit.SetBounds(130, 168, 120, 26);
  FHotkeyToggleHudEdit.TextHint := 'Shift_R+F12';

  FpsLbl := TLabel.Create(FForm);
  FpsLbl.Parent := FHotkeysFilterCard; FpsLbl.Caption := 'toggle_position:';
  FpsLbl.Left := 262; FpsLbl.Top := 172; StyleLabel(FpsLbl, lrControlLabel);
  FHotkeyTogglePosEdit := TEdit.Create(FForm);
  FHotkeyTogglePosEdit.Parent := FHotkeysFilterCard;
  FHotkeyTogglePosEdit.SetBounds(376, 168, 120, 26);
  FHotkeyTogglePosEdit.TextHint := 'Shift_R+F11';

  FpsLbl := TLabel.Create(FForm);
  FpsLbl.Parent := FHotkeysFilterCard; FpsLbl.Caption := 'toggle_logging:';
  FpsLbl.Left := 510; FpsLbl.Top := 172; StyleLabel(FpsLbl, lrControlLabel);
  FHotkeyToggleLogEdit := TEdit.Create(FForm);
  FHotkeyToggleLogEdit.Parent := FHotkeysFilterCard;
  FHotkeyToggleLogEdit.SetBounds(624, 168, 130, 26);
  FHotkeyToggleLogEdit.TextHint := 'Shift_L+F2';

  FpsLbl := TLabel.Create(FForm);
  FpsLbl.Parent := FHotkeysFilterCard; FpsLbl.Caption := 'reset_stats:';
  FpsLbl.Left := 14; FpsLbl.Top := 204; StyleLabel(FpsLbl, lrControlLabel);
  FHotkeyResetStatsEdit := TEdit.Create(FForm);
  FHotkeyResetStatsEdit.Parent := FHotkeysFilterCard;
  FHotkeyResetStatsEdit.SetBounds(130, 200, 120, 26);

  FpsLbl := TLabel.Create(FForm);
  FpsLbl.Parent := FHotkeysFilterCard; FpsLbl.Caption := 'reset_sensors:';
  FpsLbl.Left := 262; FpsLbl.Top := 204; StyleLabel(FpsLbl, lrControlLabel);
  FHotkeyResetSensorsEdit := TEdit.Create(FForm);
  FHotkeyResetSensorsEdit.Parent := FHotkeysFilterCard;
  FHotkeyResetSensorsEdit.SetBounds(376, 200, 120, 26);

  FpsLbl := TLabel.Create(FForm);
  FpsLbl.Parent := FHotkeysFilterCard; FpsLbl.Caption := 'reset_fps:';
  FpsLbl.Left := 510; FpsLbl.Top := 204; StyleLabel(FpsLbl, lrControlLabel);
  FHotkeyResetFpsEdit := TEdit.Create(FForm);
  FHotkeyResetFpsEdit.Parent := FHotkeysFilterCard;
  FHotkeyResetFpsEdit.SetBounds(624, 200, 130, 26);

  FpsLbl := TLabel.Create(FForm);
  FpsLbl.Parent := FHotkeysFilterCard; FpsLbl.Caption := 'pause_stats:';
  FpsLbl.Left := 14; FpsLbl.Top := 236; StyleLabel(FpsLbl, lrControlLabel);
  FHotkeyPauseStatsEdit := TEdit.Create(FForm);
  FHotkeyPauseStatsEdit.Parent := FHotkeysFilterCard;
  FHotkeyPauseStatsEdit.SetBounds(130, 232, 120, 26);

  FpsLbl := TLabel.Create(FForm);
  FpsLbl.Parent := FHotkeysFilterCard; FpsLbl.Caption := 'reload_cfg:';
  FpsLbl.Left := 262; FpsLbl.Top := 236; StyleLabel(FpsLbl, lrControlLabel);
  FHotkeyReloadCfgEdit := TEdit.Create(FForm);
  FHotkeyReloadCfgEdit.Parent := FHotkeysFilterCard;
  FHotkeyReloadCfgEdit.SetBounds(376, 232, 120, 26);

  FApplyOptionsCardBtn := MkBtn(FHotkeysFilterCard, 'Apply Filter / Hotkeys / Aliases to MangoHud.yml & Reload',
    14, 294, 386, 30, @ApplyOptionsAndSaveBtnClick);
end;

procedure TMangoHudNextUiHelper.BuildPresetsTab;
var
  LeftPane, RightPane: TPanel;
  LTitle, RTitle: TLabel;
begin
  LeftPane := TPanel.Create(FForm);
  LeftPane.Parent := FTabPresets;
  LeftPane.Align := alLeft;
  LeftPane.Width := 360;
  LeftPane.BevelOuter := bvNone;
  LeftPane.Caption := '';

  LTitle := TLabel.Create(FForm);
  LTitle.Parent := LeftPane;
  LTitle.Caption := 'Built-in MangoHud-next Presets';
  LTitle.SetBounds(12, 10, 336, 20);
  StyleLabel(LTitle, lrCardTitle);

  FPresetListBox := TListBox.Create(FForm);
  FPresetListBox.Parent := LeftPane;
  FPresetListBox.SetBounds(12, 38, 336, 300);
  FPresetListBox.Anchors := [akLeft, akTop, akRight, akBottom];
  FPresetListBox.OnClick := @PresetListBoxClick;

  FPresetDescLbl := TLabel.Create(FForm);
  FPresetDescLbl.Parent := LeftPane;
  FPresetDescLbl.SetBounds(12, 346, 336, 62);
  FPresetDescLbl.Anchors := [akLeft, akRight, akBottom];
  FPresetDescLbl.WordWrap := True;
  StyleLabel(FPresetDescLbl, lrMutedHint);

  FApplyPresetBtn := TBitBtn.Create(FForm);
  FApplyPresetBtn.Parent := LeftPane;
  FApplyPresetBtn.Caption := 'Apply Preset';
  FApplyPresetBtn.SetBounds(12, 416, 150, 30);
  FApplyPresetBtn.Anchors := [akLeft, akBottom];
  FApplyPresetBtn.OnClick := @ApplyPresetBtnClick;

  FApplyAndPreviewPresetBtn := TBitBtn.Create(FForm);
  FApplyAndPreviewPresetBtn.Parent := LeftPane;
  FApplyAndPreviewPresetBtn.Caption := 'Apply & Preview';
  FApplyAndPreviewPresetBtn.SetBounds(170, 416, 150, 30);
  FApplyAndPreviewPresetBtn.Anchors := [akLeft, akBottom];
  FApplyAndPreviewPresetBtn.OnClick := @ApplyAndPreviewPresetBtnClick;

  // Right pane: Manual Per-App Next Profile Manager
  RightPane := TPanel.Create(FForm);
  RightPane.Parent := FTabPresets;
  RightPane.Align := alClient;
  RightPane.BevelOuter := bvNone;
  RightPane.Caption := '';

  RTitle := TLabel.Create(FForm);
  RTitle.Parent := RightPane;
  RTitle.Caption := 'Per-App Next Profiles (~/.config/goverlay/next_profiles/*.yml)';
  RTitle.SetBounds(12, 10, 420, 20);
  StyleLabel(RTitle, lrCardTitle);

  FProfileNoticePanel := TPanel.Create(FForm);
  FProfileNoticePanel.Parent := RightPane;
  FProfileNoticePanel.Tag := 9999;
  FProfileNoticePanel.BevelOuter := bvNone;
  FProfileNoticePanel.Color := $001A2433;
  FProfileNoticePanel.SetBounds(12, 36, 420, 68);
  FProfileNoticePanel.Anchors := [akLeft, akTop, akRight];

  FProfileNoticeLbl := TLabel.Create(FForm);
  FProfileNoticeLbl.Parent := FProfileNoticePanel;
  FProfileNoticeLbl.Tag := 9999;
  FProfileNoticeLbl.SetBounds(8, 6, 404, 56);
  FProfileNoticeLbl.Anchors := [akLeft, akTop, akRight, akBottom];
  FProfileNoticeLbl.WordWrap := True;
  FProfileNoticeLbl.Font.Size := 8;
  FProfileNoticeLbl.Font.Color := $0066CCFF;
  FProfileNoticeLbl.Caption := NextPerGameLimitationNotice;

  FProfileListBox := TListBox.Create(FForm);
  FProfileListBox.Parent := RightPane;
  FProfileListBox.SetBounds(12, 112, 420, 226);
  FProfileListBox.Anchors := [akLeft, akTop, akRight, akBottom];
  FProfileListBox.OnClick := @ProfileListBoxClick;

  FProfileNameEdit := TEdit.Create(FForm);
  FProfileNameEdit.Parent := RightPane;
  FProfileNameEdit.SetBounds(12, 348, 420, 26);
  FProfileNameEdit.Anchors := [akLeft, akRight, akBottom];
  FProfileNameEdit.TextHint := 'Profile name (e.g. Classified_France_44)...';

  FSaveProfileBtn := TBitBtn.Create(FForm);
  FSaveProfileBtn.Parent := RightPane;
  FSaveProfileBtn.Caption := 'Save Current as Profile';
  FSaveProfileBtn.SetBounds(12, 382, 168, 30);
  FSaveProfileBtn.Anchors := [akLeft, akBottom];
  FSaveProfileBtn.OnClick := @SaveProfileBtnClick;

  FApplyProfileBtn := TBitBtn.Create(FForm);
  FApplyProfileBtn.Parent := RightPane;
  FApplyProfileBtn.Caption := 'Apply to MangoHud.yml';
  FApplyProfileBtn.SetBounds(186, 382, 168, 30);
  FApplyProfileBtn.Anchors := [akLeft, akBottom];
  FApplyProfileBtn.OnClick := @ApplyProfileBtnClick;

  FDeleteProfileBtn := TBitBtn.Create(FForm);
  FDeleteProfileBtn.Parent := RightPane;
  FDeleteProfileBtn.Caption := 'Delete';
  FDeleteProfileBtn.SetBounds(360, 382, 72, 30);
  FDeleteProfileBtn.Anchors := [akLeft, akBottom];
  FDeleteProfileBtn.OnClick := @DeleteProfileBtnClick;
end;

procedure TMangoHudNextUiHelper.BuildEditorTab;
begin
  FEditorBottomBar := TPanel.Create(FForm);
  FEditorBottomBar.Parent := FTabEditor;
  FEditorBottomBar.Align := alBottom;
  FEditorBottomBar.Height := 40;
  FEditorBottomBar.BevelOuter := bvNone;
  FEditorBottomBar.Caption := '';

  FEditorSaveBtn := TBitBtn.Create(FForm);
  FEditorSaveBtn.Parent := FEditorBottomBar;
  FEditorSaveBtn.Caption := 'Save & Apply to MangoHud.yml';
  FEditorSaveBtn.SetBounds(10, 6, 210, 28);
  FEditorSaveBtn.OnClick := @EditorSaveBtnClick;

  FEditorRevertBtn := TBitBtn.Create(FForm);
  FEditorRevertBtn.Parent := FEditorBottomBar;
  FEditorRevertBtn.Caption := 'Reload from Disk';
  FEditorRevertBtn.SetBounds(228, 6, 134, 28);
  FEditorRevertBtn.OnClick := @EditorRevertBtnClick;

  FLayoutEditor := TNextLayoutEditorPanel.Create(FForm);
  FLayoutEditor.Parent := FTabEditor;
  FLayoutEditor.Align := alClient;
  FLayoutEditor.SetCatalog(FCatalog);
  FLayoutEditor.OnConfigChanged := @LayoutEditorConfigChanged;
  FLayoutEditor.OnPreviewRequest := @LayoutEditorPreviewRequest;
end;

procedure TMangoHudNextUiHelper.BuildMetricsTab;
var
  TopBar: TPanel;
begin
  TopBar := TPanel.Create(FForm);
  TopBar.Parent := FTabMetrics;
  TopBar.Align := alTop;
  TopBar.Height := 108;
  TopBar.BevelOuter := bvNone;
  TopBar.Caption := '';

  FMetricSearchEdit := TEdit.Create(FForm);
  FMetricSearchEdit.Parent := TopBar;
  FMetricSearchEdit.SetBounds(10, 8, 220, 26);
  FMetricSearchEdit.TextHint := 'Search metrics & keys...';
  FMetricSearchEdit.OnChange := @MetricFilterChanged;

  FMetricCatCombo := TComboBox.Create(FForm);
  FMetricCatCombo.Parent := TopBar;
  FMetricCatCombo.Style := csDropDownList;
  FMetricCatCombo.SetBounds(238, 8, 170, 26);
  FMetricCatCombo.Items.Add('All Categories');
  FMetricCatCombo.Items.Add('GPU System');
  FMetricCatCombo.Items.Add('GPU Per-Process');
  FMetricCatCombo.Items.Add('CPU Aggregate');
  FMetricCatCombo.Items.Add('CPU Per-Core');
  FMetricCatCombo.Items.Add('RAM / Swap');
  FMetricCatCombo.Items.Add('App / Frame / HUD');
  FMetricCatCombo.Items.Add('System / Wine / Exec');
  FMetricCatCombo.Items.Add('Hardware Sensors (Catalog)');
  FMetricCatCombo.Items.Add('Future / Upstream PR');
  FMetricCatCombo.ItemIndex := 0;
  FMetricCatCombo.OnChange := @MetricFilterChanged;

  FMetricAvailCombo := TComboBox.Create(FForm);
  FMetricAvailCombo.Parent := TopBar;
  FMetricAvailCombo.Style := csDropDownList;
  FMetricAvailCombo.SetBounds(416, 8, 178, 26);
  FMetricAvailCombo.Items.Add('All Availability States');
  FMetricAvailCombo.Items.Add('Available Now');
  FMetricAvailCombo.Items.Add('Implemented (static)');
  FMetricAvailCombo.Items.Add('App Runtime Only');
  FMetricAvailCombo.Items.Add('Unsupported Hardware');
  FMetricAvailCombo.Items.Add('Temporarily Missing');
  FMetricAvailCombo.Items.Add('Not Yet Implemented');
  FMetricAvailCombo.Items.Add('Unverified (opt-in)');
  FMetricAvailCombo.ItemIndex := 0;
  FMetricAvailCombo.OnChange := @MetricFilterChanged;

  FMetricRefreshBtn := TBitBtn.Create(FForm);
  FMetricRefreshBtn.Parent := TopBar;
  FMetricRefreshBtn.Caption := 'Refresh Live D-Bus';
  FMetricRefreshBtn.SetBounds(602, 7, 138, 28);
  FMetricRefreshBtn.OnClick := @RefreshDBusBtnClick;

  FMetricPickerBtn := TBitBtn.Create(FForm);
  FMetricPickerBtn.Parent := TopBar;
  FMetricPickerBtn.Caption := 'Open Cell & Icon Picker...';
  FMetricPickerBtn.SetBounds(10, 40, 178, 28);
  FMetricPickerBtn.OnClick := @MetricPickerBtnClick;

  FMetricAddToEditorBtn := TBitBtn.Create(FForm);
  FMetricAddToEditorBtn.Parent := TopBar;
  FMetricAddToEditorBtn.Caption := 'Add to Editor Row';
  FMetricAddToEditorBtn.SetBounds(194, 40, 140, 28);
  FMetricAddToEditorBtn.OnClick := @MetricAddToEditorBtnClick;

  FMetricCopyRefBtn := TBitBtn.Create(FForm);
  FMetricCopyRefBtn.Parent := TopBar;
  FMetricCopyRefBtn.Caption := 'Copy Ref';
  FMetricCopyRefBtn.SetBounds(340, 40, 84, 28);
  FMetricCopyRefBtn.OnClick := @MetricCopyRefBtnClick;

  FDiscoverSensorsBtn := TBitBtn.Create(FForm);
  FDiscoverSensorsBtn.Parent := TopBar;
  FDiscoverSensorsBtn.Caption := 'Discover Sensors';
  FDiscoverSensorsBtn.SetBounds(430, 40, 130, 28);
  FDiscoverSensorsBtn.OnClick := @DiscoverSensorsBtnClick;

  FToggleSensorSelectBtn := TBitBtn.Create(FForm);
  FToggleSensorSelectBtn.Parent := TopBar;
  FToggleSensorSelectBtn.Caption := 'Toggle in options.sensors';
  FToggleSensorSelectBtn.SetBounds(566, 40, 174, 28);
  FToggleSensorSelectBtn.OnClick := @ToggleSensorSelectBtnClick;

  FIncludeUnverifiedCheck := TCheckBox.Create(FForm);
  FIncludeUnverifiedCheck.Parent := TopBar;
  FIncludeUnverifiedCheck.SetBounds(10, 76, 226, 22);
  FIncludeUnverifiedCheck.Caption := 'include_unverified_sensors (opt-in)';
  FIncludeUnverifiedCheck.OnClick := @IncludeUnverifiedCheckClick;

  FIncludeUnverifiedStatsCheck := TCheckBox.Create(FForm);
  FIncludeUnverifiedStatsCheck.Parent := TopBar;
  FIncludeUnverifiedStatsCheck.SetBounds(244, 76, 198, 22);
  FIncludeUnverifiedStatsCheck.Caption := 'include_unverified_in_stats';
  FIncludeUnverifiedStatsCheck.OnClick := @IncludeUnverifiedCheckClick;

  FUnverifiedWarnLbl := TLabel.Create(FForm);
  FUnverifiedWarnLbl.Parent := TopBar;
  FUnverifiedWarnLbl.SetBounds(448, 78, 320, 20);
  FUnverifiedWarnLbl.Caption := 'Unverified channels (e.g. it8628) are opt-in and raw.';
  StyleLabel(FUnverifiedWarnLbl, lrMutedHint);

  FMetricDetailLbl := TLabel.Create(FForm);
  FMetricDetailLbl.Parent := FTabMetrics;
  FMetricDetailLbl.Align := alBottom;
  FMetricDetailLbl.Height := 34;
  FMetricDetailLbl.BorderSpacing.Left := 10;
  FMetricDetailLbl.WordWrap := True;
  FMetricDetailLbl.Caption := '0 RPM (Fan Zero-RPM) is valid; null is never treated as 0; UNVERIFIED channels (it8628) require explicit opt-in.';
  StyleLabel(FMetricDetailLbl, lrMutedHint);

  FMetricGrid := TStringGrid.Create(FForm);
  FMetricGrid.Parent := FTabMetrics;
  FMetricGrid.Align := alClient;
  FMetricGrid.BorderSpacing.Around := 8;
  FMetricGrid.ColCount := 5;
  FMetricGrid.FixedCols := 0;
  FMetricGrid.FixedRows := 1;
  FMetricGrid.RowCount := 2;
  FMetricGrid.DefaultRowHeight := 24;
  FMetricGrid.Options := FMetricGrid.Options + [goRowSelect, goThumbTracking] - [goRangeSelect];
  FMetricGrid.Cells[0, 0] := 'Metric';
  FMetricGrid.Cells[1, 0] := 'YAML Ref';
  FMetricGrid.Cells[2, 0] := 'Availability';
  FMetricGrid.Cells[3, 0] := 'Live Value';
  FMetricGrid.Cells[4, 0] := 'Notes';
  FMetricGrid.ColWidths[0] := 148;
  FMetricGrid.ColWidths[1] := 196;
  FMetricGrid.ColWidths[2] := 136;
  FMetricGrid.ColWidths[3] := 100;
  FMetricGrid.ColWidths[4] := 204;
  FMetricGrid.OnSelection := @MetricGridSelection;
end;

procedure TMangoHudNextUiHelper.BuildRawYamlTab;
begin
  FYamlToolbar := TPanel.Create(FForm);
  FYamlToolbar.Parent := FTabRawYaml;
  FYamlToolbar.Align := alTop;
  FYamlToolbar.Height := 40;
  FYamlToolbar.BevelOuter := bvNone;
  FYamlToolbar.Caption := '';

  FYamlReloadBtn := TBitBtn.Create(FForm);
  FYamlReloadBtn.Parent := FYamlToolbar;
  FYamlReloadBtn.Caption := 'Reload';
  FYamlReloadBtn.SetBounds(8, 6, 72, 28);
  FYamlReloadBtn.OnClick := @YamlReloadBtnClick;

  FYamlValidateBtn := TBitBtn.Create(FForm);
  FYamlValidateBtn.Parent := FYamlToolbar;
  FYamlValidateBtn.Caption := 'Validate';
  FYamlValidateBtn.SetBounds(84, 6, 76, 28);
  FYamlValidateBtn.OnClick := @YamlValidateBtnClick;

  FYamlFormatBtn := TBitBtn.Create(FForm);
  FYamlFormatBtn.Parent := FYamlToolbar;
  FYamlFormatBtn.Caption := 'Normalize';
  FYamlFormatBtn.SetBounds(164, 6, 86, 28);
  FYamlFormatBtn.OnClick := @YamlFormatBtnClick;

  FYamlSaveBtn := TBitBtn.Create(FForm);
  FYamlSaveBtn.Parent := FYamlToolbar;
  FYamlSaveBtn.Caption := 'Save Atomic';
  FYamlSaveBtn.SetBounds(254, 6, 98, 28);
  FYamlSaveBtn.OnClick := @YamlSaveBtnClick;

  FYamlRollbackBtn := TBitBtn.Create(FForm);
  FYamlRollbackBtn.Parent := FYamlToolbar;
  FYamlRollbackBtn.Caption := 'Rollback';
  FYamlRollbackBtn.SetBounds(356, 6, 82, 28);
  FYamlRollbackBtn.OnClick := @YamlRollbackBtnClick;

  FYamlImportBtn := TBitBtn.Create(FForm);
  FYamlImportBtn.Parent := FYamlToolbar;
  FYamlImportBtn.Caption := 'Import...';
  FYamlImportBtn.SetBounds(442, 6, 78, 28);
  FYamlImportBtn.OnClick := @YamlImportBtnClick;

  FYamlExportBtn := TBitBtn.Create(FForm);
  FYamlExportBtn.Parent := FYamlToolbar;
  FYamlExportBtn.Caption := 'Export...';
  FYamlExportBtn.SetBounds(524, 6, 78, 28);
  FYamlExportBtn.OnClick := @YamlExportBtnClick;

  FYamlSyncBlacklistBtn := TBitBtn.Create(FForm);
  FYamlSyncBlacklistBtn.Parent := FYamlToolbar;
  FYamlSyncBlacklistBtn.Caption := 'Sync Blacklist';
  FYamlSyncBlacklistBtn.SetBounds(606, 6, 112, 28);
  FYamlSyncBlacklistBtn.OnClick := @YamlSyncBlacklistBtnClick;

  FGapsPanel := TPanel.Create(FForm);
  FGapsPanel.Parent := FTabRawYaml;
  FGapsPanel.Tag := 9999;
  FGapsPanel.Align := alBottom;
  FGapsPanel.Height := 52;
  FGapsPanel.BevelOuter := bvNone;
  FGapsPanel.Color := $001A2433;
  FGapsLbl := TLabel.Create(FForm);
  FGapsLbl.Parent := FGapsPanel;
  FGapsLbl.Tag := 9999;
  FGapsLbl.Align := alClient;
  FGapsLbl.BorderSpacing.Around := 6;
  FGapsLbl.WordWrap := True;
  FGapsLbl.Font.Size := 8;
  FGapsLbl.Font.Color := $0066CCFF;
  FGapsLbl.Caption :=
    'Implemented in MangoHud-next: RAM.TEMP (null-safe), sensor catalog + UNVERIFIED opt-in, HW/benchmark stats pause & reset, ' +
    'CSV logging (*_summary.csv), 8 hotkeys, hud_position presets, wrap & aliases, desktop filter. ' +
    'Remaining upstream gaps: BATTERY.* (PR #2230), GraphCell extra styling, runtime set_option("output").';

  FDiagListBox := TListBox.Create(FForm);
  FDiagListBox.Parent := FTabRawYaml;
  FDiagListBox.Align := alBottom;
  FDiagListBox.Height := 112;
  FDiagListBox.BorderSpacing.Left := 8;
  FDiagListBox.BorderSpacing.Right := 8;

  FYamlMemo := TMemo.Create(FForm);
  FYamlMemo.Parent := FTabRawYaml;
  FYamlMemo.Align := alClient;
  FYamlMemo.BorderSpacing.Around := 8;
  FYamlMemo.ScrollBars := ssBoth;
  FYamlMemo.Font.Name := 'DejaVu Sans Mono';
  FYamlMemo.Font.Size := 9;
end;

procedure TMangoHudNextUiHelper.UpdateBackendPillVisuals;
var
  ActiveBg, InactiveBg, ActiveTxt, InactiveTxt: TColor;
begin
  if CurrentTheme = tmDark then
  begin
    ActiveBg := $006A4A20;
    InactiveBg := DARK_INPUT_BG;
    ActiveTxt := clWhite;
    InactiveTxt := $00B8C4D4;
  end
  else
  begin
    ActiveBg := $00D8C4A0;
    InactiveBg := LightButtonColor;
    ActiveTxt := clBlack;
    InactiveTxt := $00505050;
  end;

  if Assigned(FHeaderClassicBtn) and Assigned(FHeaderNextBtn) then
  begin
    if FBackend = mhbClassic then
    begin
      StyleNextBitBtn(FHeaderClassicBtn, ActiveTxt, ActiveBg);
      StyleNextBitBtn(FHeaderNextBtn, InactiveTxt, InactiveBg);
    end
    else
    begin
      StyleNextBitBtn(FHeaderClassicBtn, InactiveTxt, InactiveBg);
      StyleNextBitBtn(FHeaderNextBtn, ActiveTxt, ActiveBg);
    end;
  end;

  if Assigned(FPresetsClassicBtn) and Assigned(FPresetsNextBtn) then
  begin
    if FBackend = mhbClassic then
    begin
      StyleNextBitBtn(FPresetsClassicBtn, ActiveTxt, ActiveBg);
      StyleNextBitBtn(FPresetsNextBtn, InactiveTxt, InactiveBg);
    end
    else
    begin
      StyleNextBitBtn(FPresetsClassicBtn, InactiveTxt, InactiveBg);
      StyleNextBitBtn(FPresetsNextBtn, ActiveTxt, ActiveBg);
    end;
  end;
end;

procedure TMangoHudNextUiHelper.SwitchBackend(ABackend: TMangoHudBackend;
  ASavePref: Boolean = True);
begin
  FBackend := ABackend;
  if ASavePref then
    SaveMangoHudBackendPreference(ABackend);
  UpdateBackendPillVisuals;
  if Assigned(FOnBackendChanged) then
    FOnBackendChanged(ABackend);
end;

procedure TMangoHudNextUiHelper.LoadFromDiskOrDefault;
var
  YmlPath: string;
  SL, Errs: TStringList;
  Parsed: TMangoHudNextConfig;
begin
  YmlPath := NextGetMangoHudYmlPath;
  if FileExists(YmlPath) then
  begin
    SL := TStringList.Create;
    try
      SL.LoadFromFile(YmlPath);
      FCurrentYaml := SL.Text;
    finally
      SL.Free;
    end;
  end
  else
    FCurrentYaml := BuiltInDefaultMangoHudNextYaml;

  if ParseMangoHudNextYaml(FCurrentYaml, Parsed, Errs) then
  begin
    try
      FreeAndNil(FConfig);
      FConfig := Parsed;
      Parsed := nil;
    finally
      Errs.Free;
      Parsed.Free;
    end;
  end
  else
  begin
    Errs.Free;
    Parsed.Free;
    FConfig.ResetToDefault;
  end;

  FSyncing := True;
  try
    if Assigned(FYamlMemo) then
      FYamlMemo.Text := FCurrentYaml;
    if Assigned(FLayoutEditor) then
      FLayoutEditor.LoadFromConfig(FConfig);
    if Assigned(FFpsLimitSpin) and FConfig.Options.HasFpsLimit then
      FFpsLimitSpin.Value := Round(FConfig.Options.FpsLimit);
    if Assigned(FFontSizeSpin) and FConfig.Options.HasFontSize then
      FFontSizeSpin.Value := FConfig.Options.FontSize;
    if Assigned(FRememberFocusCheck) and FConfig.Options.HasRememberFocus then
      FRememberFocusCheck.Checked := FConfig.Options.RememberFocus;
    if Assigned(FNoDisplayCheck) and FConfig.Options.HasNoDisplay then
      FNoDisplayCheck.Checked := FConfig.Options.NoDisplay;
    if Assigned(FHudPositionCombo) then
    begin
      if FConfig.Options.HasHudPosition and (FHudPositionCombo.Items.IndexOf(LowerCase(Trim(FConfig.Options.HudPosition))) >= 0) then
        FHudPositionCombo.ItemIndex := FHudPositionCombo.Items.IndexOf(LowerCase(Trim(FConfig.Options.HudPosition)))
      else
        FHudPositionCombo.ItemIndex := 0;
    end;
    if Assigned(FIncludeUnverifiedCheck) then
      FIncludeUnverifiedCheck.Checked := FConfig.Options.HasIncludeUnverifiedSensors and FConfig.Options.IncludeUnverifiedSensors;
    if Assigned(FIncludeUnverifiedStatsCheck) then
      FIncludeUnverifiedStatsCheck.Checked := FConfig.Options.HasIncludeUnverifiedInStats and FConfig.Options.IncludeUnverifiedInStats;
    if Assigned(FBenchmarkCheck) then
      FBenchmarkCheck.Checked := FConfig.Options.HasBenchmark and FConfig.Options.Benchmark;
    if Assigned(FLogHwCsvCheck) then
      FLogHwCsvCheck.Checked := FConfig.Options.HasLogHardwareCsv and FConfig.Options.LogHardwareCsv;
    if Assigned(FLogFrameCsvCheck) then
      FLogFrameCsvCheck.Checked := FConfig.Options.HasLogFrameCsv and FConfig.Options.LogFrameCsv;
    if Assigned(FLogDirEdit) then
      FLogDirEdit.Text := FConfig.Options.LogDirectory;
    if Assigned(FLogHwIntervalSpin) then
      FLogHwIntervalSpin.Value := Max(100, IfThen(FConfig.Options.HasLogHardwareIntervalMs, FConfig.Options.LogHardwareIntervalMs, 1000));
    if Assigned(FLogDurationSpin) then
      FLogDurationSpin.Value := Max(0, IfThen(FConfig.Options.HasLogDurationS, FConfig.Options.LogDurationS, 0));
    if Assigned(FSensorAvgWindowSpin) then
      FSensorAvgWindowSpin.Value := Max(0, IfThen(FConfig.Options.HasSensorAvgWindowMs, FConfig.Options.SensorAvgWindowMs, 0));
    if Assigned(FDesktopBlacklistCheck) then
      FDesktopBlacklistCheck.Checked := (not FConfig.Options.HasDesktopBlacklist) or FConfig.Options.DesktopBlacklist;
    if Assigned(FAllowlistOnlyCheck) then
      FAllowlistOnlyCheck.Checked := FConfig.Options.HasAllowlistOnly and FConfig.Options.AllowlistOnly;
    if Assigned(FBlacklistMemo) then
      FBlacklistMemo.Lines.Assign(FConfig.Options.Blacklist);
    if Assigned(FAllowlistMemo) then
      FAllowlistMemo.Lines.Assign(FConfig.Options.Allowlist);
    if Assigned(FAliasesMemo) then
      FAliasesMemo.Lines.Assign(FConfig.Options.Aliases);
    if Assigned(FHotkeyToggleHudEdit) then FHotkeyToggleHudEdit.Text := FConfig.Options.HotkeyToggleHud;
    if Assigned(FHotkeyTogglePosEdit) then FHotkeyTogglePosEdit.Text := FConfig.Options.HotkeyToggleHudPosition;
    if Assigned(FHotkeyToggleLogEdit) then FHotkeyToggleLogEdit.Text := FConfig.Options.HotkeyToggleLogging;
    if Assigned(FHotkeyResetStatsEdit) then FHotkeyResetStatsEdit.Text := FConfig.Options.HotkeyResetStats;
    if Assigned(FHotkeyResetSensorsEdit) then FHotkeyResetSensorsEdit.Text := FConfig.Options.HotkeyResetSensorMetrics;
    if Assigned(FHotkeyResetFpsEdit) then FHotkeyResetFpsEdit.Text := FConfig.Options.HotkeyResetFpsMetrics;
    if Assigned(FHotkeyPauseStatsEdit) then FHotkeyPauseStatsEdit.Text := FConfig.Options.HotkeyPauseStats;
    if Assigned(FHotkeyReloadCfgEdit) then FHotkeyReloadCfgEdit.Text := FConfig.Options.HotkeyReloadCfg;
  finally
    FSyncing := False;
  end;
  RunValidationIntoListBox(FCurrentYaml);
end;

procedure SplitTokenLines(const ASrc: TStrings; ADest: TStrings);
var
  i, j: Integer;
  Parts: TStringArray;
  Tok: string;
begin
  ADest.Clear;
  if ASrc = nil then
    Exit;
  for i := 0 to ASrc.Count - 1 do
  begin
    Parts := SplitString(ASrc[i], ',');
    for j := Low(Parts) to High(Parts) do
    begin
      Tok := Trim(Parts[j]);
      if Tok <> '' then
        ADest.Add(Tok);
    end;
  end;
end;

procedure TMangoHudNextUiHelper.ApplyUiOptionsToConfig;
var
  i, EqPos: Integer;
  Line, K, V: string;
begin
  if not Assigned(FConfig) then
    Exit;
  FConfig.Options.HasOptionsBlock := True;

  if Assigned(FHudPositionCombo) then
  begin
    FConfig.Options.HudPosition := Trim(FHudPositionCombo.Text);
    FConfig.Options.HasHudPosition := (FConfig.Options.HudPosition <> '') and
      (not SameText(FConfig.Options.HudPosition, 'auto'));
  end;

  if Assigned(FIncludeUnverifiedCheck) then
  begin
    FConfig.Options.IncludeUnverifiedSensors := FIncludeUnverifiedCheck.Checked;
    FConfig.Options.HasIncludeUnverifiedSensors := True;
  end;
  if Assigned(FIncludeUnverifiedStatsCheck) then
  begin
    FConfig.Options.IncludeUnverifiedInStats := FIncludeUnverifiedStatsCheck.Checked;
    FConfig.Options.HasIncludeUnverifiedInStats := True;
  end;

  if Assigned(FBenchmarkCheck) then
  begin
    FConfig.Options.Benchmark := FBenchmarkCheck.Checked;
    FConfig.Options.HasBenchmark := True;
  end;
  if Assigned(FLogHwCsvCheck) then
  begin
    FConfig.Options.LogHardwareCsv := FLogHwCsvCheck.Checked;
    FConfig.Options.HasLogHardwareCsv := True;
  end;
  if Assigned(FLogFrameCsvCheck) then
  begin
    FConfig.Options.LogFrameCsv := FLogFrameCsvCheck.Checked;
    FConfig.Options.HasLogFrameCsv := True;
  end;
  if Assigned(FLogDirEdit) then
  begin
    FConfig.Options.LogDirectory := Trim(FLogDirEdit.Text);
    FConfig.Options.HasLogDirectory := FConfig.Options.LogDirectory <> '';
  end;
  if Assigned(FLogHwIntervalSpin) then
  begin
    FConfig.Options.LogHardwareIntervalMs := FLogHwIntervalSpin.Value;
    FConfig.Options.HasLogHardwareIntervalMs := True;
  end;
  if Assigned(FLogDurationSpin) then
  begin
    FConfig.Options.LogDurationS := FLogDurationSpin.Value;
    FConfig.Options.HasLogDurationS := FConfig.Options.LogDurationS > 0;
  end;
  if Assigned(FSensorAvgWindowSpin) then
  begin
    FConfig.Options.SensorAvgWindowMs := FSensorAvgWindowSpin.Value;
    FConfig.Options.HasSensorAvgWindowMs := FConfig.Options.SensorAvgWindowMs > 0;
  end;

  if Assigned(FDesktopBlacklistCheck) then
  begin
    FConfig.Options.DesktopBlacklist := FDesktopBlacklistCheck.Checked;
    FConfig.Options.HasDesktopBlacklist := True;
  end;
  if Assigned(FAllowlistOnlyCheck) then
  begin
    FConfig.Options.AllowlistOnly := FAllowlistOnlyCheck.Checked;
    FConfig.Options.HasAllowlistOnly := True;
  end;
  if Assigned(FBlacklistMemo) then
  begin
    SplitTokenLines(FBlacklistMemo.Lines, FConfig.Options.Blacklist);
    FConfig.Options.HasBlacklist := FConfig.Options.Blacklist.Count > 0;
  end;
  if Assigned(FAllowlistMemo) then
  begin
    SplitTokenLines(FAllowlistMemo.Lines, FConfig.Options.Allowlist);
    FConfig.Options.HasAllowlist := FConfig.Options.Allowlist.Count > 0;
  end;
  if Assigned(FAliasesMemo) then
  begin
    FConfig.Options.Aliases.Clear;
    for i := 0 to FAliasesMemo.Lines.Count - 1 do
    begin
      Line := Trim(FAliasesMemo.Lines[i]);
      EqPos := Pos('=', Line);
      if EqPos > 1 then
      begin
        K := Trim(Copy(Line, 1, EqPos - 1));
        V := Trim(Copy(Line, EqPos + 1, MaxInt));
        if (K <> '') and (V <> '') then
          FConfig.Options.Aliases.Add(K + '=' + V);
      end;
    end;
    FConfig.Options.HasAliases := FConfig.Options.Aliases.Count > 0;
  end;

  if Assigned(FHotkeyToggleHudEdit) then
  begin
    FConfig.Options.HotkeyToggleHud := Trim(FHotkeyToggleHudEdit.Text);
    FConfig.Options.HasHotkeyToggleHud := FConfig.Options.HotkeyToggleHud <> '';
  end;
  if Assigned(FHotkeyTogglePosEdit) then
  begin
    FConfig.Options.HotkeyToggleHudPosition := Trim(FHotkeyTogglePosEdit.Text);
    FConfig.Options.HasHotkeyToggleHudPosition := FConfig.Options.HotkeyToggleHudPosition <> '';
  end;
  if Assigned(FHotkeyToggleLogEdit) then
  begin
    FConfig.Options.HotkeyToggleLogging := Trim(FHotkeyToggleLogEdit.Text);
    FConfig.Options.HasHotkeyToggleLogging := FConfig.Options.HotkeyToggleLogging <> '';
  end;
  if Assigned(FHotkeyResetStatsEdit) then
  begin
    FConfig.Options.HotkeyResetStats := Trim(FHotkeyResetStatsEdit.Text);
    FConfig.Options.HasHotkeyResetStats := FConfig.Options.HotkeyResetStats <> '';
  end;
  if Assigned(FHotkeyResetSensorsEdit) then
  begin
    FConfig.Options.HotkeyResetSensorMetrics := Trim(FHotkeyResetSensorsEdit.Text);
    FConfig.Options.HasHotkeyResetSensorMetrics := FConfig.Options.HotkeyResetSensorMetrics <> '';
  end;
  if Assigned(FHotkeyResetFpsEdit) then
  begin
    FConfig.Options.HotkeyResetFpsMetrics := Trim(FHotkeyResetFpsEdit.Text);
    FConfig.Options.HasHotkeyResetFpsMetrics := FConfig.Options.HotkeyResetFpsMetrics <> '';
  end;
  if Assigned(FHotkeyPauseStatsEdit) then
  begin
    FConfig.Options.HotkeyPauseStats := Trim(FHotkeyPauseStatsEdit.Text);
    FConfig.Options.HasHotkeyPauseStats := FConfig.Options.HotkeyPauseStats <> '';
  end;
  if Assigned(FHotkeyReloadCfgEdit) then
  begin
    FConfig.Options.HotkeyReloadCfg := Trim(FHotkeyReloadCfgEdit.Text);
    FConfig.Options.HasHotkeyReloadCfg := FConfig.Options.HotkeyReloadCfg <> '';
  end;

  UpdateYamlAndDiagnosticsFromConfig(False);
end;

function TMangoHudNextUiHelper.SaveCurrentYamlAtomic(out AErrMsg: string): Boolean;
var
  YmlPath: string;
begin
  YmlPath := NextGetMangoHudYmlPath;
  if Assigned(FYamlMemo) then
    FCurrentYaml := FYamlMemo.Text;
  Result := SaveMangoHudNextYamlAtomic(YmlPath, FCurrentYaml, True, AErrMsg);
  if Result and Assigned(FHeaderStatusLbl) then
    FHeaderStatusLbl.Caption := 'Saved atomically: ' + YmlPath;
  RunValidationIntoListBox(FCurrentYaml);
end;

function TMangoHudNextUiHelper.ApplyPresetById(const APresetId: string;
  ASaveToDisk: Boolean = True): Boolean;
var
  CoreCount: Integer;
  HasGpu0: Boolean;
  Yml, ErrMsg: string;
  Parsed: TMangoHudNextConfig;
  Errs: TStringList;
begin
  CoreCount := 8;
  HasGpu0 := True;
  if FHasSysSnap then
  begin
    if Length(FSysSnap.CpuCores) > 0 then
      CoreCount := Length(FSysSnap.CpuCores);
    HasGpu0 := Length(FSysSnap.Gpus) > 0;
  end;

  Yml := GenerateNextPresetYaml(APresetId, CoreCount, HasGpu0);
  Result := ParseMangoHudNextYaml(Yml, Parsed, Errs);
  try
    if not Result then
      Exit(False);
    FreeAndNil(FConfig);
    FConfig := Parsed;
    Parsed := nil;
  finally
    Errs.Free;
    Parsed.Free;
  end;

  FCurrentYaml := Yml;
  FSyncing := True;
  try
    if Assigned(FYamlMemo) then
      FYamlMemo.Text := FCurrentYaml;
    if Assigned(FLayoutEditor) then
      FLayoutEditor.LoadFromConfig(FConfig);
  finally
    FSyncing := False;
  end;
  RunValidationIntoListBox(FCurrentYaml);

  if ASaveToDisk then
    Result := SaveCurrentYamlAtomic(ErrMsg);
end;

procedure TMangoHudNextUiHelper.UpdateGlobalStatusLabels;
var
  SysModeStr: string;
begin
  if Assigned(FEnvDStatusLbl) then
    FEnvDStatusLbl.Caption := 'environment.d/mangohud.conf: ' +
      MangoHudGlobalModeToStr(FInstallInfo.GlobalEnvDMode) +
      '   (' + FInstallInfo.EnvironmentDFilePath + ')';

  if Assigned(FSystemdStatusLbl) then
  begin
    SysModeStr := MangoHudGlobalModeToStr(FInstallInfo.LiveSystemdMode);
    if FInstallInfo.HasSystemdConflict then
      FSystemdStatusLbl.Caption := 'WARNING — systemd --user conflict detected (' +
        SysModeStr + '). Click "Fix Systemd Conflict" to enforce mutual exclusion!'
    else if FInstallInfo.HasEnvMismatch then
      FSystemdStatusLbl.Caption := 'Notice — systemd --user (' + SysModeStr +
        ') differs from environment.d (' + MangoHudGlobalModeToStr(FInstallInfo.GlobalEnvDMode) + ').'
    else
      FSystemdStatusLbl.Caption := 'systemd --user session env: ' + SysModeStr + ' (consistent)';
  end;
end;

procedure TMangoHudNextUiHelper.RefreshDetectionAndStatus(ACheckDBus: Boolean = False;
  ACheckSystemd: Boolean = False);
var
  Details: string;
begin
  FInstallInfo := DetectMangoHudNext(ACheckDBus, ACheckSystemd);
  if Assigned(FInstallSummaryLbl) then
  begin
    if FInstallInfo.NextInstalled then
      FInstallSummaryLbl.Caption := 'MangoHud-next ' + FInstallInfo.NextVersion +
        ' installed   |   Classic: ' + IfThen(FInstallInfo.ClassicInstalled, FInstallInfo.ClassicVersion, 'not found')
    else
      FInstallSummaryLbl.Caption := 'MangoHud-next not found in PATH / ~/.local/bin   |   Classic: ' +
        IfThen(FInstallInfo.ClassicInstalled, FInstallInfo.ClassicVersion, 'not found');
  end;

  if Assigned(FLayerDetailLbl) then
  begin
    Details := 'Server: ' + IfThen(FInstallInfo.NextServerInstalled, FInstallInfo.NextServerPath, 'missing') +
      '   |   64-bit layer/lib: ' + BoolToStr(FInstallInfo.NextLayer64Exists and FInstallInfo.NextLib64Exists, 'OK', 'missing') +
      '   |   32-bit layer/lib: ' + BoolToStr(FInstallInfo.NextLayer32Exists and FInstallInfo.NextLib32Exists, 'OK', 'missing');
    if FInstallInfo.IsWaylandSession then
      Details := Details + LineEnding + 'Session: Wayland (XWayland clients may be present; use Wayland/XWayland aware metrics).';
    if FInstallInfo.FlatpakHostConfigDir <> '' then
      Details := Details + LineEnding + 'Flatpak host config: ' + FInstallInfo.FlatpakHostConfigDir;
    FLayerDetailLbl.Caption := Details;
  end;

  UpdateGlobalStatusLabels;
end;

procedure TMangoHudNextUiHelper.RefreshLiveDBusData;
var
  ErrSys, ErrCli, ErrStats, ErrSens: string;
  Lines: TStringList;
  i: Integer;
  Val: TNextMetricValue;
  ExeStr, EngineStr, FpsStr: string;
  UseUnverified: Boolean;
begin
  FHasSysSnap := NextDBusGetSystem(FSysSnap, ErrSys);
  FHasClientsSnap := NextDBusGetClients(FClientsSnap, ErrCli);
  FHasStatsState := NextDBusGetStatsState(FStatsState, ErrStats);
  UseUnverified := (Assigned(FIncludeUnverifiedCheck) and FIncludeUnverifiedCheck.Checked) or
    (Assigned(FConfig) and FConfig.Options.IncludeUnverifiedSensors);
  FHasSensors := DiscoverMangoHudNextSensors(UseUnverified, FSensors, ErrSens);

  FCatalog := BuildLiveMangoHudNextMetricCatalog(FSysSnap, FClientsSnap,
    FHasSysSnap, FHasClientsSnap, FSensors, UseUnverified);
  if Assigned(FLayoutEditor) then
    FLayoutEditor.SetCatalog(FCatalog);
  RefreshCatalogGrid;

  if Assigned(FDBusStatusLbl) then
  begin
    if FHasSysSnap then
      FDBusStatusLbl.Caption := Format('D-Bus connected: %d GPU(s), %d CPU core(s), %d client(s), %d catalog sensors',
        [Length(FSysSnap.Gpus), Length(FSysSnap.CpuCores), Length(FClientsSnap.Clients), Length(FSensors)])
    else
      FDBusStatusLbl.Caption := 'D-Bus unavailable / idle: ' + ErrSys;
  end;

  if Assigned(FStatsStateLbl) then
  begin
    if FHasStatsState and FStatsState.Valid then
      FStatsStateLbl.Caption := Format('Pos=%s | HW: paused=%s, dur=%.1fs, samples=%d, sensors=%d | Bench: enabled=%s, paused=%s',
        [FStatsState.HudPosition,
         BoolToStr(FStatsState.Hardware.Paused, 'true', 'false'),
         FStatsState.Hardware.DurationS,
         FStatsState.Hardware.TotalSamples,
         FStatsState.Hardware.ActiveSensors,
         BoolToStr(FStatsState.BenchmarkEnabled, 'true', 'false'),
         BoolToStr(FStatsState.BenchmarkPaused, 'true', 'false')])
    else
      FStatsStateLbl.Caption := 'Stats state unavailable: ' + ErrStats;
  end;

  if Assigned(FCsvStatusLbl) and FHasStatsState and FStatsState.Valid then
  begin
    FCsvStatusLbl.Caption := Format('HW CSV active=%s (rows=%d): %s',
      [BoolToStr(FStatsState.Hardware.CsvActive, 'true', 'false'),
       FStatsState.Hardware.CsvRows,
       IfThen(FStatsState.Hardware.CsvPath <> '', FStatsState.Hardware.CsvPath, '(not active)')]);
  end;

  if Assigned(FClientsMemo) then
  begin
    Lines := TStringList.Create;
    try
      if FHasSysSnap then
      begin
        for i := 0 to High(FSysSnap.Gpus) do
          Lines.Add(Format('[%s] %s (polling=%s)',
            [FSysSnap.Gpus[i].GroupKey, FSysSnap.Gpus[i].Name,
             BoolToStr(FSysSnap.Gpus[i].PollingActive, 'true', 'false')]));
      end;
      if FHasClientsSnap and (Length(FClientsSnap.Clients) > 0) then
      begin
        for i := 0 to High(FClientsSnap.Clients) do
        begin
          ExeStr := 'unknown';
          EngineStr := '-';
          FpsStr := '-';
          if FindSnapshotMetric(FClientsSnap.Clients[i].Metrics, 'CLIENT_EXE', Val) and Val.HasValue then
            ExeStr := Val.StrValue;
          if FindSnapshotMetric(FClientsSnap.Clients[i].Metrics, 'ENGINE_NAME', Val) and Val.HasValue then
            EngineStr := Val.StrValue;
          if FindSnapshotMetric(FClientsSnap.Clients[i].Metrics, 'FPS', Val) and Val.HasValue then
            FpsStr := FormatMetricSnapshotValue(Val, 1);
          Lines.Add(Format('Client PID %d: %s | Engine=%s | FPS=%s',
            [FClientsSnap.Clients[i].Pid, ExeStr, EngineStr, FpsStr]));
        end;
      end
      else
        Lines.Add('No active Vulkan/OpenGL clients connected to mangohud-server.');
      if FHasStatsState and FStatsState.Valid and (Length(FStatsState.Clients) > 0) then
      begin
        for i := 0 to High(FStatsState.Clients) do
          Lines.Add(Format('Bench PID %d (%s): frames=%d dur=%.1fs avg=%.1f 1%%low=%.1f csv_rows=%d',
            [FStatsState.Clients[i].Pid, FStatsState.Clients[i].AppName,
             FStatsState.Clients[i].Frames, FStatsState.Clients[i].DurationS,
             IfThen(FStatsState.Clients[i].HasFpsAvg, FStatsState.Clients[i].FpsAvg, 0.0),
             IfThen(FStatsState.Clients[i].HasFps1Low, FStatsState.Clients[i].Fps1Low, 0.0),
             FStatsState.Clients[i].CsvRows]));
      end;
      FClientsMemo.Text := Lines.Text;
    finally
      Lines.Free;
    end;
  end;
end;

procedure TMangoHudNextUiHelper.SyncClassicBlacklistToNext(const ABlacklist: TStrings);
begin
  SyncBlacklistToMangoHudYaml(ABlacklist, NextGetMangoHudYmlPath, False);
  if (FYamlMemo <> nil) and FileExists(NextGetMangoHudYmlPath) then
    LoadFromDiskOrDefault;
end;

procedure TMangoHudNextUiHelper.UpdateYamlAndDiagnosticsFromConfig(AReformat: Boolean);
var
  Errs: TStringList;
  Parsed: TMangoHudNextConfig;
begin
  if not Assigned(FConfig) then
    Exit;
  FCurrentYaml := EmitMangoHudNextYaml(FConfig);
  if Assigned(FYamlMemo) then
  begin
    FSyncing := True;
    try
      FYamlMemo.Text := FCurrentYaml;
    finally
      FSyncing := False;
    end;
  end;
  if AReformat then
  begin
    if ParseMangoHudNextYaml(FCurrentYaml, Parsed, Errs) then
    begin
      try
        if Assigned(FLayoutEditor) then
          FLayoutEditor.LoadFromConfig(Parsed);
      finally
        Errs.Free;
        Parsed.Free;
      end;
    end
    else
    begin
      Errs.Free;
      Parsed.Free;
    end;
  end;
  RunValidationIntoListBox(FCurrentYaml);
end;

procedure TMangoHudNextUiHelper.RunValidationIntoListBox(const AYamlText: string);
var
  Parsed: TMangoHudNextConfig;
  Errs, Execs: TStringList;
  Diags: TMangoNextDiagnosticArray;
  i: Integer;
  Prefix: string;
begin
  if not Assigned(FDiagListBox) then
    Exit;
  FDiagListBox.Items.BeginUpdate;
  try
    FDiagListBox.Items.Clear;
    if not ParseMangoHudNextYaml(AYamlText, Parsed, Errs) then
    begin
      try
        for i := 0 to Errs.Count - 1 do
          FDiagListBox.Items.Add('[ERROR] ' + Errs[i]);
      finally
        Errs.Free;
        Parsed.Free;
      end;
      Exit;
    end;
    try
      Diags := ValidateMangoHudNextConfig(Parsed);
      for i := 0 to High(Diags) do
      begin
        case Diags[i].Severity of
          ndsError:   Prefix := '[ERROR] ';
          ndsWarning: Prefix := '[WARN]  ';
        else
          Prefix := '[INFO]  ';
        end;
        FDiagListBox.Items.Add(Prefix + Diags[i].Path + ': ' + Diags[i].Message);
      end;
      Execs := CollectExecCommands(Parsed);
      try
        if Execs.Count > 0 then
          FDiagListBox.Items.Add('[SECURITY] Found ' + IntToStr(Execs.Count) +
            ' exec: command(s). Review before saving; GOverlay never runs exec: itself.');
      finally
        Execs.Free;
      end;
      if FDiagListBox.Items.Count = 0 then
        FDiagListBox.Items.Add('[OK] Valid MangoHud-next YAML (0 errors, 0 warnings).');
    finally
      Errs.Free;
      Parsed.Free;
    end;
  finally
    FDiagListBox.Items.EndUpdate;
  end;
end;

procedure TMangoHudNextUiHelper.RefreshPresetsList;
var
  i: Integer;
begin
  if not Assigned(FPresetListBox) then
    Exit;
  FPresetListBox.Items.BeginUpdate;
  try
    FPresetListBox.Items.Clear;
    for i := 0 to High(FPresets) do
      FPresetListBox.Items.Add(FPresets[i].Title + '  (' + FPresets[i].Subtitle + ')');
    if FPresetListBox.Items.Count > 3 then
    begin
      FPresetListBox.ItemIndex := 3; // Benchmark Transparent Compact
      PresetListBoxClick(FPresetListBox);
    end;
  finally
    FPresetListBox.Items.EndUpdate;
  end;
end;

procedure TMangoHudNextUiHelper.RefreshProfilesList;
var
  SL: TStringList;
begin
  if not Assigned(FProfileListBox) then
    Exit;
  SL := ListNextAppProfiles;
  try
    FProfileListBox.Items.Assign(SL);
  finally
    SL.Free;
  end;
end;

procedure TMangoHudNextUiHelper.RefreshCatalogGrid;
var
  i: Integer;
begin
  if not Assigned(FMetricGrid) then
    Exit;
  FFilteredCatalog := FilterMetricCatalog(FCatalog, FMetricSearchEdit.Text,
    FMetricCatCombo.ItemIndex, FMetricAvailCombo.ItemIndex);

  FMetricGrid.BeginUpdate;
  try
    if Length(FFilteredCatalog) = 0 then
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
      FMetricGrid.RowCount := Length(FFilteredCatalog) + 1;
      for i := 0 to High(FFilteredCatalog) do
      begin
        FMetricGrid.Cells[0, i + 1] := FFilteredCatalog[i].DisplayName;
        FMetricGrid.Cells[1, i + 1] := MetricRefToDisplayStr(FFilteredCatalog[i].Ref);
        FMetricGrid.Cells[2, i + 1] := MetricAvailabilityToStr(FFilteredCatalog[i].Availability);
        if FFilteredCatalog[i].LiveValueText <> '' then
          FMetricGrid.Cells[3, i + 1] := FFilteredCatalog[i].LiveValueText
        else
          FMetricGrid.Cells[3, i + 1] := '—';
        FMetricGrid.Cells[4, i + 1] := FFilteredCatalog[i].Notes;
      end;
    end;
  finally
    FMetricGrid.EndUpdate;
  end;
end;

procedure TMangoHudNextUiHelper.HeaderClassicBtnClick(Sender: TObject);
begin
  SwitchBackend(mhbClassic, True);
end;

procedure TMangoHudNextUiHelper.HeaderNextBtnClick(Sender: TObject);
begin
  SwitchBackend(mhbNext, True);
end;

procedure TMangoHudNextUiHelper.HeaderSaveBtnClick(Sender: TObject);
var
  ErrMsg: string;
begin
  if not SaveCurrentYamlAtomic(ErrMsg) then
    ShowMessage('Failed to save MangoHud.yml: ' + ErrMsg);
end;

procedure TMangoHudNextUiHelper.HeaderPreviewBtnClick(Sender: TObject);
var
  ErrMsg: string;
begin
  SaveCurrentYamlAtomic(ErrMsg);
  if Assigned(FOnPreviewRequest) then
    FOnPreviewRequest(Self);
end;

procedure TMangoHudNextUiHelper.SubPageControlChange(Sender: TObject);
begin
  if not Assigned(FSubPageControl) then
    Exit;
  if FSubPageControl.ActivePage = FTabEditor then
    Reflow(FMangoNextTabSheet.ClientWidth, FMangoNextTabSheet.ClientHeight);
  UpdateTheme;
end;

procedure TMangoHudNextUiHelper.ActivateNextBtnClick(Sender: TObject);
var
  Msg: string;
begin
  SetGlobalMangoHudMode(mgmNext, FSyncSystemdCheck.Checked, Msg);
  RefreshDetectionAndStatus(False, True);
end;

procedure TMangoHudNextUiHelper.ActivateClassicBtnClick(Sender: TObject);
var
  Msg: string;
begin
  SetGlobalMangoHudMode(mgmClassic, FSyncSystemdCheck.Checked, Msg);
  RefreshDetectionAndStatus(False, True);
end;

procedure TMangoHudNextUiHelper.DisableGlobalBtnClick(Sender: TObject);
var
  Msg: string;
begin
  SetGlobalMangoHudMode(mgmDisabled, FSyncSystemdCheck.Checked, Msg);
  RefreshDetectionAndStatus(False, True);
end;

procedure TMangoHudNextUiHelper.FixConflictBtnClick(Sender: TObject);
var
  TargetMode: TMangoHudGlobalMode;
  Msg: string;
begin
  if FBackend = mhbNext then
    TargetMode := mgmNext
  else
    TargetMode := mgmClassic;
  ResolveSystemdEnvConflict(TargetMode, Msg);
  RefreshDetectionAndStatus(False, True);
end;

procedure TMangoHudNextUiHelper.RefreshDBusBtnClick(Sender: TObject);
begin
  RefreshLiveDBusData;
end;

procedure TMangoHudNextUiHelper.ToggleHudBtnClick(Sender: TObject);
var
  NowHidden: Boolean;
  ErrMsg: string;
begin
  if NextDBusToggleHud(NowHidden, ErrMsg) then
    FDBusStatusLbl.Caption := 'Toggled HUD -> hidden=' + BoolToStr(NowHidden, 'true', 'false')
  else
    FDBusStatusLbl.Caption := 'Toggle failed: ' + ErrMsg;
end;

procedure TMangoHudNextUiHelper.HideHudBtnClick(Sender: TObject);
var
  ErrMsg: string;
begin
  if NextDBusHideHud(True, ErrMsg) then
    FDBusStatusLbl.Caption := 'HUD hidden via D-Bus hide_hud(true)'
  else
    FDBusStatusLbl.Caption := 'hide_hud failed: ' + ErrMsg;
end;

procedure TMangoHudNextUiHelper.ShowHudBtnClick(Sender: TObject);
var
  ErrMsg: string;
begin
  if NextDBusHideHud(False, ErrMsg) then
    FDBusStatusLbl.Caption := 'HUD shown via D-Bus hide_hud(false)'
  else
    FDBusStatusLbl.Caption := 'hide_hud failed: ' + ErrMsg;
end;

procedure TMangoHudNextUiHelper.ApplyFpsLimitBtnClick(Sender: TObject);
var
  ErrMsg: string;
begin
  if NextDBusSetOption('fps_limit', IntToStr(FFpsLimitSpin.Value), ErrMsg) then
    FDBusStatusLbl.Caption := 'Applied fps_limit=' + IntToStr(FFpsLimitSpin.Value) + ' via D-Bus'
  else
    FDBusStatusLbl.Caption := 'set_option(fps_limit) failed: ' + ErrMsg;
end;

procedure TMangoHudNextUiHelper.ApplyFontSizeBtnClick(Sender: TObject);
var
  ErrMsg: string;
begin
  if NextDBusSetOption('font_size', IntToStr(FFontSizeSpin.Value), ErrMsg) then
    FDBusStatusLbl.Caption := 'Applied font_size=' + IntToStr(FFontSizeSpin.Value) + ' via D-Bus'
  else
    FDBusStatusLbl.Caption := 'set_option(font_size) failed: ' + ErrMsg;
end;

procedure TMangoHudNextUiHelper.ApplyBoolOptsBtnClick(Sender: TObject);
var
  ErrMsg1, ErrMsg2: string;
  OK1, OK2: Boolean;
begin
  OK1 := NextDBusSetOption('remember_focus',
    LowerCase(BoolToStr(FRememberFocusCheck.Checked, True)), ErrMsg1);
  OK2 := NextDBusSetOption('no_display',
    LowerCase(BoolToStr(FNoDisplayCheck.Checked, True)), ErrMsg2);
  if OK1 and OK2 then
    FDBusStatusLbl.Caption := 'Applied remember_focus & no_display via D-Bus'
  else
    FDBusStatusLbl.Caption := 'set_option failed: ' + Trim(ErrMsg1 + ' ' + ErrMsg2);
end;

procedure TMangoHudNextUiHelper.ApplyHudPosBtnClick(Sender: TObject);
var
  PosStr, ErrMsg: string;
begin
  PosStr := Trim(FHudPositionCombo.Text);
  if Assigned(FConfig) then
  begin
    FConfig.Options.HasOptionsBlock := True;
    FConfig.Options.HudPosition := PosStr;
    FConfig.Options.HasHudPosition := not SameText(PosStr, 'auto');
    UpdateYamlAndDiagnosticsFromConfig(False);
  end;
  if NextDBusSetOption('hud_position', PosStr, ErrMsg) then
    FDBusStatusLbl.Caption := 'Applied hud_position=' + PosStr + ' via D-Bus'
  else
    FDBusStatusLbl.Caption := 'Updated YAML hud_position=' + PosStr + ' (D-Bus: ' + ErrMsg + ')';
end;

procedure TMangoHudNextUiHelper.CycleHudPosBtnClick(Sender: TObject);
var
  NewPos, ErrMsg: string;
begin
  if NextDBusToggleHudPosition(NewPos, ErrMsg) then
  begin
    FDBusStatusLbl.Caption := 'Cycled hud_position -> ' + NewPos;
    if Assigned(FHudPositionCombo) and (FHudPositionCombo.Items.IndexOf(NewPos) >= 0) then
      FHudPositionCombo.ItemIndex := FHudPositionCombo.Items.IndexOf(NewPos);
  end
  else
    FDBusStatusLbl.Caption := 'toggle_hud_position failed: ' + ErrMsg;
end;

procedure TMangoHudNextUiHelper.ReloadCfgDBusBtnClick(Sender: TObject);
var
  Reloaded: Boolean;
  ErrMsg: string;
begin
  if NextDBusReloadCfg(Reloaded, ErrMsg) then
    FDBusStatusLbl.Caption := 'reload_cfg -> ' + BoolToStr(Reloaded, 'reloaded', 'unchanged')
  else
    FDBusStatusLbl.Caption := 'reload_cfg failed: ' + ErrMsg;
end;

procedure TMangoHudNextUiHelper.PauseAllStatsBtnClick(Sender: TObject);
var
  ErrMsg: string;
begin
  if NextDBusPauseStats(True, ErrMsg) then
    RefreshLiveDBusData
  else
    FStatsStateLbl.Caption := 'pause_stats(true) failed: ' + ErrMsg;
end;

procedure TMangoHudNextUiHelper.ResumeAllStatsBtnClick(Sender: TObject);
var
  ErrMsg: string;
begin
  if NextDBusResumeStats(ErrMsg) then
    RefreshLiveDBusData
  else
    FStatsStateLbl.Caption := 'resume_stats failed: ' + ErrMsg;
end;

procedure TMangoHudNextUiHelper.PauseSensorsBtnClick(Sender: TObject);
var
  ErrMsg: string;
begin
  if NextDBusPauseSensorStats(True, ErrMsg) then
    RefreshLiveDBusData
  else
    FStatsStateLbl.Caption := 'pause_sensor_stats(true) failed: ' + ErrMsg;
end;

procedure TMangoHudNextUiHelper.ResumeSensorsBtnClick(Sender: TObject);
var
  ErrMsg: string;
begin
  if NextDBusPauseSensorStats(False, ErrMsg) then
    RefreshLiveDBusData
  else
    FStatsStateLbl.Caption := 'pause_sensor_stats(false) failed: ' + ErrMsg;
end;

procedure TMangoHudNextUiHelper.PauseBenchBtnClick(Sender: TObject);
var
  ErrMsg: string;
begin
  if NextDBusPauseBenchmark(True, ErrMsg) then
    RefreshLiveDBusData
  else
    FStatsStateLbl.Caption := 'pause_benchmark(true) failed: ' + ErrMsg;
end;

procedure TMangoHudNextUiHelper.ResumeBenchBtnClick(Sender: TObject);
var
  ErrMsg: string;
begin
  if NextDBusPauseBenchmark(False, ErrMsg) then
    RefreshLiveDBusData
  else
    FStatsStateLbl.Caption := 'pause_benchmark(false) failed: ' + ErrMsg;
end;

procedure TMangoHudNextUiHelper.ResetAllStatsBtnClick(Sender: TObject);
var
  ErrMsg: string;
begin
  if NextDBusResetStats(ErrMsg) then
    RefreshLiveDBusData
  else
    FStatsStateLbl.Caption := 'reset_stats failed: ' + ErrMsg;
end;

procedure TMangoHudNextUiHelper.ResetSensorsBtnClick(Sender: TObject);
var
  ErrMsg: string;
begin
  if NextDBusResetSensorMetrics(ErrMsg) then
    RefreshLiveDBusData
  else
    FStatsStateLbl.Caption := 'reset_sensor_metrics failed: ' + ErrMsg;
end;

procedure TMangoHudNextUiHelper.ResetFpsBtnClick(Sender: TObject);
var
  ErrMsg: string;
begin
  if NextDBusResetFpsMetrics(ErrMsg) then
    RefreshLiveDBusData
  else
    FStatsStateLbl.Caption := 'reset_fps_metrics failed: ' + ErrMsg;
end;

procedure TMangoHudNextUiHelper.StartLoggingBtnClick(Sender: TObject);
var
  Active: Boolean;
  ErrMsg: string;
begin
  if NextDBusStartLogging(Active, ErrMsg) then
    RefreshLiveDBusData
  else
    FCsvStatusLbl.Caption := 'start_logging failed: ' + ErrMsg;
end;

procedure TMangoHudNextUiHelper.StopLoggingBtnClick(Sender: TObject);
var
  Stopped: Boolean;
  ErrMsg: string;
begin
  if NextDBusStopLogging(Stopped, ErrMsg) then
    RefreshLiveDBusData
  else
    FCsvStatusLbl.Caption := 'stop_logging failed: ' + ErrMsg;
end;

procedure TMangoHudNextUiHelper.ToggleLoggingBtnClick(Sender: TObject);
var
  NowActive: Boolean;
  ErrMsg: string;
begin
  if NextDBusToggleLogging(NowActive, ErrMsg) then
    RefreshLiveDBusData
  else
    FCsvStatusLbl.Caption := 'toggle_logging failed: ' + ErrMsg;
end;

procedure TMangoHudNextUiHelper.ApplyOptionsAndSaveBtnClick(Sender: TObject);
var
  ErrMsg, DBusErr: string;
  Reloaded: Boolean;
begin
  ApplyUiOptionsToConfig;
  if not SaveCurrentYamlAtomic(ErrMsg) then
  begin
    ShowMessage('Failed to save MangoHud.yml: ' + ErrMsg);
    Exit;
  end;
  if NextDBusReloadCfg(Reloaded, DBusErr) then
    FHeaderStatusLbl.Caption := 'Saved MangoHud.yml and reloaded server config.'
  else
    FHeaderStatusLbl.Caption := 'Saved MangoHud.yml (server reload: ' + DBusErr + ')';
end;

procedure TMangoHudNextUiHelper.PresetListBoxClick(Sender: TObject);
var
  Idx: Integer;
begin
  Idx := FPresetListBox.ItemIndex;
  if (Idx >= 0) and (Idx <= High(FPresets)) then
    FPresetDescLbl.Caption := FPresets[Idx].Description;
end;

procedure TMangoHudNextUiHelper.ApplyPresetBtnClick(Sender: TObject);
var
  Idx: Integer;
begin
  Idx := FPresetListBox.ItemIndex;
  if (Idx >= 0) and (Idx <= High(FPresets)) then
    ApplyPresetById(FPresets[Idx].Id, True);
end;

procedure TMangoHudNextUiHelper.ApplyAndPreviewPresetBtnClick(Sender: TObject);
begin
  ApplyPresetBtnClick(Sender);
  if Assigned(FOnPreviewRequest) then
    FOnPreviewRequest(Self);
end;

procedure TMangoHudNextUiHelper.ProfileListBoxClick(Sender: TObject);
begin
  if FProfileListBox.ItemIndex >= 0 then
    FProfileNameEdit.Text := FProfileListBox.Items[FProfileListBox.ItemIndex];
end;

procedure TMangoHudNextUiHelper.SaveProfileBtnClick(Sender: TObject);
var
  NameStr, ErrMsg: string;
begin
  NameStr := Trim(FProfileNameEdit.Text);
  if NameStr = '' then
    Exit;
  if Assigned(FYamlMemo) then
    FCurrentYaml := FYamlMemo.Text;
  if SaveNextAppProfile(NameStr, FCurrentYaml, ErrMsg) then
    RefreshProfilesList
  else
    ShowMessage('Failed to save Next profile: ' + ErrMsg);
end;

procedure TMangoHudNextUiHelper.ApplyProfileBtnClick(Sender: TObject);
var
  NameStr, ErrMsg: string;
begin
  NameStr := Trim(FProfileNameEdit.Text);
  if (NameStr = '') and (FProfileListBox.ItemIndex >= 0) then
    NameStr := FProfileListBox.Items[FProfileListBox.ItemIndex];
  if NameStr = '' then
    Exit;
  if ApplyNextAppProfileToGlobalYaml(NameStr, ErrMsg) then
    LoadFromDiskOrDefault
  else
    ShowMessage('Failed to apply Next profile: ' + ErrMsg);
end;

procedure TMangoHudNextUiHelper.DeleteProfileBtnClick(Sender: TObject);
var
  NameStr, ErrMsg: string;
begin
  if FProfileListBox.ItemIndex < 0 then
    Exit;
  NameStr := FProfileListBox.Items[FProfileListBox.ItemIndex];
  if DeleteNextAppProfile(NameStr, ErrMsg) then
    RefreshProfilesList;
end;

procedure TMangoHudNextUiHelper.LayoutEditorConfigChanged(Sender: TObject);
var
  NewCfg: TMangoHudNextConfig;
  Errs: TStringList;
  Yml: string;
begin
  if FSyncing or (FLayoutEditor = nil) then
    Exit;
  Yml := FLayoutEditor.ExportYaml;
  FCurrentYaml := Yml;
  if ParseMangoHudNextYaml(Yml, NewCfg, Errs) then
  begin
    try
      FreeAndNil(FConfig);
      FConfig := NewCfg;
      NewCfg := nil;
    finally
      Errs.Free;
      NewCfg.Free;
    end;
  end
  else
  begin
    Errs.Free;
    NewCfg.Free;
  end;
  if Assigned(FYamlMemo) then
  begin
    FSyncing := True;
    try
      FYamlMemo.Text := FCurrentYaml;
    finally
      FSyncing := False;
    end;
  end;
  RunValidationIntoListBox(FCurrentYaml);
end;

procedure TMangoHudNextUiHelper.LayoutEditorPreviewRequest(Sender: TObject);
begin
  HeaderPreviewBtnClick(Sender);
end;

procedure TMangoHudNextUiHelper.EditorSaveBtnClick(Sender: TObject);
var
  ErrMsg: string;
begin
  LayoutEditorConfigChanged(Sender);
  if not SaveCurrentYamlAtomic(ErrMsg) then
    ShowMessage('Failed to save MangoHud.yml: ' + ErrMsg);
end;

procedure TMangoHudNextUiHelper.EditorRevertBtnClick(Sender: TObject);
begin
  LoadFromDiskOrDefault;
end;

procedure TMangoHudNextUiHelper.MetricFilterChanged(Sender: TObject);
begin
  RefreshCatalogGrid;
end;

procedure TMangoHudNextUiHelper.MetricPickerBtnClick(Sender: TObject);
var
  Dlg: TNextMetricPickerDialog;
  Cell: TMangoNextCell;
begin
  Dlg := TNextMetricPickerDialog.Create(FForm, FCatalog, nil);
  try
    if Dlg.ShowModal = mrOk then
    begin
      Cell := Dlg.BuildResultCell;
      try
        FLayoutEditor.AddCell(Cell);
      finally
        Cell.Free;
      end;
      FSubPageControl.ActivePage := FTabEditor;
    end;
  finally
    Dlg.Free;
  end;
end;

procedure TMangoHudNextUiHelper.MetricAddToEditorBtnClick(Sender: TObject);
var
  Idx: Integer;
  Cell: TMangoNextCell;
begin
  Idx := FMetricGrid.Row - 1;
  if (Idx < 0) or (Idx >= Length(FFilteredCatalog)) then
    Exit;
  Cell := CreateDefaultCellForMetric(FFilteredCatalog[Idx], FFilteredCatalog[Idx].SuggestedCellKind);
  try
    FLayoutEditor.AddCell(Cell);
  finally
    Cell.Free;
  end;
  FSubPageControl.ActivePage := FTabEditor;
end;

procedure TMangoHudNextUiHelper.MetricCopyRefBtnClick(Sender: TObject);
var
  Idx: Integer;
begin
  Idx := FMetricGrid.Row - 1;
  if (Idx >= 0) and (Idx < Length(FFilteredCatalog)) then
    Clipboard.AsText := MetricRefToDisplayStr(FFilteredCatalog[Idx].Ref);
end;

procedure TMangoHudNextUiHelper.DiscoverSensorsBtnClick(Sender: TObject);
var
  ErrMsg: string;
  UseUnverified: Boolean;
begin
  UseUnverified := Assigned(FIncludeUnverifiedCheck) and FIncludeUnverifiedCheck.Checked;
  FHasSensors := DiscoverMangoHudNextSensors(UseUnverified, FSensors, ErrMsg);
  FCatalog := BuildLiveMangoHudNextMetricCatalog(FSysSnap, FClientsSnap,
    FHasSysSnap, FHasClientsSnap, FSensors, UseUnverified);
  if Assigned(FLayoutEditor) then
    FLayoutEditor.SetCatalog(FCatalog);
  RefreshCatalogGrid;
  if FHasSensors then
    FMetricDetailLbl.Caption := Format('Discovered %d hardware sensor(s) (include_unverified=%s).',
      [Length(FSensors), BoolToStr(UseUnverified, 'true', 'false')])
  else
    FMetricDetailLbl.Caption := 'Sensor discovery: ' + ErrMsg;
end;

procedure TMangoHudNextUiHelper.ToggleSensorSelectBtnClick(Sender: TObject);
var
  Idx, ExistingIdx: Integer;
  SensorId: string;
begin
  Idx := FMetricGrid.Row - 1;
  if (Idx < 0) or (Idx >= Length(FFilteredCatalog)) or (FConfig = nil) then
    Exit;
  if not SameText(FFilteredCatalog[Idx].Ref.Scope, 'SENSORS') then
  begin
    FMetricDetailLbl.Caption := 'Select a Hardware Sensors (Catalog) row to add/remove it in options.sensors.';
    Exit;
  end;
  SensorId := FFilteredCatalog[Idx].Id;
  FConfig.Options.HasOptionsBlock := True;
  ExistingIdx := FConfig.Options.Sensors.IndexOf(SensorId);
  if ExistingIdx >= 0 then
  begin
    FConfig.Options.Sensors.Delete(ExistingIdx);
    FMetricDetailLbl.Caption := 'Removed ' + SensorId + ' from options.sensors.';
  end
  else
  begin
    FConfig.Options.Sensors.Add(SensorId);
    FMetricDetailLbl.Caption := 'Added ' + SensorId + ' to options.sensors.';
  end;
  FConfig.Options.HasSensors := FConfig.Options.Sensors.Count > 0;
  UpdateYamlAndDiagnosticsFromConfig(False);
end;

procedure TMangoHudNextUiHelper.IncludeUnverifiedCheckClick(Sender: TObject);
begin
  if FSyncing then
    Exit;
  ApplyUiOptionsToConfig;
  DiscoverSensorsBtnClick(Sender);
end;

procedure TMangoHudNextUiHelper.MetricGridSelection(Sender: TObject; aCol, aRow: Integer);
var
  Idx: Integer;
begin
  Idx := aRow - 1;
  if (Idx >= 0) and (Idx < Length(FFilteredCatalog)) then
    FMetricDetailLbl.Caption := FFilteredCatalog[Idx].Id + ': ' + FFilteredCatalog[Idx].Description +
      IfThen(FFilteredCatalog[Idx].Notes <> '', ' [' + FFilteredCatalog[Idx].Notes + ']', '');
end;

procedure TMangoHudNextUiHelper.YamlReloadBtnClick(Sender: TObject);
begin
  LoadFromDiskOrDefault;
end;

procedure TMangoHudNextUiHelper.YamlValidateBtnClick(Sender: TObject);
begin
  if Assigned(FYamlMemo) then
    RunValidationIntoListBox(FYamlMemo.Text);
end;

procedure TMangoHudNextUiHelper.YamlFormatBtnClick(Sender: TObject);
var
  Parsed: TMangoHudNextConfig;
  Errs: TStringList;
begin
  if not Assigned(FYamlMemo) then
    Exit;
  if ParseMangoHudNextYaml(FYamlMemo.Text, Parsed, Errs) then
  begin
    try
      FreeAndNil(FConfig);
      FConfig := Parsed;
      Parsed := nil;
      UpdateYamlAndDiagnosticsFromConfig(True);
    finally
      Errs.Free;
      Parsed.Free;
    end;
  end
  else
  begin
    Errs.Free;
    Parsed.Free;
    RunValidationIntoListBox(FYamlMemo.Text);
  end;
end;

procedure TMangoHudNextUiHelper.YamlSaveBtnClick(Sender: TObject);
var
  ErrMsg: string;
begin
  if not SaveCurrentYamlAtomic(ErrMsg) then
    ShowMessage('YAML validation/save failed: ' + ErrMsg)
  else
    LoadFromDiskOrDefault;
end;

procedure TMangoHudNextUiHelper.YamlRollbackBtnClick(Sender: TObject);
var
  RestoredFrom, ErrMsg: string;
begin
  if RollbackMangoHudNextYaml(NextGetMangoHudYmlPath, RestoredFrom, ErrMsg) then
  begin
    LoadFromDiskOrDefault;
    if Assigned(FHeaderStatusLbl) then
      FHeaderStatusLbl.Caption := 'Rolled back from ' + ExtractFileName(RestoredFrom);
  end
  else
    ShowMessage('Rollback failed: ' + ErrMsg);
end;

procedure TMangoHudNextUiHelper.YamlImportBtnClick(Sender: TObject);
var
  Dlg: TOpenDialog;
  SL: TStringList;
begin
  Dlg := TOpenDialog.Create(FForm);
  try
    Dlg.Filter := 'YAML files (*.yml;*.yaml)|*.yml;*.yaml|All files (*.*)|*.*';
    if Dlg.Execute then
    begin
      SL := TStringList.Create;
      try
        SL.LoadFromFile(Dlg.FileName);
        FYamlMemo.Text := SL.Text;
        YamlFormatBtnClick(Sender);
      finally
        SL.Free;
      end;
    end;
  finally
    Dlg.Free;
  end;
end;

procedure TMangoHudNextUiHelper.YamlExportBtnClick(Sender: TObject);
var
  Dlg: TSaveDialog;
  SL: TStringList;
begin
  Dlg := TSaveDialog.Create(FForm);
  try
    Dlg.Filter := 'YAML files (*.yml)|*.yml|All files (*.*)|*.*';
    Dlg.DefaultExt := 'yml';
    Dlg.FileName := 'MangoHud.yml';
    if Dlg.Execute then
    begin
      SL := TStringList.Create;
      try
        SL.Text := FYamlMemo.Text;
        SL.SaveToFile(Dlg.FileName);
      finally
        SL.Free;
      end;
    end;
  finally
    Dlg.Free;
  end;
end;

procedure TMangoHudNextUiHelper.YamlSyncBlacklistBtnClick(Sender: TObject);
var
  BLFile: string;
  SL: TStringList;
begin
  BLFile := TConfigManager.GetBlacklistFile;
  SL := TStringList.Create;
  try
    if FileExists(BLFile) then
      SL.LoadFromFile(BLFile);
    SyncClassicBlacklistToNext(SL);
  finally
    SL.Free;
  end;
end;

procedure TMangoHudNextUiHelper.UpdateTheme;
var
  IsDark: Boolean;
  CardBg, InputBg, TxtClr: TColor;

  procedure StyleBtnList(const Btns: array of TBitBtn; CustomBg: TColor = clNone);
  var
    i: Integer;
    Bg: TColor;
  begin
    for i := Low(Btns) to High(Btns) do
      if Assigned(Btns[i]) then
      begin
        if CustomBg <> clNone then Bg := CustomBg
        else Bg := InputBg;
        StyleNextBitBtn(Btns[i], TxtClr, Bg);
      end;
  end;

begin
  IsDark := CurrentTheme = tmDark;
  if IsDark then
  begin
    CardBg := DARK_CARD_BG;
    InputBg := DARK_INPUT_BG;
    TxtClr := clWhite;
  end
  else
  begin
    CardBg := LighterBackgroundColor;
    InputBg := LightButtonColor;
    TxtClr := clBlack;
  end;

  if Assigned(FMangoNextTabSheet) then
    FMangoNextTabSheet.Color := IfThen(IsDark, DARK_TAB_BG, LightBackgroundColor);
  if Assigned(FTabOverview) then FTabOverview.Color := IfThen(IsDark, DARK_TAB_BG, LightBackgroundColor);
  if Assigned(FTabPresets) then FTabPresets.Color := IfThen(IsDark, DARK_TAB_BG, LightBackgroundColor);
  if Assigned(FTabEditor) then FTabEditor.Color := IfThen(IsDark, DARK_TAB_BG, LightBackgroundColor);
  if Assigned(FTabMetrics) then FTabMetrics.Color := IfThen(IsDark, DARK_TAB_BG, LightBackgroundColor);
  if Assigned(FTabRawYaml) then FTabRawYaml.Color := IfThen(IsDark, DARK_TAB_BG, LightBackgroundColor);
  if Assigned(FHeaderPanel) then
    FHeaderPanel.Color := CardBg;
  if Assigned(FSubPageControl) then
    ApplyTabBarStyleSheet(FSubPageControl, IsDark);

  if Assigned(FInstallCard) then FInstallCard.Color := CardBg;
  if Assigned(FGlobalCard) then FGlobalCard.Color := CardBg;
  if Assigned(FDBusCard) then FDBusCard.Color := CardBg;
  if Assigned(FStatsCard) then FStatsCard.Color := CardBg;
  if Assigned(FCsvCard) then FCsvCard.Color := CardBg;
  if Assigned(FHotkeysFilterCard) then FHotkeysFilterCard.Color := CardBg;
  if Assigned(FOverviewScroll) then
  begin
    FOverviewScroll.Color := IfThen(IsDark, DARK_TAB_BG, LightBackgroundColor);
    StyleNextScrollBar(FOverviewScroll, IsDark);
  end;
  if Assigned(FEditorBottomBar) then FEditorBottomBar.Color := CardBg;
  if Assigned(FYamlToolbar) then FYamlToolbar.Color := CardBg;

  StyleLabel(FHeaderTitleLbl, lrCardTitle);
  StyleLabel(FHeaderStatusLbl, lrMutedHint);
  StyleLabel(FInstallSummaryLbl, lrHighlight);
  StyleLabel(FLayerDetailLbl, lrControlLabel);
  StyleLabel(FEnvDStatusLbl, lrControlLabel);
  StyleLabel(FSystemdStatusLbl, lrMutedHint);
  StyleLabel(FDBusStatusLbl, lrMutedHint);
  StyleLabel(FStatsStateLbl, lrMutedHint);
  StyleLabel(FCsvStatusLbl, lrMutedHint);
  StyleLabel(FPresetDescLbl, lrMutedHint);
  StyleLabel(FUnverifiedWarnLbl, lrMutedHint);
  StyleLabel(FMetricDetailLbl, lrMutedHint);

  StyleNextCheckBox(FSyncSystemdCheck);
  StyleNextCheckBox(FRememberFocusCheck);
  StyleNextCheckBox(FNoDisplayCheck);
  StyleNextCheckBox(FBenchmarkCheck);
  StyleNextCheckBox(FLogHwCsvCheck);
  StyleNextCheckBox(FLogFrameCsvCheck);
  StyleNextCheckBox(FDesktopBlacklistCheck);
  StyleNextCheckBox(FAllowlistOnlyCheck);
  StyleNextCheckBox(FIncludeUnverifiedCheck);
  StyleNextCheckBox(FIncludeUnverifiedStatsCheck);
  StyleNextInput(FProfileNameEdit);
  StyleNextInput(FMetricSearchEdit);
  StyleNextInput(FMetricCatCombo);
  StyleNextInput(FMetricAvailCombo);
  StyleNextInput(FFpsLimitSpin);
  StyleNextInput(FFontSizeSpin);
  StyleNextInput(FHudPositionCombo);
  StyleNextInput(FLogDirEdit);
  StyleNextInput(FLogHwIntervalSpin);
  StyleNextInput(FLogDurationSpin);
  StyleNextInput(FSensorAvgWindowSpin);
  StyleNextInput(FHotkeyToggleHudEdit);
  StyleNextInput(FHotkeyTogglePosEdit);
  StyleNextInput(FHotkeyToggleLogEdit);
  StyleNextInput(FHotkeyResetStatsEdit);
  StyleNextInput(FHotkeyResetSensorsEdit);
  StyleNextInput(FHotkeyResetFpsEdit);
  StyleNextInput(FHotkeyPauseStatsEdit);
  StyleNextInput(FHotkeyReloadCfgEdit);

  StyleNextListBox(FPresetListBox, IsDark);
  StyleNextListBox(FProfileListBox, IsDark);
  StyleNextMemo(FClientsMemo, IsDark, 'rgb(38,46,72)');
  StyleNextMemo(FBlacklistMemo, IsDark, 'rgb(38,46,72)');
  StyleNextMemo(FAllowlistMemo, IsDark, 'rgb(38,46,72)');
  StyleNextMemo(FAliasesMemo, IsDark, 'rgb(38,46,72)');
  StyleNextMemo(FYamlMemo, IsDark, 'rgb(18,22,32)');
  if Assigned(FYamlMemo) and IsDark then
    FYamlMemo.Color := $00201612;
  StyleNextListBox(FDiagListBox, IsDark);

  if Assigned(FMetricGrid) then
  begin
    FMetricGrid.Color := IfThen(IsDark, CardBg, clWhite);
    FMetricGrid.FixedColor := IfThen(IsDark, InputBg, $00EAEAEA);
    FMetricGrid.Font.Color := TxtClr;
    FMetricGrid.GridLineColor := IfThen(IsDark, DARK_CARD_BORDER, $00D0D0D0);
    StyleNextScrollBar(FMetricGrid, IsDark);
  end;

  if Assigned(FProfileNoticePanel) then
  begin
    FProfileNoticePanel.Color := IfThen(IsDark, $001A2433, $00DDF4FF);
    FProfileNoticeLbl.Font.Color := IfThen(IsDark, $0066CCFF, $00104080);
  end;
  if Assigned(FGapsPanel) then
  begin
    FGapsPanel.Color := IfThen(IsDark, $001A2433, $00DDF4FF);
    FGapsLbl.Font.Color := IfThen(IsDark, $0066CCFF, $00104080);
  end;

  StyleBtnList([
    FHeaderSaveBtn, FHeaderPreviewBtn,
    FActivateNextBtn, FActivateClassicBtn, FDisableGlobalBtn, FFixConflictBtn,
    FRefreshDBusBtn, FToggleHudBtn, FHideHudBtn, FShowHudBtn,
    FApplyHudPosBtn, FCycleHudPosBtn, FReloadCfgDBusBtn,
    FApplyFpsLimitBtn, FApplyFontSizeBtn, FApplyBoolOptsBtn,
    FPauseAllStatsBtn, FResumeAllStatsBtn, FPauseSensorsBtn, FResumeSensorsBtn,
    FPauseBenchBtn, FResumeBenchBtn, FResetAllStatsBtn, FResetSensorsBtn, FResetFpsBtn,
    FStartLoggingBtn, FStopLoggingBtn, FToggleLoggingBtn, FApplyCsvConfigBtn,
    FApplyOptionsCardBtn,
    FApplyPresetBtn, FApplyAndPreviewPresetBtn,
    FSaveProfileBtn, FApplyProfileBtn, FDeleteProfileBtn,
    FEditorSaveBtn, FEditorRevertBtn,
    FMetricRefreshBtn, FMetricPickerBtn, FMetricAddToEditorBtn, FMetricCopyRefBtn,
    FDiscoverSensorsBtn, FToggleSensorSelectBtn,
    FYamlReloadBtn, FYamlValidateBtn, FYamlFormatBtn, FYamlSaveBtn,
    FYamlRollbackBtn, FYamlImportBtn, FYamlExportBtn, FYamlSyncBlacklistBtn
  ]);

  UpdateBackendPillVisuals;
  if Assigned(FLayoutEditor) then
    FLayoutEditor.UpdateTheme;
end;

procedure TMangoHudNextUiHelper.Reflow(AContentW, AContentH: Integer);
var
  CardW, HdrW, RightX: Integer;
begin
  CardW := Max(560, AContentW - 36);
  if Assigned(FInstallCard) then FInstallCard.Width := CardW;
  if Assigned(FGlobalCard) then FGlobalCard.Width := CardW;
  if Assigned(FDBusCard) then FDBusCard.Width := CardW;
  if Assigned(FStatsCard) then FStatsCard.Width := CardW;
  if Assigned(FCsvCard) then FCsvCard.Width := CardW;
  if Assigned(FHotkeysFilterCard) then FHotkeysFilterCard.Width := CardW;

  HdrW := Max(560, AContentW);
  if Assigned(FHeaderPanel) and (FHeaderPanel.ClientWidth > 320) then
    HdrW := FHeaderPanel.ClientWidth;
  RightX := HdrW - 10;
  if Assigned(FHeaderPreviewBtn) then
  begin
    FHeaderPreviewBtn.SetBounds(Max(620, RightX - 88), 9, 88, 28);
    RightX := FHeaderPreviewBtn.Left - 6;
  end;
  if Assigned(FHeaderSaveBtn) then
  begin
    FHeaderSaveBtn.SetBounds(Max(518, RightX - 96), 9, 96, 28);
    RightX := FHeaderSaveBtn.Left - 10;
  end;
  if Assigned(FHeaderNextBtn) then
  begin
    FHeaderNextBtn.SetBounds(Max(386, RightX - 126), 9, 126, 28);
    RightX := FHeaderNextBtn.Left - 4;
  end;
  if Assigned(FHeaderClassicBtn) then
    FHeaderClassicBtn.SetBounds(Max(296, RightX - 86), 9, 86, 28);

  if Assigned(FLayoutEditor) then
    FLayoutEditor.Reflow(AContentW, AContentH);
end;

end.
