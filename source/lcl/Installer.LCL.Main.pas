{
  ZInstaller2.0 - Lazarus / FPC (LCL) installer interface.
  Copyright (C) 2026 PassByYou888 (lao zhang)
  Licensed under the GNU General Public License v3.0 or later.
  See LICENSE and THIRD_PARTY_NOTICES.md in the repository root.
}

{$IFDEF FPC}
  {$MODE DELPHI}{$H+}{$CODEPAGE UTF8}
{$ENDIF}

unit Installer.LCL.Main;

interface

uses
  SysUtils, Classes, Graphics, Controls, Forms, Dialogs, StdCtrls, ExtCtrls,
  ZInstaller2.Core, ZInstaller2.LCL.Theme, ZInstaller2.LCL.Widgets;

type
  TInstallerLclForm = class;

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
  private
    FStyleKind: TZThemeKind;
    FTheme: TZTheme;
    FThemeGuard: Boolean;
    FEngine: TZInstallerEngine;
    FPlan: TZInstallerPlan;
    FPlanLoaded: Boolean;
    FInstalling: Boolean;
    FCompleted: Boolean;
    FWorker: TInstallWorker;
    FStatusText: string;
    FStatusKind: Integer;
    FSmokeTimer, FAutoTimer: TTimer;

    FHeader: TZHeroHeader;
    FCardMain, FCardSide: TZPaintPanel;
    FLblSectionTitle, FLblSectionHint, FLblConfCaption, FLblDestCaption: TLabel;
    FLblConfigMeta, FLblStatus, FLblProgressText: TLabel;
    FShellConf, FShellDest: TZPaintPanel;
    FEditConf, FEditDest: TEdit;
    FBtnBrowseConf, FBtnBrowseDest: TZFlatButton;
    FProgress: TZProgressBar;
    FLblLogTitle, FLblLogHint: TLabel;
    FLogShell: TZPaintPanel;
    FMemoLog: TMemo;
    FLblFlowTitle, FLblInfo, FLblThemeTitle, FLblThemeNote: TLabel;
    FStepList: TZStepList;
    FTagStatus: TZTag;
    FStyleButtons: array[0..3] of TZFlatButton;
    FLblFoot: TLabel;
    FBtnStart, FBtnClose: TZFlatButton;

    procedure BuildUI;
    procedure ApplyTheme(AKind: TZThemeKind);
    procedure ApplyLabel(ALabel: TLabel; AColor: TColor; ASize: Integer; ABold: Boolean);
    procedure SetStatusTag(const AText: string; AKind: Integer);
    procedure UpdateInfo;
    procedure SetBusy(ABusy: Boolean);
    procedure StepTo(AValue: Integer);
    function LoadConfig(const AConfigPath: string): Boolean;
    procedure StartInstall;
    procedure FinishInstall(AOk: Boolean; const ARes: TZInstallerInstallResult);
    procedure AppendLogLine(const AText: string);
    procedure UpdateProgressView(const AState: string; APercent: Integer);
    procedure HandleStyleButtonClick(Sender: TObject);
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

implementation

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
  FStyleKind := DefaultThemeKind;
  FTheme := GetTheme(FStyleKind);
  FEngine := TZInstallerEngine.Create;
  FPlan := nil;
  FPlanLoaded := False;
  FInstalling := False;
  FCompleted := False;
  FWorker := nil;
  FStatusText := '就绪';
  FStatusKind := 0;

  Caption := 'ZInstaller2 · Lazarus + FPC';
  BorderStyle := bsSingle;
  BorderIcons := [biSystemMenu, biMinimize];
  Position := poScreenCenter;
  ClientWidth := 1020;
  ClientHeight := 720;
  KeyPreview := True;

  BuildUI;
  OnCloseQuery := HandleCloseQuery;

  if GetSwitchValue('style', StyleId) then
    FStyleKind := GetThemeById(StyleId).Kind;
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
    FEditDest.Text := Dest;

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

procedure TInstallerLclForm.BuildUI;
var
  I: Integer;
