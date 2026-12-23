{
  ZInstaller2.0 - Lazarus / FPC (LCL) installer interface.
  Copyright (C) 2026 PassByYou888 (lao zhang)
  Licensed under the GNU General Public License v3.0 or later.
  See LICENSE and THIRD_PARTY_NOTICES.md in the repository root.

  UI rule: every visible control in this unit is declared in the paired
  Installer.LCL.Main.lfm produced with the Lazarus IDE Form Designer.
  This .pas only binds events, applies theme properties and implements
  installer business logic.
}

{$IFDEF FPC}
  {$MODE DELPHI}{$H+}{$CODEPAGE UTF8}
{$ENDIF}

unit Installer.LCL.Main;

interface

uses
  SysUtils, Classes, Graphics, Controls, Forms, Dialogs, StdCtrls, ExtCtrls,
  ComCtrls, ZInstaller2.Core;

type
  TInstallerLclForm = class;

  TStyleKind = (skMidnight, skAurora, skEmber, skCyber);

  TStylePalette = record
    Id: string;
    DisplayName: string;
    Tagline: string;
    Background: TColor;
    Card: TColor;
    Text: TColor;
    Muted: TColor;
    Accent: TColor;
    InputBg: TColor;
    LogBg: TColor;
    LogText: TColor;
    ButtonBg: TColor;
    ButtonText: TColor;
    Success: TColor;
  end;

  TInstallWorker = class(TThread)
  private
    FOwnerForm: TInstallerLclForm;
    FConfFile: string;
    FDestDir: string;
    FOk: Boolean;
    FRes: TZInstallerInstallResult;
    FPendingLog: string;
    FPendingState: string;
    FPendingPercent: Integer;
    procedure EngineLog(const Text: string);
    procedure EngineProgress(const State: string; Percent: Integer; Total, Current: Int64);
    procedure SyncLog;
    procedure SyncProgress;
    procedure SyncDone;
  public
    constructor Create(AOwnerForm: TInstallerLclForm; const AConfFile, ADestDir: string);
  protected
    procedure Execute; override;
  end;

  TInstallerLclForm = class(TForm)
    btnStart: TButton;
    Button1: TButton;
    Button2: TButton;
    Button3: TButton;
    Edit1: TEdit;
    Edit2: TEdit;
    ComboBox1: TComboBox;
    Label1: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    Label5: TLabel;
    Label6: TLabel;
    Label7: TLabel;
    Label8: TLabel;
    Label9: TLabel;
    Label10: TLabel;
    Label11: TLabel;
    Label12: TLabel;
    Label13: TLabel;
    Label14: TLabel;
    Label15: TLabel;
    Label16: TLabel;
    Label17: TLabel;
    Label18: TLabel;
    Memo1: TMemo;
    ProgressBar1: TProgressBar;
    Panel1: TPanel;
  private
    FStyleKind: TStyleKind;
    FStyle: TStylePalette;
    FThemeGuard: Boolean;
    FEngine: TZInstallerEngine;
    FPlan: TZInstallerPlan;
    FPlanLoaded: Boolean;
    FInstalling: Boolean;
    FCompleted: Boolean;
    FWorker: TInstallWorker;
    FSmokeTimer, FAutoTimer: TTimer;
    procedure ConfigureView;
    procedure ApplyTheme(AKind: TStyleKind);
    procedure UpdateInfo;
    procedure SetBusy(ABusy: Boolean);
    procedure StepTo(AValue: Integer);
    function LoadConfig(const AConfigPath: string): Boolean;
    procedure StartInstall;
    procedure FinishInstall(AOk: Boolean; const ARes: TZInstallerInstallResult);
    procedure AppendLogLine(const AText: string);
    procedure UpdateProgressView(const AState: string; APercent: Integer);
    procedure HandleStyleChange(Sender: TObject);
    procedure HandleBtnBrowseConf(Sender: TObject);
    procedure HandleBtnBrowseDest(Sender: TObject);
    procedure HandleBtnStart(Sender: TObject);
    procedure HandleBtnClose(Sender: TObject);
    procedure HandleCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure HandleSmokeTimer(Sender: TObject);
    procedure HandleAutoTimer(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  end;

function StyleById(const Id: string; out Kind: TStyleKind): Boolean;
function StyleByIdNullable(const Id: string; defaultKind: TStyleKind): TStyleKind;
function PaletteFor(Kind: TStyleKind): TStylePalette;

var
  InstallerLclForm: TInstallerLclForm;

implementation

{$R *.lfm}

function PaletteFor(Kind: TStyleKind): TStylePalette;
begin
  FillChar(Result, SizeOf(Result), 0);
  case Kind of
    skMidnight:
      begin
        Result.Id := 'midnight';
        Result.DisplayName := 'Midnight / 流光夜幕';
        Result.Tagline := 'Deep navy surfaces with electric cyan accents.';
        Result.Background := $00241A14;
        Result.Card := $0033221B;
        Result.Text := $00F2EFEA;
        Result.Muted := $00B8AFA4;
        Result.Accent := $00FFD166;
        Result.InputBg := $003D2A22;
        Result.LogBg := $001A130F;
        Result.LogText := $00E8E2D9;
        Result.ButtonBg := $00F5C451;
        Result.ButtonText := $001C1510;
        Result.Success := $0076D69B;
      end;
    skAurora:
      begin
        Result.Id := 'aurora';
        Result.DisplayName := 'Aurora / 极光晨光';
        Result.Tagline := 'Crisp light surfaces with aurora teal accents.';
        Result.Background := $00F4F7FA;
        Result.Card := $00FFFFFF;
        Result.Text := $001A2733;
        Result.Muted := $00556672;
        Result.Accent := $000E9F95;
        Result.InputBg := $00FFFFFF;
        Result.LogBg := $00F0F4F7;
        Result.LogText := $0017242E;
        Result.ButtonBg := $000E9F95;
        Result.ButtonText := $00FFFFFF;
        Result.Success := $001F9D62;
      end;
    skEmber:
      begin
        Result.Id := 'ember';
        Result.DisplayName := 'Ember / 琥珀暖纸';
        Result.Tagline := 'Warm paper tones with amber highlights.';
        Result.Background := $00E8E1D3;
        Result.Card := $00FBF7EF;
        Result.Text := $002D241D;
        Result.Muted := $00716052;
        Result.Accent := $00C9661A;
        Result.InputBg := $00FFFDF8;
        Result.LogBg := $00F3EBDD;
        Result.LogText := $002A211A;
        Result.ButtonBg := $00C9661A;
        Result.ButtonText := $00FFFFFF;
        Result.Success := $005A9E4B;
      end;
    skCyber:
      begin
        Result.Id := 'cyber';
        Result.DisplayName := 'Cyber / 赛博终端';
        Result.Tagline := 'Carbon black with neon green terminal accents.';
        Result.Background := $000A0F0A;
        Result.Card := $00121C12;
        Result.Text := $00D9FFE0;
        Result.Muted := $0088B892;
        Result.Accent := $004CFF8A;
        Result.InputBg := $00172A1A;
        Result.LogBg := $00060C07;
        Result.LogText := $00A8FFB9;
        Result.ButtonBg := $004CFF8A;
        Result.ButtonText := $00060C07;
        Result.Success := $004CFF8A;
      end;
  end;
end;

function StyleById(const Id: string; out Kind: TStyleKind): Boolean;
var
  S: string;
begin
  Result := True;
  S := LowerCase(Trim(Id));
  if S = 'midnight' then Kind := skMidnight
  else if S = 'aurora' then Kind := skAurora
  else if S = 'ember' then Kind := skEmber
  else if S = 'cyber' then Kind := skCyber
  else Result := False;
end;

function StyleByIdNullable(const Id: string; defaultKind: TStyleKind): TStyleKind;
begin
  if not StyleById(Id, Result) then
    Result := defaultKind;
end;

constructor TInstallWorker.Create(AOwnerForm: TInstallerLclForm; const AConfFile, ADestDir: string);
begin
  inherited Create(True);
  FOwnerForm := AOwnerForm;
  FConfFile := AConfFile;
  FDestDir := ADestDir;
  FreeOnTerminate := True;
end;

procedure TInstallWorker.EngineLog(const Text: string);
begin
  FPendingLog := Text;
  Synchronize(SyncLog);
end;

procedure TInstallWorker.EngineProgress(const State: string; Percent: Integer; Total, Current: Int64);
begin
  FPendingState := State;
  FPendingPercent := Percent;
  Synchronize(SyncProgress);
end;

procedure TInstallWorker.SyncLog;
begin
  if Assigned(FOwnerForm) then
    FOwnerForm.AppendLogLine(FPendingLog);
end;

procedure TInstallWorker.SyncProgress;
begin
  if Assigned(FOwnerForm) then
    FOwnerForm.UpdateProgressView(FPendingState, FPendingPercent);
end;

procedure TInstallWorker.SyncDone;
begin
  if Assigned(FOwnerForm) then
    FOwnerForm.FinishInstall(FOk, FRes);
end;

procedure TInstallWorker.Execute;
var
  Engine: TZInstallerEngine;
begin
  FOk := False;
  FillChar(FRes, SizeOf(FRes), 0);
  try
    Engine := TZInstallerEngine.Create;
    try
      Engine.OnLog := EngineLog;
      Engine.OnProgress := EngineProgress;
      FOk := Engine.Install(FConfFile, FDestDir, FRes);
    finally
      Engine.Free;
    end;
  except
    on E: Exception do
    begin
      FOk := False;
      FRes.Success := False;
      FRes.ErrorMessage := E.Message;
    end;
  end;
  Synchronize(SyncDone);
end;

constructor TInstallerLclForm.Create(AOwner: TComponent);
var
  StyleId, Cfg, Dest: string;
begin
  inherited Create(AOwner);
  FStyleKind := skMidnight;
  FEngine := TZInstallerEngine.Create;
  FPlan := nil;
  FPlanLoaded := False;
  FInstalling := False;
  FCompleted := False;
  FWorker := nil;
  FThemeGuard := False;

  ConfigureView;
  OnCloseQuery := HandleCloseQuery;

  if GetSwitchValue('style', StyleId) then
    FStyleKind := StyleByIdNullable(StyleId, FStyleKind);
  ApplyTheme(FStyleKind);

  FSmokeTimer := TTimer.Create(Self);
  FSmokeTimer.Interval := 650;
  FSmokeTimer.Enabled := False;
  FSmokeTimer.OnTimer := HandleSmokeTimer;
  if HasSwitch('--ui-smoke') then
    FSmokeTimer.Enabled := True;

  if GetSwitchValue('config', Cfg) then
    LoadConfig(Cfg);
  if GetSwitchValue('dest', Dest) then
    Edit2.Text := Dest;

  FAutoTimer := TTimer.Create(Self);
  FAutoTimer.Interval := 500;
  FAutoTimer.Enabled := False;
  FAutoTimer.OnTimer := HandleAutoTimer;
  if HasSwitch('--auto-install') then
    FAutoTimer.Enabled := True;
end;

destructor TInstallerLclForm.Destroy;
begin
  if Assigned(FSmokeTimer) then
    FSmokeTimer.Enabled := False;
  if Assigned(FAutoTimer) then
    FAutoTimer.Enabled := False;
  FPlan.Free;
  FEngine.Free;
  inherited Destroy;
end;

procedure TInstallerLclForm.ConfigureView;
const
  Labels: array[0..17] of string = (
    'ZInstaller 2.0',
    'Modern ZDB2 package installer  ·  Lazarus + FPC / LCL native interface',
    'INTERFACE STYLE',
    'INSTALL CONFIGURATION',
    'Configuration file  ·  zInstall2.conf',
    'Destination folder  ·  where files will be installed',
    'Waiting for configuration...',
    'Ready',
    'INSTALL PROGRESS',
    '0%',
    'LIVE INSTALL LOG  ·  UTF-8',
    'INSTALL FLOW',
    '1   Load configuration',
    '2   Verify packages and MD5',
    '3   Extract and install files',
    '4   Finish and write uninstall script',
    'Waiting for a configuration file. Load zInstall2.conf or use --config.',
    'Four built-in themes: Midnight, Aurora, Ember and Cyber. Switch style at any time before installing.');
var
  I: Integer;
begin
  Caption := 'ZInstaller2.0 - Modern Installer';
  BorderStyle := bsSingle;
  BorderIcons := [biSystemMenu, biMinimize];
  Position := poScreenCenter;
  KeyPreview := True;
  Font.Name := 'Segoe UI';
  Font.Size := 10;
  DoubleBuffered := True;

  Panel1.SendToBack;
  Panel1.SetBounds(0, 0, 1040, 98);
  Panel1.BevelOuter := bvNone;
  Panel1.Caption := '';

  Label1.SetBounds(36, 16, 620, 42);
  Label1.Caption := Labels[0];
  Label1.Font.Name := 'Segoe UI';
  Label1.Font.Size := 24;
  Label1.Font.Style := [fsBold];
  Label1.Transparent := True;

  Label2.SetBounds(38, 60, 780, 24);
  Label2.Caption := Labels[1];
  Label2.Font.Name := 'Segoe UI';
  Label2.Font.Size := 11;
  Label2.Transparent := True;

  Label3.SetBounds(820, 12, 180, 18);
  Label3.Caption := Labels[2];
  Label3.Font.Name := 'Segoe UI';
  Label3.Font.Size := 9;
  Label3.Font.Style := [fsBold];
  Label3.Transparent := True;

  ComboBox1.SetBounds(840, 34, 170, 28);
  ComboBox1.Style := csDropDownList;
  ComboBox1.Font.Name := 'Segoe UI';
  ComboBox1.Font.Size := 10;
  ComboBox1.Items.Clear;
  ComboBox1.Items.Add('Midnight / 流光夜幕');
  ComboBox1.Items.Add('Aurora / 极光晨光');
  ComboBox1.Items.Add('Ember / 琥珀暖纸');
  ComboBox1.Items.Add('Cyber / 赛博终端');
  ComboBox1.ItemIndex := 0;
  ComboBox1.OnChange := HandleStyleChange;
  ComboBox1.Enabled := True;

  Label4.SetBounds(32, 112, 500, 20);
  Label4.Caption := Labels[3];
  Label4.Font.Name := 'Segoe UI';
  Label4.Font.Size := 12;
  Label4.Font.Style := [fsBold];

  Label5.SetBounds(32, 140, 520, 20);
  Label5.Caption := Labels[4];
  Label5.Font.Name := 'Segoe UI';
  Label5.Font.Size := 10;

  Edit1.SetBounds(32, 164, 496, 30);
  Edit1.Text := '';
  Edit1.Font.Name := 'Segoe UI';
  Edit1.Font.Size := 11;

  Button1.SetBounds(536, 164, 104, 30);
  Button1.Caption := 'Browse...';
  Button1.ParentFont := False;
  Button1.Font.Name := 'Segoe UI';
  Button1.Font.Size := 10;
  Button1.OnClick := HandleBtnBrowseConf;

  Label6.SetBounds(32, 212, 520, 20);
  Label6.Caption := Labels[5];
  Label6.Font.Name := 'Segoe UI';
  Label6.Font.Size := 10;

  Edit2.SetBounds(32, 234, 496, 30);
  Edit2.Text := '';
  Edit2.Font.Name := 'Segoe UI';
  Edit2.Font.Size := 11;

  Button2.SetBounds(536, 234, 104, 30);
  Button2.Caption := 'Browse...';
  Button2.ParentFont := False;
  Button2.Font.Name := 'Segoe UI';
  Button2.Font.Size := 10;
  Button2.OnClick := HandleBtnBrowseDest;

  Label7.SetBounds(32, 286, 390, 22);
  Label7.Caption := Labels[6];
  Label7.Font.Name := 'Segoe UI';
  Label7.Font.Size := 10;
  Label7.Font.Style := [fsBold];

  Label8.SetBounds(432, 286, 200, 22);
  Label8.Caption := Labels[7];
  Label8.Alignment := taRightJustify;
  Label8.Font.Name := 'Segoe UI';
  Label8.Font.Size := 10;
  Label8.Font.Style := [fsBold];

  Label9.SetBounds(680, 112, 300, 20);
  Label9.Caption := Labels[11];
  Label9.Font.Name := 'Segoe UI';
  Label9.Font.Size := 11;
  Label9.Font.Style := [fsBold];

  Label10.SetBounds(696, 152, 290, 22);
  Label10.Caption := Labels[12];
  Label10.Font.Name := 'Segoe UI';
  Label10.Font.Size := 10;
  Label10.Font.Style := [fsBold];

  Label11.SetBounds(696, 188, 290, 22);
  Label11.Caption := Labels[13];
  Label11.Font.Name := 'Segoe UI';
  Label11.Font.Size := 10;

  Label12.SetBounds(696, 224, 290, 22);
  Label12.Caption := Labels[14];
  Label12.Font.Name := 'Segoe UI';
  Label12.Font.Size := 10;

  Label13.SetBounds(696, 260, 290, 22);
  Label13.Caption := Labels[15];
  Label13.Font.Name := 'Segoe UI';
  Label13.Font.Size := 10;

  Label14.SetBounds(32, 336, 420, 20);
  Label14.Caption := Labels[8];
  Label14.Font.Name := 'Segoe UI';
  Label14.Font.Size := 11;
  Label14.Font.Style := [fsBold];

  Label15.SetBounds(532, 336, 100, 20);
  Label15.Caption := Labels[9];
  Label15.Alignment := taRightJustify;
  Label15.Font.Name := 'Segoe UI';
  Label15.Font.Size := 11;
  Label15.Font.Style := [fsBold];

  ProgressBar1.SetBounds(32, 364, 604, 22);
  ProgressBar1.Min := 0;
  ProgressBar1.Max := 100;
  ProgressBar1.Position := 0;

  Label16.SetBounds(32, 408, 300, 20);
  Label16.Caption := Labels[10];
  Label16.Font.Name := 'Segoe UI';
  Label16.Font.Size := 11;
  Label16.Font.Style := [fsBold];

  Memo1.SetBounds(32, 432, 604, 184);
  Memo1.ReadOnly := True;
  Memo1.ScrollBars := ssAutoBoth;
  Memo1.WordWrap := False;
  Memo1.Font.Name := 'Consolas';
  Memo1.Font.Size := 10;
  Memo1.Lines.Clear;

  Label17.SetBounds(696, 322, 292, 104);
  Label17.Caption := Labels[16];
  Label17.WordWrap := True;
  Label17.Font.Name := 'Segoe UI';
  Label17.Font.Size := 10;

  Label18.SetBounds(696, 448, 292, 110);
  Label18.Caption := Labels[17];
  Label18.WordWrap := True;
  Label18.Font.Name := 'Segoe UI';
  Label18.Font.Size := 10;

  btnStart.SetBounds(720, 640, 190, 44);
  btnStart.Caption := 'Start Installation';
  btnStart.ParentFont := False;
  btnStart.Font.Name := 'Segoe UI';
  btnStart.Font.Size := 12;
  btnStart.Font.Style := [fsBold];
  btnStart.Anchors := [akRight, akBottom];
  btnStart.OnClick := HandleBtnStart;

  Button3.SetBounds(956, 640, 80, 44);
  Button3.Caption := 'Close';
  Button3.ParentFont := False;
  Button3.Font.Name := 'Segoe UI';
  Button3.Font.Size := 11;
  Button3.Anchors := [akRight, akBottom];
  Button3.OnClick := HandleBtnClose;

  for I := 0 to ControlCount - 1 do
    if Controls[I] is TLabel then
    begin
      TLabel(Controls[I]).Transparent := False;
    end;
  Label1.Transparent := True;
  Label2.Transparent := True;
  Label3.Transparent := True;
end;

procedure TInstallerLclForm.ApplyTheme(AKind: TStyleKind);
var
  I: Integer;
begin
  FStyleKind := AKind;
  FStyle := PaletteFor(AKind);
  FThemeGuard := True;
  try
    Color := FStyle.Background;
    Font.Color := FStyle.Text;
    Panel1.Color := FStyle.Card;
    Panel1.BevelOuter := bvNone;

    Label1.Font.Color := FStyle.Text;
    Label2.Font.Color := FStyle.Muted;
    Label3.Font.Color := FStyle.Muted;

    ComboBox1.Color := FStyle.InputBg;
    ComboBox1.Font.Color := FStyle.Text;

    Label4.Font.Color := FStyle.Accent;
    Label5.Font.Color := FStyle.Muted;
    Label6.Font.Color := FStyle.Muted;
    Label7.Font.Color := FStyle.Text;
    Label8.Font.Color := FStyle.Muted;
    Label9.Font.Color := FStyle.Accent;
    Label17.Font.Color := FStyle.Muted;
    Label18.Font.Color := FStyle.Muted;
    for I := 10 to 13 do
      TLabel(FindComponent('Label' + IntToStr(I))).Font.Color := FStyle.Text;
    Label14.Font.Color := FStyle.Text;
    Label15.Font.Color := FStyle.Accent;
    Label16.Font.Color := FStyle.Text;

    Edit1.Color := FStyle.InputBg;
    Edit1.Font.Color := FStyle.Text;
    Edit2.Color := FStyle.InputBg;
    Edit2.Font.Color := FStyle.Text;
    Memo1.Color := FStyle.LogBg;
    Memo1.Font.Color := FStyle.LogText;
    ProgressBar1.Color := FStyle.Card;

    Button1.Font.Color := FStyle.Text;
    Button2.Font.Color := FStyle.Text;
    Button3.Font.Color := FStyle.Text;
    btnStart.Font.Color := FStyle.ButtonText;
    if not FInstalling then
    begin
      Button1.Enabled := True;
      Button2.Enabled := True;
      Button3.Enabled := True;
      btnStart.Enabled := True;
    end;
    if ComboBox1.ItemIndex <> Ord(AKind) then
      ComboBox1.ItemIndex := Ord(AKind);
  finally
    FThemeGuard := False;
  end;
  Invalidate;
end;

procedure TInstallerLclForm.UpdateInfo;
begin
  if FPlanLoaded and Assigned(FPlan) then
    Label17.Caption := 'Software: ' + FPlan.Software + LineEnding +
      'Packages: ' + IntToStr(FPlan.PackageCount) + LineEnding +
      'Default folder: ' + FPlan.DefaultFolder
  else
    Label17.Caption := 'Waiting for a configuration file. Load zInstall2.conf or use --config.';
end;

procedure TInstallerLclForm.SetBusy(ABusy: Boolean);
begin
  FInstalling := ABusy;
  Edit1.Enabled := not ABusy;
  Edit2.Enabled := not ABusy;
  Button1.Enabled := not ABusy;
  Button2.Enabled := not ABusy;
  Button3.Enabled := not ABusy;
  ComboBox1.Enabled := not ABusy;
  btnStart.Enabled := True;
end;

procedure TInstallerLclForm.StepTo(AValue: Integer);
begin
  Label10.Font.Style := [];
  Label11.Font.Style := [];
  Label12.Font.Style := [];
  Label13.Font.Style := [];
  if AValue <= 0 then
    Label10.Font.Style := [fsBold]
  else if AValue = 1 then
    Label11.Font.Style := [fsBold]
  else if AValue <= 3 then
    Label12.Font.Style := [fsBold]
  else
    Label13.Font.Style := [fsBold];
end;

function TInstallerLclForm.LoadConfig(const AConfigPath: string): Boolean;
var
  NewPlan: TZInstallerPlan;
  Err: string;
begin
  Result := False;
  if Trim(AConfigPath) = '' then
  begin
    Label7.Caption := 'Select zInstall2.conf first';
    Exit;
  end;
  NewPlan := nil;
  if not FEngine.LoadPlan(AConfigPath, NewPlan, Err) then
  begin
    NewPlan.Free;
    Label7.Caption := Err;
    Label8.Caption := 'Config error';
    AppendLogLine('CONFIG ERROR: ' + Err);
    Exit;
  end;
  FPlan.Free;
  FPlan := NewPlan;
  FPlanLoaded := True;
  Edit1.Text := AConfigPath;
  Label7.Caption := Format('Loaded "%s"  ·  %d package(s)', [FPlan.Software, FPlan.PackageCount]);
  if Trim(Edit2.Text) = '' then
  begin
    if Trim(FPlan.DefaultFolder) <> '' then
      Edit2.Text := FPlan.DefaultFolder
    else
      Edit2.Text := FPlan.Software;
  end;
  UpdateInfo;
  if not FInstalling then
  begin
    Label8.Caption := 'Configuration ready';
    StepTo(1);
  end;
  Result := True;
end;

procedure TInstallerLclForm.AppendLogLine(const AText: string);
begin
  Memo1.Lines.Add(AText);
end;

procedure TInstallerLclForm.UpdateProgressView(const AState: string; APercent: Integer);
var
  P: Integer;
begin
  P := APercent;
  if P < 0 then
    P := 0
  else if P > 100 then
    P := 100;
  ProgressBar1.Position := P;
  Label15.Caption := IntToStr(P) + '%';
  if Trim(AState) <> '' then
  begin
    Label8.Caption := AState;
    Label7.Caption := AState;
  end;
  if P >= 100 then
    StepTo(4)
  else if P >= 12 then
    StepTo(3)
  else
    StepTo(2);
end;

procedure TInstallerLclForm.StartInstall;
var
  Conf, Dest: string;
begin
  if FInstalling then
    Exit;
  if FCompleted then
  begin
    Close;
    Exit;
  end;
  Conf := Trim(Edit1.Text);
  Dest := Trim(Edit2.Text);
  if (Conf = '') or (not LoadConfig(Conf)) then
  begin
    Label8.Caption := 'Invalid configuration';
    Exit;
  end;
  if Dest = '' then
  begin
    Label8.Caption := 'Destination folder is required';
    Exit;
  end;
  FCompleted := False;
  ProgressBar1.Position := 0;
  Label15.Caption := '0%';
  Label8.Caption := 'Preparing installation...';
  Label7.Caption := 'Starting install worker...';
  Memo1.Lines.Clear;
  StepTo(1);
  SetBusy(True);
  btnStart.Caption := 'Installing...';
  btnStart.Enabled := False;
  AppendLogLine('START: ' + Conf);
  AppendLogLine('DEST: ' + Dest);
  FWorker := TInstallWorker.Create(Self, Conf, Dest);
  FWorker.Start;
end;

procedure TInstallerLclForm.FinishInstall(AOk: Boolean; const ARes: TZInstallerInstallResult);
begin
  FWorker := nil;
  FInstalling := False;
  SetBusy(False);
  if AOk then
  begin
    FCompleted := True;
    ProgressBar1.Position := 100;
    Label15.Caption := '100%';
    Label8.Caption := Format('Completed  ·  %d file(s)', [ARes.FileCount]);
    Label7.Caption := 'Installed to ' + Trim(Edit2.Text);
    StepTo(4);
    AppendLogLine(Format('RESULT: PASS files=%d packages=%d bytes=%d',
      [ARes.FileCount, ARes.PackageCount, ARes.InstalledBytes]));
    if ARes.UninstallPath <> '' then
      AppendLogLine('UNINSTALL: ' + ARes.UninstallPath);
    btnStart.Caption := 'Finish';
    btnStart.Enabled := True;
  end
  else
  begin
    FCompleted := False;
    Label8.Caption := 'Failed: ' + ARes.ErrorMessage;
    Label7.Caption := 'Installation did not complete';
    StepTo(2);
    AppendLogLine('RESULT: FAIL');
    AppendLogLine('ERROR: ' + ARes.ErrorMessage);
    btnStart.Caption := 'Retry Installation';
    btnStart.Enabled := True;
  end;
  Button3.Enabled := True;
end;

procedure TInstallerLclForm.HandleStyleChange(Sender: TObject);
var
  Idx: Integer;
begin
  if FThemeGuard or FInstalling then
    Exit;
  Idx := ComboBox1.ItemIndex;
  if (Idx >= 0) and (Idx <= Ord(High(TStyleKind))) then
    ApplyTheme(TStyleKind(Idx));
end;

procedure TInstallerLclForm.HandleBtnBrowseConf(Sender: TObject);
var
  Dlg: TOpenDialog;
  P: string;
begin
  if FInstalling then
    Exit;
  Dlg := TOpenDialog.Create(Self);
  try
    Dlg.Title := 'Select zInstall2.conf';
    Dlg.Filter := 'Installer config (zInstall2.conf)|zInstall2.conf|Config files (*.conf)|*.conf|All files (*.*)|*.*';
    P := Trim(Edit1.Text);
    if P <> '' then
    begin
      if FileExists(P) then
        Dlg.InitialDir := ExtractFileDir(ExpandFileName(P))
      else if DirectoryExists(P) then
        Dlg.InitialDir := P;
    end;
    if Dlg.Execute then
      LoadConfig(Dlg.FileName);
  finally
    Dlg.Free;
  end;
end;

procedure TInstallerLclForm.HandleBtnBrowseDest(Sender: TObject);
var
  Dlg: TSelectDirectoryDialog;
  P: string;
begin
  if FInstalling then
    Exit;
  Dlg := TSelectDirectoryDialog.Create(Self);
  try
    Dlg.Title := 'Select destination folder';
    P := Trim(Edit2.Text);
    if (P <> '') and DirectoryExists(P) then
      Dlg.InitialDir := P;
    if Dlg.Execute then
      Edit2.Text := Dlg.FileName;
  finally
    Dlg.Free;
  end;
end;

procedure TInstallerLclForm.HandleBtnStart(Sender: TObject);
begin
  StartInstall;
end;

procedure TInstallerLclForm.HandleBtnClose(Sender: TObject);
begin
  if FInstalling then
    Exit;
  Close;
end;

procedure TInstallerLclForm.HandleCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  if FInstalling then
    CanClose := False
  else
  begin
    if Assigned(FSmokeTimer) then
      FSmokeTimer.Enabled := False;
    CanClose := True;
  end;
end;

procedure TInstallerLclForm.HandleSmokeTimer(Sender: TObject);
begin
  FSmokeTimer.Enabled := False;
  Close;
end;

procedure TInstallerLclForm.HandleAutoTimer(Sender: TObject);
begin
  FAutoTimer.Enabled := False;
  StartInstall;
end;

end.
