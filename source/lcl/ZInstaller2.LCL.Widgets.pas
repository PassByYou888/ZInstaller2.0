{
  ZInstaller2.0 - Lazarus / FPC custom painted widgets for themed LCL interfaces.
  Copyright (C) 2026 PassByYou888 (lao zhang)
  Licensed under the GNU General Public License v3.0 or later.
  See LICENSE and THIRD_PARTY_NOTICES.md in the repository root.
}

{$IFDEF FPC}
  {$MODE DELPHI}{$H+}{$CODEPAGE UTF8}
{$ENDIF}

unit ZInstaller2.LCL.Widgets;

interface

uses
  SysUtils, Classes, Types, Graphics, Controls, LCLType,
  ZInstaller2.LCL.Theme;

type
  TZButtonStyle = (zbPrimary, zbSecondary, zbGhost);

  TZPaintPanel = class(TCustomControl)
  public
    BehindColor: TColor;
    FillColor: TColor;
    FillColor2: TColor;
    BorderColor: TColor;
    BorderWidth: Integer;
    Radius: Integer;
    constructor Create(AOwner: TComponent); override;
    procedure Paint; override;
  end;

  TZFlatButton = class(TCustomControl)
  private
    FFill: TColor;
    FHover: TColor;
    FPress: TColor;
    FBorder: TColor;
    FText: TColor;
    FDisabledFill: TColor;
    FDisabledText: TColor;
    FRadius: Integer;
    FHovering: Boolean;
    FPressing: Boolean;
    FCaption: string;
    procedure SetCaption(const Value: string);
  protected
    procedure MouseEnter; override;
    procedure MouseLeave; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure SetEnabled(Value: Boolean); override;
  public
    BehindColor: TColor;
    constructor Create(AOwner: TComponent); override;
    procedure Configure(AStyle: TZButtonStyle; const ATheme: TZTheme; const ABgColor: TColor);
    property Caption: string read FCaption write SetCaption;
    procedure Paint; override;
  end;

  TZProgressBar = class(TCustomControl)
  public
    BehindColor: TColor;
    TrackColor: TColor;
    FillColor: TColor;
    FillColor2: TColor;
    TextColor: TColor;
    Radius: Integer;
    Value: Integer;
    ShowText: Boolean;
    constructor Create(AOwner: TComponent); override;
    procedure Paint; override;
  end;

  TZTag = class(TCustomControl)
  public
    BehindColor: TColor;
    FillColor: TColor;
    BorderColor: TColor;
    TextColor: TColor;
    DotColor: TColor;
    Radius: Integer;
    FCaption: string;
    constructor Create(AOwner: TComponent); override;
    procedure SetCaption(const Value: string);
    procedure Paint; override;
  end;

  TZHeroHeader = class(TCustomControl)
  public
    ThemeData: TZTheme;
    Title: string;
    Subtitle: string;
    Badge: string;
    Meta: string;
    constructor Create(AOwner: TComponent); override;
    procedure SetThemeData(const ATheme: TZTheme);
    procedure SetContent(const ATitle, ASubtitle, ABadge, AMeta: string);
    procedure Paint; override;
  end;

  TZStepList = class(TCustomControl)
  public
    BehindColor: TColor;
    AccentColor: TColor;
    AccentSoftColor: TColor;
    AccentTextColor: TColor;
    TextColor: TColor;
    MutedColor: TColor;
    LineColor: TColor;
    TitleFontName: string;
    BodyFontName: string;
    StepCount: Integer;
    ActiveStep: Integer;
    StepTitles: array[0..5] of string;
    StepDescs: array[0..5] of string;
    constructor Create(AOwner: TComponent); override;
    procedure SetStep(Index: Integer; const ATitle, ADesc: string);
    procedure SetActive(Value: Integer);
    procedure Paint; override;
  end;

  TZCheckBox = class(TCustomControl)
  private
    FCaption: string;
    FChecked: Boolean;
    FOnChange: TNotifyEvent;
    FHover: Boolean;
    procedure SetChecked(Value: Boolean);
    procedure SetCaption(const Value: string);
  protected
    procedure MouseEnter; override;
    procedure MouseLeave; override;
    procedure Click; override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure SetEnabled(Value: Boolean); override;
  public
    BehindColor: TColor;
    BoxColor: TColor;
    BorderColor: TColor;
    CheckColor: TColor;
    TextColor: TColor;
    DisabledTextColor: TColor;
    Radius: Integer;
    constructor Create(AOwner: TComponent); override;
    property Checked: Boolean read FChecked write SetChecked;
    property Caption: string read FCaption write SetCaption;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    procedure Paint; override;
  end;

