unit MiniForm;

{ The mini view: a small strip above all other windows that takes the place
  of the main window while a countdown runs. It shows the time left, with
  +10 min, or the minutes set in the options, Stop, and a button back to
  the full window. It has no title bar, so it is dragged by its background
  or its text. What the buttons do is up to the main form. }

{$mode objfpc}{$H+}

interface

uses
  Classes, Forms, Controls, StdCtrls, ExtCtrls;

type

  { TfrmMini }

  TfrmMini = class(TForm)
    btnAdd: TButton;
    btnRestore: TButton;
    btnStop: TButton;
    lblAction: TLabel;
    lblTime: TLabel;
    pnlFocusHolder: TPanel;
    procedure btnAddClick(Sender: TObject);
    procedure btnRestoreClick(Sender: TObject);
    procedure btnStopClick(Sender: TObject);
    procedure DragMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure FormPaint(Sender: TObject);
    procedure FormShow(Sender: TObject);
  private
    FOnAddTime: TNotifyEvent;
    FOnRestore: TNotifyEvent;
    FOnStopCountdown: TNotifyEvent;
  public
    { The minutes +10 min adds, for its caption: '+15 min' for 15. }
    procedure SetAddMinutes(AMinutes: Integer);
    { Sets the text, e.g. 'Shut down in 00:42:17'. }
    procedure ShowTime(const AActionName: string; ASeconds: Integer);
    { Fired by +10 min, which is to add the minutes given to
      SetAddMinutes. }
    property OnAddTime: TNotifyEvent read FOnAddTime write FOnAddTime;
    { Fired by Stop, which stops the countdown. }
    property OnStopCountdown: TNotifyEvent read FOnStopCountdown
      write FOnStopCountdown;
    { Fired by the arrow button and when the strip is closed, e.g. with
      Alt+F4: the full window is to come back and the strip to be hidden. }
    property OnRestore: TNotifyEvent read FOnRestore write FOnRestore;
  end;

implementation

uses
  {$IFDEF WINDOWS}
  Windows,
  {$ENDIF}
  SysUtils, Graphics, AppInfo, TimerLogic;

{$R *.lfm}

resourcestring
  // Action; the time left follows in a label of its own
  rsActionIn = '%s in';
  // Minutes
  rsAddTime = '+%d min';

{ TfrmMini }

procedure TfrmMini.FormCreate(Sender: TObject);
begin
  // The title and the texts in the form file are only what the designer
  // shows
  Caption := AppTitle;
  SetAddMinutes(DefaultAddMinutes);
end;

{ The empty, zero-size panel holds the focus, so nothing looks selected
  and no key presses a button until the user presses Tab. Set on every
  show: a click on a button the last time gave that button the focus. }
procedure TfrmMini.FormShow(Sender: TObject);
begin
  ActiveControl := pnlFocusHolder;
end;

{ The frame, which a window without a border doesn't have. }
procedure TfrmMini.FormPaint(Sender: TObject);
begin
  Canvas.Pen.Color := clBtnShadow;
  Canvas.Brush.Style := bsClear;
  Canvas.Rectangle(ClientRect);
end;

procedure TfrmMini.SetAddMinutes(AMinutes: Integer);
begin
  btnAdd.Caption := Format(rsAddTime, [AMinutes]);
end;

procedure TfrmMini.ShowTime(const AActionName: string; ASeconds: Integer);
var
  ActionText, TimeText: string;
begin
  ActionText := Format(rsActionIn, [AActionName]);
  TimeText := FormatDuration(ASeconds);
  // Only on change: the countdown timer fires several times per second
  if lblAction.Caption <> ActionText then
    lblAction.Caption := ActionText;
  if lblTime.Caption <> TimeText then
    lblTime.Caption := TimeText;
end;

{ Pressing the left button on the background or the text moves the strip as
  if it were its title bar: Windows itself drags it until the button is
  released. }
procedure TfrmMini.DragMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  if Button <> mbLeft then
    Exit;
  {$IFDEF WINDOWS}
  // The LCL has captured the mouse for the click
  Windows.ReleaseCapture;
  Windows.SendMessage(Handle, WM_NCLBUTTONDOWN, HTCAPTION, 0);
  {$ENDIF}
end;

procedure TfrmMini.btnAddClick(Sender: TObject);
begin
  if Assigned(FOnAddTime) then
    FOnAddTime(Self);
end;

procedure TfrmMini.btnStopClick(Sender: TObject);
begin
  if Assigned(FOnStopCountdown) then
    FOnStopCountdown(Self);
end;

procedure TfrmMini.btnRestoreClick(Sender: TObject);
begin
  if Assigned(FOnRestore) then
    FOnRestore(Self);
end;

{ The full window comes back, or the program would be left without a
  window. The countdown goes on. }
procedure TfrmMini.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  CloseAction := caHide;
  if Assigned(FOnRestore) then
    FOnRestore(Self);
end;

end.