begin
  FHeader := TZHeroHeader.Create(Self);
  FHeader.Parent := Self;
  FHeader.SetBounds(0, 0, ClientWidth, 156);

  FCardMain := TZPaintPanel.Create(Self);
  FCardMain.Parent := Self;
  FCardMain.SetBounds(24, 176, 660, 464);

  FCardSide := TZPaintPanel.Create(Self);
  FCardSide.Parent := Self;
  FCardSide.SetBounds(700, 176, 296, 464);

  FLblSectionTitle := TLabel.Create(Self);
  FLblSectionTitle.Parent := FCardMain;
  FLblSectionTitle.AutoSize := False;
  FLblSectionTitle.Caption := '安装配置';
  FLblSectionTitle.SetBounds(22, 16, 300, 26);

  FLblSectionHint := TLabel.Create(Self);
  FLblSectionHint.Parent := FCardMain;
  FLblSectionHint.AutoSize := False;
  FLblSectionHint.Caption := '载入 zInstall2.conf 并确认目标目录；支持静默参数 --silent。';
  FLblSectionHint.SetBounds(22, 42, 600, 18);

  FLblConfCaption := TLabel.Create(Self);
  FLblConfCaption.Parent := FCardMain;
  FLblConfCaption.AutoSize := False;
  FLblConfCaption.Caption := '安装配置 · zInstall2.conf';
  FLblConfCaption.SetBounds(22, 70, 300, 18);

  FShellConf := TZPaintPanel.Create(Self);
  FShellConf.Parent := FCardMain;
  FShellConf.SetBounds(22, 92, 616, 42);

  FEditConf := TEdit.Create(Self);
  FEditConf.Parent := FShellConf;
  FEditConf.BorderStyle := bsNone;
  FEditConf.SetBounds(12, 8, 486, 26);
  FEditConf.Text := '';

  FBtnBrowseConf := TZFlatButton.Create(Self);
  FBtnBrowseConf.Parent := FShellConf;
  FBtnBrowseConf.SetBounds(508, 6, 96, 30);
  FBtnBrowseConf.Caption := '浏览…';
  FBtnBrowseConf.OnClick := HandleBtnBrowseConf;

  FLblDestCaption := TLabel.Create(Self);
  FLblDestCaption.Parent := FCardMain;
  FLblDestCaption.AutoSize := False;
  FLblDestCaption.Caption := '安装目录 · Destination';
  FLblDestCaption.SetBounds(22, 142, 300, 18);

  FShellDest := TZPaintPanel.Create(Self);
  FShellDest.Parent := FCardMain;
  FShellDest.SetBounds(22, 164, 616, 42);

  FEditDest := TEdit.Create(Self);
  FEditDest.Parent := FShellDest;
  FEditDest.BorderStyle := bsNone;
  FEditDest.SetBounds(12, 8, 486, 26);
  FEditDest.Text := '';

  FBtnBrowseDest := TZFlatButton.Create(Self);
  FBtnBrowseDest.Parent := FShellDest;
  FBtnBrowseDest.SetBounds(508, 6, 96, 30);
  FBtnBrowseDest.Caption := '浏览…';
  FBtnBrowseDest.OnClick := HandleBtnBrowseDest;

  FLblConfigMeta := TLabel.Create(Self);
  FLblConfigMeta.Parent := FCardMain;
  FLblConfigMeta.AutoSize := False;
  FLblConfigMeta.Caption := '等待载入配置…';
  FLblConfigMeta.SetBounds(22, 216, 360, 18);

  FLblStatus := TLabel.Create(Self);
  FLblStatus.Parent := FCardMain;
  FLblStatus.AutoSize := False;
  FLblStatus.Alignment := taRightJustify;
  FLblStatus.Caption := '就绪';
  FLblStatus.SetBounds(388, 216, 250, 18);

  FLblProgressText := TLabel.Create(Self);
  FLblProgressText.Parent := FCardMain;
  FLblProgressText.AutoSize := False;
  FLblProgressText.Alignment := taRightJustify;
  FLblProgressText.Caption := '0%';
  FLblProgressText.SetBounds(520, 240, 118, 18);

  FProgress := TZProgressBar.Create(Self);
  FProgress.Parent := FCardMain;
  FProgress.SetBounds(22, 262, 616, 14);

  FLblLogTitle := TLabel.Create(Self);
  FLblLogTitle.Parent := FCardMain;
  FLblLogTitle.AutoSize := False;
  FLblLogTitle.Caption := '安装日志';
  FLblLogTitle.SetBounds(22, 292, 200, 18);

  FLblLogHint := TLabel.Create(Self);
  FLblLogHint.Parent := FCardMain;
  FLblLogHint.AutoSize := False;
  FLblLogHint.Alignment := taRightJustify;
  FLblLogHint.Caption := 'LIVE LOG · UTF-8';
  FLblLogHint.SetBounds(430, 292, 208, 18);

  FLogShell := TZPaintPanel.Create(Self);
  FLogShell.Parent := FCardMain;
  FLogShell.SetBounds(22, 316, 616, 126);

  FMemoLog := TMemo.Create(Self);
  FMemoLog.Parent := FLogShell;
  FMemoLog.SetBounds(10, 8, 596, 110);
  FMemoLog.BorderStyle := bsNone;
  FMemoLog.ReadOnly := True;
  FMemoLog.ScrollBars := ssNone;
  FMemoLog.WordWrap := False;
  FMemoLog.Lines.Clear;

  FLblFlowTitle := TLabel.Create(Self);
  FLblFlowTitle.Parent := FCardSide;
  FLblFlowTitle.AutoSize := False;
  FLblFlowTitle.Caption := 'INSTALL FLOW';
  FLblFlowTitle.SetBounds(20, 18, 200, 16);

  FStepList := TZStepList.Create(Self);
  FStepList.Parent := FCardSide;
  FStepList.SetBounds(16, 36, 264, 208);
  FStepList.SetStep(0, '读取配置', '解析 zInstall2.conf 与软件信息');
  FStepList.SetStep(1, '校验安装包', '检查包文件存在性与 MD5');
  FStepList.SetStep(2, '解包安装', '流式解码并写入目标目录');
  FStepList.SetStep(3, '安装完成', '生成卸载脚本与安装日志');

  FTagStatus := TZTag.Create(Self);
  FTagStatus.Parent := FCardSide;
  FTagStatus.SetBounds(20, 250, 96, 26);

  FLblInfo := TLabel.Create(Self);
  FLblInfo.Parent := FCardSide;
  FLblInfo.AutoSize := False;
  FLblInfo.WordWrap := True;
  FLblInfo.Caption := '等待载入安装配置。';
  FLblInfo.SetBounds(20, 282, 256, 58);

  FLblThemeTitle := TLabel.Create(Self);
  FLblThemeTitle.Parent := FCardSide;
  FLblThemeTitle.AutoSize := False;
  FLblThemeTitle.Caption := '界面风格 · THEME';
  FLblThemeTitle.SetBounds(20, 346, 200, 16);

  for I := 0 to ThemeCount - 1 do
  begin
    FStyleButtons[I] := TZFlatButton.Create(Self);
    FStyleButtons[I].Parent := FCardSide;
    FStyleButtons[I].SetBounds(20 + (I mod 2) * 132, 364 + (I div 2) * 34, 124, 28);
    FStyleButtons[I].Caption := ThemeDisplayName(ThemeKindByIndex(I));
    FStyleButtons[I].Font.Size := 9;
    FStyleButtons[I].Tag := I;
    FStyleButtons[I].OnClick := HandleStyleButtonClick;
  end;

  FLblThemeNote := TLabel.Create(Self);
  FLblThemeNote.Parent := FCardSide;
  FLblThemeNote.AutoSize := False;
  FLblThemeNote.WordWrap := True;
  FLblThemeNote.Caption := '';
  FLblThemeNote.SetBounds(20, 432, 256, 24);

  FLblFoot := TLabel.Create(Self);
  FLblFoot.Parent := Self;
  FLblFoot.AutoSize := False;
  FLblFoot.Caption := 'Lazarus 4.x / FPC 3.2 · LCL 原生界面 · 支持 4 套主题与静默安装';
  FLblFoot.SetBounds(28, 670, 680, 18);

  FBtnStart := TZFlatButton.Create(Self);
  FBtnStart.Parent := Self;
  FBtnStart.SetBounds(780, 656, 122, 42);
  FBtnStart.Caption := '开始安装';
  FBtnStart.OnClick := HandleBtnStart;

  FBtnClose := TZFlatButton.Create(Self);
  FBtnClose.Parent := Self;
  FBtnClose.SetBounds(914, 656, 82, 42);
  FBtnClose.Caption := '退出';
  FBtnClose.OnClick := HandleBtnClose;
