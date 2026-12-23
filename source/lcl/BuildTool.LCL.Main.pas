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
    Button1: TButton;
    Button2: TButton;
    Button3: TButton;
    Button4: TButton;
    CheckBox1: TCheckBox;
    CheckBox2: TCheckBox;
    ComboBox1: TComboBox;
    Edit1: TEdit;
    Edit2: TEdit;
    Edit3: TEdit;
    Edit4: TEdit;
    Edit5: TEdit;
    Label1: TLabel;
    Label10: TLabel;
    Label11: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    Label5: TLabel;
    Label6: TLabel;
    Label7: TLabel;
    Label8: TLabel;
    Label9: TLabel;
    Memo1: TMemo;
    Panel1: TPanel;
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
    procedure HandleFormShow(Sender: TObject);
    procedure HandleStyleChange(Sender: TObject);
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

  Panel1.Caption := '';
  Label1.Font.Size := 20;
  Label1.Font.Style := [fsBold];
  Label2.WordWrap := True;
  Label2.Width := 780;
  Label2.Height := 34;
  Label11.WordWrap := True;
  Label11.Width := 275;
  Label11.Height := 190;

  Edit1.Text := '';
  Edit2.Text := '';
  Edit3.Text := '';
  Edit4.Text := '';
  Edit5.Text := '';
  Edit5.PasswordChar := '*';
  CheckBox1.Checked := False;
  CheckBox2.Checked := True;
  Memo1.Lines.Clear;
  Memo1.Font.Name := 'Consolas';
  Memo1.ReadOnly := True;

  Button1.OnClick := HandleBtnBrowseSource;
  Button2.OnClick := HandleBtnBrowseOutput;
  Button3.OnClick := HandleBtnBuild;
  Button4.OnClick := HandleBtnClose;
  CheckBox1.OnChange := HandleEncryptChange;
  ComboBox1.OnChange := HandleStyleChange;
  OnShow := HandleFormShow;
  OnCloseQuery := HandleCloseQuery;

  if GetSwitchValue('style', StyleId) then
    FStyleKind := GetThemeById(StyleId).Kind;
  ApplyTheme(FStyleKind);

  if GetSwitchValue('source', V) then
    Edit1.Text := V;
  if GetSwitchValue('output', V) then
    Edit2.Text := V;
  if GetSwitchValue('software', V) then
    Edit3.Text := V;
  if GetSwitchValue('folder', V) then
    Edit4.Text := V;
  if GetSwitchValue('password', S) then
    Edit5.Text := S;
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
  Panel1.Color := FTheme.Card;
  Label1.Font.Color := FTheme.Accent;
  Label2.Font.Color := FTheme.TextMuted;
  Label10.Font.Color := FTheme.TextMuted;
  Label11.Font.Color := FTheme.TextMuted;
  Edit1.Color := FTheme.InputBg;
  Edit2.Color := FTheme.InputBg;
  Edit3.Color := FTheme.InputBg;
  Edit4.Color := FTheme.InputBg;
  Edit5.Color := FTheme.InputBg;
  Edit1.Font.Color := FTheme.Text;
  Edit2.Font.Color := FTheme.Text;
  Edit3.Font.Color := FTheme.Text;
  Edit4.Font.Color := FTheme.Text;
  Edit5.Font.Color := FTheme.Text;
  ComboBox1.Color := FTheme.InputBg;
  ComboBox1.Font.Color := FTheme.Text;
  Memo1.Color := FTheme.LogBg;
  Memo1.Font.Color := FTheme.LogText;
  Button3.Font.Style := [fsBold];
  Button3.Font.Color := FTheme.Accent;
end;

procedure TBuildLclForm.ApplyTheme(AKind: TZThemeKind);
begin
  FStyleKind := AKind;
  FTheme := GetTheme(AKind);
  FThemeGuard := True;
  try
    RefreshThemeControls;
    Label11.Caption := 'Click path: choose Source and Output folders, fill optional fields, select Theme, click Start Build, then Close.' + LineEnding + FTheme.Tagline;
  finally
    FThemeGuard := False;
  end;
  UpdatePwdState;
  UpdateInfo;
end;

procedure TBuildLclForm.UpdatePwdState;
begin
  Edit5.Enabled := CheckBox1.Checked and (not FBusy);
end;

procedure TBuildLclForm.UpdateInfo;
var
  S, O, SW: string;
begin
  S := Trim(Edit1.Text);
  O := Trim(Edit2.Text);
  SW := Trim(Edit3.Text);
  Label11.Caption := 'Click path: choose Source and Output folders, fill optional fields, select Theme, click Start Build, then Close.' + LineEnding + FTheme.Tagline;
  if S <> '' then
  begin
    Label11.Caption := Label11.Caption + LineEnding + LineEnding + 'Source: ' + S + LineEnding +
      'Output: ' + O + LineEnding + 'Software: ' + SW;
  end;
end;

procedure TBuildLclForm.StepTo(AValue: Integer);
begin
  Label9.Caption := Format('Build log (step %d/4 - LIVE UTF-8)', [AValue]);
end;

