unit TimeFieldsTests;

{$mode objfpc}{$H+}

interface

uses
  fpcunit, testregistry, TimerLogic, TimeFields;

type

  TTimeFieldsTests = class(TTestCase)
  published
    procedure ParseTimeField_ParsesDigits;
    procedure ParseTimeField_InvalidTextIsZero;
    procedure ParseTimeField_ClampsToMax;
    procedure FormatTimeField_PadsToTwoDigits;
    procedure StepTimeField_WrapsAround;
    procedure StepTimeField_SeveralSteps;
    procedure WheelSteps_OneStepPerNotch;
    procedure WheelSteps_SumsSmallDeltas;
    procedure WheelSteps_OppositeDeltasCancelOut;
    procedure IsValidTimeFieldText_AcceptsOnlyTwoDigitsInRange;
    procedure ApplyKeyToText_InsertsAtCaret;
    procedure ApplyKeyToText_ReplacesSelection;
    procedure ApplyKeyToText_Backspace;
    procedure ApplyKeyToText_IgnoresOtherControlKeys;
    procedure CompletesTimeField_SecondDigitAtTheEnd;
    procedure CompletesTimeField_OneDigit;
    procedure CompletesTimeField_CaretBeforeAnotherDigit;
    procedure CompletesTimeField_InvalidText;
    procedure CompletesTimeField_OtherKeys;
  end;

implementation

procedure TTimeFieldsTests.ParseTimeField_ParsesDigits;
begin
  AssertEquals(7, ParseTimeField('07', MaxHour));
  AssertEquals(23, ParseTimeField('23', MaxHour));
  AssertEquals(5, ParseTimeField(' 5 ', MaxMinute));
end;

procedure TTimeFieldsTests.ParseTimeField_InvalidTextIsZero;
begin
  AssertEquals(0, ParseTimeField('', MaxHour));
  AssertEquals(0, ParseTimeField('ab', MaxHour));
  AssertEquals(0, ParseTimeField('-5', MaxHour));
  AssertEquals(0, ParseTimeField('1.5', MaxHour));
  AssertEquals(0, ParseTimeField('99999999999999', MaxHour));
end;

procedure TTimeFieldsTests.ParseTimeField_ClampsToMax;
begin
  AssertEquals(23, ParseTimeField('24', MaxHour));
  AssertEquals(59, ParseTimeField('99', MaxSecond));
end;

procedure TTimeFieldsTests.FormatTimeField_PadsToTwoDigits;
begin
  AssertEquals('00', FormatTimeField(0));
  AssertEquals('05', FormatTimeField(5));
  AssertEquals('23', FormatTimeField(23));
end;

procedure TTimeFieldsTests.StepTimeField_WrapsAround;
begin
  AssertEquals(6, StepTimeField(5, 1, MaxHour));
  AssertEquals(0, StepTimeField(23, 1, MaxHour));
  AssertEquals(23, StepTimeField(0, -1, MaxHour));
  AssertEquals(59, StepTimeField(0, -1, MaxMinute));
  AssertEquals(0, StepTimeField(59, 1, MaxSecond));
end;

procedure TTimeFieldsTests.StepTimeField_SeveralSteps;
begin
  AssertEquals(8, StepTimeField(5, 3, MaxHour));
  AssertEquals(1, StepTimeField(22, 3, MaxHour));
  AssertEquals(58, StepTimeField(1, -3, MaxMinute));
end;

procedure TTimeFieldsTests.WheelSteps_OneStepPerNotch;
var
  Accumulated: Integer;
begin
  Accumulated := 0;
  AssertEquals(1, WheelSteps(Accumulated, 120));
  AssertEquals(-1, WheelSteps(Accumulated, -120));
  AssertEquals(2, WheelSteps(Accumulated, 240));
  AssertEquals('Nothing left over', 0, Accumulated);
end;

procedure TTimeFieldsTests.WheelSteps_SumsSmallDeltas;
var
  Accumulated: Integer;
begin
  Accumulated := 0;
  AssertEquals(0, WheelSteps(Accumulated, 60));
  AssertEquals(1, WheelSteps(Accumulated, 60));
  AssertEquals(0, WheelSteps(Accumulated, -50));
  AssertEquals(-1, WheelSteps(Accumulated, -100));
  AssertEquals('The rest is kept', -30, Accumulated);
  AssertEquals(-1, WheelSteps(Accumulated, -90));
end;