end;

procedure TInstallerLclForm.ApplyLabel(ALabel: TLabel; AColor: TColor; ASize: Integer; ABold: Boolean);
begin
  ALabel.Transparent := False;
  ALabel.Color := AColor;
  ALabel.Font.Name := FTheme.BodyFont;
  ALabel.Font.Size := ASize;
  if ABold then
    ALabel.Font.Style := [fsBold]
  else
    ALabel.Font.Style := [];
  ALabel.Font.Color := FTheme.Text;
end;

procedure TInstallerLclForm.ApplyTheme(AKind: TZThemeKind);
var
  I: Integer;
  Kind: TZThemeKind;
begin
  FStyleKind := AKind;
  FTheme := GetTheme(AKind);
  FThemeGuard := True;
  try
    Color := FTheme.Background;
    Font.Name := FTheme.BodyFont;
    Font.Size := 10;
    Font.Color := FTheme.Text;

    FHeader.SetThemeData(FTheme);
    FHeader.SetContent('ZInstaller 2.0',
      '现代化 ZDB2 安装器 · Lazarus + FPC / LCL 原生界面',
      'Z INSTALLER 2.0  ·  LAZARUS + FPC',
      'STYLE · ' + FTheme.DisplayName);

    FCardMain.BehindColor := FTheme.Background;
    FCardMain.FillColor := FTheme.Card;
    FCardMain.BorderColor := FTheme.CardBorder;
    FCardMain.BorderWidth := 1;
    FCardMain.Radius := FTheme.Radius;
    FCardMain.Invalidate;

    FCardSide.BehindColor := FTheme.Background;
    FCardSide.FillColor := FTheme.Card;
    FCardSide.BorderColor := FTheme.CardBorder;
    FCardSide.BorderWidth := 1;
    FCardSide.Radius := FTheme.Radius;
    FCardSide.Invalidate;

    ApplyLabel(FLblSectionTitle, FTheme.Card, 14, True);
    FLblSectionTitle.Font.Color := FTheme.Text;
    ApplyLabel(FLblSectionHint, FTheme.Card, 9, False);
    FLblSectionHint.Font.Color := FTheme.TextMuted;
    ApplyLabel(FLblConfCaption, FTheme.Card, 9, True);
    FLblConfCaption.Font.Color := FTheme.TextMuted;
    ApplyLabel(FLblDestCaption, FTheme.Card, 9, True);
    FLblDestCaption.Font.Color := FTheme.TextMuted;
    ApplyLabel(FLblConfigMeta, FTheme.Card, 9, True);
    FLblConfigMeta.Font.Color := FTheme.Text;
    ApplyLabel(FLblStatus, FTheme.Card, 9, False);
    FLblStatus.Font.Color := FTheme.TextMuted;
    ApplyLabel(FLblProgressText, FTheme.Card, 9, True);
    FLblProgressText.Font.Color := FTheme.Accent;
    ApplyLabel(FLblLogTitle, FTheme.Card, 10, True);
    FLblLogTitle.Font.Color := FTheme.Text;
    ApplyLabel(FLblLogHint, FTheme.Card, 8, True);
    FLblLogHint.Font.Color := FTheme.TextMuted;

    FShellConf.BehindColor := FTheme.Card;
    FShellConf.FillColor := FTheme.InputBg;
    FShellConf.BorderColor := FTheme.InputBorder;
    FShellConf.BorderWidth := 1;
    FShellConf.Radius := 8;
    FShellConf.Invalidate;
    FShellDest.BehindColor := FTheme.Card;
    FShellDest.FillColor := FTheme.InputBg;
    FShellDest.BorderColor := FTheme.InputBorder;
    FShellDest.BorderWidth := 1;
    FShellDest.Radius := 8;
    FShellDest.Invalidate;

    FEditConf.Color := FTheme.InputBg;
    FEditConf.Font.Name := FTheme.BodyFont;
    FEditConf.Font.Size := 10;
    FEditConf.Font.Color := FTheme.Text;
    FEditDest.Color := FTheme.InputBg;
    FEditDest.Font.Name := FTheme.BodyFont;
    FEditDest.Font.Size := 10;
    FEditDest.Font.Color := FTheme.Text;

    FBtnBrowseConf.Font.Name := FTheme.BodyFont;
    FBtnBrowseConf.Font.Size := 9;
    FBtnBrowseConf.Configure(zbSecondary, FTheme, FTheme.InputBg);
    FBtnBrowseDest.Font.Name := FTheme.BodyFont;
    FBtnBrowseDest.Font.Size := 9;
    FBtnBrowseDest.Configure(zbSecondary, FTheme, FTheme.InputBg);

    FProgress.BehindColor := FTheme.Card;
    FProgress.TrackColor := FTheme.ProgressTrack;
    FProgress.FillColor := FTheme.ProgressFill;
    FProgress.FillColor2 := FTheme.ProgressFill2;
    FProgress.TextColor := FTheme.Text;
    FProgress.Radius := 7;
    FProgress.Invalidate;

    FLogShell.BehindColor := FTheme.Card;
    FLogShell.FillColor := FTheme.LogBg;
    FLogShell.BorderColor := FTheme.CardBorder;
    FLogShell.BorderWidth := 1;
    FLogShell.Radius := 8;
    FLogShell.Invalidate;
    FMemoLog.Color := FTheme.LogBg;
    FMemoLog.Font.Name := FTheme.LogFont;
    FMemoLog.Font.Size := 9;
    FMemoLog.Font.Color := FTheme.LogText;

    ApplyLabel(FLblFlowTitle, FTheme.Card, 8, True);
    FLblFlowTitle.Font.Color := FTheme.TextMuted;
    FStepList.BehindColor := FTheme.Card;
    FStepList.AccentColor := FTheme.Accent;
    FStepList.AccentSoftColor := FTheme.AccentSoft;
    FStepList.AccentTextColor := FTheme.AccentText;
    FStepList.TextColor := FTheme.Text;
    FStepList.MutedColor := FTheme.TextMuted;
    FStepList.LineColor := FTheme.CardBorder;
    FStepList.TitleFontName := FTheme.TitleFont;
    FStepList.BodyFontName := FTheme.BodyFont;
    FStepList.Invalidate;

    ApplyLabel(FLblInfo, FTheme.Card, 9, False);
    FLblInfo.Font.Color := FTheme.TextMuted;
    ApplyLabel(FLblThemeTitle, FTheme.Card, 8, True);
    FLblThemeTitle.Font.Color := FTheme.TextMuted;
    for I := 0 to ThemeCount - 1 do
    begin
      Kind := ThemeKindByIndex(I);
      FStyleButtons[I].Caption := ThemeDisplayName(Kind);
      FStyleButtons[I].Font.Name := FTheme.BodyFont;
      FStyleButtons[I].Font.Size := 9;
      FStyleButtons[I].Tag := I;
      if Kind = FStyleKind then
        FStyleButtons[I].Configure(zbPrimary, FTheme, FTheme.Card)
      else
        FStyleButtons[I].Configure(zbSecondary, FTheme, FTheme.Card);
      FStyleButtons[I].Invalidate;
    end;
    ApplyLabel(FLblThemeNote, FTheme.Card, 8, False);
    FLblThemeNote.Font.Color := FTheme.TextMuted;
    FLblThemeNote.Caption := FTheme.Tagline;

    ApplyLabel(FLblFoot, FTheme.Background, 9, False);
    FLblFoot.Font.Color := FTheme.TextMuted;

    FBtnStart.Font.Name := FTheme.BodyFont;
    FBtnStart.Font.Size := 10;
    FBtnStart.Configure(zbPrimary, FTheme, FTheme.Background);
    FBtnClose.Font.Name := FTheme.BodyFont;
    FBtnClose.Font.Size := 10;
    FBtnClose.Configure(zbSecondary, FTheme, FTheme.Background);

    SetStatusTag(FStatusText, FStatusKind);
  finally
    FThemeGuard := False;
  end;
  Invalidate;
