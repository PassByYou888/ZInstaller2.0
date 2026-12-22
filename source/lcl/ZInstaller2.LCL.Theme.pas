{
  ZInstaller2.0 - Lazarus / FPC theme engine for the LCL user interface.
  Copyright (C) 2026 PassByYou888 (lao zhang)
  Licensed under the GNU General Public License v3.0 or later.
  See LICENSE and THIRD_PARTY_NOTICES.md in the repository root.
}

{$IFDEF FPC}
  {$MODE DELPHI}{$H+}{$CODEPAGE UTF8}
{$ENDIF}

unit ZInstaller2.LCL.Theme;

interface

uses
  SysUtils, Classes, Graphics, Controls;

type
  TZThemeKind = (ztMidnight, ztAurora, ztEmber, ztCyber);
  TZHeaderMotif = (hmOrbits, hmWaves, hmSun, hmGrid);

  TZTheme = record
    Kind: TZThemeKind;
    Id: string;
    DisplayName: string;
    Tagline: string;
    Dark: Boolean;
    Background: TColor;
    Surface: TColor;
    SurfaceAlt: TColor;
    Card: TColor;
    CardBorder: TColor;
    HeaderFrom: TColor;
    HeaderTo: TColor;
    Accent: TColor;
    AccentSoft: TColor;
    AccentText: TColor;
    Text: TColor;
    TextMuted: TColor;
    TextOnHeader: TColor;
    HeaderMuted: TColor;
    InputBg: TColor;
    InputBorder: TColor;
    InputFocus: TColor;
    LogBg: TColor;
    LogText: TColor;
    LogMuted: TColor;
    Success: TColor;
    Warning: TColor;
    Danger: TColor;
    ProgressTrack: TColor;
    ProgressFill: TColor;
    ProgressFill2: TColor;
    ButtonBg: TColor;
    ButtonHover: TColor;
    ButtonPressed: TColor;
    ButtonBorder: TColor;
    ButtonText: TColor;
    Radius: Integer;
    TitleFont: string;
    BodyFont: string;
    LogFont: string;
    Motif: TZHeaderMotif;
  end;

function RgbColor(R, G, B: Byte): TColor;
function BlendColor(C1, C2: TColor; Percent: Integer): TColor;
function GetTheme(AKind: TZThemeKind): TZTheme;
function GetThemeById(const AId: string): TZTheme;
function ThemeCount: Integer;
function ThemeKindByIndex(AIndex: Integer): TZThemeKind;
function ThemeIndexByKind(AKind: TZThemeKind): Integer;
function ThemeDisplayName(AKind: TZThemeKind): string;
function ThemeShortName(AKind: TZThemeKind): string;
function DefaultThemeKind: TZThemeKind;

procedure DrawGradient(ACanvas: TCanvas; const R: TRect; C1, C2: TColor; Horizontal: Boolean);
procedure DrawRoundedPanel(ACanvas: TCanvas; const R: TRect; Radius: Integer;
  FillColor, BorderColor: TColor; BorderWidth: Integer; BackColor: TColor = clNone);

implementation

function RgbColor(R, G, B: Byte): TColor;
begin
  Result := TColor(Cardinal(R) or (Cardinal(G) shl 8) or (Cardinal(B) shl 16));
end;

function BlendColor(C1, C2: TColor; Percent: Integer): TColor;
var
  R1, G1, B1, R2, G2, B2, R, G, B: Integer;
begin
  if Percent < 0 then
    Percent := 0
  else if Percent > 100 then
    Percent := 100;
  R1 := Integer(Cardinal(C1) and $FF);
  G1 := Integer((Cardinal(C1) shr 8) and $FF);
  B1 := Integer((Cardinal(C1) shr 16) and $FF);
  R2 := Integer(Cardinal(C2) and $FF);
  G2 := Integer((Cardinal(C2) shr 8) and $FF);
  B2 := Integer((Cardinal(C2) shr 16) and $FF);
  R := R1 + ((R2 - R1) * Percent) div 100;
  G := G1 + ((G2 - G1) * Percent) div 100;
  B := B1 + ((B2 - B1) * Percent) div 100;
  Result := RgbColor(Byte(R), Byte(G), Byte(B));
