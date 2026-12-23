unit MainForm;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, Buttons,
  ExtCtrls, Menus, ActnList, LCLType, LMessages,
  // After StdCtrls: the labels underline their access keys only while Alt
  // is held
  AccessKeyLabel,
  TimerLogic, PowerActions, AppSettings, Countdown, WarningForm,
  MiniForm;

type

  { TfrmMain }

  TfrmMain = class(TForm)
    actAbout: TAction;
    actAddTime: TAction;
    actMini: TAction;
    actOptions: TAction;
    alMain: TActionList;
    btnCountdown: TSpeedButton;
    btnPreset15m: TSpeedButton;
    btnPreset1h: TSpeedButton;
    btnPreset2h: TSpeedButton;
    btnPreset30m: TSpeedButton;
    btnPreset4h: TSpeedButton;
    btnSetTime: TSpeedButton;
    bvlStatus: TBevel;
    btnStart: TButton;
    cbAction: TComboBox;
    edtHour: TEdit;
    edtMinute: TEdit;
    edtSecond: TEdit;
    lblAbout: TLabel;
    lblAddTime: TLabel;
    lblColon1: TLabel;
    lblColon2: TLabel;
    lblHours: TLabel;
    lblMini: TLabel;
    lblMinutes: TLabel;
    lblOptions: TLabel;
    lblSeconds: TLabel;
    lblStatus: TLabel;
    miAddTime: TMenuItem;
    miClose: TMenuItem;
    miSeparatorBottom: TMenuItem;
    miSeparatorTop: TMenuItem;
    miShow: TMenuItem;
    miStop: TMenuItem;
    miTimeLeft: TMenuItem;
    pmTray: TPopupMenu;
    pnlFocusHolder: TPanel;
    pnlPresets: TPanel;
    pnlStatus: TPanel;
    shpModeFrame: TShape;
    shpModeMark: TShape;
    tmrCountdown: TTimer;
    tmrStatus: TTimer;
    trayIcon: TTrayIcon;
    procedure actAboutExecute(Sender: TObject);
    procedure actAddTimeExecute(Sender: TObject);
    procedure actMiniExecute(Sender: TObject);
    procedure actOptionsExecute(Sender: TObject);
    procedure btnStartClick(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormWindowStateChange(Sender: TObject);
    procedure lblAboutClick(Sender: TObject);
    procedure lblAddTimeClick(Sender: TObject);
    procedure lblMiniClick(Sender: TObject);
    procedure miAddTimeClick(Sender: TObject);
    procedure lblOptionsClick(Sender: TObject);
    procedure miCloseClick(Sender: TObject);
    procedure miShowClick(Sender: TObject);
    procedure miStopClick(Sender: TObject);
    procedure pmTrayClose(Sender: TObject);
    procedure pmTrayPopup(Sender: TObject);
    procedure ModeButtonClick(Sender: TObject);
    procedure PresetClick(Sender: TObject);
    procedure TimeFieldExit(Sender: TObject);
    procedure TimeFieldKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure TimeFieldKeyPress(Sender: TObject; var Key: Char);
    procedure TimeFieldMouseWheel(Sender: TObject; Shift: TShiftState;
      WheelDelta: Integer; MousePos: TPoint; var Handled: Boolean);
    procedure tmrCountdownTimer(Sender: TObject);
    procedure tmrStatusTimer(Sender: TObject);
    procedure trayIconClick(Sender: TObject);
  protected
    procedure WMActivate(var Message: TLMActivate); message LM_ACTIVATE;
  private
    FClockMode: Boolean;
    FCountdown: TCountdown;
    // Created when the countdown first warns
    FWarning: TfrmWarning;
    // Created when the mini view is first opened
    FMini: TfrmMini;
    { The countdown's length for the progress on the taskbar button: the
      seconds left when it started, plus the time added since. }
    FTotalSeconds: Integer;
    // The seconds left that the progress shows, -1 for none yet
    FProgressSeconds: Integer;
    // Between the tray menu's OnPopup and OnClose
    FTrayMenuOpen: Boolean;
    // What the mouse wheel has turned over the time fields short of a step
    FWheelAccumulated: Integer;
    { The settings as loaded, or as last changed in the Options dialog, with
      the position the mini view had when it was last hidden. CurrentSettings
      adds the current position of the window and, while it shows, of the mini
      view. }
    FSettings: TAppSettings;
    function FieldMax(AEdit: TEdit): Integer;
    function NextTimeField(AEdit: TEdit): TEdit;
    function ReadTimeFields: TTimeParts;
    procedure WriteTimeFields(const AParts: TTimeParts);
    procedure ResetTimeFields;
    procedure StepField(AEdit: TEdit; ADelta: Integer);
    procedure UpdateModeMark;
    procedure MarkPreset(const AEntered: TTimeParts);
    procedure ApplySettings;
    procedure ShowOptions;
    procedure RestoreWindowPosition(const ASettings: TAppSettings);
    function CurrentSettings: TAppSettings;
    procedure SaveCurrentSettings;
    procedure AppEndSession(Sender: TObject);
    function SelectedAction: TPowerAction;
    procedure SetInputsEnabled(AEnabled: Boolean);
    procedure StartCountdown;
    procedure CountdownChange(Sender: TObject);
    procedure CountdownWarn(Sender: TObject);
    function WarningDetail: string;
    procedure WarningCancelCountdown(Sender: TObject);
    procedure WarningPostpone(Sender: TObject);
    procedure PostponeCountdown(ASeconds: Integer);
    procedure UpdateAddTimeCaptions;
    procedure AddTime;
    procedure ShowRemaining(ANow: TDateTime; ATicks: QWord);
    procedure UpdateIdleStatus;
    procedure SetStatusText(const AText: string);
    procedure RunAction(AAction: TPowerAction);
    procedure SetTrayHint(const AHint: string);
    procedure SetTrayTimeLeft(ASeconds: Integer);
    procedure SetWindowTitle(const ATitle: string);
    function MiniShown: Boolean;
    procedure PlaceMini;
    procedure StoreMiniPosition(var ASettings: TAppSettings);
    procedure MiniAddTime(Sender: TObject);
    procedure MiniStopCountdown(Sender: TObject);
    procedure MiniRestore(Sender: TObject);
    procedure HideToTray;
    procedure HideWindow;
    procedure RestoreWindow;
  end;

var
  frmMain: TfrmMain;

implementation

uses
  AppInfo, AboutForm, OptionsForm, TimeFields, TaskbarProgress;

{$R *.lfm}

const
  { How far the mini view is from the edges of the screen until it is
    dragged, at 96 DPI }
  MiniMargin = 12;

resourcestring
  rsStart = 'Start';
  rsStop = 'Stop';
  rsConfirm = 'Confirm';
  rsConfirmClose = 'If you close this application the selected action will not be performed.'
    + LineEnding + 'Are you sure you want to continue?';
  rsConfirmZeroTime = 'No time entered, the selected action will be performed immediately.'
    + LineEnding + 'Continue?';
  // After the reason why the selected action can't run
  rsStartAnyway = 'Start anyway?';
  rsSaveSettingsFailed = 'The settings could not be saved.';
  // Under the warning's countdown
  rsEndedDuringSleep = 'The time passed while the computer was asleep.';
  // Application title, action, remaining time
  rsTrayHintRunning = '%s - %s after %s';
  // Minutes; the link in the status bar, with its access key (Alt+M)
  rsAddTimeLink = '+%d &min';
  // Minutes, more than one; the tray menu's item
  rsAddTimeMenu = 'Add %d minutes';
  rsAddOneMinuteMenu = 'Add 1 minute';

{ TfrmMain }

procedure TfrmMain.FormCreate(Sender: TObject);
begin
  // The title and the tray hint in the form file are only what the designer
  // shows
  Caption := AppTitle;
  trayIcon.Hint := AppTitle;
  FClockMode := btnSetTime.Down;
  UpdateModeMark;
  trayIcon.Icon.Assign(Application.Icon);
  FCountdown := TCountdown.Create;
  FCountdown.OnChange := @CountdownChange;
  FCountdown.OnRunAction := @RunAction;
  FCountdown.OnWarn := @CountdownWarn;
  Application.AddOnEndSessionHandler(@AppEndSession);
  // Without an active control the form would focus the hour field. The
  // empty, zero-size panel holds the focus instead, so nothing looks
  // selected until the user clicks a control or presses Tab; it is no tab
  // stop, so Tab goes on to the hour field.
  ActiveControl := pnlFocusHolder;
  // Filled from PowerActions so that ItemIndex always equals
  // Ord(TPowerAction).
  FillPowerActionList(cbAction.Items);
  FSettings := LoadSettings;
  ApplySettings;
  UpdateAddTimeCaptions;
  RestoreWindowPosition(FSettings);
  UpdateIdleStatus;
end;

procedure TfrmMain.FormDestroy(Sender: TObject);
begin
  Application.RemoveOnEndSessionHandler(@AppEndSession);
  FCountdown.Free;
end;

{ Esc stops a running countdown. It can't be the Cancel key of the Start
  button, which would also start a countdown on Esc while idle. }
procedure TfrmMain.FormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  // The links underline their access keys while Alt is held
  if Key = VK_MENU then
    RepaintAccessKeys(Self);
  if (Key = VK_ESCAPE) and FCountdown.Running then
  begin
    FCountdown.Stop;
    Key := 0;
  end;
end;

procedure TfrmMain.FormKeyUp(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if Key = VK_MENU then
    RepaintAccessKeys(Self);
end;

{ Alt may have been released in another window, e.g. after Alt+Tab or in
  the dialog that Alt+O opened, so the links are drawn again whenever the
  window is activated or deactivated. }
procedure TfrmMain.WMActivate(var Message: TLMActivate);
begin
  inherited;
  RepaintAccessKeys(Self);
end;

procedure TfrmMain.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  SaveCurrentSettings;
end;

procedure TfrmMain.ApplySettings;
begin
  cbAction.ItemIndex := Ord(FSettings.DefaultAction);
  ResetTimeFields;
end;

{ The settings apply on OK, as the main window would have changed with
  them: a new default action is selected and a new default delay resets
  the time fields. A setting that didn't change changes nothing, so a time
  the user has typed stays. }
procedure TfrmMain.ShowOptions;
var
  Edited: TAppSettings;
  DelayChanged: Boolean;
begin
  Edited := FSettings;
  if not EditSettings(Self, Edited) then
    Exit;
  if Edited.DefaultAction <> FSettings.DefaultAction then
    cbAction.ItemIndex := Ord(Edited.DefaultAction);
  DelayChanged := Edited.DefaultDelayHours <> FSettings.DefaultDelayHours;
  FSettings := Edited;
  if DelayChanged then
    ResetTimeFields;
  UpdateAddTimeCaptions;
  // Saved right away, so the change doesn't depend on the window being
  // closed normally. The user has just changed something, so a failure is
  // reported here; elsewhere saving stays silent.
  if not SaveSettings(CurrentSettings) then
    MessageDlg(AppTitle, rsSaveSettingsFailed, mtError, [mbOK], 0);
end;

{ A stored position is only used if the form would be on a monitor there,
  e.g. not after a second monitor was disconnected. }
function IsOnMonitor(AForm: TForm; ALeft, ATop: Integer): Boolean;
begin
  Result := Screen.MonitorFromRect(Rect(ALeft, ATop, ALeft + AForm.Width,
    ATop + AForm.Height), mdNull) <> nil;
end;

procedure TfrmMain.RestoreWindowPosition(const ASettings: TAppSettings);
begin
  if not (ASettings.RememberWindowPos and ASettings.HasWindowPos) then
    Exit;
  if not IsOnMonitor(Self, ASettings.WindowLeft, ASettings.WindowTop) then
    Exit;
  Position := poDesigned;
  Left := ASettings.WindowLeft;
  Top := ASettings.WindowTop;
end;

function TfrmMain.CurrentSettings: TAppSettings;
begin
  Result := FSettings;
  // RestoredLeft/Top are the normal window bounds, also while the window
  // is minimized (where Left/Top would be off-screen).
  Result.HasWindowPos := True;
  Result.WindowLeft := RestoredLeft;
  Result.WindowTop := RestoredTop;
  StoreMiniPosition(Result);
end;

procedure TfrmMain.SaveCurrentSettings;
begin
  SaveSettings(CurrentSettings);
end;

{ Windows is ending the session: shutting down, restarting or signing out,
  started by the user, not by Power Timer. The LCL closes no forms then,
  it only runs the end-session handlers, and the process ends after them,
  so FormClose wouldn't save the settings. }
procedure TfrmMain.AppEndSession(Sender: TObject);
begin
  SaveCurrentSettings;
end;

procedure TfrmMain.actOptionsExecute(Sender: TObject);
begin
  ShowOptions;
end;

procedure TfrmMain.actAboutExecute(Sender: TObject);
begin
  ShowAbout(Self);
end;

{ The links in the status bar are labels: they can't take the keyboard
  focus, so their actions give them the shortcuts Alt+O, Alt+A and, while
  a countdown runs, Alt+M and Alt+V. }
procedure TfrmMain.lblOptionsClick(Sender: TObject);
begin
  actOptions.Execute;
end;

procedure TfrmMain.lblAboutClick(Sender: TObject);
begin
  actAbout.Execute;
end;

procedure TfrmMain.lblAddTimeClick(Sender: TObject);
begin
  actAddTime.Execute;
end;

procedure TfrmMain.lblMiniClick(Sender: TObject);
begin
  actMini.Execute;
end;

procedure TfrmMain.actAddTimeExecute(Sender: TObject);
begin
  AddTime;
end;

procedure TfrmMain.miAddTimeClick(Sender: TObject);
begin
  AddTime;
end;

procedure TfrmMain.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  if FCountdown.Running then
    CanClose := MessageDlg(rsConfirm, rsConfirmClose,
      mtConfirmation, [mbYes, mbNo], 0) = mrYes;
end;

function TfrmMain.FieldMax(AEdit: TEdit): Integer;
begin
  if AEdit = edtHour then
    Result := MaxHour
  else if AEdit = edtMinute then
    Result := MaxMinute
  else
    Result := MaxSecond;
end;

{ The field after AEdit, nil after the seconds. }
function TfrmMain.NextTimeField(AEdit: TEdit): TEdit;
begin
  if AEdit = edtHour then
    Result := edtMinute
  else if AEdit = edtMinute then
    Result := edtSecond
  else
    Result := nil;
end;

function TfrmMain.ReadTimeFields: TTimeParts;
begin
  Result := MakeTimeParts(
    ParseTimeField(edtHour.Text, MaxHour),
    ParseTimeField(edtMinute.Text, MaxMinute),
    ParseTimeField(edtSecond.Text, MaxSecond));
end;

procedure TfrmMain.WriteTimeFields(const AParts: TTimeParts);
begin
  edtHour.Text := FormatTimeField(AParts.Hours);
  edtMinute.Text := FormatTimeField(AParts.Minutes);
  edtSecond.Text := FormatTimeField(AParts.Seconds);
end;

procedure TfrmMain.ResetTimeFields;
begin
  if FClockMode then
    WriteTimeFields(DefaultClockTime(Now, FSettings.DefaultDelayHours))
  else
    WriteTimeFields(DefaultCountdown(FSettings.DefaultDelayHours));
end;

function TfrmMain.SelectedAction: TPowerAction;
begin
  Result := PowerActionFromIndex(cbAction.ItemIndex);
end;

{ The selected mode has the accent mark on its left and its text in the
  accent color; the other one stays a plain flat button, so it still looks
  clickable. While the mode can't be changed, the mark is grey. }
procedure TfrmMain.UpdateModeMark;
var
  Selected, Other: TSpeedButton;
  MarkColor: TColor;
begin
  if FClockMode then
  begin
    Selected := btnSetTime;
    Other := btnCountdown;
  end
  else
  begin
    Selected := btnCountdown;
    Other := btnSetTime;
  end;
  shpModeMark.Top := Selected.Top;
  Selected.Font.Color := clHighlight;
  Other.Font.Color := clBtnText;
  if Selected.Enabled then
    MarkColor := clHighlight
  else
    MarkColor := clGrayText;
  shpModeMark.Brush.Color := MarkColor;
  shpModeMark.Pen.Color := MarkColor;
end;

procedure TfrmMain.ModeButtonClick(Sender: TObject);
begin
  if FClockMode = btnSetTime.Down then
    Exit;
  FClockMode := btnSetTime.Down;
  UpdateModeMark;
  ResetTimeFields;
  UpdateIdleStatus;
end;

{ A preset only fills the time fields: with its duration or, in At time
  mode, with the time that long from now. Its minutes are its Tag. }
procedure TfrmMain.PresetClick(Sender: TObject);
var
  Minutes: Integer;
begin
  Minutes := (Sender as TSpeedButton).Tag;
  if FClockMode then
    WriteTimeFields(ClockTimeAfter(Now, Minutes))
  else
    WriteTimeFields(SecondsToTimeParts(Minutes * SecondsPerMinute));
  // The button doesn't take the focus. In a time field that has it, the
  // caret would be left before two digits, where typing does nothing.
  if ActiveControl is TEdit then
    TEdit(ActiveControl).SelectAll;
  UpdateIdleStatus;
end;

{ In Countdown mode the preset whose duration the time fields show is
  pressed, however it got there. In At time mode none is: the clock moves
  on, so the fields wouldn't match for long. A click has already pressed or
  released its button by itself, which this corrects. }
procedure TfrmMain.MarkPreset(const AEntered: TTimeParts);
var
  I: Integer;
  Preset: TSpeedButton;
begin
  for I := 0 to pnlPresets.ControlCount - 1 do
  begin
    Preset := pnlPresets.Controls[I] as TSpeedButton;
    Preset.Down := not FClockMode
      and (TimePartsToSeconds(AEntered) = Preset.Tag * SecondsPerMinute);
  end;
end;

procedure TfrmMain.TimeFieldExit(Sender: TObject);
var
  Edit: TEdit;
begin
  // While running, the field shows the time left or the end time
  if FCountdown.Running then
    Exit;
  Edit := Sender as TEdit;
  Edit.Text := FormatTimeField(ParseTimeField(Edit.Text, FieldMax(Edit)));
end;

{ Shared by the arrow keys and the mouse wheel, which also turns over a
  field without the focus: its text isn't selected then. }
procedure TfrmMain.StepField(AEdit: TEdit; ADelta: Integer);
begin
  AEdit.Text := FormatTimeField(StepTimeField(
    ParseTimeField(AEdit.Text, FieldMax(AEdit)), ADelta, FieldMax(AEdit)));
  if AEdit.Focused then
    AEdit.SelectAll;
end;

procedure TfrmMain.TimeFieldKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
var
  Delta: Integer;
begin
  // The fields are read-only while running, but this sets their text
  // itself
  if FCountdown.Running then
    Exit;
  case Key of
    VK_UP: Delta := 1;
    VK_DOWN: Delta := -1;
  else
    Exit;
  end;
  StepField(Sender as TEdit, Delta);
  Key := 0;
end;

procedure TfrmMain.TimeFieldMouseWheel(Sender: TObject; Shift: TShiftState;
  WheelDelta: Integer; MousePos: TPoint; var Handled: Boolean);
var
  Steps: Integer;
begin
  Handled := True;
  // As the arrow keys: a read-only field gets the wheel too
  if FCountdown.Running then
    Exit;
  Steps := WheelSteps(FWheelAccumulated, WheelDelta);
  if Steps <> 0 then
    StepField(Sender as TEdit, Steps);
end;

{ Only digits that fit are typed. The digit that completes the hours or the
  minutes moves on to the next field, so typing 0130 gives 01:30. }
procedure TfrmMain.TimeFieldKeyPress(Sender: TObject; var Key: Char);
var
  Edit, NextEdit: TEdit;
  NewText: string;
begin
  if FCountdown.Running then
  begin
    Key := #0;
    Exit;
  end;
  Edit := Sender as TEdit;
  if Key in ['0'..'9'] then
  begin
    NewText := ApplyKeyToText(Edit.Text, Edit.SelStart, Edit.SelLength, Key);
    NextEdit := NextTimeField(Edit);
    if not IsValidTimeFieldText(NewText, FieldMax(Edit)) then
      Key := #0
    else if (NextEdit <> nil) and CompletesTimeField(Edit.Text,
      Edit.SelStart, Edit.SelLength, Key, FieldMax(Edit)) then
    begin
      // The edit inserts the key only after this event, so the digit is put
      // in here, before the focus moves on
      Edit.Text := NewText;
      Key := #0;
      NextEdit.SetFocus;
      NextEdit.SelectAll;
    end;
  end
  else if Key >= ' ' then
    Key := #0; // only digits; backspace and Ctrl shortcuts pass through
end;

procedure TfrmMain.btnStartClick(Sender: TObject);
begin
  if FCountdown.Running then
    FCountdown.Stop
  else
    StartCountdown;
end;

{ The time fields become read-only rather than disabled, which Windows
  would draw greyed out, so the time stays readable while it counts down.
  They also leave the tab order. }
procedure TfrmMain.SetInputsEnabled(AEnabled: Boolean);
begin
  btnCountdown.Enabled := AEnabled;
  btnSetTime.Enabled := AEnabled;
  edtHour.ReadOnly := not AEnabled;
  edtHour.TabStop := AEnabled;
  edtMinute.ReadOnly := not AEnabled;
  edtMinute.TabStop := AEnabled;
  edtSecond.ReadOnly := not AEnabled;
  edtSecond.TabStop := AEnabled;
  pnlPresets.Enabled := AEnabled;
  // A disabled speed button greys its caption by itself only when its font
  // is exactly the system font
  if AEnabled then
    pnlPresets.Font.Color := clBtnText
  else
    pnlPresets.Font.Color := clGrayText;
  cbAction.Enabled := AEnabled;
  actOptions.Enabled := AEnabled;
  actAbout.Enabled := AEnabled;
  // While running, the links that add time and open the mini view take the
  // place of Options and About in the status bar
  lblOptions.Visible := AEnabled;
  lblAbout.Visible := AEnabled;
  actAddTime.Enabled := not AEnabled;
  lblAddTime.Visible := not AEnabled;
  actMini.Enabled := not AEnabled;
  lblMini.Visible := not AEnabled;
  UpdateModeMark;
end;

procedure TfrmMain.StartCountdown;
var
  Entered: TTimeParts;
  Mode: TCountdownMode;
  Reason: string;
begin
  Entered := ReadTimeFields;
  WriteTimeFields(Entered);

  // Right away rather than when the countdown ends, also before a zero
  // countdown runs the action. Yes starts anyway, in case the check is
  // wrong on some computer.
  Reason := PowerActionUnavailableReason(SelectedAction);
  if (Reason <> '') and (MessageDlg(rsConfirm, Reason + LineEnding
    + rsStartAnyway, mtWarning, [mbYes, mbNo], 0, mbNo) <> mrYes) then
    Exit;

  if FClockMode then
    Mode := cmClockTime
  else
    Mode := cmCountdown;
  if FSettings.WarnBeforeAction then
    FCountdown.WarnSeconds := WarnSeconds
  else
    FCountdown.WarnSeconds := 0;
  if FCountdown.Start(Mode, Entered, SelectedAction, Now, GetTickCount64) then
    Exit;

  // Nothing to wait for (00:00:00 in Countdown mode): run the action now
  if FSettings.WarnZeroTime and (MessageDlg(rsConfirm, rsConfirmZeroTime,
    mtConfirmation, [mbYes, mbNo], 0) <> mrYes) then
    Exit;
  RunAction(SelectedAction);
end;

{ Called whenever the countdown starts or stops, also when it ends, before
  the action runs. }
procedure TfrmMain.CountdownChange(Sender: TObject);
begin
  if FCountdown.Running then
  begin
    // While running, the countdown timer updates the status text
    tmrStatus.Enabled := False;
    SetInputsEnabled(False);
    // A read-only field keeps the focus, and its text would stay selected
    // while it counts down. The window may be hidden in the tray.
    if ((ActiveControl = edtHour) or (ActiveControl = edtMinute)
      or (ActiveControl = edtSecond)) and btnStart.CanFocus then
      ActiveControl := btnStart;
    btnStart.Caption := rsStop;
    // Enter starts a countdown but doesn't stop it by accident
    btnStart.Default := False;
    // The tray menu shows the time left, can stop it and add time
    miTimeLeft.Visible := True;
    miSeparatorTop.Visible := True;
    miStop.Visible := True;
    miAddTime.Visible := True;
    miSeparatorBottom.Visible := True;
    FTotalSeconds := FCountdown.RemainingSeconds(Now, GetTickCount64);
    FProgressSeconds := -1;
    ShowRemaining(Now, GetTickCount64);
    tmrCountdown.Enabled := True;
  end
  else
  begin
    tmrCountdown.Enabled := False;
    // However the countdown ended: stopped, cancelled or run
    if FWarning <> nil then
      FWarning.Hide;
    // Show what was entered again, not the time left in Countdown mode
    WriteTimeFields(FCountdown.Entered);
    SetInputsEnabled(True);
    btnStart.Caption := rsStart;
    btnStart.Default := True;
    miTimeLeft.Visible := False;
    miSeparatorTop.Visible := False;
    miStop.Visible := False;
    miAddTime.Visible := False;
    miSeparatorBottom.Visible := False;
    SetTrayHint(AppTitle);
    SetWindowTitle(AppTitle);
    ClearTaskbarProgress(Handle);
    UpdateIdleStatus;
    tmrStatus.Enabled := True;
    // Without the countdown, the strip has nothing to show
    if MiniShown then
      RestoreWindow;
  end;
end;

{ WarnSeconds before the end, unless the warning is turned off in the
  options or the countdown is no longer than that. Also on waking, whatever
  the options say, when the end passed while the computer was asleep: the
  action then runs WakeGraceSeconds later, and the warning says why. }
procedure TfrmMain.CountdownWarn(Sender: TObject);
begin
  if FWarning = nil then
  begin
    FWarning := TfrmWarning.Create(Self);
    FWarning.OnCancelCountdown := @WarningCancelCountdown;
    FWarning.OnPostpone := @WarningPostpone;
    UpdateAddTimeCaptions;
  end;
  FWarning.ShowWarning(PowerActionName(FCountdown.Action),
    FCountdown.RemainingSeconds(Now, GetTickCount64), WarningDetail);
end;

{ The line under the warning's countdown, '' for none. }
function TfrmMain.WarningDetail: string;
begin
  if FCountdown.EndedDuringSleep then
    Result := rsEndedDuringSleep
  else
    Result := '';
end;

procedure TfrmMain.WarningCancelCountdown(Sender: TObject);
begin
  FCountdown.Stop;
end;

procedure TfrmMain.WarningPostpone(Sender: TObject);
begin
  PostponeCountdown(FSettings.AddMinutes * SecondsPerMinute);
end;

{ The captions that name how much time adding time adds, as set in the
  options. }
procedure TfrmMain.UpdateAddTimeCaptions;
begin
  lblAddTime.Caption := Format(rsAddTimeLink, [FSettings.AddMinutes]);
  if FSettings.AddMinutes = 1 then
    miAddTime.Caption := rsAddOneMinuteMenu
  else
    miAddTime.Caption := Format(rsAddTimeMenu, [FSettings.AddMinutes]);
  if FWarning <> nil then
    FWarning.SetPostponeMinutes(FSettings.AddMinutes);
  if FMini <> nil then
    FMini.SetAddMinutes(FSettings.AddMinutes);
end;

{ From the status bar's link, the tray menu and the mini view, as from the
  warning. }
procedure TfrmMain.AddTime;
begin
  if FCountdown.Running then
    PostponeCountdown(FSettings.AddMinutes * SecondsPerMinute);
end;

{ The warning comes back WarnSeconds before the new end. }
procedure TfrmMain.PostponeCountdown(ASeconds: Integer);
begin
  FCountdown.Postpone(ASeconds);
  Inc(FTotalSeconds, ASeconds);
  if FWarning <> nil then
    FWarning.Hide;
  ShowRemaining(Now, GetTickCount64);
end;

{ Countdown mode counts down in the time fields. At time mode keeps showing
  the clock time it ends at, so a clock time is never replaced by a
  duration; the time left is in the status text. }
procedure TfrmMain.ShowRemaining(ANow: TDateTime; ATicks: QWord);
var
  Seconds: Integer;
  EndTime: TDateTime;
  ClockMode: Boolean;
  H, M, S, MS: Word;
begin
  Seconds := FCountdown.RemainingSeconds(ANow, ATicks);
  EndTime := FCountdown.EndTime(ANow, ATicks);
  ClockMode := FCountdown.Mode = cmClockTime;
  if ClockMode then
  begin
    DecodeTime(EndTime, H, M, S, MS);
    WriteTimeFields(MakeTimeParts(H, M, S));
  end
  else
    WriteTimeFields(SecondsToFieldParts(Seconds));
  SetStatusText(CountdownStatus(skRunning, PowerActionName(FCountdown.Action),
    ANow, EndTime, Seconds, ClockMode and (FCountdown.Entered.Seconds <> 0),
    DefaultFormatSettings));
  // The taskbar button and Alt+Tab show the title too
  SetWindowTitle(CountdownTitle(AppTitle, PowerActionName(FCountdown.Action),
    Seconds));
  SetTrayHint(Format(rsTrayHintRunning, [AppTitle,
    PowerActionName(SelectedAction), FormatRemaining(Seconds)]));
  SetTrayTimeLeft(Seconds);
  // With every change, since Windows drops it when the taskbar button is
  // created again, e.g. after the window comes back from the tray
  if Seconds <> FProgressSeconds then
  begin
    FProgressSeconds := Seconds;
    if Seconds < FTotalSeconds then
      SetTaskbarProgress(Handle, FTotalSeconds - Seconds, FTotalSeconds)
    else
      SetTaskbarProgress(Handle, 0, FTotalSeconds);
  end;
  if (FWarning <> nil) and FWarning.Visible then
    FWarning.ShowWarning(PowerActionName(FCountdown.Action), Seconds,
      WarningDetail);
  if MiniShown then
    FMini.ShowTime(PowerActionName(FCountdown.Action), Seconds);
end;

{ Before Start: when the action would run if started now in Countdown mode,
  or when it runs in At time mode, which says "tomorrow" once the entered
  time has passed today, so a typo such as 14:00 for 15:00 shows. The time
  is in the user's short time format; At time mode adds the seconds when
  they aren't zero. Also marks the preset that matches the fields. }
procedure TfrmMain.UpdateIdleStatus;
var
  Entered: TTimeParts;
  NowTime, Target: TDateTime;
  Seconds: Integer;
begin
  Entered := ReadTimeFields;
  MarkPreset(Entered);
  NowTime := Now;
  if FClockMode then
  begin
    Target := NextOccurrence(NowTime, Entered);
    SetStatusText(CountdownStatus(skClockIdle,
      PowerActionName(SelectedAction), NowTime, Target,
      SecondsUntil(NowTime, Target), Entered.Seconds <> 0,
      DefaultFormatSettings));
  end
  else
  begin
    Seconds := TimePartsToSeconds(Entered);
    SetStatusText(CountdownStatus(skCountdownIdle,
      PowerActionName(SelectedAction), NowTime,
      NowTime + Seconds / SecondsPerDay, Seconds, False,
      DefaultFormatSettings));
  end;
end;

procedure TfrmMain.SetStatusText(const AText: string);
begin
  // Only on change: the timers fire several times per second
  if lblStatus.Caption <> AText then
    lblStatus.Caption := AText;
end;

{ While idle, the status text follows typing, the mode, the action and the
  clock, and the marked preset follows typing. }
procedure TfrmMain.tmrStatusTimer(Sender: TObject);
begin
  UpdateIdleStatus;
end;

procedure TfrmMain.SetTrayHint(const AHint: string);
begin
  // Only on change: updating a visible tray icon is not free and the
  // countdown timer fires several times per second.
  if trayIcon.Hint <> AHint then
    trayIcon.Hint := AHint;
end;

procedure TfrmMain.SetWindowTitle(const ATitle: string);
begin
  // Only on change, as the tray hint
  if Caption <> ATitle then
    Caption := ATitle;
end;

{$IFDEF WINDOWS}
{ user32.dll is one of the known DLLs, which Windows always loads from the
  system directory, so it can stay imported. }
function FindWindowA(lpClassName, lpWindowName: PChar): HWND; stdcall;
  external 'user32.dll';
function InvalidateRect(hWnd: HWND; lpRect: Pointer;
  bErase: LongBool): LongBool; stdcall; external 'user32.dll';
{$ENDIF}

{ Windows doesn't promise to repaint an open menu when an item's text
  changes, so the open menu's window, of the class #32768, is invalidated:
  it repaints from the menu's current texts. Only called while the tray
  menu is open, which captures the mouse, so the open menu is that one. }
procedure RepaintOpenMenu;
{$IFDEF WINDOWS}
var
  Menu: HWND;
begin
  Menu := FindWindowA('#32768', nil);
  // A 0 handle would repaint every window on the screen
  if Menu <> 0 then
    InvalidateRect(Menu, nil, False);
end;
{$ELSE}
begin
end;
{$ENDIF}

{ The tray menu's first line, while running. The countdown timer keeps
  firing while the menu is open, so it counts down there too. }
procedure TfrmMain.SetTrayTimeLeft(ASeconds: Integer);
var
  TimeLeft: string;
begin
  TimeLeft := TrayTimeLeft(PowerActionName(FCountdown.Action), ASeconds);
  // Only on change: the countdown timer fires several times per second
  if miTimeLeft.Caption = TimeLeft then
    Exit;
  miTimeLeft.Caption := TimeLeft;
  if FTrayMenuOpen then
    RepaintOpenMenu;
end;

{ Fired before the menu opens, so its first line is never stale. }
procedure TfrmMain.pmTrayPopup(Sender: TObject);
begin
  if FCountdown.Running then
    SetTrayTimeLeft(FCountdown.RemainingSeconds(Now, GetTickCount64));
  FTrayMenuOpen := True;
end;

procedure TfrmMain.pmTrayClose(Sender: TObject);
begin
  FTrayMenuOpen := False;
end;

function TfrmMain.MiniShown: Boolean;
begin
  Result := (FMini <> nil) and FMini.Visible;
end;

{ Where the strip was last or, the first time or when that is on no monitor
  any more, at the bottom right of the work area of the main window's
  monitor. }
procedure TfrmMain.PlaceMini;
var
  MainMonitor: TMonitor;
  Area: TRect;
  PPI: Integer;
begin
  if FSettings.HasMiniPos
    and IsOnMonitor(FMini, FSettings.MiniLeft, FSettings.MiniTop) then
  begin
    FMini.Left := FSettings.MiniLeft;
    FMini.Top := FSettings.MiniTop;
    Exit;
  end;
  MainMonitor := Screen.MonitorFromWindow(Handle);
  Area := MainMonitor.WorkareaRect;
  // The strip gets the size it has with that monitor's DPI only when it
  // shows there
  PPI := MainMonitor.PixelsPerInch;
  FMini.Left := Area.Right - MulDiv(MiniMargin, PPI, 96)
    - MulDiv(FMini.Width, PPI, FMini.PixelsPerInch);
  FMini.Top := Area.Bottom - MulDiv(MiniMargin, PPI, 96)
    - MulDiv(FMini.Height, PPI, FMini.PixelsPerInch);
end;

{ Only while the strip shows: once it is hidden, its position is in
  FSettings. }
procedure TfrmMain.StoreMiniPosition(var ASettings: TAppSettings);
begin
  if not MiniShown then
    Exit;
  ASettings.HasMiniPos := True;
  ASettings.MiniLeft := FMini.Left;
  ASettings.MiniTop := FMini.Top;
end;

{ Swaps the main window for the strip; RestoreWindow swaps them back. The
  tray icon stays when it is there: Alt+V also works in the warning, while
  the main window is in the tray. }
procedure TfrmMain.actMiniExecute(Sender: TObject);
begin
  // Alt+V also works in the strip itself
  if not FCountdown.Running or MiniShown then
    Exit;
  if FMini = nil then
  begin
    FMini := TfrmMini.Create(Self);
    FMini.OnAddTime := @MiniAddTime;
    FMini.OnStopCountdown := @MiniStopCountdown;
    FMini.OnRestore := @MiniRestore;
    UpdateAddTimeCaptions;
  end;
  FMini.ShowTime(PowerActionName(FCountdown.Action),
    FCountdown.RemainingSeconds(Now, GetTickCount64));
  PlaceMini;
  // First, so that Windows doesn't activate another program's window when
  // the main window hides
  FMini.Show;
  HideWindow;
end;

procedure TfrmMain.MiniAddTime(Sender: TObject);
begin
  AddTime;
end;

procedure TfrmMain.MiniStopCountdown(Sender: TObject);
begin
  FCountdown.Stop;
end;

procedure TfrmMain.MiniRestore(Sender: TObject);
begin
  RestoreWindow;
end;

procedure TfrmMain.FormWindowStateChange(Sender: TObject);
begin
  if (WindowState = wsMinimized) and FSettings.MinimizeToTray then
    HideToTray;
end;

procedure TfrmMain.HideToTray;
begin
  trayIcon.Show;
  HideWindow;
end;

procedure TfrmMain.HideWindow;
begin
  // Hide the restored window rather than keeping a hidden minimized one,
  // so it reappears at its normal position.
  WindowState := wsNormal;
  Hide;
end;

{ From the tray and from the mini view. The strip is hidden only here, so
  the program is never left without a window. }
procedure TfrmMain.RestoreWindow;
begin
  Show;
  WindowState := wsNormal;
  Application.BringToFront;
  trayIcon.Hide;
  StoreMiniPosition(FSettings);
  if FMini <> nil then
    FMini.Hide;
end;

procedure TfrmMain.trayIconClick(Sender: TObject);
begin
  RestoreWindow;
end;

procedure TfrmMain.miShowClick(Sender: TObject);
begin
  RestoreWindow;
end;

{ As Stop in the window: the window stays in the tray, unless the mini view
  shows. }
procedure TfrmMain.miStopClick(Sender: TObject);
begin
  if FCountdown.Running then
    FCountdown.Stop;
end;

procedure TfrmMain.miCloseClick(Sender: TObject);
begin
  Close;
end;

procedure TfrmMain.tmrCountdownTimer(Sender: TObject);
var
  NowTime: TDateTime;
  Ticks: QWord;
begin
  NowTime := Now;
  Ticks := GetTickCount64;
  FCountdown.Tick(NowTime, Ticks);
  if FCountdown.Running then
    ShowRemaining(NowTime, Ticks);
end;

procedure TfrmMain.RunAction(AAction: TPowerAction);
var
  Error: string;
begin
  // Shutting down, restarting and signing out may end the process without
  // the form being closed normally, so save the settings first.
  SaveCurrentSettings;
  if not ExecutePowerAction(AAction, FSettings.ForceActions, Error) then
    MessageDlg(AppTitle, Error, mtError, [mbOK], 0);
end;

end.
