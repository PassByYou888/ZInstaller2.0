{
  ZInstaller2.0 - Lazarus / FPC (LCL) visual packager interface.
  Copyright (C) 2026 PassByYou888 (lao zhang)
  Licensed under the GNU General Public License v3.0 or later.
  See LICENSE and THIRD_PARTY_NOTICES.md in the repository root.

  UI rule: every visible control in this unit is declared in the paired
  BuildTool.LCL.Main.lfm produced with the Lazarus IDE Form Designer.
  This .pas only binds events, applies theme colours and implements
  packager business logic.
}

{$IFDEF FPC}
  {$MODE DELPHI}{$H+}{$CODEPAGE UTF8}
{$ENDIF}

unit BuildTool.LCL.Main;

interface

uses
  SysUtils, Classes, Graphics, Controls, Forms, Dialogs, StdCtrls, ExtCtrls,
  ZInstaller2.Core, ZInstaller2.Packager, ZInstaller2.LCL.Theme;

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
  published
    PnlHeader: TPanel;
    LblTitle: TLabel;
    LblPurpose: TLabel;
    LblSourceCaption: TLabel;
    EdtSource: TEdit;
    BtnBrowseSource: TButton;
    LblOutputCaption: TLabel;
    EdtOutput: TEdit;
    BtnBrowseOutput: TButton;
    LblSoftwareCaption: TLabel;
    LblFolderCaption: TLabel;
    EdtSoftware: TEdit;
    EdtFolder: TEdit;
    ChkEncrypt: TCheckBox;
    ChkCopy: TCheckBox;
    LblPasswordCaption: TLabel;
    EdtPassword: TEdit;
    LblStatus: TLabel;
    LblLogTitle: TLabel;
    MemoLog: TMemo;
    LblTheme: TLabel;
    CboTheme: TComboBox;
    LblInfo: TLabel;
    BtnBuild: TButton;
    BtnClose: TButton;
    procedure HandleFormShow(Sender: TObject);
    procedure HandleStyleChange(Sender: TObject);
    procedure HandleEncryptChange(Sender: TObject);
    procedure HandleBtnBrowseSource(Sender: TObject);
    procedure HandleBtnBrowseOutput(Sender: TObject);
    procedure HandleBtnBuild(Sender: TObject);
    procedure HandleBtnClose(Sender: TObject);
    procedure HandleCloseQuery(Sender: TObject; var CanClose: Boolean);
  private
    FStyleKind: TZThemeKind;
    FTheme: TZTheme;
    FThemeGuard: Boolean;
    FBusy: Boolean;
    FDone: Boolean;
    FWorker: TBuildWorker;
    FSmokeTimer, FAutoTimer: TTimer;
    procedure ApplyTheme(AKind: TZThemeKind);
    procedure RefreshThemeControls;
    procedure UpdatePwdState;
    procedure UpdateInfo;
    procedure StepTo(AValue: Integer);
    procedure AppendLogLine(const AText: string);
    procedure UpdateProgressView(const AState: string; APercent: Integer);
    procedure StartBuild;
    procedure FinishBuild(AOk: Boolean; const ASum: TZInstallerBuildSummary);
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
          ALog('Copied installer: ' + Names[I]);
      end
      else
      begin
        Result := False;
        if Assigned(ALog) then
          ALog('Copy installer failed: ' + Names[I]);
      end;
    end;
  end;
  if (Copied = 0) and Assigned(ALog) then
    ALog('No installer executables found to copy.');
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

{$R *.lfm}

constructor TBuildLclForm.Create(AOwner: TComponent);
var
  StyleId, V, S: string;
  I: Integer;
begin
  inherited Create(AOwner);
  FStyleKind := DefaultThemeKind;
  FTheme := GetTheme(FStyleKind);
  FBusy := False;
  FDone := False;
  FWorker := nil;

  if GetSwitchValue('style', StyleId) then
    FStyleKind := GetThemeById(StyleId).Kind;
  ApplyTheme(FStyleKind);

  if GetSwitchValue('source', V) then
    EdtSource.Text := V;
  if GetSwitchValue('output', V) then
    EdtOutput.Text := V;
  if GetSwitchValue('software', V) then
    EdtSoftware.Text := V;
  if GetSwitchValue('folder', V) then
    EdtFolder.Text := V;
  if GetSwitchValue('password', S) then
    EdtPassword.Text := S;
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