implementation

constructor TZPaintPanel.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  BehindColor := clNone;
  FillColor := clWhite;
  FillColor2 := clNone;
  BorderColor := clNone;
  BorderWidth := 0;
  Radius := 0;
  ControlStyle := ControlStyle + [csOpaque];
end;

procedure TZPaintPanel.Paint;
var
  R: TRect;
begin
  R := ClientRect;
  if FillColor2 <> clNone then
    DrawGradient(Canvas, R, FillColor, FillColor2, True)
  else
  begin
    Canvas.Brush.Style := bsSolid;
    Canvas.Pen.Style := psClear;
    Canvas.Brush.Color := FillColor;
    Canvas.FillRect(R);
  end;
  if (Radius > 0) or (BorderWidth > 0) then
    DrawRoundedPanel(Canvas, R, Radius, FillColor, BorderColor, BorderWidth, BehindColor);
end;

constructor TZFlatButton.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  TabStop := True;
  Cursor := crHandPoint;
  Width := 110;
  Height := 40;
  FRadius := 10;
  BehindColor := clNone;
  FFill := clGray;
  FHover := clSilver;
  FPress := clGray;
  FBorder := clGray;
  FText := clBlack;
  FDisabledFill := clGray;
  FDisabledText := clGray;
  Font.Name := 'Microsoft YaHei UI';
  Font.Size := 10;
  Font.Style := [fsBold];
  ControlStyle := ControlStyle + [csOpaque];
end;

procedure TZFlatButton.Configure(AStyle: TZButtonStyle; const ATheme: TZTheme; const ABgColor: TColor);
begin
  BehindColor := ABgColor;
  FRadius := ATheme.Radius;
  if FRadius > 14 then
    FRadius := 12;
  case AStyle of
    zbPrimary:
      begin
        FFill := ATheme.Accent;
        FHover := BlendColor(ATheme.Accent, clWhite, 16);
        FPress := BlendColor(ATheme.Accent, clBlack, 20);
        FBorder := BlendColor(ATheme.Accent, clBlack, 12);
        FText := ATheme.AccentText;
        FDisabledFill := BlendColor(ATheme.ProgressTrack, ATheme.Card, 30);
        FDisabledText := ATheme.TextMuted;
      end;
    zbSecondary:
      begin
        FFill := ATheme.ButtonBg;
        FHover := ATheme.ButtonHover;
        FPress := ATheme.ButtonPressed;
        FBorder := ATheme.ButtonBorder;
        FText := ATheme.ButtonText;
        FDisabledFill := BlendColor(ATheme.ButtonBg, ATheme.Background, 30);
        FDisabledText := ATheme.TextMuted;
      end;
    zbGhost:
      begin
        FFill := ATheme.Card;
        FHover := ATheme.ButtonHover;
        FPress := ATheme.ButtonPressed;
        FBorder := ATheme.CardBorder;
        FText := ATheme.Text;
        FDisabledFill := ATheme.Card;
        FDisabledText := ATheme.TextMuted;
      end;
  end;
  Invalidate;
end;

procedure TZFlatButton.SetCaption(const Value: string);
begin
  if FCaption <> Value then
  begin
    FCaption := Value;
    Invalidate;
  end;
end;

procedure TZFlatButton.SetEnabled(Value: Boolean);
begin
  inherited SetEnabled(Value);
  if not Value then
  begin
    FHovering := False;
    FPressing := False;
  end;
  Invalidate;
end;

procedure TZFlatButton.MouseEnter;
begin
  FHovering := True;
  Invalidate;
  inherited MouseEnter;
end;

procedure TZFlatButton.MouseLeave;
begin
  FHovering := False;
  FPressing := False;
  Invalidate;
  inherited MouseLeave;
end;

procedure TZFlatButton.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  if (Button = mbLeft) and Enabled then
  begin
    FPressing := True;
    if CanFocus then
      SetFocus;
    Invalidate;
  end;
end;

