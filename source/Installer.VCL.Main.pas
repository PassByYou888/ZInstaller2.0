{{
  ZInstaller2.0 - modern ZDB2-based installer toolkit.
  Copyright (C) 2026 PassByYou888 (lao zhang)
  Licensed under the GNU General Public License v3.0 or later.
  See LICENSE and THIRD_PARTY_NOTICES.md in the repository root.
}

unit Installer.VCL.Main;

interface

uses
  System.SysUtils, System.Classes, System.UITypes,
  Winapi.Windows, Winapi.Messages,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls,
  Vcl.ExtCtrls, Vcl.ComCtrls, Vcl.FileCtrl,
  ZInstaller2.Core;

type
  TInstallerVCLForm = class(TForm)
  private
    FInstalling: Boolean;
    FClosing: Boolean;
    FUiSmoke: Boolean;
    procedure SetBusy(ABusy: Boolean);
    procedure LoadConfigIntoUI(const ConfFile: string; ResetDest: Boolean);
    procedure FinishInstall(Ok: Boolean; const Res: TZInstallerInstallResult);
    procedure HandleLog(const Text: string);
    procedure HandleProgress(const State: string; Percent: Integer; Total, Current: Int64);
  published
    Header: TPanel;
    TitleLbl: TLabel;
    SubLbl: TLabel;
    Card: TPanel;
    LblConfig: TLabel;
    FConfigEdit: TEdit;
    FConfigButton: TButton;
    LblDest: TLabel;
    FDestEdit: TEdit;
    FDestButton: TButton;
    StatusCard: TPanel;
    FStatusLabel: TLabel;
    FProgress: TProgressBar;
    FMemo: TMemo;
    FCloseButton: TButton;
    FInstallButton: TButton;
    FConfigDialog: TOpenDialog;
    FSmokeTimer: TTimer;
    procedure HandleCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure HandleConfigBrowse(Sender: TObject);
    procedure HandleDestBrowse(Sender: TObject);
    procedure HandleInstallClick(Sender: TObject);
    procedure HandleCloseClick(Sender: TObject);
    procedure HandleSmokeTimer(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  end;

implementation

{$R *.dfm}

const
  COL_BG = $00F9F5F1;       // RGB(241,245,249)
  COL_NAVY = $0029170F;     // RGB(15,23,42)
  COL_ACCENT = $00EB6325;   // RGB(37,99,235)
  COL_TEXT = $0029170F;     // RGB(15,23,42)
  COL_MUTED = $008B7464;    // RGB(100,116,139)
  COL_BORDER = $00F0E8E2;   // RGB(226,232,240)

constructor TInstallerVCLForm.Create(AOwner: TComponent);
var
  DefaultConf: string;
begin
  inherited Create(AOwner);
  FInstalling := False;
  FClosing := False;
  FUiSmoke := HasSwitch('--ui-smoke');

  DefaultConf := ExtractFilePath(ParamStr(0)) + 'zInstall2.conf';
  if FileExists(DefaultConf) then
  begin
    FConfigEdit.Text := DefaultConf;
    LoadConfigIntoUI(DefaultConf, True);
  end;

  FSmokeTimer.Enabled := FUiSmoke;
end;

destructor TInstallerVCLForm.Destroy;
begin
  FClosing := True;
  inherited Destroy;
end;

procedure TInstallerVCLForm.HandleCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  CanClose := not FInstalling;
end;

procedure TInstallerVCLForm.SetBusy(ABusy: Boolean);
begin
  FConfigEdit.Enabled := not ABusy;
  FDestEdit.Enabled := not ABusy;
  FConfigButton.Enabled := not ABusy;
  FDestButton.Enabled := not ABusy;
  FInstallButton.Enabled := not ABusy;
  FCloseButton.Enabled := not ABusy;
end;

procedure TInstallerVCLForm.LoadConfigIntoUI(const ConfFile: string; ResetDest: Boolean);
var
  Engine: TZInstallerEngine;
  Plan: TZInstallerPlan;
  Err, Dest: string;
begin
  if not FileExists(ConfFile) then
    Exit;
  Engine := TZInstallerEngine.Create;
  try
    if Engine.LoadPlan(ConfFile, Plan, Err) then
    try
      Caption := 'ZInstaller2 · ' + Plan.Software;
      if ResetDest or (Trim(FDestEdit.Text) = '') then
        if Engine.ResolveDestination(ConfFile, '', Dest) then
          FDestEdit.Text := Dest;
    finally
      Plan.Free;
    end
    else
      FStatusLabel.Caption := Err;
  finally
    Engine.Free;
  end;
end;

procedure TInstallerVCLForm.HandleConfigBrowse(Sender: TObject);
begin
  FConfigDialog.FileName := FConfigEdit.Text;
  if FConfigDialog.Execute then
  begin
    FConfigEdit.Text := FConfigDialog.FileName;
    LoadConfigIntoUI(FConfigEdit.Text, True);
  end;
end;

procedure TInstallerVCLForm.HandleDestBrowse(Sender: TObject);
var
  D: string;
begin
  D := FDestEdit.Text;
  if Vcl.FileCtrl.SelectDirectory('选择安装目录', '', D) then
    FDestEdit.Text := D;
end;

procedure TInstallerVCLForm.HandleLog(const Text: string);
var
  Line: string;
begin
  Line := Text;
  TThread.Synchronize(nil, TThreadProcedure(procedure
  begin
    if not FClosing then
      FMemo.Lines.Add(Line);
  end));
end;

procedure TInstallerVCLForm.HandleProgress(const State: string; Percent: Integer; Total, Current: Int64);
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

procedure TInstallerVCLForm.FinishInstall(Ok: Boolean; const Res: TZInstallerInstallResult);
begin
  FInstalling := False;
  SetBusy(False);
  if Ok then
  begin
    FProgress.Position := 100;
    FStatusLabel.Caption := '安装完成';
    if not FUiSmoke then
      ShowMessage(Format('安装完成：%s'#13#10'已释放 %d 个文件。', [Res.LogPath, Res.FileCount]));
  end
  else
  begin
    FStatusLabel.Caption := '安装失败';
    if not FUiSmoke then
      ShowMessage('安装失败：' + Res.ErrorMessage);
  end;
end;

procedure TInstallerVCLForm.HandleInstallClick(Sender: TObject);
var
  ConfFile, DestDir: string;
begin
  if FInstalling then
    Exit;
  ConfFile := Trim(FConfigEdit.Text);
  DestDir := Trim(FDestEdit.Text);
  if ConfFile = '' then
  begin
    ShowMessage('请选择 zInstall2.conf 安装配置文件。');
    Exit;
  end;
  if not FileExists(ConfFile) then
  begin
    ShowMessage('配置文件不存在：' + ConfFile);
    Exit;
  end;
  if DestDir = '' then
  begin
    ShowMessage('请选择安装目录。');
    Exit;
  end;

  FInstalling := True;
  SetBusy(True);
  FMemo.Clear;
  FProgress.Position := 0;
  FStatusLabel.Caption := '正在准备安装...';

  TThread.CreateAnonymousThread(procedure
  var
    Engine: TZInstallerEngine;
    Res: TZInstallerInstallResult;
    Ok: Boolean;
  begin
    Engine := TZInstallerEngine.Create;
    try
      Engine.OnLog := HandleLog;
      Engine.OnProgress := HandleProgress;
      Ok := Engine.Install(ConfFile, DestDir, Res);
      TThread.Synchronize(nil, TThreadProcedure(procedure
      begin
        FinishInstall(Ok, Res);
      end));
    finally
      Engine.Free;
    end;
  end).Start;
end;

procedure TInstallerVCLForm.HandleCloseClick(Sender: TObject);
begin
  if not FInstalling then
    Close;
end;

procedure TInstallerVCLForm.HandleSmokeTimer(Sender: TObject);
begin
  FSmokeTimer.Enabled := False;
  Close;
end;

end.