procedure TBuildLclForm.RefreshThemeControls;
begin
  Color := FTheme.Background;
  Font.Color := FTheme.Text;
  PnlHeader.Color := FTheme.Card;
  LblTitle.Font.Color := FTheme.Accent;
  LblPurpose.Font.Color := FTheme.TextMuted;
  LblTheme.Font.Color := FTheme.TextMuted;
  LblInfo.Font.Color := FTheme.TextMuted;
  EdtSource.Color := FTheme.InputBg;
  EdtOutput.Color := FTheme.InputBg;
  EdtSoftware.Color := FTheme.InputBg;
  EdtFolder.Color := FTheme.InputBg;
  EdtPassword.Color := FTheme.InputBg;
  EdtSource.Font.Color := FTheme.Text;
  EdtOutput.Font.Color := FTheme.Text;
  EdtSoftware.Font.Color := FTheme.Text;
  EdtFolder.Font.Color := FTheme.Text;
  EdtPassword.Font.Color := FTheme.Text;
  CboTheme.Color := FTheme.InputBg;
  CboTheme.Font.Color := FTheme.Text;
  MemoLog.Color := FTheme.LogBg;
  MemoLog.Font.Color := FTheme.LogText;
  BtnBuild.Font.Style := [fsBold];
  BtnBuild.Font.Color := FTheme.Accent;
end;

procedure TBuildLclForm.ApplyTheme(AKind: TZThemeKind);
begin
  FStyleKind := AKind;
  FTheme := GetTheme(AKind);
  FThemeGuard := True;
  try
    RefreshThemeControls;
    LblInfo.Caption := 'Click path: choose Source and Output folders, fill optional fields, select Theme, click Start Build, then Close.' + LineEnding + FTheme.Tagline;
  finally
    FThemeGuard := False;
  end;
  UpdatePwdState;
  UpdateInfo;
end;

procedure TBuildLclForm.UpdatePwdState;
begin
  EdtPassword.Enabled := ChkEncrypt.Checked and (not FBusy);
end;

procedure TBuildLclForm.UpdateInfo;
var
  S, O, SW: string;
begin
  S := Trim(EdtSource.Text);
  O := Trim(EdtOutput.Text);
  SW := Trim(EdtSoftware.Text);
  LblInfo.Caption := 'Click path: choose Source and Output folders, fill optional fields, select Theme, click Start Build, then Close.' + LineEnding + FTheme.Tagline;
  if S <> '' then
  begin
    LblInfo.Caption := LblInfo.Caption + LineEnding + LineEnding + 'Source: ' + S + LineEnding +
      'Output: ' + O + LineEnding + 'Software: ' + SW;
  end;
end;

procedure TBuildLclForm.StepTo(AValue: Integer);
begin
  LblLogTitle.Caption := Format('Build log (step %d/4 - LIVE UTF-8)', [AValue]);
end;

procedure TBuildLclForm.AppendLogLine(const AText: string);
begin
  MemoLog.Lines.Add(AText);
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
  LblStatus.Caption := Format('Progress %d%% - %s', [P, AState]);
  if P >= 80 then
    StepTo(4)
  else if P >= 25 then
    StepTo(3)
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
  Src := Trim(EdtSource.Text);
  OutDir := Trim(EdtOutput.Text);
  Software := Trim(EdtSoftware.Text);
  Folder := Trim(EdtFolder.Text);
  if Src = '' then
  begin
    LblStatus.Caption := 'Missing source folder.';
    Exit;
  end;
  if not DirectoryExists(Src) then
  begin
    LblStatus.Caption := 'Source folder does not exist: ' + Src;
    AppendLogLine('ERROR: 源目录不存在：' + Src);
    Exit;
  end;
  if OutDir = '' then
  begin
    OutDir := Src;
    EdtOutput.Text := OutDir;
  end;
  if Software = '' then
  begin
    Software := ExtractFileName(ExcludeTrailingPathDelimiter(ExpandFileName(Src)));
    EdtSoftware.Text := Software;
  end;
  if ChkEncrypt.Checked and (Trim(EdtPassword.Text) = '') then
  begin
    LblStatus.Caption := 'Password is required for encrypted packages.';
    Exit;
  end;
  UpdateInfo;

  FillChar(Opt, SizeOf(Opt), 0);
  Opt.SourceDir := Src;
  Opt.OutputDir := OutDir;
  Opt.Software := Software;
  Opt.DefaultFolder := Folder;
  Opt.Password := Trim(EdtPassword.Text);
  Opt.Encrypt := ChkEncrypt.Checked;
  Opt.Threads := 2;
  Opt.ChunkSize := 1024 * 1024;
  Opt.BlockSize := 64;

  FDone := False;
  LblStatus.Caption := 'Preparing build...';
  MemoLog.Lines.Clear;
  StepTo(1);
  FBusy := True;
  EdtSource.Enabled := False;
  EdtOutput.Enabled := False;
  EdtSoftware.Enabled := False;
  EdtFolder.Enabled := False;
  BtnBrowseSource.Enabled := False;
  BtnBrowseOutput.Enabled := False;
  ChkEncrypt.Enabled := False;
  ChkCopy.Enabled := False;
  CboTheme.Enabled := False;
  BtnClose.Enabled := False;
  BtnBuild.Caption := 'Building...';
  BtnBuild.Enabled := False;
  UpdatePwdState;
  AppendLogLine('开始打包：' + Src);
  AppendLogLine('输出目录：' + OutDir + ' · 软件：' + Software);
  FWorker := TBuildWorker.Create(Self, Opt, ChkCopy.Checked);
  FWorker.Start;
