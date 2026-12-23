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
  published
    PnlHeader: TPanel;
    LblTitle: TLabel;
    LblSubtitle: TLabel;
    LblStyle: TLabel;
    CboStyle: TComboBox;
    LblConfigTitle: TLabel;
    LblConfigHint: TLabel;
    EdtConfig: TEdit;
    BtnBrowseConf: TButton;
    LblDestHint: TLabel;
    EdtDest: TEdit;
    BtnBrowseDest: TButton;
    LblStatus: TLabel;
    LblReady: TLabel;
    LblFlowTitle: TLabel;
    LblStep1: TLabel;
    LblStep2: TLabel;
    LblStep3: TLabel;
    LblStep4: TLabel;
    LblProgressTitle: TLabel;
    LblPercent: TLabel;
    PrgInstall: TProgressBar;
    LblLogTitle: TLabel;
    MemoLog: TMemo;
    LblFlowHint: TLabel;
    LblThemeHint: TLabel;
    BtnStart: TButton;
    BtnClose: TButton;
    procedure HandleStyleChange(Sender: TObject);
    procedure HandleBtnBrowseConf(Sender: TObject);
    procedure HandleBtnBrowseDest(Sender: TObject);
    procedure HandleBtnStart(Sender: TObject);
    procedure HandleBtnClose(Sender: TObject);
    procedure HandleCloseQuery(Sender: TObject; var CanClose: Boolean);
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
    procedure ApplyTheme(AKind: TStyleKind);
    procedure UpdateInfo;
    procedure SetBusy(ABusy: Boolean);
    procedure StepTo(AValue: Integer);
    function LoadConfig(const AConfigPath: string): Boolean;
    procedure StartInstall;
    procedure FinishInstall(AOk: Boolean; const ARes: TZInstallerInstallResult);
    procedure AppendLogLine(const AText: string);
    procedure UpdateProgressView(const AState: string; APercent: Integer);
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
    EdtDest.Text := Dest;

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

procedure TInstallerLclForm.ApplyTheme(AKind: TStyleKind);
begin
  FStyleKind := AKind;
  FStyle := PaletteFor(AKind);
  FThemeGuard := True;
  try
    Color := FStyle.Background;
    Font.Color := FStyle.Text;
    PnlHeader.Color := FStyle.Card;
    PnlHeader.BevelOuter := bvNone;

    LblTitle.Font.Color := FStyle.Text;
    LblSubtitle.Font.Color := FStyle.Muted;
    LblStyle.Font.Color := FStyle.Muted;

    CboStyle.Color := FStyle.InputBg;
    CboStyle.Font.Color := FStyle.Text;

    LblConfigTitle.Font.Color := FStyle.Accent;
    LblConfigHint.Font.Color := FStyle.Muted;
    LblDestHint.Font.Color := FStyle.Muted;
    LblStatus.Font.Color := FStyle.Text;
    LblReady.Font.Color := FStyle.Muted;
    LblFlowTitle.Font.Color := FStyle.Accent;
    LblFlowHint.Font.Color := FStyle.Muted;
    LblThemeHint.Font.Color := FStyle.Muted;
    LblStep1.Font.Color := FStyle.Text;
    LblStep2.Font.Color := FStyle.Text;
    LblStep3.Font.Color := FStyle.Text;
    LblStep4.Font.Color := FStyle.Text;
    LblProgressTitle.Font.Color := FStyle.Text;
    LblPercent.Font.Color := FStyle.Accent;
    LblLogTitle.Font.Color := FStyle.Text;

    EdtConfig.Color := FStyle.InputBg;
    EdtConfig.Font.Color := FStyle.Text;
    EdtDest.Color := FStyle.InputBg;
    EdtDest.Font.Color := FStyle.Text;
    MemoLog.Color := FStyle.LogBg;
    MemoLog.Font.Color := FStyle.LogText;
    PrgInstall.Color := FStyle.Card;

    BtnBrowseConf.Font.Color := FStyle.Text;
    BtnBrowseDest.Font.Color := FStyle.Text;
    BtnClose.Font.Color := FStyle.Text;
    BtnStart.Font.Color := FStyle.ButtonText;
    if not FInstalling then
    begin
      BtnBrowseConf.Enabled := True;
      BtnBrowseDest.Enabled := True;
      BtnClose.Enabled := True;
      BtnStart.Enabled := True;
    end;
    if CboStyle.ItemIndex <> Ord(AKind) then
      CboStyle.ItemIndex := Ord(AKind);
  finally
    FThemeGuard := False;
  end;
  Invalidate;
end;

procedure TInstallerLclForm.UpdateInfo;
begin
  if FPlanLoaded and Assigned(FPlan) then
    LblFlowHint.Caption := 'Software: ' + FPlan.Software + LineEnding +
      'Packages: ' + IntToStr(FPlan.PackageCount) + LineEnding +
      'Default folder: ' + FPlan.DefaultFolder
  else
    LblFlowHint.Caption := 'Waiting for a configuration file. Load zInstall2.conf or use --config.';
end;