procedure TZFlatButton.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  Fire: Boolean;
begin
  inherited MouseUp(Button, Shift, X, Y);
  Fire := FPressing and (Button = mbLeft) and Enabled and
    (X >= 0) and (Y >= 0) and (X < Width) and (Y < Height);
  FPressing := False;
  Invalidate;
  if Fire then
    Click;
end;

procedure TZFlatButton.KeyDown(var Key: Word; Shift: TShiftState);
begin
  inherited KeyDown(Key, Shift);
  if Enabled and ((Key = VK_SPACE) or (Key = VK_RETURN)) then
  begin
    Click;
    Key := 0;
  end;
end;

procedure TZFlatButton.Paint;
var
  Bg, Border, Txt: TColor;
  R: TRect;
  TX, TY: Integer;
begin
  R := ClientRect;
  Canvas.Brush.Style := bsSolid;
  Canvas.Pen.Style := psClear;
  if BehindColor <> clNone then
  begin
    Canvas.Brush.Color := BehindColor;
    Canvas.FillRect(R);
  end;
  if not Enabled then
  begin
    Bg := FDisabledFill;
    Border := BlendColor(FDisabledFill, FDisabledText, 30);
    Txt := FDisabledText;
  end
  else if FPressing then
  begin
    Bg := FPress;
    Border := FPress;
    Txt := FText;
  end
  else if FHovering then
  begin
    Bg := FHover;
    Border := BlendColor(FHover, FText, 16);
    Txt := FText;
  end
  else
  begin
    Bg := FFill;
    Border := FBorder;
    Txt := FText;
  end;
  DrawRoundedPanel(Canvas, R, FRadius, Bg, Border, 1, BehindColor);
  Canvas.Brush.Style := bsClear;
  Canvas.Font.Assign(Font);
  Canvas.Font.Color := Txt;
  TX := (Width - Canvas.TextWidth(FCaption)) div 2;
  TY := (Height - Canvas.TextHeight(FCaption)) div 2;
  Canvas.TextOut(TX, TY, FCaption);
  if Focused and Enabled then
  begin
    Canvas.Pen.Style := psSolid;
    Canvas.Pen.Width := 1;
    Canvas.Pen.Color := BlendColor(Bg, Txt, 55);
    Canvas.Brush.Style := bsClear;
    Canvas.RoundRect(3, 3, Width - 3, Height - 3, 8, 8);
  end;
end;

constructor TZProgressBar.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  BehindColor := clNone;
  TrackColor := clGray;
  FillColor := clTeal;
  FillColor2 := clTeal;
  TextColor := clBlack;
  Radius := 8;
  Value := 0;
  ShowText := False;
  Height := 16;
  ControlStyle := ControlStyle + [csOpaque];
end;

procedure TZProgressBar.Paint;
var
  R: TRect;
  V, FillW: Integer;
  Rad: Integer;
begin
  R := ClientRect;
  Canvas.Brush.Style := bsSolid;
  Canvas.Pen.Style := psClear;
  if BehindColor <> clNone then
  begin
    Canvas.Brush.Color := BehindColor;
    Canvas.FillRect(R);
  end;
  Rad := Radius;
  if Rad > Height div 2 then
    Rad := Height div 2;
  DrawRoundedPanel(Canvas, R, Rad, TrackColor, clNone, 0, BehindColor);
  V := Value;
  if V < 0 then
    V := 0
  else if V > 100 then
    V := 100;
  if V > 0 then
  begin
    FillW := (Width * V) div 100;
    if FillW < 2 then
      FillW := 2;
    if FillW > Width then
      FillW := Width;
    DrawRoundedPanel(Canvas, Rect(0, 0, FillW, Height), Rad, FillColor,
      BlendColor(FillColor, FillColor2, 35), 1, clNone);
  end;
  if ShowText then
  begin
    Canvas.Brush.Style := bsClear;
    Canvas.Font.Name := 'Microsoft YaHei UI';
    Canvas.Font.Size := 9;
    Canvas.Font.Style := [fsBold];
    Canvas.Font.Color := TextColor;
    Canvas.TextOut((Width - Canvas.TextWidth(IntToStr(V) + '%')) div 2,
      (Height - Canvas.TextHeight('100%')) div 2, IntToStr(V) + '%');
  end;
end;

constructor TZTag.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  BehindColor := clNone;
  FillColor := clGray;
  BorderColor := clNone;
  TextColor := clWhite;
  DotColor := clNone;
  Radius := 9;
  Height := 26;
  Width := 110;
  Font.Name := 'Microsoft YaHei UI';
  Font.Size := 9;
  Font.Style := [fsBold];
  ControlStyle := ControlStyle + [csOpaque];