end;

function GetTheme(AKind: TZThemeKind): TZTheme;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.Kind := AKind;
  case AKind of
    ztMidnight:
      begin
        Result.Id := 'midnight';
        Result.DisplayName := '流光夜幕';
        Result.Tagline := 'Midnight Glass · 深蓝渐变与青色高光';
        Result.Dark := True;
        Result.Background := RgbColor($0B, $12, $20);
        Result.Surface := RgbColor($11, $1B, $2D);
        Result.SurfaceAlt := RgbColor($16, $23, $39);
        Result.Card := RgbColor($15, $20, $35);
        Result.CardBorder := RgbColor($27, $39, $5A);
        Result.HeaderFrom := RgbColor($0C, $2E, $4F);
        Result.HeaderTo := RgbColor($16, $52, $73);
        Result.Accent := RgbColor($22, $D3, $EE);
        Result.AccentSoft := RgbColor($16, $4E, $68);
        Result.AccentText := RgbColor($04, $13, $1A);
        Result.Text := RgbColor($E6, $F1, $FF);
        Result.TextMuted := RgbColor($8F, $A6, $C4);
        Result.TextOnHeader := RgbColor($F4, $FB, $FF);
        Result.HeaderMuted := RgbColor($B4, $D4, $E8);
        Result.InputBg := RgbColor($0D, $17, $29);
        Result.InputBorder := RgbColor($2C, $40, $63);
        Result.InputFocus := Result.Accent;
        Result.LogBg := RgbColor($08, $10, $20);
        Result.LogText := RgbColor($A7, $F3, $D0);
        Result.LogMuted := RgbColor($6F, $8F, $A8);
        Result.Success := RgbColor($34, $D3, $99);
        Result.Warning := RgbColor($FB, $BF, $24);
        Result.Danger := RgbColor($F8, $71, $71);
        Result.ProgressTrack := RgbColor($1B, $2B, $44);
        Result.ProgressFill := RgbColor($22, $D3, $EE);
        Result.ProgressFill2 := RgbColor($60, $A5, $FA);
        Result.ButtonBg := RgbColor($1B, $2C, $46);
        Result.ButtonHover := RgbColor($24, $3A, $5A);
        Result.ButtonPressed := RgbColor($15, $23, $39);
        Result.ButtonBorder := RgbColor($35, $4C, $70);
        Result.ButtonText := RgbColor($D8, $E8, $FF);
        Result.Radius := 14;
        Result.TitleFont := 'Microsoft YaHei UI';
        Result.BodyFont := 'Microsoft YaHei UI';
        Result.LogFont := 'Consolas';
        Result.Motif := hmOrbits;
      end;
    ztAurora:
      begin
        Result.Id := 'aurora';
        Result.DisplayName := '极光晨光';
        Result.Tagline := 'Aurora Light · 浅色卡片与蓝紫渐变';
        Result.Dark := False;
        Result.Background := RgbColor($F2, $F6, $FC);
        Result.Surface := RgbColor($FF, $FF, $FF);
        Result.SurfaceAlt := RgbColor($F7, $FA, $FF);
        Result.Card := RgbColor($FF, $FF, $FF);
        Result.CardBorder := RgbColor($D8, $E3, $F2);
        Result.HeaderFrom := RgbColor($D8, $E9, $FF);
        Result.HeaderTo := RgbColor($E9, $DC, $FF);
        Result.Accent := RgbColor($25, $63, $EB);
        Result.AccentSoft := RgbColor($DC, $E8, $FF);
        Result.AccentText := RgbColor($FF, $FF, $FF);
        Result.Text := RgbColor($0F, $17, $2A);
        Result.TextMuted := RgbColor($5B, $6B, $82);
        Result.TextOnHeader := RgbColor($14, $22, $3C);
        Result.HeaderMuted := RgbColor($4B, $5D, $7A);
        Result.InputBg := RgbColor($F8, $FA, $FE);
        Result.InputBorder := RgbColor($CD, $D9, $EA);
        Result.InputFocus := Result.Accent;
        Result.LogBg := RgbColor($0F, $17, $2A);
        Result.LogText := RgbColor($A5, $F3, $FC);
        Result.LogMuted := RgbColor($64, $7A, $96);
        Result.Success := RgbColor($05, $96, $69);
        Result.Warning := RgbColor($D9, $77, $06);
        Result.Danger := RgbColor($DC, $26, $26);
        Result.ProgressTrack := RgbColor($E2, $EA, $F5);
        Result.ProgressFill := RgbColor($25, $63, $EB);
        Result.ProgressFill2 := RgbColor($7C, $3A, $ED);
        Result.ButtonBg := RgbColor($F1, $F5, $FA);
        Result.ButtonHover := RgbColor($E5, $EE, $F9);
        Result.ButtonPressed := RgbColor($D8, $E4, $F4);
        Result.ButtonBorder := RgbColor($C8, $D6, $E8);
        Result.ButtonText := RgbColor($1E, $29, $3B);
        Result.Radius := 16;
        Result.TitleFont := 'Microsoft YaHei UI';
        Result.BodyFont := 'Microsoft YaHei UI';
        Result.LogFont := 'Consolas';
        Result.Motif := hmWaves;
      end;
    ztEmber:
      begin
        Result.Id := 'ember';
        Result.DisplayName := '琥珀暖纸';
        Result.Tagline := 'Amber Paper · 暖纸底色与赤陶琥珀';
        Result.Dark := False;
        Result.Background := RgbColor($F5, $EF, $E3);
        Result.Surface := RgbColor($FF, $FB, $F2);
        Result.SurfaceAlt := RgbColor($FA, $F3, $E6);
        Result.Card := RgbColor($FF, $FD, $F8);
        Result.CardBorder := RgbColor($E2, $D1, $B6);
        Result.HeaderFrom := RgbColor($6A, $2A, $1B);
        Result.HeaderTo := RgbColor($C2, $5A, $19);
        Result.Accent := RgbColor($F5, $9E, $0B);
        Result.AccentSoft := RgbColor($FC, $E7, $C2);
        Result.AccentText := RgbColor($25, $0D, $02);
        Result.Text := RgbColor($2B, $1D, $12);
        Result.TextMuted := RgbColor($7C, $66, $50);
        Result.TextOnHeader := RgbColor($FF, $F7, $E8);
        Result.HeaderMuted := RgbColor($F3, $D4, $B4);
        Result.InputBg := RgbColor($FF, $FA, $EF);
        Result.InputBorder := RgbColor($DD, $C8, $A7);
        Result.InputFocus := RgbColor($D9, $77, $06);
        Result.LogBg := RgbColor($25, $16, $0D);
        Result.LogText := RgbColor($FD, $E6, $8A);
        Result.LogMuted := RgbColor($B8, $9B, $7A);
        Result.Success := RgbColor($15, $80, $3D);
        Result.Warning := RgbColor($B4, $53, $09);
        Result.Danger := RgbColor($B9, $1C, $1C);
        Result.ProgressTrack := RgbColor($E9, $DC, $C6);
        Result.ProgressFill := RgbColor($D9, $77, $06);
        Result.ProgressFill2 := RgbColor($F5, $9E, $0B);
        Result.ButtonBg := RgbColor($F4, $E9, $D8);
        Result.ButtonHover := RgbColor($EE, $DE, $C6);
        Result.ButtonPressed := RgbColor($E3, $D0, $B3);
        Result.ButtonBorder := RgbColor($D4, $BD, $9B);
        Result.ButtonText := RgbColor($3A, $26, $17);
        Result.Radius := 8;
        Result.TitleFont := 'Microsoft YaHei UI';
        Result.BodyFont := 'Microsoft YaHei UI';
        Result.LogFont := 'Consolas';
        Result.Motif := hmSun;
      end;
    ztCyber:
      begin
        Result.Id := 'cyber';
        Result.DisplayName := '赛博终端';
        Result.Tagline := 'Cyber Terminal · 墨黑底与荧光绿';
        Result.Dark := True;
        Result.Background := RgbColor($05, $07, $0B);
        Result.Surface := RgbColor($09, $10, $19);
        Result.SurfaceAlt := RgbColor($0B, $17, $22);
        Result.Card := RgbColor($0B, $12, $1C);
        Result.CardBorder := RgbColor($1C, $3A, $4A);
        Result.HeaderFrom := RgbColor($04, $12, $18);
        Result.HeaderTo := RgbColor($08, $36, $30);
        Result.Accent := RgbColor($00, $F5, $A0);
        Result.AccentSoft := RgbColor($0B, $4A, $3A);
        Result.AccentText := RgbColor($00, $16, $0C);
        Result.Text := RgbColor($D7, $FF, $F4);
        Result.TextMuted := RgbColor($6F, $A8, $9E);
        Result.TextOnHeader := RgbColor($D7, $FF, $F4);
        Result.HeaderMuted := RgbColor($7B, $C7, $B3);
        Result.InputBg := RgbColor($04, $0A, $10);
        Result.InputBorder := RgbColor($1C, $4A, $49);
        Result.InputFocus := Result.Accent;
        Result.LogBg := RgbColor($02, $06, $0A);
        Result.LogText := RgbColor($4A, $DE, $80);
        Result.LogMuted := RgbColor($3E, $8A, $7C);
        Result.Success := RgbColor($00, $F5, $A0);
        Result.Warning := RgbColor($FB, $BF, $24);
        Result.Danger := RgbColor($FF, $5C, $7A);
        Result.ProgressTrack := RgbColor($0B, $22, $25);
        Result.ProgressFill := RgbColor($00, $F5, $A0);
        Result.ProgressFill2 := RgbColor($00, $B8, $FF);
        Result.ButtonBg := RgbColor($0A, $1B, $1E);
        Result.ButtonHover := RgbColor($0E, $2B, $2C);
        Result.ButtonPressed := RgbColor($06, $12, $15);
        Result.ButtonBorder := RgbColor($1C, $55, $4C);
        Result.ButtonText := RgbColor($B7, $FF, $E5);
        Result.Radius := 4;
        Result.TitleFont := 'Microsoft YaHei UI';
        Result.BodyFont := 'Microsoft YaHei UI';
        Result.LogFont := 'Consolas';
        Result.Motif := hmGrid;
      end;
  end;