procedure TInstallerLclForm.SetBusy(ABusy: Boolean);
begin
  FInstalling := ABusy;
  EdtConfig.Enabled := not ABusy;
  EdtDest.Enabled := not ABusy;
  BtnBrowseConf.Enabled := not ABusy;
  BtnBrowseDest.Enabled := not ABusy;
  BtnClose.Enabled := not ABusy;
  CboStyle.Enabled := not ABusy;
  BtnStart.Enabled := True;
end;

procedure TInstallerLclForm.StepTo(AValue: Integer);
begin
  LblStep1.Font.Style := [];
  LblStep2.Font.Style := [];
  LblStep3.Font.Style := [];
  LblStep4.Font.Style := [];
  if AValue <= 0 then
    LblStep1.Font.Style := [fsBold]
  else if AValue = 1 then
    LblStep2.Font.Style := [fsBold]
  else if AValue <= 3 then
    LblStep3.Font.Style := [fsBold]
  else
    LblStep4.Font.Style := [fsBold];
end;

function TInstallerLclForm.LoadConfig(const AConfigPath: string): Boolean;
var
  NewPlan: TZInstallerPlan;
  Err: string;
begin
  Result := False;
  if Trim(AConfigPath) = '' then
  begin
    LblStatus.Caption := 'Select zInstall2.conf first';
    Exit;
  end;
  NewPlan := nil;
  if not FEngine.LoadPlan(AConfigPath, NewPlan, Err) then
  begin
    NewPlan.Free;
    LblStatus.Caption := Err;
    LblReady.Caption := 'Config error';
    AppendLogLine('CONFIG ERROR: ' + Err);
    Exit;
  end;
  FPlan.Free;
  FPlan := NewPlan;
  FPlanLoaded := True;
  EdtConfig.Text := AConfigPath;
  LblStatus.Caption := Format('Loaded "%s"  ·  %d package(s)', [FPlan.Software, FPlan.PackageCount]);
  if Trim(EdtDest.Text) = '' then
  begin
    if Trim(FPlan.DefaultFolder) <> '' then
      EdtDest.Text := FPlan.DefaultFolder
    else
      EdtDest.Text := FPlan.Software;
  end;
  UpdateInfo;
  if not FInstalling then
  begin
    LblReady.Caption := 'Configuration ready';
    StepTo(1);
  end;
  Result := True;
end;

procedure TInstallerLclForm.AppendLogLine(const AText: string);
begin
  MemoLog.Lines.Add(AText);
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
  PrgInstall.Position := P;
  LblPercent.Caption := IntToStr(P) + '%';
  if Trim(AState) <> '' then
  begin
    LblReady.Caption := AState;
    LblStatus.Caption := AState;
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
  Conf := Trim(EdtConfig.Text);
  Dest := Trim(EdtDest.Text);
  if (Conf = '') or (not LoadConfig(Conf)) then
  begin
    LblReady.Caption := 'Invalid configuration';
    Exit;
  end;
  if Dest = '' then
  begin
    LblReady.Caption := 'Destination folder is required';
    Exit;
  end;
  FCompleted := False;
  PrgInstall.Position := 0;
  LblPercent.Caption := '0%';
  LblReady.Caption := 'Preparing installation...';
  LblStatus.Caption := 'Starting install worker...';
  MemoLog.Lines.Clear;
  StepTo(1);
  SetBusy(True);
  BtnStart.Caption := 'Installing...';
  BtnStart.Enabled := False;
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
    PrgInstall.Position := 100;
    LblPercent.Caption := '100%';
    LblReady.Caption := Format('Completed  ·  %d file(s)', [ARes.FileCount]);
    LblStatus.Caption := 'Installed to ' + Trim(EdtDest.Text);
    StepTo(4);
    AppendLogLine(Format('RESULT: PASS files=%d packages=%d bytes=%d',
      [ARes.FileCount, ARes.PackageCount, ARes.InstalledBytes]));
    if ARes.UninstallPath <> '' then
      AppendLogLine('UNINSTALL: ' + ARes.UninstallPath);
    BtnStart.Caption := 'Finish';
    BtnStart.Enabled := True;
  end
  else
  begin
    FCompleted := False;
    LblReady.Caption := 'Failed: ' + ARes.ErrorMessage;
    LblStatus.Caption := 'Installation did not complete';
    StepTo(2);
    AppendLogLine('RESULT: FAIL');
    AppendLogLine('ERROR: ' + ARes.ErrorMessage);
    BtnStart.Caption := 'Retry Installation';
    BtnStart.Enabled := True;
  end;
  BtnClose.Enabled := True;
end;

procedure TInstallerLclForm.HandleStyleChange(Sender: TObject);
var
  Idx: Integer;
begin
  if FThemeGuard or FInstalling then
    Exit;
  Idx := CboStyle.ItemIndex;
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
    P := Trim(EdtConfig.Text);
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
    P := Trim(EdtDest.Text);
    if (P <> '') and DirectoryExists(P) then
      Dlg.InitialDir := P;
    if Dlg.Execute then
      EdtDest.Text := Dlg.FileName;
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