end;

procedure TBuildLclForm.FinishBuild(AOk: Boolean; const ASum: TZInstallerBuildSummary);
begin
  FWorker := nil;
  FBusy := False;
  EdtSource.Enabled := True;
  EdtOutput.Enabled := True;
  EdtSoftware.Enabled := True;
  EdtFolder.Enabled := True;
  BtnBrowseSource.Enabled := True;
  BtnBrowseOutput.Enabled := True;
  ChkEncrypt.Enabled := True;
  ChkCopy.Enabled := True;
  CboTheme.Enabled := True;
  BtnClose.Enabled := True;
  UpdatePwdState;
  if AOk then
  begin
    FDone := True;
    LblStatus.Caption := Format('Build complete: %d package(s), %d file(s)', [ASum.PackageCount, ASum.FileCount]);
    StepTo(4);
    AppendLogLine(Format('RESULT: PASS packages=%d files=%d', [ASum.PackageCount, ASum.FileCount]));
    if ASum.ConfigFile <> '' then
      AppendLogLine('配置：' + ASum.ConfigFile);
    BtnBuild.Caption := '完成';
    BtnBuild.Enabled := True;
  end
  else
  begin
    FDone := False;
    LblStatus.Caption := 'Build failed: ' + ASum.ErrorMessage;
    StepTo(2);
    AppendLogLine('RESULT: FAIL');
    AppendLogLine('ERROR: ' + ASum.ErrorMessage);
    BtnBuild.Caption := 'Retry Build';
    BtnBuild.Enabled := True;
  end;
end;

procedure TBuildLclForm.HandleFormShow(Sender: TObject);
var
  I: Integer;
begin
  if CboTheme.Items.Count = ThemeCount then
    CboTheme.ItemIndex := ThemeIndexByKind(FStyleKind)
  else
  begin
    CboTheme.Items.Clear;
    for I := 0 to ThemeCount - 1 do
      CboTheme.Items.Add(ThemeDisplayName(ThemeKindByIndex(I)));
    CboTheme.ItemIndex := ThemeIndexByKind(FStyleKind);
  end;
end;

procedure TBuildLclForm.HandleStyleChange(Sender: TObject);
begin
  if FThemeGuard or FBusy then
    Exit;
  if (CboTheme.ItemIndex >= 0) and (CboTheme.ItemIndex < ThemeCount) then
    ApplyTheme(ThemeKindByIndex(CboTheme.ItemIndex));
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
    Dlg.Title := 'Select source folder';
    if DirectoryExists(Trim(EdtSource.Text)) then
      Dlg.InitialDir := Trim(EdtSource.Text);
    if Dlg.Execute then
    begin
      EdtSource.Text := Dlg.FileName;
      if Trim(EdtSoftware.Text) = '' then
        EdtSoftware.Text := ExtractFileName(ExcludeTrailingPathDelimiter(Dlg.FileName));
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
    Dlg.Title := 'Select output folder';
    if DirectoryExists(Trim(EdtOutput.Text)) then
      Dlg.InitialDir := Trim(EdtOutput.Text)
    else if DirectoryExists(Trim(EdtSource.Text)) then
      Dlg.InitialDir := Trim(EdtSource.Text);
    if Dlg.Execute then
    begin
      EdtOutput.Text := Dlg.FileName;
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