end;

function GetThemeById(const AId: string): TZTheme;
var
  K: TZThemeKind;
  S: string;
begin
  S := LowerCase(Trim(AId));
  if (S = '') or (S = 'midnight') or (S = 'dark') then
    Exit(GetTheme(ztMidnight));
  for K := Low(TZThemeKind) to High(TZThemeKind) do
    if LowerCase(GetTheme(K).Id) = S then
      Exit(GetTheme(K));
  Result := GetTheme(ztMidnight);
end;

function ThemeCount: Integer;
begin
  Result := Ord(High(TZThemeKind)) - Ord(Low(TZThemeKind)) + 1;
end;

function ThemeKindByIndex(AIndex: Integer): TZThemeKind;
begin
  if (AIndex < 0) or (AIndex >= ThemeCount) then
    Result := Low(TZThemeKind)
  else
    Result := TZThemeKind(AIndex);
end;

function ThemeIndexByKind(AKind: TZThemeKind): Integer;
begin
  Result := Ord(AKind) - Ord(Low(TZThemeKind));
end;

function ThemeDisplayName(AKind: TZThemeKind): string;
begin
  Result := GetTheme(AKind).DisplayName;
end;

function ThemeShortName(AKind: TZThemeKind): string;
begin
  Result := GetTheme(AKind).DisplayName;
