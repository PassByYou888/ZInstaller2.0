object BuildToolVCLForm: TBuildToolVCLForm
  Left = 0
  Top = 0
  BorderStyle = bsSingle
  Caption = 'ZInstaller2 Builder'
  ClientHeight = 700
  ClientWidth = 780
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
    Width = 780
    Height = 108
    Align = alTop
    BevelOuter = bvNone
    Color = 2692879
    ParentBackground = False
    ParentColor = False
    TabOrder = 0
    object TitleLbl: TLabel
      Left = 30
      Top = 14
      Width = 620
      Height = 38
      AutoSize = False
      Caption = 'ZInstaller2 Builder'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWhite
      Font.Height = -29
      Font.Name = 'Microsoft YaHei UI'
      Font.Style = [fsBold]
      ParentFont = False
      Transparent = True
    end
    object SubLbl: TLabel
      Left = 30
      Top = 56
      Width = 660
      Height = 26
      AutoSize = False
      Caption = '把目录打包为 ZDB2 安装包，并生成 zInstall2.conf'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = 14800331
      Font.Height = -16
      Font.Name = 'Microsoft YaHei UI'
      Font.Style = []
      ParentFont = False
      Transparent = True
    end
  end
  object Card1: TPanel
    Left = 24
    Top = 120
    Width = 732
    Height = 232
    BevelOuter = bvNone
    Color = clWhite
    ParentBackground = False
    ParentColor = False
    TabOrder = 1
    object LblSource: TLabel
      Left = 22
      Top = 10
      Width = 420
      Height = 24
      AutoSize = False
      Caption = '源目录（要安装的内容）'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = 2692879
      Font.Height = -16
      Font.Name = 'Microsoft YaHei UI'
      Font.Style = [fsBold]
      ParentFont = False
    end
    object FSourceEdit: TEdit
      Left = 22
      Top = 34
      Width = 580
      Height = 34
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -16
      Font.Name = 'Microsoft YaHei UI'
      Font.Style = []
      ParentFont = False
      TabOrder = 0
      Text = ''
    end
    object BtnSourceBrowse: TButton
      Left = 612
      Top = 34
      Width = 98
      Height = 34
      Caption = '浏览...'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -16
      Font.Name = 'Microsoft YaHei UI'
      Font.Style = []
      ParentFont = False
      TabOrder = 1
      OnClick = HandleSourceBrowse
    end
    object LblOutput: TLabel
      Left = 22
      Top = 76
      Width = 480
      Height = 24
      AutoSize = False
      Caption = '输出目录（安装包与 conf 放置位置）'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = 2692879
      Font.Height = -16
      Font.Name = 'Microsoft YaHei UI'
      Font.Style = [fsBold]
      ParentFont = False
    end
    object FOutputEdit: TEdit
      Left = 22
      Top = 100
      Width = 580
      Height = 34
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -16
      Font.Name = 'Microsoft YaHei UI'
      Font.Style = []
      ParentFont = False
      TabOrder = 2
      Text = ''
    end
    object BtnOutputBrowse: TButton
      Left = 612
      Top = 100
      Width = 98
      Height = 34
      Caption = '浏览...'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -16
      Font.Name = 'Microsoft YaHei UI'
      Font.Style = []
      ParentFont = False
      TabOrder = 3
      OnClick = HandleOutputBrowse
    end
    object LblSoftware: TLabel
      Left = 22
      Top = 142
      Width = 300
      Height = 24
      AutoSize = False
      Caption = '软件名称'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = 2692879
      Font.Height = -16
      Font.Name = 'Microsoft YaHei UI'
      Font.Style = [fsBold]
      ParentFont = False
    end
    object FSoftwareEdit: TEdit
      Left = 22
      Top = 166
      Width = 336
      Height = 34
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -16
      Font.Name = 'Microsoft YaHei UI'
      Font.Style = []
      ParentFont = False
      TabOrder = 4
      Text = ''
    end
    object LblFolder: TLabel
      Left = 376
      Top = 142
      Width = 220
      Height = 24
      AutoSize = False
      Caption = '默认安装目录'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = 2692879
      Font.Height = -16
      Font.Name = 'Microsoft YaHei UI'
      Font.Style = [fsBold]
      ParentFont = False
    end
    object FFolderEdit: TEdit
      Left = 376
      Top = 166
      Width = 334
      Height = 34
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -16
      Font.Name = 'Microsoft YaHei UI'
      Font.Style = []
      ParentFont = False
      TabOrder = 5
      Text = ''
    end
  end
  object Card2: TPanel
    Left = 24
    Top = 360
    Width = 732
    Height = 124
    BevelOuter = bvNone
    Color = clWhite
    ParentBackground = False
    ParentColor = False
    TabOrder = 2
    object FEncryptCheck: TCheckBox
      Left = 22
      Top = 8
      Width = 340
      Height = 24
      Caption = '加密安装包（AES 级别口令封装）'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -16
      Font.Name = 'Microsoft YaHei UI'
      Font.Style = []
      ParentFont = False
      TabOrder = 0
      OnClick = HandleEncryptChange
    end
    object LblPassword: TLabel
      Left = 22
      Top = 40
      Width = 90
      Height = 24
      AutoSize = False
      Caption = '安装密码'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = 2692879
      Font.Height = -16
      Font.Name = 'Microsoft YaHei UI'
      Font.Style = []
      ParentFont = False
    end
    object FPasswordEdit: TEdit
      Left = 112
      Top = 38
      Width = 240
      Height = 30
      Enabled = False
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -16
      Font.Name = 'Microsoft YaHei UI'
      Font.Style = []
      ParentFont = False
      PasswordChar = '*'
      TabOrder = 1
      Text = ''
    end
    object LblEncryptNote: TLabel
      Left = 376
      Top = 34
      Width = 332
      Height = 44
      AutoSize = False
      Caption = '加密后包扩展名为 .POX2，密码会写入配置以便安装器读取。'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = 9139300
      Font.Height = -16
      Font.Name = 'Microsoft YaHei UI'
      Font.Style = []
      ParentFont = False
      WordWrap = True
    end
    object FCopyCheck: TCheckBox
      Left = 22
      Top = 76
      Width = 420
      Height = 24
      Caption = '构建完成后复制 FMX / VCL 安装器到输出目录'
      Checked = True
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -16
      Font.Name = 'Microsoft YaHei UI'
      Font.Style = []
      ParentFont = False
      State = cbChecked
      TabOrder = 2
    end
    object LblCopyNote: TLabel
      Left = 448
      Top = 70
      Width = 260
      Height = 48
      AutoSize = False
      Caption = '仅当安装器可执行文件位于 Builder 同目录时复制。'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = 9139300
      Font.Height = -16
      Font.Name = 'Microsoft YaHei UI'
      Font.Style = []
      ParentFont = False
      WordWrap = True
    end
  end
  object StatusCard: TPanel
    Left = 24
    Top = 492
    Width = 732
    Height = 118
    BevelOuter = bvNone
    Color = clWhite
    ParentBackground = False
    ParentColor = False
    TabOrder = 3
    object FStatusLabel: TLabel
      Left = 18
      Top = 10
      Width = 696
      Height = 24
      AutoSize = False
      Caption = '等待开始'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = 15426341
      Font.Height = -16
      Font.Name = 'Microsoft YaHei UI'
      Font.Style = [fsBold]
      ParentFont = False
    end
    object FProgress: TProgressBar
      Left = 18
      Top = 36
      Width = 696
      Height = 12
      Smooth = True
      TabOrder = 0
    end
    object FMemo: TMemo
      Left = 18
      Top = 54
      Width = 696
      Height = 54
      BorderStyle = bsNone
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
    end
  end
  object FCloseButton: TButton
    Left = 450
    Top = 642
    Width = 86
    Height = 40
    Caption = '退出'
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -16
    Font.Name = 'Microsoft YaHei UI'
    Font.Style = []
    ParentFont = False
    TabOrder = 4
    OnClick = HandleCloseClick
  end
  object FBuildButton: TButton
    Left = 550
    Top = 642
    Width = 206
    Height = 40
    Caption = '打包并生成配置'
    Default = True
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -16
    Font.Name = 'Microsoft YaHei UI'
    Font.Style = [fsBold]
    ParentFont = False
    TabOrder = 5
    OnClick = HandleBuildClick
  end
  object FSmokeTimer: TTimer
    Enabled = False
    Interval = 500
    OnTimer = HandleSmokeTimer
    Left = 720
    Top = 8
  end
end