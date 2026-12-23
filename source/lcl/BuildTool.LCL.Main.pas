{
  ZInstaller2.0 - Lazarus / FPC (LCL) visual packager interface.
  Copyright (C) 2026 PassByYou888 (lao zhang)
  Licensed under the GNU General Public License v3.0 or later.
  See LICENSE and THIRD_PARTY_NOTICES.md in the repository root.
}

{$IFDEF FPC}
  {$MODE DELPHI}{$H+}{$CODEPAGE UTF8}
{$ENDIF}

unit BuildTool.LCL.Main;

interface

uses
  SysUtils, Classes, Graphics, Controls, Forms, Dialogs, StdCtrls, ExtCtrls,
  ZInstaller2.Core, ZInstaller2.Packager,
  ZInstaller2.LCL.Theme, ZInstaller2.LCL.Widgets;

type
  TBuildLclForm = class;

  TBuildWorker = class(TThread)
  private
    FOwnerForm: TBuildLclForm;
    FOptions: TZInstallerBuildOptions;
    FCopyInstallers: Boolean;
    FOk: Boolean;
    FSum: TZInstallerBuildSummary;
    FPendingLog: string;
    FPendingState: string;
    FPendingPercent: Integer;
    procedure EngineLog(const Text: string);
    procedure EngineProgress(const State: string; Percent: Integer; Total, Current: Int64);
    procedure SyncLog;
    procedure SyncProgress;
    procedure SyncDone;
  public
    constructor Create(AOwnerForm: TBuildLclForm; const AOptions: TZInstallerBuildOptions; ACopyInstallers: Boolean);
  protected
    procedure Execute; override;
  end;

  TBuildLclForm = class(TForm)
  private
    FStyleKind: TZThemeKind;
    FTheme: TZTheme;
    FThemeGuard: Boolean;
    FBusy: Boolean;
    FDone: Boolean;
    FWorker: TBuildWorker;
    FStatusText: string;
    FStatusKind: Integer;
    FSmokeTimer, FAutoTimer: TTimer;

    FHeader: TZHeroHeader;
    FCardMain, FCardSide: TZPaintPanel;
    FLblSectionTitle, FLblSectionHint: TLabel;
    FLblSourceCaption, FLblOutputCaption, FLblSoftwareCaption, FLblFolderCaption: TLabel;
    FShellSource, FShellOutput, FShellSoftware, FShellFolder, FShellPwd: TZPaintPanel;
    FEditSource, FEditOutput, FEditSoftware, FEditFolder, FEditPwd: TEdit;
    FBtnBrowseSource, FBtnBrowseOutput: TZFlatButton;
    FChkEncrypt, FChkCopy: TZCheckBox;
    FLblPwdCaption, FLblCopyNote: TLabel;
    FLblStatus, FLblProgressText, FLblLogTitle, FLblLogHint: TLabel;
    FProgress: TZProgressBar;
    FLogShell: TZPaintPanel;
    FMemoLog: TMemo;
    FLblFlowTitle, FLblInfo, FLblThemeTitle, FLblThemeNote, FLblCaps: TLabel;
    FStepList: TZStepList;
    FTagStatus: TZTag;
    FStyleButtons: array[0..3] of TZFlatButton;
    FLblFoot: TLabel;
    FBtnBuild, FBtnClose: TZFlatButton;

    procedure BuildUI;
    procedure ApplyTheme(AKind: TZThemeKind);
    procedure ApplyLabel(ALabel: TLabel; AColor: TColor; ASize: Integer; ABold: Boolean);
    procedure SetStatusTag(const AText: string; AKind: Integer);
    procedure SetBusy(ABusy: Boolean);
    procedure UpdatePwdState;
    procedure UpdateInfo;
    procedure StepTo(AValue: Integer);
    procedure AppendLogLine(const AText: string);
    procedure UpdateProgressView(const AState: string; APercent: Integer);
    procedure StartBuild;
    procedure FinishBuild(AOk: Boolean; const ASum: TZInstallerBuildSummary);
    procedure HandleStyleButtonClick(Sender: TObject);
    procedure HandleEncryptChange(Sender: TObject);
    procedure HandleBtnBrowseSource(Sender: TObject);
    procedure HandleBtnBrowseOutput(Sender: TObject);
    procedure HandleBtnBuild(Sender: TObject);
    procedure HandleBtnClose(Sender: TObject);
    procedure HandleCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure HandleSmokeTimer(Sender: TObject);
    procedure HandleAutoTimer(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  end;

function TryHandleBuildCommandLine(out ExitCode: Integer): Boolean;

implementation

type
  TBuildLogCollector = class
  public
    Lines: TStringList;
    constructor Create;
    destructor Destroy; override;
    procedure Add(const Text: string);
  end;

constructor TBuildLogCollector.Create;
begin
  inherited Create;
  Lines := TStringList.Create;
end;

destructor TBuildLogCollector.Destroy;
begin
  Lines.Free;
  inherited Destroy;
end;

procedure TBuildLogCollector.Add(const Text: string);
begin
  Lines.Add(Text);
end;

function CopyFileSimple(const Src, Dst: string): Boolean;
var
  InStream, OutStream: TFileStream;
begin
  Result := False;
  if not FileExists(Src) then
    Exit;
  try
    InStream := TFileStream.Create(Src, fmOpenRead or fmShareDenyWrite);
    try
      OutStream := TFileStream.Create(Dst, fmCreate);
      try
        OutStream.CopyFrom(InStream, 0);
      finally
        OutStream.Free;
      end;
    finally
      InStream.Free;
    end;
    Result := True;
  except
    Result := False;
  end;
end;

function CopyBuiltInstallers(const AOutputDir: string; const ALog: TZInstallerLogEvent): Boolean;
var
  ToolDir, Dst: string;
  Names: array[0..2] of string;
  I, Copied: Integer;
begin
  Result := True;
  Copied := 0;
  ToolDir := ExtractFileDir(ParamStr(0));
  {$IFDEF MSWINDOWS}
  Names[0] := 'zInstaller2LCL.exe';
  Names[1] := 'zInstaller2FMX.exe';
  Names[2] := 'zInstaller2VCL.exe';
  {$ELSE}
  Names[0] := 'zInstaller2LCL';
  Names[1] := 'zInstaller2FMX';
  Names[2] := 'zInstaller2VCL';
  {$ENDIF}
  for I := Low(Names) to High(Names) do
  begin
    if FileExists(JoinPath(ToolDir, Names[I])) then
    begin
      Dst := JoinPath(AOutputDir, Names[I]);
      if CopyFileSimple(JoinPath(ToolDir, Names[I]), Dst) then
      begin
        Inc(Copied);
        if Assigned(ALog) then
          ALog('已复制安装器：' + Names[I]);
      end
      else
      begin
        Result := False;
        if Assigned(ALog) then
          ALog('复制安装器失败：' + Names[I]);
      end;
    end;
  end;
  if (Copied = 0) and Assigned(ALog) then
    ALog('未发现可复制的安装器可执行文件。');
end;

constructor TBuildWorker.Create(AOwnerForm: TBuildLclForm; const AOptions: TZInstallerBuildOptions;
  ACopyInstallers: Boolean);
begin
  inherited Create(True);
  FOwnerForm := AOwnerForm;
  FOptions := AOptions;
  FCopyInstallers := ACopyInstallers;
  FreeOnTerminate := True;
end;

procedure TBuildWorker.EngineLog(const Text: string);
begin
  FPendingLog := Text;
  Synchronize(SyncLog);
end;

procedure TBuildWorker.EngineProgress(const State: string; Percent: Integer; Total, Current: Int64);
begin
  FPendingState := State;
  FPendingPercent := Percent;
  Synchronize(SyncProgress);
end;

procedure TBuildWorker.SyncLog;
begin
  if Assigned(FOwnerForm) then
    FOwnerForm.AppendLogLine(FPendingLog);
end;

procedure TBuildWorker.SyncProgress;
begin
  if Assigned(FOwnerForm) then
    FOwnerForm.UpdateProgressView(FPendingState, FPendingPercent);
end;

procedure TBuildWorker.SyncDone;
begin
  if Assigned(FOwnerForm) then
    FOwnerForm.FinishBuild(FOk, FSum);
end;

procedure TBuildWorker.Execute;
var
  Packager: TZInstallerPackager;
begin
  FOk := False;
  FillChar(FSum, SizeOf(FSum), 0);
  try
    Packager := TZInstallerPackager.Create;
    try
      Packager.OnLog := EngineLog;
      Packager.OnProgress := EngineProgress;
      FOk := Packager.Build(FOptions, FSum);
    finally
      Packager.Free;
    end;
    if FOk and FCopyInstallers then
    begin
      if not CopyBuiltInstallers(FOptions.OutputDir, EngineLog) then
      begin
        FOk := False;
        FSum.Success := False;
        FSum.ErrorMessage := '复制安装器到输出目录失败';
      end;
    end;
  except
    on E: Exception do
    begin
      FOk := False;
      FSum.Success := False;
      FSum.ErrorMessage := E.Message;
    end;
  end;
  Synchronize(SyncDone);
end;

constructor TBuildLclForm.Create(AOwner: TComponent);
var
  StyleId, V: string;
begin
  inherited Create(AOwner);
  FStyleKind := DefaultThemeKind;
  FTheme := GetTheme(FStyleKind);
  FBusy := False;
  FDone := False;
  FWorker := nil;
  FStatusText := '就绪';
  FStatusKind := 0;

  Caption := 'ZInstaller2 Builder · Lazarus + FPC';
  BorderStyle := bsSingle;
  BorderIcons := [biSystemMenu, biMinimize];
  Position := poScreenCenter;
  ClientWidth := 1000;
  ClientHeight := 780;
  KeyPreview := True;

  BuildUI;
  OnCloseQuery := HandleCloseQuery;

  if GetSwitchValue('style', StyleId) then
    FStyleKind := GetThemeById(StyleId).Kind;
  ApplyTheme(FStyleKind);

  if GetSwitchValue('source', V) then
    FEditSource.Text := V;
  if GetSwitchValue('output', V) then
    FEditOutput.Text := V;
  if GetSwitchValue('software', V) then
    FEditSoftware.Text := V;
  if GetSwitchValue('folder', V) then
    FEditFolder.Text := V;
  UpdateInfo;

  FSmokeTimer := TTimer.Create(Self);
  FSmokeTimer.Interval := 650;
  FSmokeTimer.Enabled := False;
  FSmokeTimer.OnTimer := HandleSmokeTimer;
  if HasSwitch('--ui-smoke') then
    FSmokeTimer.Enabled := True;

  FAutoTimer := TTimer.Create(Self);
  FAutoTimer.Interval := 500;
  FAutoTimer.Enabled := False;
  FAutoTimer.OnTimer := HandleAutoTimer;
  if HasSwitch('--auto-build') then
    FAutoTimer.Enabled := True;
end;

destructor TBuildLclForm.Destroy;
begin
  if Assigned(FSmokeTimer) then
    FSmokeTimer.Enabled := False;
  if Assigned(FAutoTimer) then
    FAutoTimer.Enabled := False;
  inherited Destroy;
end;

procedure TBuildLclForm.BuildUI;
var
  I: Integer;
begin
  FHeader := TZHeroHeader.Create(Self);
  FHeader.Parent := Self;
  FHeader.SetBounds(0, 0, ClientWidth, 156);

  FCardMain := TZPaintPanel.Create(Self);
  FCardMain.Parent := Self;
  FCardMain.SetBounds(24, 176, 640, 500);

  FCardSide := TZPaintPanel.Create(Self);
  FCardSide.Parent := Self;
  FCardSide.SetBounds(680, 176, 296, 500);

  FLblSectionTitle := TLabel.Create(Self);
  FLblSectionTitle.Parent := FCardMain;
  FLblSectionTitle.AutoSize := False;
  FLblSectionTitle.Caption := '打包配置';
  FLblSectionTitle.SetBounds(22, 12, 300, 26);

  FLblSectionHint := TLabel.Create(Self);
  FLblSectionHint.Parent := FCardMain;
  FLblSectionHint.AutoSize := False;
  FLblSectionHint.Caption := '选择源目录与输出目录，生成 ZDB2 安装包与 zInstall2.conf。';
  FLblSectionHint.SetBounds(22, 38, 590, 18);

  FLblSourceCaption := TLabel.Create(Self);
  FLblSourceCaption.Parent := FCardMain;
  FLblSourceCaption.AutoSize := False;
  FLblSourceCaption.Caption := '源目录 · Source';
  FLblSourceCaption.SetBounds(22, 60, 300, 16);

  FShellSource := TZPaintPanel.Create(Self);
  FShellSource.Parent := FCardMain;
  FShellSource.SetBounds(22, 78, 596, 36);

  FEditSource := TEdit.Create(Self);
  FEditSource.Parent := FShellSource;
  FEditSource.BorderStyle := bsNone;
  FEditSource.SetBounds(12, 6, 470, 24);
  FEditSource.Text := '';

  FBtnBrowseSource := TZFlatButton.Create(Self);
  FBtnBrowseSource.Parent := FShellSource;
  FBtnBrowseSource.SetBounds(488, 4, 96, 28);
  FBtnBrowseSource.Caption := '浏览…';
  FBtnBrowseSource.OnClick := HandleBtnBrowseSource;

  FLblOutputCaption := TLabel.Create(Self);
  FLblOutputCaption.Parent := FCardMain;
  FLblOutputCaption.AutoSize := False;
  FLblOutputCaption.Caption := '输出目录 · Output';
  FLblOutputCaption.SetBounds(22, 122, 300, 16);

  FShellOutput := TZPaintPanel.Create(Self);
  FShellOutput.Parent := FCardMain;
  FShellOutput.SetBounds(22, 140, 596, 36);

  FEditOutput := TEdit.Create(Self);
  FEditOutput.Parent := FShellOutput;
  FEditOutput.BorderStyle := bsNone;
  FEditOutput.SetBounds(12, 6, 470, 24);
  FEditOutput.Text := '';

  FBtnBrowseOutput := TZFlatButton.Create(Self);
  FBtnBrowseOutput.Parent := FShellOutput;
  FBtnBrowseOutput.SetBounds(488, 4, 96, 28);
  FBtnBrowseOutput.Caption := '浏览…';
  FBtnBrowseOutput.OnClick := HandleBtnBrowseOutput;

  FLblSoftwareCaption := TLabel.Create(Self);
  FLblSoftwareCaption.Parent := FCardMain;
  FLblSoftwareCaption.AutoSize := False;
  FLblSoftwareCaption.Caption := '软件名称 · Software';
  FLblSoftwareCaption.SetBounds(22, 184, 300, 16);

  FShellSoftware := TZPaintPanel.Create(Self);
  FShellSoftware.Parent := FCardMain;
  FShellSoftware.SetBounds(22, 202, 340, 36);

  FEditSoftware := TEdit.Create(Self);
  FEditSoftware.Parent := FShellSoftware;
  FEditSoftware.BorderStyle := bsNone;
  FEditSoftware.SetBounds(12, 6, 316, 24);
  FEditSoftware.Text := '';

  FLblFolderCaption := TLabel.Create(Self);
  FLblFolderCaption.Parent := FCardMain;
  FLblFolderCaption.AutoSize := False;
  FLblFolderCaption.Caption := '默认安装目录 · Folder';
  FLblFolderCaption.SetBounds(378, 184, 240, 16);

  FShellFolder := TZPaintPanel.Create(Self);
  FShellFolder.Parent := FCardMain;
  FShellFolder.SetBounds(378, 202, 240, 36);

  FEditFolder := TEdit.Create(Self);
  FEditFolder.Parent := FShellFolder;
  FEditFolder.BorderStyle := bsNone;
  FEditFolder.SetBounds(12, 6, 216, 24);
  FEditFolder.Text := '';

  FChkEncrypt := TZCheckBox.Create(Self);
  FChkEncrypt.Parent := FCardMain;
  FChkEncrypt.SetBounds(22, 250, 200, 26);
  FChkEncrypt.Caption := '加密安装包 (.POX2)';
  FChkEncrypt.OnChange := HandleEncryptChange;

  FChkCopy := TZCheckBox.Create(Self);
  FChkCopy.Parent := FCardMain;
  FChkCopy.SetBounds(378, 250, 240, 26);
  FChkCopy.Caption := '复制安装器到输出目录';
  FChkCopy.Checked := True;

  FLblPwdCaption := TLabel.Create(Self);
  FLblPwdCaption.Parent := FCardMain;
  FLblPwdCaption.AutoSize := False;
  FLblPwdCaption.Caption := '压缩密码 · Password';
  FLblPwdCaption.SetBounds(22, 280, 300, 16);

  FShellPwd := TZPaintPanel.Create(Self);
  FShellPwd.Parent := FCardMain;
  FShellPwd.SetBounds(22, 298, 340, 36);

  FEditPwd := TEdit.Create(Self);
  FEditPwd.Parent := FShellPwd;
  FEditPwd.BorderStyle := bsNone;
  FEditPwd.PasswordChar := '*';
  FEditPwd.SetBounds(12, 6, 316, 24);
  FEditPwd.Text := '';

  FLblCopyNote := TLabel.Create(Self);
  FLblCopyNote.Parent := FCardMain;
  FLblCopyNote.AutoSize := False;
  FLblCopyNote.WordWrap := True;
  FLblCopyNote.Caption := '同目录存在 LCL / FMX / VCL 安装器时，会一并复制到输出目录。';
  FLblCopyNote.SetBounds(378, 280, 240, 46);

  FLblStatus := TLabel.Create(Self);
  FLblStatus.Parent := FCardMain;
  FLblStatus.AutoSize := False;
  FLblStatus.Caption := '等待开始打包';
  FLblStatus.SetBounds(22, 348, 450, 18);

  FLblProgressText := TLabel.Create(Self);
  FLblProgressText.Parent := FCardMain;
  FLblProgressText.AutoSize := False;
  FLblProgressText.Alignment := taRightJustify;
  FLblProgressText.Caption := '0%';
  FLblProgressText.SetBounds(500, 348, 118, 18);

  FProgress := TZProgressBar.Create(Self);
  FProgress.Parent := FCardMain;
  FProgress.SetBounds(22, 372, 596, 12);

  FLblLogTitle := TLabel.Create(Self);
  FLblLogTitle.Parent := FCardMain;
  FLblLogTitle.AutoSize := False;
  FLblLogTitle.Caption := '打包日志';
  FLblLogTitle.SetBounds(22, 398, 200, 18);

  FLblLogHint := TLabel.Create(Self);
  FLblLogHint.Parent := FCardMain;
  FLblLogHint.AutoSize := False;
  FLblLogHint.Alignment := taRightJustify;
  FLblLogHint.Caption := 'LIVE LOG · UTF-8';
  FLblLogHint.SetBounds(410, 398, 208, 18);

  FLogShell := TZPaintPanel.Create(Self);
  FLogShell.Parent := FCardMain;
  FLogShell.SetBounds(22, 418, 596, 60);

  FMemoLog := TMemo.Create(Self);
  FMemoLog.Parent := FLogShell;
  FMemoLog.SetBounds(10, 7, 576, 46);
  FMemoLog.BorderStyle := bsNone;
  FMemoLog.ReadOnly := True;
  FMemoLog.ScrollBars := ssNone;
  FMemoLog.WordWrap := False;
  FMemoLog.Lines.Clear;

  FLblFlowTitle := TLabel.Create(Self);
  FLblFlowTitle.Parent := FCardSide;
  FLblFlowTitle.AutoSize := False;
  FLblFlowTitle.Caption := 'BUILD FLOW';
  FLblFlowTitle.SetBounds(20, 16, 200, 16);

  FStepList := TZStepList.Create(Self);
  FStepList.Parent := FCardSide;
  FStepList.SetBounds(16, 38, 264, 170);
  FStepList.SetStep(0, '扫描源目录', '收集文件并规划安装包');
  FStepList.SetStep(1, '压缩编码', '写入 ZDB2 .OX2 / .POX2');
  FStepList.SetStep(2, '校验与配置', '生成 MD5 与 zInstall2.conf');

  FTagStatus := TZTag.Create(Self);
  FTagStatus.Parent := FCardSide;
  FTagStatus.SetBounds(20, 214, 96, 26);

  FLblInfo := TLabel.Create(Self);
  FLblInfo.Parent := FCardSide;
  FLblInfo.AutoSize := False;
  FLblInfo.WordWrap := True;
  FLblInfo.Caption := '选择源目录与输出目录后开始打包。';
  FLblInfo.SetBounds(20, 250, 256, 88);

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
  FLblThemeNote.SetBounds(20, 432, 256, 20);

  FLblCaps := TLabel.Create(Self);
  FLblCaps.Parent := FCardSide;
  FLblCaps.AutoSize := False;
  FLblCaps.WordWrap := True;
  FLblCaps.Caption := 'ZDB2 安装包 · 2 线程 · 块大小 64 KB' + LineEnding +
    '输出 zInstall2.conf + 安装包文件';
  FLblCaps.SetBounds(20, 456, 256, 36);

  FLblFoot := TLabel.Create(Self);
  FLblFoot.Parent := Self;
  FLblFoot.AutoSize := False;
  FLblFoot.Caption := 'Lazarus 4.x / FPC 3.2 · LCL 原生打包器 · 支持 4 套主题与命令行 --build';
  FLblFoot.SetBounds(28, 726, 660, 18);

  FBtnBuild := TZFlatButton.Create(Self);
  FBtnBuild.Parent := Self;
  FBtnBuild.SetBounds(754, 712, 122, 42);
  FBtnBuild.Caption := '开始打包';
  FBtnBuild.OnClick := HandleBtnBuild;

  FBtnClose := TZFlatButton.Create(Self);
  FBtnClose.Parent := Self;
  FBtnClose.SetBounds(894, 712, 82, 42);
  FBtnClose.Caption := '退出';
  FBtnClose.OnClick := HandleBtnClose;

  FEditPwd.Enabled := False;
end;

procedure TBuildLclForm.ApplyLabel(ALabel: TLabel; AColor: TColor; ASize: Integer; ABold: Boolean);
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

procedure TBuildLclForm.ApplyTheme(AKind: TZThemeKind);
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
    FHeader.SetContent('ZInstaller2 Builder',
      'Lazarus + FPC · 可视化 ZDB2 打包工作台',
      'Z INSTALLER 2.0  ·  BUILDER',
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
    ApplyLabel(FLblSectionHint, FTheme.Card, 9, False);
    FLblSectionHint.Font.Color := FTheme.TextMuted;
    ApplyLabel(FLblSourceCaption, FTheme.Card, 9, True);
    FLblSourceCaption.Font.Color := FTheme.TextMuted;
    ApplyLabel(FLblOutputCaption, FTheme.Card, 9, True);
    FLblOutputCaption.Font.Color := FTheme.TextMuted;
    ApplyLabel(FLblSoftwareCaption, FTheme.Card, 9, True);
    FLblSoftwareCaption.Font.Color := FTheme.TextMuted;
    ApplyLabel(FLblFolderCaption, FTheme.Card, 9, True);
    FLblFolderCaption.Font.Color := FTheme.TextMuted;
    ApplyLabel(FLblPwdCaption, FTheme.Card, 9, True);
    FLblPwdCaption.Font.Color := FTheme.TextMuted;
    ApplyLabel(FLblCopyNote, FTheme.Card, 8, False);
    FLblCopyNote.Font.Color := FTheme.TextMuted;
    ApplyLabel(FLblStatus, FTheme.Card, 9, False);
    FLblStatus.Font.Color := FTheme.TextMuted;
    ApplyLabel(FLblProgressText, FTheme.Card, 9, True);
    FLblProgressText.Font.Color := FTheme.Accent;
    ApplyLabel(FLblLogTitle, FTheme.Card, 10, True);
    ApplyLabel(FLblLogHint, FTheme.Card, 8, True);
    FLblLogHint.Font.Color := FTheme.TextMuted;

    FShellSource.BehindColor := FTheme.Card;
    FShellSource.FillColor := FTheme.InputBg;
    FShellSource.BorderColor := FTheme.InputBorder;
    FShellSource.BorderWidth := 1;
    FShellSource.Radius := 8;
    FShellSource.Invalidate;
    FShellOutput.BehindColor := FTheme.Card;
    FShellOutput.FillColor := FTheme.InputBg;
    FShellOutput.BorderColor := FTheme.InputBorder;
    FShellOutput.BorderWidth := 1;
    FShellOutput.Radius := 8;
    FShellOutput.Invalidate;
    FShellSoftware.BehindColor := FTheme.Card;
    FShellSoftware.FillColor := FTheme.InputBg;
    FShellSoftware.BorderColor := FTheme.InputBorder;
    FShellSoftware.BorderWidth := 1;
    FShellSoftware.Radius := 8;
    FShellSoftware.Invalidate;
    FShellFolder.BehindColor := FTheme.Card;
    FShellFolder.FillColor := FTheme.InputBg;
    FShellFolder.BorderColor := FTheme.InputBorder;
    FShellFolder.BorderWidth := 1;
    FShellFolder.Radius := 8;
    FShellFolder.Invalidate;
    FShellPwd.BehindColor := FTheme.Card;
    FShellPwd.FillColor := FTheme.InputBg;
    FShellPwd.BorderColor := FTheme.InputBorder;
    FShellPwd.BorderWidth := 1;
    FShellPwd.Radius := 8;
    FShellPwd.Invalidate;

    FEditSource.Color := FTheme.InputBg;
    FEditOutput.Color := FTheme.InputBg;
    FEditSoftware.Color := FTheme.InputBg;
    FEditFolder.Color := FTheme.InputBg;
    FEditPwd.Color := FTheme.InputBg;
    FEditSource.Font.Name := FTheme.BodyFont;
    FEditSource.Font.Size := 10;
    FEditSource.Font.Color := FTheme.Text;
    FEditOutput.Font.Name := FTheme.BodyFont;
    FEditOutput.Font.Size := 10;
    FEditOutput.Font.Color := FTheme.Text;
    FEditSoftware.Font.Name := FTheme.BodyFont;
    FEditSoftware.Font.Size := 10;
    FEditSoftware.Font.Color := FTheme.Text;
    FEditFolder.Font.Name := FTheme.BodyFont;
    FEditFolder.Font.Size := 10;
    FEditFolder.Font.Color := FTheme.Text;
    FEditPwd.Font.Name := FTheme.BodyFont;
    FEditPwd.Font.Size := 10;
    FEditPwd.Font.Color := FTheme.Text;

    FBtnBrowseSource.Font.Name := FTheme.BodyFont;
    FBtnBrowseSource.Font.Size := 9;
    FBtnBrowseSource.Configure(zbSecondary, FTheme, FTheme.InputBg);
    FBtnBrowseOutput.Font.Name := FTheme.BodyFont;
    FBtnBrowseOutput.Font.Size := 9;
    FBtnBrowseOutput.Configure(zbSecondary, FTheme, FTheme.InputBg);

    FChkEncrypt.BehindColor := FTheme.Card;
    FChkEncrypt.BoxColor := FTheme.InputBg;
    FChkEncrypt.BorderColor := FTheme.InputBorder;
    FChkEncrypt.CheckColor := FTheme.Accent;
    FChkEncrypt.TextColor := FTheme.Text;
    FChkEncrypt.DisabledTextColor := FTheme.TextMuted;
    FChkEncrypt.Radius := 4;
    FChkEncrypt.Font.Name := FTheme.BodyFont;
    FChkEncrypt.Font.Size := 9;
    FChkEncrypt.Invalidate;
    FChkCopy.BehindColor := FTheme.Card;
    FChkCopy.BoxColor := FTheme.InputBg;
    FChkCopy.BorderColor := FTheme.InputBorder;
    FChkCopy.CheckColor := FTheme.Accent;
    FChkCopy.TextColor := FTheme.Text;
    FChkCopy.DisabledTextColor := FTheme.TextMuted;
    FChkCopy.Radius := 4;
    FChkCopy.Font.Name := FTheme.BodyFont;
    FChkCopy.Font.Size := 9;
    FChkCopy.Invalidate;

    FProgress.BehindColor := FTheme.Card;
    FProgress.TrackColor := FTheme.ProgressTrack;
    FProgress.FillColor := FTheme.ProgressFill;
    FProgress.FillColor2 := FTheme.ProgressFill2;
    FProgress.Radius := 6;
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
    ApplyLabel(FLblCaps, FTheme.Card, 8, False);
    FLblCaps.Font.Color := FTheme.TextMuted;

    ApplyLabel(FLblFoot, FTheme.Background, 9, False);
    FLblFoot.Font.Color := FTheme.TextMuted;

    FBtnBuild.Font.Name := FTheme.BodyFont;
    FBtnBuild.Font.Size := 10;
    FBtnBuild.Configure(zbPrimary, FTheme, FTheme.Background);
    FBtnClose.Font.Name := FTheme.BodyFont;
    FBtnClose.Font.Size := 10;
    FBtnClose.Configure(zbSecondary, FTheme, FTheme.Background);

    SetStatusTag(FStatusText, FStatusKind);
    UpdatePwdState;
  finally
    FThemeGuard := False;
  end;
  Invalidate;
end;

procedure TBuildLclForm.SetStatusTag(const AText: string; AKind: Integer);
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

procedure TBuildLclForm.UpdatePwdState;
begin
  FEditPwd.Enabled := FChkEncrypt.Checked and (not FBusy);
  FShellPwd.FillColor := FTheme.InputBg;
  FShellPwd.Invalidate;
end;

procedure TBuildLclForm.UpdateInfo;
var
  S, O, SW: string;
begin
  S := Trim(FEditSource.Text);
  O := Trim(FEditOutput.Text);
  SW := Trim(FEditSoftware.Text);
  if S = '' then
    FLblInfo.Caption := '选择源目录与输出目录后开始打包。'
  else
    FLblInfo.Caption := '源目录：' + S + LineEnding +
      '输出目录：' + O + LineEnding +
      '软件名称：' + SW;
end;

procedure TBuildLclForm.SetBusy(ABusy: Boolean);
var
  I: Integer;
begin
  FBusy := ABusy;
  FEditSource.Enabled := not ABusy;
  FEditOutput.Enabled := not ABusy;
  FEditSoftware.Enabled := not ABusy;
  FEditFolder.Enabled := not ABusy;
  FBtnBrowseSource.Enabled := not ABusy;
  FBtnBrowseOutput.Enabled := not ABusy;
  FChkEncrypt.Enabled := not ABusy;
  FChkCopy.Enabled := not ABusy;
  for I := 0 to ThemeCount - 1 do
    FStyleButtons[I].Enabled := not ABusy;
  FBtnClose.Enabled := not ABusy;
  FBtnBuild.Enabled := True;
  UpdatePwdState;
end;

procedure TBuildLclForm.StepTo(AValue: Integer);
begin
  FStepList.SetActive(AValue);
end;

procedure TBuildLclForm.AppendLogLine(const AText: string);
begin
  FMemoLog.Lines.Add(AText);
end;

procedure TBuildLclForm.UpdateProgressView(const AState: string; APercent: Integer);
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
    FLblStatus.Caption := AState;
  if P >= 80 then
    StepTo(3)
  else if P >= 25 then
    StepTo(2)
  else
    StepTo(1);
end;

procedure TBuildLclForm.StartBuild;
var
  Opt: TZInstallerBuildOptions;
  Src, OutDir, Software, Folder: string;
begin
  if FBusy then
    Exit;
  if FDone then
  begin
    Close;
    Exit;
  end;
  Src := Trim(FEditSource.Text);
  OutDir := Trim(FEditOutput.Text);
  Software := Trim(FEditSoftware.Text);
  Folder := Trim(FEditFolder.Text);
  if Src = '' then
  begin
    SetStatusTag('缺少源目录', 4);
    FLblStatus.Caption := '请选择源目录';
    Exit;
  end;
  if not DirectoryExists(Src) then
  begin
    SetStatusTag('源目录无效', 3);
    FLblStatus.Caption := '源目录不存在：' + Src;
    AppendLogLine('ERROR: 源目录不存在：' + Src);
    Exit;
  end;
  if OutDir = '' then
  begin
    OutDir := Src;
    FEditOutput.Text := OutDir;
  end;
  if Software = '' then
  begin
    Software := ExtractFileName(ExcludeTrailingPathDelimiter(ExpandFileName(Src)));
    FEditSoftware.Text := Software;
  end;
  if FChkEncrypt.Checked and (Trim(FEditPwd.Text) = '') then
  begin
    SetStatusTag('缺少密码', 4);
    FLblStatus.Caption := '加密打包需要填写压缩密码';
    Exit;
  end;
  UpdateInfo;

  FillChar(Opt, SizeOf(Opt), 0);
  Opt.SourceDir := Src;
  Opt.OutputDir := OutDir;
  Opt.Software := Software;
  Opt.DefaultFolder := Folder;
  Opt.Password := Trim(FEditPwd.Text);
  Opt.Encrypt := FChkEncrypt.Checked;
  Opt.Threads := 2;
  Opt.ChunkSize := 1024 * 1024;
  Opt.BlockSize := 64;

  FDone := False;
  FProgress.Value := 0;
  FLblProgressText.Caption := '0%';
  FLblStatus.Caption := '正在准备打包…';
  FMemoLog.Lines.Clear;
  SetStatusTag('打包中', 1);
  StepTo(1);
  SetBusy(True);
  FBtnBuild.Caption := '打包中…';
  FBtnBuild.Enabled := False;
  AppendLogLine('开始打包：' + Src);
  AppendLogLine('输出目录：' + OutDir + ' · 软件：' + Software);
  FWorker := TBuildWorker.Create(Self, Opt, FChkCopy.Checked);
  FWorker.Start;
end;

procedure TBuildLclForm.FinishBuild(AOk: Boolean; const ASum: TZInstallerBuildSummary);
begin
  FWorker := nil;
  FBusy := False;
  SetBusy(False);
  if AOk then
  begin
    FDone := True;
    FProgress.Value := 100;
    FLblProgressText.Caption := '100%';
    FLblStatus.Caption := Format('打包完成 · %d 个包 / %d 个文件', [ASum.PackageCount, ASum.FileCount]);
    StepTo(4);
    SetStatusTag('打包完成', 2);
    AppendLogLine(Format('RESULT: PASS packages=%d files=%d', [ASum.PackageCount, ASum.FileCount]));
    if ASum.ConfigFile <> '' then
      AppendLogLine('配置：' + ASum.ConfigFile);
    FLblInfo.Caption := '输出目录：' + Trim(FEditOutput.Text) + LineEnding +
      '安装包：' + IntToStr(ASum.PackageCount) + ' 个' + LineEnding +
      '文件：' + IntToStr(ASum.FileCount) + ' 个';
    FBtnBuild.Caption := '完成';
    FBtnBuild.Enabled := True;
  end
  else
  begin
    FDone := False;
    SetStatusTag('打包失败', 3);
    FLblStatus.Caption := '失败：' + ASum.ErrorMessage;
    StepTo(2);
    AppendLogLine('RESULT: FAIL');
    AppendLogLine('ERROR: ' + ASum.ErrorMessage);
    FBtnBuild.Caption := '重试打包';
    FBtnBuild.Enabled := True;
  end;
  FBtnClose.Enabled := True;
end;

procedure TBuildLclForm.HandleStyleButtonClick(Sender: TObject);
var
  Idx: Integer;
begin
  if FThemeGuard or FBusy then
    Exit;
  Idx := (Sender as TZFlatButton).Tag;
  if (Idx >= 0) and (Idx < ThemeCount) then
    ApplyTheme(ThemeKindByIndex(Idx));
end;

procedure TBuildLclForm.HandleEncryptChange(Sender: TObject);
begin
  UpdatePwdState;
end;

procedure TBuildLclForm.HandleBtnBrowseSource(Sender: TObject);
var
  Dlg: TSelectDirectoryDialog;
begin
  if FBusy then
    Exit;
  Dlg := TSelectDirectoryDialog.Create(Self);
  try
    Dlg.Title := '选择源目录';
    if DirectoryExists(Trim(FEditSource.Text)) then
      Dlg.InitialDir := Trim(FEditSource.Text);
    if Dlg.Execute then
    begin
      FEditSource.Text := Dlg.FileName;
      if Trim(FEditSoftware.Text) = '' then
        FEditSoftware.Text := ExtractFileName(ExcludeTrailingPathDelimiter(Dlg.FileName));
      UpdateInfo;
    end;
  finally
    Dlg.Free;
  end;
end;

procedure TBuildLclForm.HandleBtnBrowseOutput(Sender: TObject);
var
  Dlg: TSelectDirectoryDialog;
begin
  if FBusy then
    Exit;
  Dlg := TSelectDirectoryDialog.Create(Self);
  try
    Dlg.Title := '选择输出目录';
    if DirectoryExists(Trim(FEditOutput.Text)) then
      Dlg.InitialDir := Trim(FEditOutput.Text)
    else if DirectoryExists(Trim(FEditSource.Text)) then
      Dlg.InitialDir := Trim(FEditSource.Text);
    if Dlg.Execute then
    begin
      FEditOutput.Text := Dlg.FileName;
      UpdateInfo;
    end;
  finally
    Dlg.Free;
  end;
end;

procedure TBuildLclForm.HandleBtnBuild(Sender: TObject);
begin
  StartBuild;
end;

procedure TBuildLclForm.HandleBtnClose(Sender: TObject);
begin
  if FBusy then
    Exit;
  Close;
end;

procedure TBuildLclForm.HandleCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  if FBusy then
    CanClose := False
  else
  begin
    if Assigned(FSmokeTimer) then
      FSmokeTimer.Enabled := False;
    CanClose := True;
  end;
end;

procedure TBuildLclForm.HandleSmokeTimer(Sender: TObject);
begin
  FSmokeTimer.Enabled := False;
  Close;
end;

procedure TBuildLclForm.HandleAutoTimer(Sender: TObject);
begin
  FAutoTimer.Enabled := False;
  StartBuild;
end;

function TryHandleBuildCommandLine(out ExitCode: Integer): Boolean;
var
  SourceDir, OutputDir, Software, Folder, Password, LogFile: string;
  Opt: TZInstallerBuildOptions;
  P: TZInstallerPackager;
  Sum: TZInstallerBuildSummary;
  Log: TBuildLogCollector;
  Ok: Boolean;
begin
  Result := False;
  ExitCode := 0;
  if not HasSwitch('--build') then
    Exit;
  Result := True;

  if not GetSwitchValue('source', SourceDir) then
  begin
    ExitCode := 2;
    if GetSwitchValue('log', LogFile) then
      WriteUTF8NoBOM(LogFile, 'missing --source');
    Exit;
  end;
  if not GetSwitchValue('output', OutputDir) then
    OutputDir := SourceDir;
  if not GetSwitchValue('software', Software) then
    Software := ExtractFileName(ExcludeTrailingPathDelimiter(SourceDir));
  if not GetSwitchValue('folder', Folder) then
    Folder := '';
  if not GetSwitchValue('password', Password) then
    Password := '';

  FillChar(Opt, SizeOf(Opt), 0);
  Opt.SourceDir := SourceDir;
  Opt.OutputDir := OutputDir;
  Opt.Software := Software;
  Opt.DefaultFolder := Folder;
  Opt.Password := Password;
  Opt.Encrypt := HasSwitch('--encrypt');
  Opt.Threads := 2;
  Opt.ChunkSize := 1024 * 1024;
  Opt.BlockSize := 64;

  Log := TBuildLogCollector.Create;
  try
    P := TZInstallerPackager.Create;
    try
      P.OnLog := Log.Add;
      Ok := P.Build(Opt, Sum);
      if Ok and HasSwitch('--copy-installers') then
      begin
        if not CopyBuiltInstallers(OutputDir, Log.Add) then
        begin
          Ok := False;
          Sum.Success := False;
          Sum.ErrorMessage := '复制安装器到输出目录失败';
        end;
      end;
      if Ok then
      begin
        Log.Add(Format('RESULT: PASS packages=%d files=%d', [Sum.PackageCount, Sum.FileCount]));
        ExitCode := 0;
      end
      else
      begin
        Log.Add('RESULT: FAIL');
        Log.Add('ERROR: ' + Sum.ErrorMessage);
        ExitCode := 1;
      end;
    finally
      P.Free;
    end;
    if GetSwitchValue('log', LogFile) then
      WriteUTF8NoBOM(LogFile, Log.Lines.Text);
  finally
    Log.Free;
  end;
end;

end.