end;

function DefaultThemeKind: TZThemeKind;
begin
  Result := ztMidnight;
end;

procedure DrawGradient(ACanvas: TCanvas; const R: TRect; C1, C2: TColor; Horizontal: Boolean);
var
  I, Steps, X, Y: Integer;
  C: TColor;
begin
  if (R.Right <= R.Left) or (R.Bottom <= R.Top) then
    Exit;
  ACanvas.Brush.Style := bsSolid;
  ACanvas.Pen.Style := psClear;
  if Horizontal then
  begin
    Steps := R.Right - R.Left;
    if Steps <= 1 then
    begin
      ACanvas.Brush.Color := C1;
      ACanvas.FillRect(R);
      Exit;
    end;
    for I := 0 to Steps - 1 do
    begin
      X := R.Left + I;
      C := BlendColor(C1, C2, (I * 100) div (Steps - 1));
      ACanvas.Brush.Color := C;
      ACanvas.FillRect(Rect(X, R.Top, X + 1, R.Bottom));
    end;
  end
  else
  begin
    Steps := R.Bottom - R.Top;
    if Steps <= 1 then
    begin
      ACanvas.Brush.Color := C1;
      ACanvas.FillRect(R);
      Exit;
    end;
    for I := 0 to Steps - 1 do
    begin
      Y := R.Top + I;
      C := BlendColor(C1, C2, (I * 100) div (Steps - 1));
      ACanvas.Brush.Color := C;
      ACanvas.FillRect(Rect(R.Left, Y, R.Right, Y + 1));
    end;
  end;