end;

procedure TZTag.SetCaption(const Value: string);
begin
  if FCaption <> Value then
  begin
    FCaption := Value;
    Invalidate;
  end;
end;

procedure TZTag.Paint;
var
  R: TRect;
  TX: Integer;
  DotR: TRect;
begin
  R := ClientRect;
  Canvas.Brush.Style := bsSolid;
  Canvas.Pen.Style := psClear;
  if BehindColor <> clNone then
  begin
    Canvas.Brush.Color := BehindColor;
    Canvas.FillRect(R);
  end;
  DrawRoundedPanel(Canvas, R, Radius, FillColor, BorderColor, 1, BehindColor);
  Canvas.Font.Assign(Font);
  Canvas.Font.Color := TextColor;
  if DotColor <> clNone then
  begin
    Canvas.Brush.Color := DotColor;
    Canvas.Pen.Style := psClear;
    DotR := Rect(10, (Height - 7) div 2, 17, (Height - 7) div 2 + 7);
    Canvas.Ellipse(DotR);
    TX := 24;
  end
  else
    TX := 12;
  Canvas.Brush.Style := bsClear;
  Canvas.TextOut(TX, (Height - Canvas.TextHeight(FCaption)) div 2, FCaption);
end;

constructor TZHeroHeader.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ThemeData := GetTheme(ztMidnight);
  Title := 'ZInstaller 2.0';
  Subtitle := '';
  Badge := 'Z INSTALLER 2.0';
  Meta := 'Lazarus + FPC';
  ControlStyle := ControlStyle + [csOpaque];
  Height := 156;
end;

procedure TZHeroHeader.SetThemeData(const ATheme: TZTheme);
begin
  ThemeData := ATheme;
  Invalidate;
end;

procedure TZHeroHeader.SetContent(const ATitle, ASubtitle, ABadge, AMeta: string);
begin
  Title := ATitle;
  Subtitle := ASubtitle;
  Badge := ABadge;
  Meta := AMeta;
  Invalidate;
end;

procedure TZHeroHeader.Paint;
var
  R, BR, CR: TRect;
  I, CX, CY, Rad, X, Y, PrevY: Integer;
  LineC, SoftC, WaterC: TColor;
  S: string;