end;

procedure TInstallerLclForm.SetStatusTag(const AText: string; AKind: Integer);
var
  Fill, Brd, Txt, Dot: TColor;
begin
  FStatusText := AText;
  FStatusKind := AKind;
  case AKind of
    1:
      begin
        Fill := FTheme.AccentSoft;
        Brd := BlendColor(FTheme.AccentSoft, FTheme.Accent, 55);
        Txt := FTheme.Text;
        Dot := FTheme.Accent;
      end;
    2:
      begin
        Fill := BlendColor(FTheme.Success, FTheme.Card, 78);
        Brd := FTheme.Success;
        Txt := FTheme.Text;
        Dot := FTheme.Success;
      end;
    3:
      begin
        Fill := BlendColor(FTheme.Danger, FTheme.Card, 80);
        Brd := FTheme.Danger;
        Txt := FTheme.Text;
        Dot := FTheme.Danger;
      end;
    4:
      begin
        Fill := BlendColor(FTheme.Warning, FTheme.Card, 80);
        Brd := FTheme.Warning;
        Txt := FTheme.Text;
        Dot := FTheme.Warning;
      end;
  else
    Fill := FTheme.SurfaceAlt;
    Brd := FTheme.CardBorder;
    Txt := FTheme.TextMuted;
    Dot := FTheme.TextMuted;
  end;
  FTagStatus.BehindColor := FTheme.Card;
  FTagStatus.FillColor := Fill;
  FTagStatus.BorderColor := Brd;
  FTagStatus.TextColor := Txt;
  FTagStatus.DotColor := Dot;
  FTagStatus.Radius := 12;
  FTagStatus.Font.Name := FTheme.BodyFont;
  FTagStatus.Font.Size := 9;
  FTagStatus.Font.Style := [fsBold];
  FTagStatus.SetCaption(AText);
