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
    FConfigEdit: TEdit;
    FDestEdit: TEdit;
    FConfigButton: TButton;
    FDestButton: TButton;
    FInstallButton: TButton;
    FCloseButton: TButton;
    FStatusLabel: TLabel;
    FProgress: TProgressBar;
    FMemo: TMemo;
    FConfigDialog: TOpenDialog;
    FInstalling: Boolean;
    FClosing: Boolean;
    FUiSmoke: Boolean;
    FSmokeTimer: TTimer;
    procedure HandleCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure HandleConfigBrowse(Sender: TObject);
    procedure HandleDestBrowse(Sender: TObject);
    procedure HandleInstallClick(Sender: TObject);
    procedure HandleCloseClick(Sender: TObject);
    procedure HandleSmokeTimer(Sender: TObject);
    procedure HandleLog(const Text: string);
    procedure HandleProgress(const State: string; Percent: Integer; Total, Current: Int64);
    procedure LoadConfigIntoUI(const ConfFile: string; ResetDest: Boolean);
    procedure SetBusy(ABusy: Boolean);
    procedure FinishInstall(Ok: Boolean; const Res: TZInstallerInstallResult);
    function AddLabel(AParent: TWinControl; const AText: string; AX, AY, AWidth, AHeight: Integer;
      ASize: Integer; AColor: TColor; ABold: Boolean = False): TLabel;
    function AddButton(AParent: TWinControl; const AText: string; AX, AY, AWidth, AHeight: Integer;
      AOnClick: TNotifyEvent): TButton;
    function AddEdit(AParent: TWinControl; AX, AY, AWidth, AHeight: Integer): TEdit;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  end;

implementation

const
  COL_BG = $00F9F5F1;       // RGB(241,245,249)
  COL_NAVY = $0029170F;     // RGB(15,23,42)
  COL_ACCENT = $00EB6325;   // RGB(37,99,235)
  COL_TEXT = $0029170F;     // RGB(15,23,42)
  COL_MUTED = $008B7464;    // RGB(100,116,139)
  COL_BORDER = $00F0E8E2;   // RGB(226,232,240)

constructor TInstallerVCLForm.Create(AOwner: TComponent);
var
  Header: TPanel;
  Card, StatusCard: TPanel;
  TitleLbl, SubLbl, Lbl: TLabel;
  DefaultConf: string;