begin
  R := ClientRect;
  DrawGradient(Canvas, R, ThemeData.HeaderFrom, ThemeData.HeaderTo, True);
  SoftC := BlendColor(ThemeData.HeaderTo, ThemeData.Accent, 28);
  LineC := BlendColor(ThemeData.HeaderTo, ThemeData.Accent, 46);

  CX := Width - 120;
  CY := Height div 2;
  case ThemeData.Motif of
    hmOrbits:
      begin
        Canvas.Pen.Style := psSolid;
        Canvas.Brush.Style := bsClear;
        for I := 1 to 4 do
        begin
          Rad := 40 + I * 30;
          Canvas.Pen.Color := BlendColor(ThemeData.HeaderTo, ThemeData.Accent, 14 + I * 5);
          Canvas.Pen.Width := 2;
          Canvas.Ellipse(CX - Rad, CY - Rad, CX + Rad, CY + Rad);
        end;
        Canvas.Brush.Color := BlendColor(ThemeData.HeaderTo, ThemeData.Accent, 55);
        Canvas.Pen.Style := psClear;
        Canvas.Ellipse(CX + 34, CY - 62, CX + 50, CY - 46);
        Canvas.Brush.Color := BlendColor(ThemeData.HeaderTo, ThemeData.Accent, 38);
        Canvas.Ellipse(CX - 78, CY + 48, CX - 66, CY + 60);
      end;
    hmWaves:
      begin
        Canvas.Pen.Style := psSolid;
        Canvas.Pen.Width := 2;
        for I := 0 to 4 do
        begin
          Canvas.Pen.Color := BlendColor(ThemeData.HeaderTo, ThemeData.Accent, 18 + I * 7);
          PrevY := CY - 36 + I * 18;
          for X := 0 to 64 do
          begin
            Y := CY - 36 + I * 18 + Round(Sin((X * 0.18) + (I * 0.9)) * 12);
            if X > 0 then
              Canvas.Line(Width - 390 + (X - 1) * 5, PrevY, Width - 390 + X * 5, Y);
            PrevY := Y;
          end;
        end;
      end;
    hmSun:
      begin
        Canvas.Pen.Style := psSolid;
        Canvas.Pen.Width := 2;
        Canvas.Pen.Color := BlendColor(ThemeData.HeaderTo, ThemeData.Accent, 28);
        Canvas.Brush.Style := bsClear;
        for I := 1 to 3 do
        begin
          Rad := 88 + I * 20;
          Canvas.Ellipse(CX - Rad, CY - Rad, CX + Rad, CY + Rad);
        end;
        Canvas.Brush.Color := BlendColor(ThemeData.HeaderTo, ThemeData.Accent, 45);
        Canvas.Pen.Style := psClear;
        Canvas.Ellipse(CX - 62, CY - 62, CX + 62, CY + 62);
        Canvas.Pen.Style := psSolid;
        Canvas.Pen.Color := BlendColor(ThemeData.HeaderTo, ThemeData.Accent, 32);
        for I := 0 to 11 do
        begin
          X := CX + Round(Cos(I * Pi / 6) * 108);
          Y := CY + Round(Sin(I * Pi / 6) * 108);
          Canvas.Line(X, Y, CX + Round(Cos(I * Pi / 6) * 138), CY + Round(Sin(I * Pi / 6) * 138));
        end;
      end;
    hmGrid:
      begin
        Canvas.Pen.Style := psSolid;
        Canvas.Pen.Width := 1;
        for I := 0 to 9 do
        begin
          Canvas.Pen.Color := BlendColor(ThemeData.HeaderTo, ThemeData.Accent, 12 + (I mod 3) * 6);
          X := Width - 360 + I * 36;
          Canvas.Line(X, 0, X, Height);
        end;
        for I := 0 to 4 do
        begin
          Canvas.Pen.Color := BlendColor(ThemeData.HeaderTo, ThemeData.Accent, 12 + (I mod 2) * 7);
          Y := I * 38;
          Canvas.Line(Width - 360, Y, Width, Y);
        end;
        Canvas.Pen.Color := BlendColor(ThemeData.HeaderTo, ThemeData.Accent, 55);
        Canvas.Pen.Width := 3;
        Canvas.Line(Width - 330, Height - 26, Width - 40, 26);
        Canvas.Pen.Width := 1;
      end;
  end;

  // Large translucent style glyph on the right.
  WaterC := BlendColor(ThemeData.HeaderTo, ThemeData.Accent, 32);
  Canvas.Brush.Style := bsClear;
  Canvas.Font.Name := ThemeData.TitleFont;
  Canvas.Font.Size := 54;
  Canvas.Font.Style := [fsBold];
  Canvas.Font.Color := WaterC;
  S := '2.0';
  Canvas.TextOut(Width - 172, Height - 112, S);

  // Badge pill.
  Canvas.Font.Name := ThemeData.BodyFont;
  Canvas.Font.Size := 9;
  Canvas.Font.Style := [fsBold];
  Canvas.Font.Color := ThemeData.TextOnHeader;
  I := Canvas.TextWidth(Badge) + 26;
  BR := Rect(28, 22, 28 + I, 46);
  DrawRoundedPanel(Canvas, BR, 10, BlendColor(ThemeData.HeaderTo, ThemeData.Accent, 25),
    BlendColor(ThemeData.HeaderTo, ThemeData.Accent, 62), 1, clNone);
  Canvas.Brush.Style := bsClear;
  Canvas.TextOut(41, 26, Badge);

  // Main title and subtitle.
  Canvas.Font.Name := ThemeData.TitleFont;
  Canvas.Font.Size := 23;
  Canvas.Font.Style := [fsBold];
  Canvas.Font.Color := ThemeData.TextOnHeader;
  Canvas.TextOut(28, 56, Title);

  Canvas.Font.Name := ThemeData.BodyFont;
  Canvas.Font.Size := 10;
  Canvas.Font.Style := [];
  Canvas.Font.Color := ThemeData.HeaderMuted;
  Canvas.TextOut(30, 106, Subtitle);

  // Right meta pill.
  Canvas.Font.Name := ThemeData.BodyFont;
  Canvas.Font.Size := 9;
  Canvas.Font.Style := [fsBold];
  Canvas.Font.Color := ThemeData.HeaderMuted;
  S := Meta;
  I := Canvas.TextWidth(S) + 24;
  BR := Rect(Width - I - 24, Height - 40, Width - 24, Height - 16);
  DrawRoundedPanel(Canvas, BR, 10, BlendColor(ThemeData.HeaderTo, ThemeData.HeaderFrom, 45),
    BlendColor(ThemeData.HeaderTo, ThemeData.Accent, 35), 1, clNone);
  Canvas.Brush.Style := bsClear;
  Canvas.TextOut(BR.Left + 12, BR.Top + 4, S);