end;

procedure TInstallerLclForm.UpdateInfo;
begin
  if FPlanLoaded and Assigned(FPlan) then
    FLblInfo.Caption := '软件：' + FPlan.Software + LineEnding +
      '安装包：' + IntToStr(FPlan.PackageCount) + ' 个' + LineEnding +
      '默认目录：' + FPlan.DefaultFolder
  else
    FLblInfo.Caption := '等待载入安装配置。';
end;

procedure TInstallerLclForm.SetBusy(ABusy: Boolean);
var
  I: Integer;
begin
  FInstalling := ABusy;
  FEditConf.Enabled := not ABusy;
  FEditDest.Enabled := not ABusy;
  FBtnBrowseConf.Enabled := not ABusy;
  FBtnBrowseDest.Enabled := not ABusy;
  for I := 0 to ThemeCount - 1 do
    FStyleButtons[I].Enabled := not ABusy;
  FBtnClose.Enabled := not ABusy;
  FBtnStart.Enabled := True;
end;

procedure TInstallerLclForm.StepTo(AValue: Integer);
begin
  FStepList.SetActive(AValue);
end;

function TInstallerLclForm.LoadConfig(const AConfigPath: string): Boolean;
var
  NewPlan: TZInstallerPlan;
  Err: string;
begin
  Result := False;
  if Trim(AConfigPath) = '' then
  begin
    SetStatusTag('缺少配置', 4);
    FLblConfigMeta.Caption := '请选择 zInstall2.conf';
    Exit;
  end;
  NewPlan := nil;
  if not FEngine.LoadPlan(AConfigPath, NewPlan, Err) then
  begin
    NewPlan.Free;
    SetStatusTag('配置失败', 3);
    FLblConfigMeta.Caption := Err;
    FLblStatus.Caption := Err;
    if not FInstalling then
      AppendLogLine('配置读取失败：' + Err);
    Exit;
  end;
  FPlan.Free;
  FPlan := NewPlan;
  FPlanLoaded := True;
  FEditConf.Text := AConfigPath;
  FLblConfigMeta.Caption := Format('已载入「%s」 · %d 个安装包', [FPlan.Software, FPlan.PackageCount]);
  if Trim(FEditDest.Text) = '' then
  begin
    if Trim(FPlan.DefaultFolder) <> '' then
      FEditDest.Text := FPlan.DefaultFolder
    else
      FEditDest.Text := FPlan.Software;
  end;
  UpdateInfo;
  if not FInstalling then
  begin
    SetStatusTag('配置就绪', 1);
    FLblStatus.Caption := '配置读取完成，可以开始安装';
    StepTo(1);
  end;
  Result := True;
