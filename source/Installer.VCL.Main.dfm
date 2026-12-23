object InstallerVCLForm: TInstallerVCLForm
  Left = 0
  Top = 0
  Caption = 'ZInstaller2 · VCL'
  ClientHeight = 640
  ClientWidth = 860
  Color = 16381425
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -16
  Font.Name = 'Microsoft YaHei UI'
  Font.Style = []
  Position = poScreenCenter
  OnCloseQuery = HandleCloseQuery
  TextHeight = 21
  object Header: TPanel
    Left = 0
    Top = 0
    Width = 860
    Height = 118
    BevelOuter = bvNone
    Color = 2692879
    ParentBackground = False
    ParentColor = False
    TabOrder = 0
    object TitleLbl: TLabel
      Left = 36
      Top = 16
      Width = 620
      Height = 42
      Caption = 'ZInstaller2'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWhite
      Font.Height = -32
      Font.Name = 'Microsoft YaHei UI'
      Font.Style = [fsBold]
      ParentFont = False
      Transparent = True
      AutoSize = False
    end
    object SubLbl: TLabel
      Left = 36
      Top = 62
      Width = 680
      Height = 28
      Caption = 'ZDB2 智能安装程序 · VCL 原生界面'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = 14800331
      Font.Height = -16
      Font.Name = 'Microsoft YaHei UI'
      Font.Style = []
      ParentFont = False
      Transparent = True
      AutoSize = False
    end
  end
  object Card: TPanel
    Left = 28
    Top = 142
    Width = 804
    Height = 186
    BevelOuter = bvNone
    Color = clWhite
    ParentBackground = False
    ParentColor = False
    TabOrder = 1
    object LblConfig: TLabel
      Left = 24
      Top = 14
      Width = 420
      Height = 24
      Caption = '安装配置（zInstall2.conf）'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = 2692879
      Font.Height = -16
      Font.Name = 'Microsoft YaHei UI'
      Font.Style = [fsBold]
      ParentFont = False
      AutoSize = False
    end
    object FConfigEdit: TEdit
      Left = 24
      Top = 42
      Width = 646
      Height = 38
      TabOrder = 0
      Text = ''
    end
    object FConfigButton: TButton
      Left = 682
      Top = 42
      Width = 98
      Height = 38
      Caption = '浏览...'
      TabOrder = 1
      OnClick = HandleConfigBrowse
    end
    object LblDest: TLabel
      Left = 24
      Top = 90
      Width = 420
      Height = 24
      Caption = '安装目录'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = 2692879
      Font.Height = -16
      Font.Name = 'Microsoft YaHei UI'
      Font.Style = [fsBold]
      ParentFont = False
      AutoSize = False
    end
    object FDestEdit: TEdit
      Left = 24
      Top = 118
      Width = 646
      Height = 38
      TabOrder = 2
      Text = ''
    end
    object FDestButton: TButton
      Left = 682
      Top = 118
      Width = 98
      Height = 38
      Caption = '浏览...'
      TabOrder = 3
      OnClick = HandleDestBrowse
    end
  end
  object StatusCard: TPanel
    Left = 28
    Top = 344
    Width = 804
    Height = 224
    BevelOuter = bvNone
    Color = clWhite
    ParentBackground = False
    ParentColor = False
    TabOrder = 2
    object FStatusLabel: TLabel
      Left = 24
      Top = 14
      Width = 740
      Height = 24
      Caption = '等待安装'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = 15426341
      Font.Height = -16
      Font.Name = 'Microsoft YaHei UI'
      Font.Style = [fsBold]
      ParentFont = False
      AutoSize = False
    end
    object FProgress: TProgressBar
      Left = 24
      Top = 44
      Width = 756
      Height = 14
      TabOrder = 0
      Min = 0
      Max = 100
      Position = 0
      Smooth = True
    end
    object FMemo: TMemo
      Left = 24
      Top = 70
      Width = 756
      Height = 140
      Color = 2692879
      Font.Charset = DEFAULT_CHARSET
      Font.Color = 15788258
      Font.Height = -16
      Font.Name = 'Consolas'
      Font.Style = []
      ParentFont = False
      ReadOnly = True
      ScrollBars = ssVertical
      TabOrder = 1
      BorderStyle = bsNone
    end
  end
  object FCloseButton: TButton
    Left = 512
    Top = 584
    Width = 86
    Height = 42
    Caption = '退出'
    TabOrder = 3
    OnClick = HandleCloseClick
  end
  object FInstallButton: TButton
    Left = 612
    Top = 584
    Width = 220
    Height = 42
    Caption = '开始安装'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -16
    Font.Name = 'Microsoft YaHei UI'
    Font.Style = [fsBold]
    ParentFont = False
    Default = True
    TabOrder = 4
    OnClick = HandleInstallClick
  end
  object FConfigDialog: TOpenDialog
    Filter = '安装配置 (zInstall2.conf)|zInstall2.conf|配置文件 (*.conf)|*.conf|所有文件 (*.*)|*.*'
    Options = [ofFileMustExist]
  end
  object FSmokeTimer: TTimer
    Enabled = False
    Interval = 500
    OnTimer = HandleSmokeTimer
  end
end