end;

procedure DrawRoundedPanel(ACanvas: TCanvas; const R: TRect; Radius: Integer;
  FillColor, BorderColor: TColor; BorderWidth: Integer; BackColor: TColor);
var
  RR: TRect;
  Rad: Integer;
begin
  if (R.Right <= R.Left) or (R.Bottom <= R.Top) then
    Exit;
  ACanvas.Brush.Style := bsSolid;
  if BackColor <> clNone then
  begin
    ACanvas.Pen.Style := psClear;
    ACanvas.Brush.Color := BackColor;
    ACanvas.FillRect(R);
  end;
  Rad := Radius;
  if Rad > (R.Right - R.Left) div 2 then
    Rad := (R.Right - R.Left) div 2;
  if Rad > (R.Bottom - R.Top) div 2 then
    Rad := (R.Bottom - R.Top) div 2;
  if Rad < 0 then
    Rad := 0;
  RR := R;
  if BorderWidth > 0 then
  begin
    RR.Left := RR.Left + (BorderWidth div 2);
    RR.Top := RR.Top + (BorderWidth div 2);
    RR.Right := RR.Right - (BorderWidth div 2);
    RR.Bottom := RR.Bottom - (BorderWidth div 2);
  end;
  ACanvas.Brush.Color := FillColor;
  if BorderWidth > 0 then
  begin
    ACanvas.Pen.Style := psSolid;
    ACanvas.Pen.Color := BorderColor;
    ACanvas.Pen.Width := BorderWidth;
  end
  else
    ACanvas.Pen.Style := psClear;
  if Rad > 0 then
    ACanvas.RoundRect(RR.Left, RR.Top, RR.Right, RR.Bottom, Rad * 2, Rad * 2)
  else
    ACanvas.Rectangle(RR.Left, RR.Top, RR.Right, RR.Bottom);
  ACanvas.Pen.Style := psSolid;
end;

end.