end;

procedure TInstallerLclForm.AppendLogLine(const AText: string);
begin
  FMemoLog.Lines.Add(AText);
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
  FProgress.Value := P;
  FProgress.Invalidate;
  FLblProgressText.Caption := IntToStr(P) + '%';
  if Trim(AState) <> '' then
  begin
    FLblStatus.Caption := AState;
    FLblConfigMeta.Caption := AState;
  end;
  if P >= 12 then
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
  Conf := Trim(FEditConf.Text);
  Dest := Trim(FEditDest.Text);
  if (Conf = '') or (not LoadConfig(Conf)) then
  begin
    SetStatusTag('配置错误', 4);
    FLblStatus.Caption := '请选择有效的安装配置';
    Exit;
  end;
  if Dest = '' then
  begin
    SetStatusTag('缺少目录', 4);
    FLblStatus.Caption := '请填写安装目录';
    Exit;
  end;
  FCompleted := False;
  FProgress.Value := 0;
  FLblProgressText.Caption := '0%';
  FLblStatus.Caption := '正在准备安装…';
  FLblConfigMeta.Caption := '正在启动安装任务…';
  FMemoLog.Lines.Clear;
  SetStatusTag('安装中', 1);
  StepTo(1);
  SetBusy(True);
  FBtnStart.Caption := '安装中…';
  FBtnStart.Enabled := False;
  AppendLogLine('开始安装：' + Conf);
  AppendLogLine('目标目录：' + Dest);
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
    FProgress.Value := 100;
    FLblProgressText.Caption := '100%';
    FLblStatus.Caption := Format('安装完成 · %d 个文件', [ARes.FileCount]);
    FLblConfigMeta.Caption := '已安装到 ' + Trim(FEditDest.Text);
    StepTo(5);
    SetStatusTag('安装完成', 2);
    AppendLogLine(Format('RESULT: PASS files=%d packages=%d bytes=%d',
      [ARes.FileCount, ARes.PackageCount, ARes.InstalledBytes]));
    if ARes.UninstallPath <> '' then
      AppendLogLine('卸载脚本：' + ARes.UninstallPath);
    FBtnStart.Caption := '完成';
    FBtnStart.Enabled := True;
  end
  else
  begin
    FCompleted := False;
    SetStatusTag('安装失败', 3);
    FLblStatus.Caption := '失败：' + ARes.ErrorMessage;
    FLblConfigMeta.Caption := '安装未完成';
    StepTo(2);
    AppendLogLine('RESULT: FAIL');
    AppendLogLine('ERROR: ' + ARes.ErrorMessage);
    FBtnStart.Caption := '重试安装';
    FBtnStart.Enabled := True;
  end;
  FBtnClose.Enabled := True;
end;

procedure TInstallerLclForm.HandleStyleButtonClick(Sender: TObject);
var
  Idx: Integer;
begin
  if FThemeGuard or FInstalling then
    Exit;
  Idx := (Sender as TZFlatButton).Tag;
  if (Idx >= 0) and (Idx < ThemeCount) then
    ApplyTheme(ThemeKindByIndex(Idx));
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
    Dlg.Title := '选择 zInstall2.conf';
    Dlg.Filter := '安装配置 (zInstall2.conf)|zInstall2.conf|配置文件 (*.conf)|*.conf|所有文件 (*.*)|*.*';
    P := Trim(FEditConf.Text);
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
    Dlg.Title := '选择安装目录';
    P := Trim(FEditDest.Text);
    if P <> '' then
    begin
      if DirectoryExists(P) then
        Dlg.InitialDir := P;
    end;
    if Dlg.Execute then
      FEditDest.Text := Dlg.FileName;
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