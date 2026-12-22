{{
  ZInstaller2.0 - modern ZDB2-based installer toolkit.
  Copyright (C) 2026 PassByYou888 (lao zhang)
  Licensed under the GNU General Public License v3.0 or later.
  See LICENSE and THIRD_PARTY_NOTICES.md in the repository root.
}

unit Installer.FMX.Main;

interface

uses
  System.SysUtils, System.Classes, System.UITypes, System.Types,
  FMX.Types, FMX.Controls, FMX.Forms, FMX.Graphics, FMX.Dialogs,
  FMX.StdCtrls, FMX.Edit, FMX.Memo, FMX.Memo.Types, FMX.Objects,
  ZInstaller2.Core;

type
  TInstallerFMXForm = class(TForm)
  private
    FHeader: TRectangle;
    FCard: TRectangle;
    FStatusCard: TRectangle;
    FTitleLabel: TLabel;
    FSubTitleLabel: TLabel;
    FConfigLabel: TLabel;
    FDestLabel: TLabel;
    FStatusLabel: TLabel;
    FConfigEdit: TEdit;
    FDestEdit: TEdit;
    FConfigButton: TButton;
    FDestButton: TButton;
    FInstallButton: TButton;
    FCloseButton: TButton;
    FProgress: TProgressBar;
    FMemo: TMemo;
    FConfigDialog: TOpenDialog;
    FInstalling: Boolean;
    FUiSmoke: Boolean;
    FClosing: Boolean;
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
    function AddLabel(AParent: TFmxObject; const AText: string; AX, AY, AWidth, AHeight: Single;
      ASize: Integer; AColor: TAlphaColor; ABold: Boolean = False): TLabel;
    function AddButton(AParent: TFmxObject; const AText: string; AX, AY, AWidth, AHeight: Single;
      AOnClick: TNotifyEvent): TButton;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  end;

implementation

uses
  FMX.Controls.Presentation;

const
  COL_BG: TAlphaColor = $FFF1F5F9;
  COL_NAVY: TAlphaColor = $FF0F172A;
  COL_ACCENT: TAlphaColor = $FF2563EB;
  COL_TEXT: TAlphaColor = $FF0F172A;
  COL_MUTED: TAlphaColor = $FF64748B;
  COL_WHITE: TAlphaColor = $FFFFFFFF;
  COL_CARD_BORDER: TAlphaColor = $FFE2E8F0;

function SafeFileExists(const FileName: string): Boolean;
begin
  Result := FileExists(FileName);
end;

constructor TInstallerFMXForm.Create(AOwner: TComponent);
var
  DefaultConf: string;
begin
  inherited CreateNew(AOwner);
  FInstalling := False;
  FClosing := False;
  Caption := 'ZInstaller2 · FMX';
  ClientWidth := 860;
  ClientHeight := 640;
  BorderStyle := TFmxFormBorderStyle.Single;
  Position := TFormPosition.ScreenCenter;
  Fill.Kind := TBrushKind.Solid;
  Fill.Color := COL_BG;
  OnCloseQuery := HandleCloseQuery;

  FHeader := TRectangle.Create(Self);
  FHeader.Parent := Self;
  FHeader.Position.X := 0;
  FHeader.Position.Y := 0;
  FHeader.Width := 860;
  FHeader.Height := 118;
  FHeader.Fill.Color := COL_NAVY;
  FHeader.Stroke.Kind := TBrushKind.None;

  FTitleLabel := AddLabel(FHeader, 'ZInstaller2', 36, 22, 600, 38, 24, COL_WHITE, True);
  FSubTitleLabel := AddLabel(FHeader, 'ZDB2 智能安装程序 · FMX', 36, 64, 620, 26, 12, $FFCBD5E1);

  FCard := TRectangle.Create(Self);
  FCard.Parent := Self;
  FCard.Position.X := 28;
  FCard.Position.Y := 142;
  FCard.Width := 804;
  FCard.Height := 186;
  FCard.Fill.Color := COL_WHITE;
  FCard.Stroke.Color := COL_CARD_BORDER;

  FConfigLabel := AddLabel(FCard, '安装配置（zInstall2.conf）', 24, 20, 420, 24, 11, COL_TEXT, True);
  FConfigEdit := TEdit.Create(FCard);
  FConfigEdit.Parent := FCard;
  FConfigEdit.Position.X := 24;
  FConfigEdit.Position.Y := 50;
  FConfigEdit.Width := 646;
  FConfigEdit.Height := 38;
  FConfigButton := AddButton(FCard, '浏览...', 682, 50, 98, 38, HandleConfigBrowse);

  FDestLabel := AddLabel(FCard, '安装目录', 24, 102, 420, 24, 11, COL_TEXT, True);
  FDestEdit := TEdit.Create(FCard);
  FDestEdit.Parent := FCard;
  FDestEdit.Position.X := 24;
  FDestEdit.Position.Y := 132;
  FDestEdit.Width := 646;
  FDestEdit.Height := 38;
  FDestButton := AddButton(FCard, '浏览...', 682, 132, 98, 38, HandleDestBrowse);

  FStatusCard := TRectangle.Create(Self);
  FStatusCard.Parent := Self;
  FStatusCard.Position.X := 28;
  FStatusCard.Position.Y := 344;
  FStatusCard.Width := 804;
  FStatusCard.Height := 224;
  FStatusCard.Fill.Color := COL_WHITE;
  FStatusCard.Stroke.Color := COL_CARD_BORDER;

  FStatusLabel := AddLabel(FStatusCard, '等待安装', 24, 18, 720, 24, 11, COL_ACCENT, True);
  FProgress := TProgressBar.Create(FStatusCard);
  FProgress.Parent := FStatusCard;
  FProgress.Position.X := 24;
  FProgress.Position.Y := 48;
  FProgress.Width := 756;
  FProgress.Height := 14;
  FProgress.Min := 0;
  FProgress.Max := 100;
  FProgress.Value := 0;

  FMemo := TMemo.Create(FStatusCard);
  FMemo.Parent := FStatusCard;
  FMemo.Position.X := 24;
  FMemo.Position.Y := 74;
  FMemo.Width := 756;
  FMemo.Height := 132;
  FMemo.ReadOnly := True;
  FMemo.TextSettings.Font.Family := 'Consolas';
  FMemo.TextSettings.Font.Size := 10;

  FInstallButton := AddButton(Self, '开始安装', 612, 584, 220, 42, HandleInstallClick);
  FInstallButton.TextSettings.Font.Style := [TFontStyle.fsBold];
  FCloseButton := AddButton(Self, '退出', 512, 584, 86, 42, HandleCloseClick);

  FConfigDialog := TOpenDialog.Create(Self);
  FConfigDialog.Filter := '安装配置 (zInstall2.conf)|zInstall2.conf|配置文件 (*.conf)|*.conf|所有文件 (*.*)|*.*';
  FConfigDialog.Options := [TOpenOption.ofFileMustExist];

  DefaultConf := ExtractFilePath(ParamStr(0)) + 'zInstall2.conf';
  if SafeFileExists(DefaultConf) then
  begin
    FConfigEdit.Text := DefaultConf;
    LoadConfigIntoUI(DefaultConf, True);
  end
  else
    FConfigEdit.Text := '';

  FUiSmoke := HasSwitch('--ui-smoke');
  if FUiSmoke then
  begin
    FSmokeTimer := TTimer.Create(Self);
    FSmokeTimer.Interval := 500;
    FSmokeTimer.OnTimer := HandleSmokeTimer;
    FSmokeTimer.Enabled := True;
  end;
end;

destructor TInstallerFMXForm.Destroy;
begin
  FClosing := True;
  inherited Destroy;
end;

function TInstallerFMXForm.AddLabel(AParent: TFmxObject; const AText: string; AX, AY, AWidth, AHeight: Single;
  ASize: Integer; AColor: TAlphaColor; ABold: Boolean): TLabel;
begin
  Result := TLabel.Create(Self);
  Result.Parent := AParent;
  Result.Position.X := AX;
  Result.Position.Y := AY;
  Result.Width := AWidth;
  Result.Height := AHeight;
  Result.Text := AText;
  Result.StyledSettings := Result.StyledSettings - [TStyledSetting.Family, TStyledSetting.Size, TStyledSetting.Style, TStyledSetting.FontColor];
  Result.TextSettings.Font.Family := 'Microsoft YaHei UI';
  Result.TextSettings.Font.Size := ASize;
  Result.TextSettings.FontColor := AColor;
  Result.TextSettings.WordWrap := False;
  if ABold then
    Result.TextSettings.Font.Style := [TFontStyle.fsBold]
  else
    Result.TextSettings.Font.Style := [];
end;

function TInstallerFMXForm.AddButton(AParent: TFmxObject; const AText: string; AX, AY, AWidth, AHeight: Single;
  AOnClick: TNotifyEvent): TButton;
begin
  Result := TButton.Create(Self);
  Result.Parent := AParent;
  Result.Position.X := AX;
  Result.Position.Y := AY;
  Result.Width := AWidth;
  Result.Height := AHeight;
  Result.Text := AText;
  Result.OnClick := AOnClick;
end;

procedure TInstallerFMXForm.HandleCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  CanClose := not FInstalling;
end;

procedure TInstallerFMXForm.SetBusy(ABusy: Boolean);
begin
  FConfigEdit.Enabled := not ABusy;
  FDestEdit.Enabled := not ABusy;
  FConfigButton.Enabled := not ABusy;
  FDestButton.Enabled := not ABusy;
  FInstallButton.Enabled := not ABusy;
  FCloseButton.Enabled := not ABusy;
end;

procedure TInstallerFMXForm.LoadConfigIntoUI(const ConfFile: string; ResetDest: Boolean);
var
  Engine: TZInstallerEngine;
  Plan: TZInstallerPlan;
  Err, Dest: string;
begin
  if not SafeFileExists(ConfFile) then
    Exit;
  Engine := TZInstallerEngine.Create;
  try
    if Engine.LoadPlan(ConfFile, Plan, Err) then
    try
      FTitleLabel.Text := Plan.Software;
      FSubTitleLabel.Text := Format('ZDB2 智能安装程序 · FMX · %d 个安装包', [Plan.PackageCount]);
      if ResetDest or (Trim(FDestEdit.Text) = '') then
      begin
        if Engine.ResolveDestination(ConfFile, '', Dest) then
          FDestEdit.Text := Dest;
      end;
    finally
      Plan.Free;
    end
    else
      FStatusLabel.Text := Err;
  finally
    Engine.Free;
  end;
end;

procedure TInstallerFMXForm.HandleConfigBrowse(Sender: TObject);
begin
  FConfigDialog.FileName := FConfigEdit.Text;
  if FConfigDialog.Execute then
  begin
    FConfigEdit.Text := FConfigDialog.FileName;
    LoadConfigIntoUI(FConfigEdit.Text, True);
  end;
end;

procedure TInstallerFMXForm.HandleDestBrowse(Sender: TObject);
var
  D: string;
begin
  D := FDestEdit.Text;
  if SelectDirectory('选择安装目录', '', D) then
  begin
    FDestEdit.Text := D;
  end;
end;

procedure TInstallerFMXForm.HandleLog(const Text: string);
var
  Line: string;
begin
  Line := Text;
  TThread.Synchronize(nil, procedure
  begin
    if not FClosing then
    begin
      if FMemo.Text <> '' then
        FMemo.Text := FMemo.Text + sLineBreak + Line
      else
        FMemo.Text := Line;
    end;
  end);
end;

procedure TInstallerFMXForm.HandleProgress(const State: string; Percent: Integer; Total, Current: Int64);
begin
  TThread.Synchronize(nil, procedure
  begin
    if not FClosing then
    begin
      FProgress.Value := Percent;
      FStatusLabel.Text := State;
    end;
  end);
end;

procedure TInstallerFMXForm.FinishInstall(Ok: Boolean; const Res: TZInstallerInstallResult);
begin
  FInstalling := False;
  SetBusy(False);
  if Ok then
  begin
    FProgress.Value := 100;
    FStatusLabel.Text := '安装完成';
    if not FUiSmoke then
      ShowMessage(Format('安装完成：%s'#13#10'已释放 %d 个文件。', [Res.LogPath, Res.FileCount]));
  end
  else
  begin
    FStatusLabel.Text := '安装失败';
    if not FUiSmoke then
      ShowMessage('安装失败：' + Res.ErrorMessage);
  end;
end;

procedure TInstallerFMXForm.HandleInstallClick(Sender: TObject);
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
  if not SafeFileExists(ConfFile) then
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
  FMemo.Text := '';
  FProgress.Value := 0;
  FStatusLabel.Text := '正在准备安装...';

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
      TThread.Synchronize(nil, procedure
      begin
        FinishInstall(Ok, Res);
      end);
    finally
      Engine.Free;
    end;
  end).Start;
end;

procedure TInstallerFMXForm.HandleCloseClick(Sender: TObject);
begin
  if not FInstalling then
    Close;
end;

procedure TInstallerFMXForm.HandleSmokeTimer(Sender: TObject);
begin
  FSmokeTimer.Enabled := False;
  Close;
end;

end.