procedure TBuildLclForm.AppendLogLine(const AText: string);
begin
  Memo1.Lines.Add(AText);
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
  Label8.Caption := Format('Progress %d%% - %s', [P, AState]);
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
  Src := Trim(Edit1.Text);
  OutDir := Trim(Edit2.Text);
  Software := Trim(Edit3.Text);
  Folder := Trim(Edit4.Text);
  if Src = '' then
  begin
    Label8.Caption := 'Missing source folder.';
    Exit;
  end;
  if not DirectoryExists(Src) then
  begin
    Label8.Caption := 'Source folder does not exist: ' + Src;
    AppendLogLine('ERROR: 源目录不存在：' + Src);
    Exit;
  end;
  if OutDir = '' then
  begin
    OutDir := Src;
    Edit2.Text := OutDir;
  end;
  if Software = '' then
  begin
    Software := ExtractFileName(ExcludeTrailingPathDelimiter(ExpandFileName(Src)));
    Edit3.Text := Software;
  end;
  if CheckBox1.Checked and (Trim(Edit5.Text) = '') then
  begin
    Label8.Caption := 'Password is required for encrypted packages.';
    Exit;
  end;
  UpdateInfo;

  FillChar(Opt, SizeOf(Opt), 0);
  Opt.SourceDir := Src;
  Opt.OutputDir := OutDir;
  Opt.Software := Software;
  Opt.DefaultFolder := Folder;
  Opt.Password := Trim(Edit5.Text);
  Opt.Encrypt := CheckBox1.Checked;
  Opt.Threads := 2;
  Opt.ChunkSize := 1024 * 1024;
  Opt.BlockSize := 64;

  FDone := False;
  Label8.Caption := 'Preparing build...';
  Memo1.Lines.Clear;
  StepTo(1);
  FBusy := True;
  Edit1.Enabled := False;
  Edit2.Enabled := False;
  Edit3.Enabled := False;
  Edit4.Enabled := False;
  Button1.Enabled := False;
  Button2.Enabled := False;
  CheckBox1.Enabled := False;
  CheckBox2.Enabled := False;
  ComboBox1.Enabled := False;
  Button4.Enabled := False;
  Button3.Caption := 'Building...';
  Button3.Enabled := False;
  UpdatePwdState;
  AppendLogLine('开始打包：' + Src);
  AppendLogLine('输出目录：' + OutDir + ' · 软件：' + Software);
  FWorker := TBuildWorker.Create(Self, Opt, CheckBox2.Checked);
  FWorker.Start;
end;

procedure TBuildLclForm.FinishBuild(AOk: Boolean; const ASum: TZInstallerBuildSummary);
begin
  FWorker := nil;
  FBusy := False;
  Edit1.Enabled := True;
  Edit2.Enabled := True;
  Edit3.Enabled := True;
  Edit4.Enabled := True;
  Button1.Enabled := True;
  Button2.Enabled := True;
  CheckBox1.Enabled := True;
  CheckBox2.Enabled := True;
  ComboBox1.Enabled := True;
  Button4.Enabled := True;
  UpdatePwdState;
  if AOk then
  begin
    FDone := True;
    Label8.Caption := Format('Build complete: %d package(s), %d file(s)', [ASum.PackageCount, ASum.FileCount]);
    StepTo(4);
    AppendLogLine(Format('RESULT: PASS packages=%d files=%d', [ASum.PackageCount, ASum.FileCount]));
    if ASum.ConfigFile <> '' then
      AppendLogLine('配置：' + ASum.ConfigFile);
    Button3.Caption := '完成';
    Button3.Enabled := True;
  end
  else
  begin
    FDone := False;
    Label8.Caption := 'Build failed: ' + ASum.ErrorMessage;
    StepTo(2);
    AppendLogLine('RESULT: FAIL');
    AppendLogLine('ERROR: ' + ASum.ErrorMessage);
    Button3.Caption := 'Retry Build';
    Button3.Enabled := True;
  end;
end;

procedure TBuildLclForm.HandleFormShow(Sender: TObject);
var
  I: Integer;
begin
  if ComboBox1.Items.Count = 0 then
  begin
    for I := 0 to ThemeCount - 1 do
      ComboBox1.Items.Add(ThemeDisplayName(ThemeKindByIndex(I)));
    ComboBox1.ItemIndex := ThemeIndexByKind(FStyleKind);
  end;
end;

procedure TBuildLclForm.HandleStyleChange(Sender: TObject);
begin
  if FThemeGuard or FBusy then
    Exit;
  if (ComboBox1.ItemIndex >= 0) and (ComboBox1.ItemIndex < ThemeCount) then
    ApplyTheme(ThemeKindByIndex(ComboBox1.ItemIndex));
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
    if DirectoryExists(Trim(Edit1.Text)) then
      Dlg.InitialDir := Trim(Edit1.Text);
    if Dlg.Execute then
    begin
      Edit1.Text := Dlg.FileName;
      if Trim(Edit3.Text) = '' then
        Edit3.Text := ExtractFileName(ExcludeTrailingPathDelimiter(Dlg.FileName));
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
    if DirectoryExists(Trim(Edit2.Text)) then
      Dlg.InitialDir := Trim(Edit2.Text)
    else if DirectoryExists(Trim(Edit1.Text)) then
      Dlg.InitialDir := Trim(Edit1.Text);
    if Dlg.Execute then
    begin
      Edit2.Text := Dlg.FileName;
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