end;

constructor TZStepList.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  BehindColor := clWhite;
  AccentColor := clBlue;
  AccentSoftColor := clSkyBlue;
  AccentTextColor := clWhite;
  TextColor := clBlack;
  MutedColor := clGray;
  LineColor := clSilver;
  TitleFontName := 'Microsoft YaHei UI';
  BodyFontName := 'Microsoft YaHei UI';
  StepCount := 0;
  ActiveStep := 0;
  Width := 260;
  Height := 230;
  ControlStyle := ControlStyle + [csOpaque];
end;

procedure TZStepList.SetStep(Index: Integer; const ATitle, ADesc: string);
begin
  if (Index >= 0) and (Index <= High(StepTitles)) then
  begin
    StepTitles[Index] := ATitle;
    StepDescs[Index] := ADesc;
    if Index + 1 > StepCount then
      StepCount := Index + 1;
    Invalidate;
  end;
end;

procedure TZStepList.SetActive(Value: Integer);
begin
  if Value < 0 then
    Value := 0
  else if Value > StepCount + 1 then
    Value := StepCount + 1;
  if ActiveStep <> Value then
  begin
    ActiveStep := Value;
    Invalidate;
  end;
end;

procedure TZStepList.Paint;
var
  I, Y, CX, CY, R: Integer;
  Completed, Current: Boolean;
  CircleFill, CircleBorder, TxtC, DescC: TColor;
  Rc: TRect;
begin
  Rc := ClientRect;
  Canvas.Brush.Style := bsSolid;
  Canvas.Pen.Style := psClear;
  if BehindColor <> clNone then
  begin
    Canvas.Brush.Color := BehindColor;
    Canvas.FillRect(Rc);
  end;
  CX := 16;
  for I := 0 to StepCount - 1 do
  begin
    Y := 22 + I * 54;
    CY := Y;
    Completed := ActiveStep > (I + 1);
    Current := ActiveStep = (I + 1);
    if I < StepCount - 1 then
    begin
      Canvas.Pen.Style := psSolid;
      Canvas.Pen.Width := 2;
      if Completed then
        Canvas.Pen.Color := AccentColor
      else
        Canvas.Pen.Color := LineColor;
      Canvas.Line(CX, CY + 12, CX, CY + 42);
      Canvas.Pen.Style := psClear;
    end;
    R := 10;
    if Completed then
    begin
      CircleFill := AccentColor;
      CircleBorder := AccentColor;
    end
    else if Current then
    begin
      CircleFill := AccentSoftColor;
      CircleBorder := AccentColor;
    end
    else
    begin
      CircleFill := LineColor;
      CircleBorder := LineColor;
    end;
    Canvas.Brush.Style := bsSolid;
    Canvas.Pen.Style := psSolid;
    Canvas.Pen.Width := 2;
    Canvas.Pen.Color := CircleBorder;
    Canvas.Brush.Color := CircleFill;
    Canvas.Ellipse(CX - R, CY - R, CX + R, CY + R);
    Canvas.Pen.Style := psClear;
    if Completed then
    begin
      Canvas.Pen.Style := psSolid;
      Canvas.Pen.Width := 2;
      Canvas.Pen.Color := AccentTextColor;
      Canvas.Line(CX - 5, CY, CX - 1, CY + 4);
      Canvas.Line(CX - 1, CY + 4, CX + 5, CY - 4);
      Canvas.Pen.Style := psClear;
    end
    else
    begin
      Canvas.Brush.Style := bsClear;
      Canvas.Font.Name := BodyFontName;
      Canvas.Font.Size := 8;
      Canvas.Font.Style := [fsBold];
      if Current then
        Canvas.Font.Color := AccentColor
      else
        Canvas.Font.Color := TextColor;
      Canvas.TextOut(CX - Canvas.TextWidth(IntToStr(I + 1)) div 2,
        CY - Canvas.TextHeight('1') div 2, IntToStr(I + 1));
    end;

    if Current then
    begin
      TxtC := AccentColor;
      DescC := TextColor;
    end
    else if Completed then
    begin
      TxtC := TextColor;
      DescC := MutedColor;
    end
    else
    begin
      TxtC := MutedColor;
      DescC := MutedColor;
    end;
    Canvas.Brush.Style := bsClear;
    Canvas.Font.Name := TitleFontName;
    Canvas.Font.Size := 10;
    if Current then
      Canvas.Font.Style := [fsBold]
    else
      Canvas.Font.Style := [];
    Canvas.Font.Color := TxtC;
    Canvas.TextOut(38, Y - 15, StepTitles[I]);
    Canvas.Font.Name := BodyFontName;
    Canvas.Font.Size := 8;
    Canvas.Font.Style := [];
    Canvas.Font.Color := DescC;
    Canvas.TextOut(38, Y + 4, StepDescs[I]);
  end;
