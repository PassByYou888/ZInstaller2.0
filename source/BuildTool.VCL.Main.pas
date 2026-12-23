{{
  ZInstaller2.0 - modern ZDB2-based installer toolkit.
  Copyright (C) 2026 PassByYou888 (lao zhang)
  Licensed under the GNU General Public License v3.0 or later.
  See LICENSE and THIRD_PARTY_NOTICES.md in the repository root.
}

unit BuildTool.VCL.Main;

interface

uses
  System.SysUtils, System.Classes, System.UITypes, System.IOUtils,
  Winapi.Windows, Winapi.Messages,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls,
  Vcl.ExtCtrls, Vcl.ComCtrls, Vcl.FileCtrl,
  ZInstaller2.Core, ZInstaller2.Packager;

type
  TBuildToolVCLForm = class(TForm)
  private
    FBuilding: Boolean;
    FClosing: Boolean;
    FUiSmoke: Boolean;
    procedure HandleLog(const Text: string);
    procedure HandleProgress(const State: string; Percent: Integer; Total, Current: Int64);
    procedure SetBusy(ABusy: Boolean);
    procedure FinishBuild(Ok: Boolean; const Summary: TZInstallerBuildSummary);
  published
    Header: TPanel;
    TitleLbl: TLabel;
    SubLbl: TLabel;
    Card1: TPanel;
    LblSource: TLabel;
    FSourceEdit: TEdit;
    BtnSourceBrowse: TButton;
    LblOutput: TLabel;
    FOutputEdit: TEdit;
    BtnOutputBrowse: TButton;
    LblSoftware: TLabel;
    FSoftwareEdit: TEdit;
    LblFolder: TLabel;
    FFolderEdit: TEdit;
    Card2: TPanel;
    FEncryptCheck: TCheckBox;
    LblPassword: TLabel;
    FPasswordEdit: TEdit;
    LblEncryptNote: TLabel;
    FCopyCheck: TCheckBox;
    LblCopyNote: TLabel;
    StatusCard: TPanel;
    FStatusLabel: TLabel;
    FProgress: TProgressBar;
    FMemo: TMemo;
    FCloseButton: TButton;
    FBuildButton: TButton;
    FSmokeTimer: TTimer;
    procedure HandleCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure HandleSourceBrowse(Sender: TObject);
    procedure HandleOutputBrowse(Sender: TObject);
    procedure HandleEncryptChange(Sender: TObject);
    procedure HandleBuildClick(Sender: TObject);
    procedure HandleCloseClick(Sender: TObject);
    procedure HandleSmokeTimer(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  end;

function TryHandleBuildCommandLine(out ExitCode: Integer): Boolean;

implementation

{$R *.dfm}

constructor TBuildToolVCLForm.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FBuilding := False;
  FClosing := False;
  FUiSmoke := HasSwitch('--ui-smoke');
  FSmokeTimer.Enabled := FUiSmoke;
end;

destructor TBuildToolVCLForm.Destroy;
begin
  FClosing := True;
  inherited Destroy;
end;

procedure TBuildToolVCLForm.HandleCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  CanClose := not FBuilding;
end;

procedure TBuildToolVCLForm.HandleSourceBrowse(Sender: TObject);
var
  D, OldOutput, OldSource: string;
begin
  D := FSourceEdit.Text;
  if Vcl.FileCtrl.SelectDirectory('选择要打包的源目录', '', D) then
  begin
    OldSource := Trim(FSourceEdit.Text);
    OldOutput := Trim(FOutputEdit.Text);
    FSourceEdit.Text := D;
    if (OldOutput = '') or SameText(OldOutput, OldSource) then
      FOutputEdit.Text := D;
    if Trim(FSoftwareEdit.Text) = '' then
      FSoftwareEdit.Text := ExtractFileName(ExcludeTrailingPathDelimiter(D));
    if Trim(FFolderEdit.Text) = '' then
      FFolderEdit.Text := IncludeTrailingPathDelimiter(GetEnvironmentVariable('SystemDrive')) + ExtractFileName(ExcludeTrailingPathDelimiter(D));
  end;
end;

procedure TBuildToolVCLForm.HandleOutputBrowse(Sender: TObject);
var
  D: string;
begin
  D := FOutputEdit.Text;
  if Vcl.FileCtrl.SelectDirectory('选择输出目录', '', D) then
    FOutputEdit.Text := D;
end;

procedure TBuildToolVCLForm.HandleEncryptChange(Sender: TObject);
begin
  FPasswordEdit.Enabled := FEncryptCheck.Checked and not FBuilding;
end;

procedure TBuildToolVCLForm.SetBusy(ABusy: Boolean);
begin
  FSourceEdit.Enabled := not ABusy;
  FOutputEdit.Enabled := not ABusy;
  FSoftwareEdit.Enabled := not ABusy;
  FFolderEdit.Enabled := not ABusy;
  FEncryptCheck.Enabled := not ABusy;
  FPasswordEdit.Enabled := (not ABusy) and FEncryptCheck.Checked;
  FCopyCheck.Enabled := not ABusy;
  FBuildButton.Enabled := not ABusy;
  FCloseButton.Enabled := not ABusy;
end;

procedure TBuildToolVCLForm.HandleLog(const Text: string);
var
  Line: string;
begin
  Line := Text;
  TThread.Synchronize(nil, TThreadProcedure(procedure
  begin
    if not FClosing then
    begin
      FMemo.Lines.Add(Line);
      FMemo.SelStart := Length(FMemo.Text);
      FMemo.SelLength := 0;
    end;
  end));
end;

procedure TBuildToolVCLForm.HandleProgress(const State: string; Percent: Integer; Total, Current: Int64);
begin
  TThread.Synchronize(nil, TThreadProcedure(procedure
  begin
    if not FClosing then
    begin
      FProgress.Position := Percent;
      FStatusLabel.Caption := State;
    end;
  end));
end;

procedure TBuildToolVCLForm.FinishBuild(Ok: Boolean; const Summary: TZInstallerBuildSummary);
begin
  FBuilding := False;
  SetBusy(False);
  if Ok then
  begin
    FProgress.Position := 100;
    FStatusLabel.Caption := Format('打包完成：%d 个包，%d 个文件', [Summary.PackageCount, Summary.FileCount]);
    ShowMessage(Format('打包完成。'#13#10'配置：%s'#13#10'安装包：%d 个', [Summary.ConfigFile, Summary.PackageCount]));
  end
  else
  begin
    FStatusLabel.Caption := '打包失败';
    ShowMessage('打包失败：' + Summary.ErrorMessage);
  end;
end;

procedure TBuildToolVCLForm.HandleBuildClick(Sender: TObject);
var
  Opt: TZInstallerBuildOptions;
  CopyInstallers: Boolean;
  OutDir, ToolDir, Src: string;
  I: Integer;
  ExeNames: array[0..1] of string;
begin
  if FBuilding then
    Exit;
  if Trim(FSourceEdit.Text) = '' then
  begin
    ShowMessage('请选择源目录。');
    Exit;
  end;
  if not TDirectory.Exists(Trim(FSourceEdit.Text)) then
  begin
    ShowMessage('源目录不存在：' + Trim(FSourceEdit.Text));
    Exit;
  end;
  if Trim(FSoftwareEdit.Text) = '' then
  begin
    ShowMessage('请填写软件名称。');
    Exit;
  end;
  if FEncryptCheck.Checked and (Trim(FPasswordEdit.Text) = '') then
  begin
    ShowMessage('已启用加密，请填写安装密码。');
    Exit;
  end;

  Opt.SourceDir := Trim(FSourceEdit.Text);
  Opt.OutputDir := Trim(FOutputEdit.Text);
  if Opt.OutputDir = '' then
    Opt.OutputDir := Opt.SourceDir;
  Opt.Software := Trim(FSoftwareEdit.Text);
  Opt.DefaultFolder := Trim(FFolderEdit.Text);
  Opt.Password := FPasswordEdit.Text;
  Opt.Encrypt := FEncryptCheck.Checked;
  Opt.Threads := 2;
  Opt.ChunkSize := 1024 * 1024;
  Opt.BlockSize := 64;
  CopyInstallers := FCopyCheck.Checked;
  OutDir := Opt.OutputDir;

  FBuilding := True;
  SetBusy(True);
  FMemo.Clear;
  FProgress.Position := 0;
  FStatusLabel.Caption := '正在打包...';

  TThread.CreateAnonymousThread(procedure
  var
    P: TZInstallerPackager;
    Sum: TZInstallerBuildSummary;
    Ok: Boolean;
    ToolDir, Src, Dst: string;
    I: Integer;
    ExeNames: array[0..1] of string;
    E: TZInstallerEngine;
    Plan: TZInstallerPlan;
    Err: string;
    LogText: string;
  begin
    P := TZInstallerPackager.Create;
    try
      P.OnLog := HandleLog;
      P.OnProgress := HandleProgress;
      Ok := P.Build(Opt, Sum);
      if Ok and CopyInstallers then
      begin
        ToolDir := ExtractFilePath(ParamStr(0));
        ExeNames[0] := 'zInstaller2FMX.exe';
        ExeNames[1] := 'zInstaller2VCL.exe';
        for I := 0 to High(ExeNames) do
        begin
          Src := ToolDir + ExeNames[I];
          Dst := IncludeTrailingPathDelimiter(OutDir) + ExeNames[I];
          if FileExists(Src) and (not SameText(ExpandFileName(Src), ExpandFileName(Dst))) then
          begin
            if CopyFile(PWideChar(Src), PWideChar(Dst), False) then
              HandleLog('已复制安装器：' + ExeNames[I])
            else
              HandleLog('警告：复制安装器失败：' + ExeNames[I]);
          end;
        end;
      end;
      if Ok then
      begin
        E := TZInstallerEngine.Create;
        try
          if not E.LoadPlan(Sum.ConfigFile, Plan, Err) then
          begin
            Ok := False;
            Sum.ErrorMessage := '生成的配置无法读取：' + Err;
          end
          else
          try
            if not E.VerifyPackages(Plan, Err) then
            begin
              Ok := False;
              Sum.ErrorMessage := '生成的安装包校验失败：' + Err;
            end
            else
              HandleLog('自检通过：配置可读取，安装包存在且校验有效。');
          finally
            Plan.Free;
          end;
        finally
          E.Free;
        end;
      end;
      TThread.Synchronize(nil, TThreadProcedure(procedure
      begin
        FinishBuild(Ok, Sum);
      end));
    finally
      P.Free;
    end;
  end).Start;
end;

procedure TBuildToolVCLForm.HandleCloseClick(Sender: TObject);
begin
  if not FBuilding then
    Close;
end;

procedure TBuildToolVCLForm.HandleSmokeTimer(Sender: TObject);
begin
  FSmokeTimer.Enabled := False;
  Close;
end;

type
  TBuilderLogCollector = class
  public
    Lines: TStringList;
    constructor Create;
    destructor Destroy; override;
    procedure Add(const Text: string);
  end;

constructor TBuilderLogCollector.Create;
begin
  inherited Create;
  Lines := TStringList.Create;
end;

destructor TBuilderLogCollector.Destroy;
begin
  Lines.Free;
  inherited Destroy;
end;

procedure TBuilderLogCollector.Add(const Text: string);
begin
  Lines.Add(Text);
end;

function TryHandleBuildCommandLine(out ExitCode: Integer): Boolean;
var
  SourceDir, OutputDir, Software, Folder, Password, LogFile: string;
  Opt: TZInstallerBuildOptions;
  P: TZInstallerPackager;
  Sum: TZInstallerBuildSummary;
  Log: TBuilderLogCollector;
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

  Opt.SourceDir := SourceDir;
  Opt.OutputDir := OutputDir;
  Opt.Software := Software;
  Opt.DefaultFolder := Folder;
  Opt.Password := Password;
  Opt.Encrypt := HasSwitch('--encrypt');
  Opt.Threads := 2;
  Opt.ChunkSize := 1024 * 1024;
  Opt.BlockSize := 64;

  Log := TBuilderLogCollector.Create;
  try
    P := TZInstallerPackager.Create;
    try
      P.OnLog := Log.Add;
      Ok := P.Build(Opt, Sum);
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