begin
  inherited CreateNew(AOwner);
  FInstalling := False;
  FClosing := False;
  Caption := 'ZInstaller2 · VCL';
  ClientWidth := 860;
  ClientHeight := 640;
  BorderStyle := bsSingle;
  Position := poScreenCenter;
  Color := COL_BG;
  Font.Name := 'Microsoft YaHei UI';
  Font.Size := 10;
  OnCloseQuery := HandleCloseQuery;

  Header := TPanel.Create(Self);
  Header.Parent := Self;
  Header.SetBounds(0, 0, 860, 118);
  Header.BevelOuter := bvNone;
  Header.Color := COL_NAVY;
  Header.ParentBackground := False;
  Header.TabStop := False;

  TitleLbl := AddLabel(Header, 'ZInstaller2', 36, 20, 620, 40, 24, clWhite, True);
  TitleLbl.Transparent := True;
  SubLbl := AddLabel(Header, 'ZDB2 智能安装程序 · VCL 原生界面', 36, 64, 680, 26, 11, RGB(203, 213, 225));
  SubLbl.Transparent := True;

  Card := TPanel.Create(Self);
  Card.Parent := Self;
  Card.SetBounds(28, 142, 804, 186);
  Card.BevelOuter := bvNone;
  Card.Color := clWhite;
  Card.ParentBackground := False;

  AddLabel(Card, '安装配置（zInstall2.conf）', 24, 18, 420, 24, 11, COL_TEXT, True);
  FConfigEdit := AddEdit(Card, 24, 48, 646, 36);
  FConfigButton := AddButton(Card, '浏览...', 682, 48, 98, 36, HandleConfigBrowse);

  AddLabel(Card, '安装目录', 24, 100, 420, 24, 11, COL_TEXT, True);
  FDestEdit := AddEdit(Card, 24, 130, 646, 36);
  FDestButton := AddButton(Card, '浏览...', 682, 130, 98, 36, HandleDestBrowse);

  StatusCard := TPanel.Create(Self);
  StatusCard.Parent := Self;
  StatusCard.SetBounds(28, 344, 804, 224);
  StatusCard.BevelOuter := bvNone;
  StatusCard.Color := clWhite;
  StatusCard.ParentBackground := False;

  FStatusLabel := AddLabel(StatusCard, '等待安装', 24, 16, 740, 24, 11, COL_ACCENT, True);
  FProgress := TProgressBar.Create(StatusCard);
  FProgress.Parent := StatusCard;
  FProgress.SetBounds(24, 46, 756, 14);
  FProgress.Min := 0;
  FProgress.Max := 100;
  FProgress.Position := 0;
  FProgress.Smooth := True;

  FMemo := TMemo.Create(StatusCard);
  FMemo.Parent := StatusCard;
  FMemo.SetBounds(24, 72, 756, 136);
  FMemo.ReadOnly := True;
  FMemo.ScrollBars := ssVertical;
  FMemo.Color := RGB(15, 23, 42);
  FMemo.Font.Name := 'Consolas';
  FMemo.Font.Size := 9;
  FMemo.Font.Color := RGB(226, 232, 240);
  FMemo.BorderStyle := bsNone;

  FCloseButton := AddButton(Self, '退出', 512, 584, 86, 42, HandleCloseClick);
  FInstallButton := AddButton(Self, '开始安装', 612, 584, 220, 42, HandleInstallClick);
  FInstallButton.Font.Style := [fsBold];
  FInstallButton.Default := True;

  FConfigDialog := TOpenDialog.Create(Self);
  FConfigDialog.Filter := '安装配置 (zInstall2.conf)|zInstall2.conf|配置文件 (*.conf)|*.conf|所有文件 (*.*)|*.*';
  FConfigDialog.Options := [ofFileMustExist];

  DefaultConf := ExtractFilePath(ParamStr(0)) + 'zInstall2.conf';
  if FileExists(DefaultConf) then
  begin
    FConfigEdit.Text := DefaultConf;
    LoadConfigIntoUI(DefaultConf, True);
  end;

  FUiSmoke := HasSwitch('--ui-smoke');
  if FUiSmoke then
  begin
    FSmokeTimer := TTimer.Create(Self);
    FSmokeTimer.Interval := 500;
    FSmokeTimer.OnTimer := HandleSmokeTimer;
    FSmokeTimer.Enabled := True;
  end;
end;

destructor TInstallerVCLForm.Destroy;
begin
  FClosing := True;
  inherited Destroy;
end;

function TInstallerVCLForm.AddLabel(AParent: TWinControl; const AText: string; AX, AY, AWidth, AHeight: Integer;
  ASize: Integer; AColor: TColor; ABold: Boolean): TLabel;
begin
  Result := TLabel.Create(Self);
  Result.Parent := AParent;
  Result.SetBounds(AX, AY, AWidth, AHeight);
  Result.Caption := AText;
  Result.Font.Name := 'Microsoft YaHei UI';
  Result.Font.Size := ASize;
  Result.Font.Color := AColor;
  if ABold then
    Result.Font.Style := [fsBold]
  else
    Result.Font.Style := [];
end;

function TInstallerVCLForm.AddButton(AParent: TWinControl; const AText: string; AX, AY, AWidth, AHeight: Integer;
  AOnClick: TNotifyEvent): TButton;
begin
  Result := TButton.Create(Self);
  Result.Parent := AParent;
  Result.SetBounds(AX, AY, AWidth, AHeight);
  Result.Caption := AText;
  Result.OnClick := AOnClick;
end;

function TInstallerVCLForm.AddEdit(AParent: TWinControl; AX, AY, AWidth, AHeight: Integer): TEdit;
begin
  Result := TEdit.Create(Self);
  Result.Parent := AParent;
  Result.SetBounds(AX, AY, AWidth, AHeight);
  Result.Font.Name := 'Microsoft YaHei UI';
  Result.Font.Size := 10;
  Result.Text := '';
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