end;

constructor TZCheckBox.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  TabStop := True;
  Cursor := crHandPoint;
  Height := 28;
  Width := 220;
  BehindColor := clNone;
  BoxColor := clWhite;
  BorderColor := clGray;
  CheckColor := clBlue;
  TextColor := clBlack;
  DisabledTextColor := clGray;
  Radius := 6;
  Font.Name := 'Microsoft YaHei UI';
  Font.Size := 10;
  Font.Style := [];
  ControlStyle := ControlStyle + [csOpaque];
end;

procedure TZCheckBox.SetChecked(Value: Boolean);
begin
  if FChecked <> Value then
  begin
    FChecked := Value;
    Invalidate;
  end;
end;

procedure TZCheckBox.SetCaption(const Value: string);
begin
  if FCaption <> Value then
  begin
    FCaption := Value;
    Invalidate;
  end;
end;

procedure TZCheckBox.MouseEnter;
begin
  FHover := True;
  Invalidate;
  inherited MouseEnter;
end;

procedure TZCheckBox.MouseLeave;
begin
  FHover := False;
  Invalidate;
  inherited MouseLeave;
end;

procedure TZCheckBox.Click;
begin
  if Enabled then
  begin
    FChecked := not FChecked;
    Invalidate;
    if Assigned(FOnChange) then
      FOnChange(Self);
  end;
end;

procedure TZCheckBox.KeyDown(var Key: Word; Shift: TShiftState);
begin
  inherited KeyDown(Key, Shift);
  if Enabled and (Key = VK_SPACE) then
  begin
    Click;
    Key := 0;
  end;
end;

procedure TZCheckBox.SetEnabled(Value: Boolean);
begin
  inherited SetEnabled(Value);
  Invalidate;
end;

procedure TZCheckBox.Paint;
var
  Rc, Box: TRect;
  TxtC, FillC, BrdC: TColor;
begin
  Rc := ClientRect;
  Canvas.Brush.Style := bsSolid;
  Canvas.Pen.Style := psClear;
  if BehindColor <> clNone then
  begin
    Canvas.Brush.Color := BehindColor;
    Canvas.FillRect(Rc);
  end;
  Box := Rect(1, (Height - 20) div 2, 21, (Height - 20) div 2 + 20);
  if not Enabled then
  begin
    FillC := BlendColor(BoxColor, BehindColor, 50);
    BrdC := BlendColor(BorderColor, BehindColor, 50);
    TxtC := DisabledTextColor;
  end
  else
  begin
    FillC := BoxColor;
    if FHover then
      BrdC := CheckColor
    else
      BrdC := BorderColor;
    TxtC := TextColor;
  end;
  DrawRoundedPanel(Canvas, Box, Radius, FillC, BrdC, 1, BehindColor);
  if FChecked then
  begin
    Canvas.Pen.Style := psSolid;
    Canvas.Pen.Width := 2;
    Canvas.Pen.Color := CheckColor;
    Canvas.Line(6, Box.Top + 10, 10, Box.Top + 14);
    Canvas.Line(10, Box.Top + 14, 17, Box.Top + 5);
    Canvas.Pen.Style := psClear;
  end;
  Canvas.Brush.Style := bsClear;
  Canvas.Font.Assign(Font);
  Canvas.Font.Color := TxtC;
  Canvas.TextOut(30, (Height - Canvas.TextHeight(FCaption)) div 2, FCaption);
end;

end.