procedure TTimeFieldsTests.WheelSteps_OppositeDeltasCancelOut;
var
  Accumulated: Integer;
begin
  Accumulated := 0;
  AssertEquals(0, WheelSteps(Accumulated, 60));
  AssertEquals(0, WheelSteps(Accumulated, -60));
  AssertEquals('Nothing left over', 0, Accumulated);
end;

procedure TTimeFieldsTests.IsValidTimeFieldText_AcceptsOnlyTwoDigitsInRange;
begin
  AssertTrue(IsValidTimeFieldText('', MaxHour));
  AssertTrue(IsValidTimeFieldText('2', MaxHour));
  AssertTrue(IsValidTimeFieldText('23', MaxHour));
  AssertTrue(IsValidTimeFieldText('59', MaxMinute));
  AssertFalse(IsValidTimeFieldText('24', MaxHour));
  AssertFalse(IsValidTimeFieldText('60', MaxMinute));
  AssertFalse(IsValidTimeFieldText('123', MaxMinute));
  AssertFalse(IsValidTimeFieldText('1a', MaxMinute));
  AssertFalse(IsValidTimeFieldText('-1', MaxMinute));
end;

procedure TTimeFieldsTests.ApplyKeyToText_InsertsAtCaret;
begin
  AssertEquals('12', ApplyKeyToText('1', 1, 0, '2'));
  AssertEquals('21', ApplyKeyToText('1', 0, 0, '2'));
end;

procedure TTimeFieldsTests.ApplyKeyToText_ReplacesSelection;
begin
  AssertEquals('3', ApplyKeyToText('12', 0, 2, '3'));
  AssertEquals('13', ApplyKeyToText('12', 1, 1, '3'));
end;

procedure TTimeFieldsTests.ApplyKeyToText_Backspace;
begin
  AssertEquals('1', ApplyKeyToText('12', 2, 0, #8));
  AssertEquals('12', ApplyKeyToText('12', 0, 0, #8));
  AssertEquals('', ApplyKeyToText('12', 0, 2, #8));
end;

procedure TTimeFieldsTests.ApplyKeyToText_IgnoresOtherControlKeys;
begin
  AssertEquals('12', ApplyKeyToText('12', 1, 0, #3));
  AssertEquals('12', ApplyKeyToText('12', 1, 0, #13));
end;

procedure TTimeFieldsTests.CompletesTimeField_SecondDigitAtTheEnd;
begin
  AssertTrue(CompletesTimeField('0', 1, 0, '1', MaxHour));
  AssertTrue(CompletesTimeField('2', 1, 0, '3', MaxHour));
  AssertTrue(CompletesTimeField('5', 1, 0, '9', MaxMinute));
  AssertTrue('Over the second digit',
    CompletesTimeField('12', 1, 1, '3', MaxHour));
  AssertTrue('Caret past the end',
    CompletesTimeField('0', 5, 0, '1', MaxHour));
end;

procedure TTimeFieldsTests.CompletesTimeField_OneDigit;
begin
  AssertFalse(CompletesTimeField('', 0, 0, '5', MaxHour));
  AssertFalse('Over both digits',
    CompletesTimeField('12', 0, 2, '3', MaxHour));
end;

procedure TTimeFieldsTests.CompletesTimeField_CaretBeforeAnotherDigit;
begin
  AssertFalse(CompletesTimeField('5', 0, 0, '1', MaxHour));
  AssertFalse('Over the first digit',
    CompletesTimeField('15', 0, 1, '2', MaxMinute));
end;

procedure TTimeFieldsTests.CompletesTimeField_InvalidText;
begin
  AssertFalse(CompletesTimeField('2', 1, 0, '5', MaxHour));
  AssertFalse(CompletesTimeField('6', 1, 0, '0', MaxMinute));
  AssertFalse('A third digit',
    CompletesTimeField('12', 2, 0, '3', MaxMinute));
end;

procedure TTimeFieldsTests.CompletesTimeField_OtherKeys;
begin
  AssertFalse(CompletesTimeField('1', 1, 0, 'a', MaxHour));
  AssertFalse(CompletesTimeField('1', 1, 0, ' ', MaxHour));
  // Backspace, and Ctrl+C, which leaves the two digits as they are
  AssertFalse(CompletesTimeField('12', 2, 0, #8, MaxHour));
  AssertFalse(CompletesTimeField('12', 1, 0, #3, MaxHour));
end;

initialization
  RegisterTest(TTimeFieldsTests);

end.
