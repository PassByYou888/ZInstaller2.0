{
  ZInstaller2.0 - modern ZDB2-based installer toolkit.
  Copyright (C) 2026 PassByYou888 (lao zhang)
  Licensed under the GNU General Public License v3.0 or later.
  See LICENSE and THIRD_PARTY_NOTICES.md in the repository root.
}

{$IFDEF FPC}
  {$MODE DELPHI}{$H+}
{$ENDIF}

unit ZInstaller2.Packager;

interface

uses
  ZInstaller2.Core;

type
  TZInstallerBuildOptions = record
    SourceDir: string;
    OutputDir: string;
    Software: string;
    DefaultFolder: string;
    Password: string;
    Encrypt: Boolean;
    Threads: Integer;
    ChunkSize: Int64;
    BlockSize: Word;
  end;

  TZInstallerBuildSummary = record
    Success: Boolean;
    ErrorMessage: string;
    PackageCount: Integer;
    FileCount: Integer;
    ConfigFile: string;
  end;

  TZInstallerPackager = class
  private
    FOnLog: TZInstallerLogEvent;
    FOnProgress: TZInstallerProgressEvent;
    procedure Log(const Text: string);
  public
    function Build(const Options: TZInstallerBuildOptions; out Summary: TZInstallerBuildSummary): Boolean;
    property OnLog: TZInstallerLogEvent read FOnLog write FOnLog;
    property OnProgress: TZInstallerProgressEvent read FOnProgress write FOnProgress;
  end;

implementation

uses
  SysUtils, Classes,
  Z.Core, Z.PascalStrings, Z.UnicodeMixedLib, Z.MemoryStream,
  Z.TextDataEngine, Z.Cipher, Z.ListEngine, Z.ZDB2, Z.ZDB2.FileEncoder;

type
  TPackageJob = record
    PackageFile: string;
    Section: string;
    OwnerDirectory: string;
    SourceDir: string;
    RootFiles: TStringList;
    IsRoot: Boolean;
  end;

  TEncodeProgressBridge = class
  private
    FOwner: TZInstallerPackager;
    FIndex: Integer;
    FCount: Integer;
    FSection: string;
  public
    constructor Create(AOwner: TZInstallerPackager; AIndex, ACount: Integer; const ASection: string);
    procedure OnEncodeProgress(State_: SystemString; Total, Current1, Current2: Int64);
  end;

function IsGeneratedRootFile(const FileName: string): Boolean;
var
  N, Ext: string;
begin
  N := ExtractFileName(FileName);
  Ext := LowerCase(ExtractFileExt(N));
  Result := SameText(N, 'zInstall2.conf') or SameText(N, 'install.log') or
    SameText(N, 'uninstall.bat') or SameText(N, 'uninstall.sh') or
    SameText(N, 'zInstaller2FMX.exe') or SameText(N, 'zInstaller2FMX') or
    SameText(N, 'zInstaller2VCL.exe') or SameText(N, 'zInstaller2VCL') or
    SameText(N, 'zInstaller2BuildTool.exe') or SameText(N, 'zInstaller2BuildTool') or
    SameText(N, 'zInstaller2LCL.exe') or SameText(N, 'zInstaller2LCL') or
    SameText(N, 'zInstaller2LCLBuildTool.exe') or SameText(N, 'zInstaller2LCLBuildTool') or
    SameText(Ext, '.ox2') or SameText(Ext, '.pox2');
end;

function CountFilesInDir(const Dir: string): Integer;
var
  Files, Dirs: U_StringArray;
  I: Integer;
begin
  Result := 0;
  Files := umlGet_File_Full_Array(Dir);
  Result := Result + Length(Files);
  Dirs := umlGet_Path_Full_Array(Dir);
  for I := 0 to Length(Dirs) - 1 do
    Inc(Result, CountFilesInDir(string(Dirs[I])));
end;

constructor TEncodeProgressBridge.Create(AOwner: TZInstallerPackager; AIndex, ACount: Integer; const ASection: string);
begin
  inherited Create;
  FOwner := AOwner;
  FIndex := AIndex;
  FCount := ACount;
  FSection := ASection;
end;

procedure TEncodeProgressBridge.OnEncodeProgress(State_: SystemString; Total, Current1, Current2: Int64);
var
  PkgPercent, Overall: Integer;
begin
  if Total > 0 then
    PkgPercent := Trunc((Current1 * 100) / Total)
  else
    PkgPercent := 0;
  if PkgPercent < 0 then
    PkgPercent := 0;
  if PkgPercent > 100 then
    PkgPercent := 100;
  if FCount > 0 then
    Overall := ((FIndex * 100) + PkgPercent) div FCount
  else
    Overall := PkgPercent;
  if Assigned(FOwner.FOnProgress) then
    FOwner.FOnProgress(FSection + '：' + string(State_), Overall, Total, Current1);
end;

procedure TZInstallerPackager.Log(const Text: string);
begin
  if Assigned(FOnLog) then
    FOnLog(Text);
end;

function TZInstallerPackager.Build(const Options: TZInstallerBuildOptions;
  out Summary: TZInstallerBuildSummary): Boolean;
var
  SourceDir, OutputDir, ConfFile, PkgFile, Password, Section, DirName, Ext: string;
  Dirs: U_StringArray;
  RootFiles: TStringList;
  Jobs: array of TPackageJob;
  TE: THashTextEngine;
  I, J, FileCount: Integer;
  Cipher: TZDB2_Cipher;
  Encoder: TZDB2_File_Encoder;
  Bridge: TEncodeProgressBridge;
  Job: TPackageJob;
  Existing: string;
  EncryptMode: Boolean;
begin
  Result := False;
  Summary.Success := False;
  Summary.ErrorMessage := '';
  Summary.PackageCount := 0;
  Summary.FileCount := 0;
  Summary.ConfigFile := '';
  RootFiles := TStringList.Create;
  try
    try
      SourceDir := ExcludeTrailingPathDelimiter(Trim(Options.SourceDir));
      if (SourceDir = '') or (not umlDirectoryExists(SourceDir)) then
      begin
        Summary.ErrorMessage := '源目录不存在：' + Options.SourceDir;
        Exit;
      end;
      OutputDir := ExcludeTrailingPathDelimiter(Trim(Options.OutputDir));
      if OutputDir = '' then
        OutputDir := SourceDir;
      if not umlDirectoryExists(OutputDir) then
        umlCreateDirectory(OutputDir);
      if not umlDirectoryExists(OutputDir) then
      begin
        Summary.ErrorMessage := '无法创建输出目录：' + OutputDir;
        Exit;
      end;

      if Trim(Options.Software) = '' then
      begin
        Summary.ErrorMessage := '软件名称不能为空。';
        Exit;
      end;
      if Options.Encrypt and (Trim(Options.Password) = '') then
      begin
        Summary.ErrorMessage := '已启用加密，但密码为空。';
        Exit;
      end;

      EncryptMode := Options.Encrypt and (Trim(Options.Password) <> '');
      if EncryptMode then
        Password := Options.Password
      else
        Password := '';
      Ext := '.OX2';
      if EncryptMode then
        Ext := '.POX2';

      Log('开始扫描源目录：' + SourceDir);
      // Build jobs: one package per immediate subdirectory, plus one root-files package if needed.
      Dirs := umlGet_Path_Full_Array(SourceDir);
      for I := 0 to Length(Dirs) - 1 do
      begin
        DirName := ExtractFileName(ExcludeTrailingPathDelimiter(string(Dirs[I])));
        if SameText(ExpandFileName(string(Dirs[I])), ExpandFileName(OutputDir)) then
        begin
          Log('跳过输出目录：' + DirName);
          Continue;
        end;
        Section := DirName + Ext;
        Job.PackageFile := JoinPath(OutputDir, Section);
        Job.Section := Section;
        Job.OwnerDirectory := DirName;
        Job.SourceDir := string(Dirs[I]);
        Job.RootFiles := nil;
        Job.IsRoot := False;
        SetLength(Jobs, Length(Jobs) + 1);
        Jobs[High(Jobs)] := Job;
      end;

      // Root-level loose files: package into a dedicated root package.
      RootFiles.Clear;
      Dirs := umlGet_File_Full_Array(SourceDir);
      for I := 0 to Length(Dirs) - 1 do
        if not IsGeneratedRootFile(string(Dirs[I])) then
          RootFiles.Add(string(Dirs[I]));
      if RootFiles.Count > 0 then
      begin
        Section := '_root' + Ext;
        Job.PackageFile := JoinPath(OutputDir, Section);
        Job.Section := Section;
        Job.OwnerDirectory := '.';
        Job.SourceDir := SourceDir;
        Job.RootFiles := TStringList.Create;
        Job.RootFiles.Assign(RootFiles);
        Job.IsRoot := True;
        SetLength(Jobs, Length(Jobs) + 1);
        Jobs[High(Jobs)] := Job;
      end;

      if Length(Jobs) = 0 then
      begin
        Summary.ErrorMessage := '源目录中没有可打包的子目录或根目录文件。';
        Exit;
      end;

      for I := 0 to Length(Jobs) - 1 do
        Log(Format('准备打包 [%d/%d]：%s -> %s', [I + 1, Length(Jobs), Jobs[I].Section, Jobs[I].OwnerDirectory]));

      TE := THashTextEngine.Create;
      try
        TE.SetDefaultText('Main___', 'Software', Trim(Options.Software));
        TE.SetDefaultText('Main___', 'Folder', Trim(Options.DefaultFolder));
        TE.SetDefaultText('Main___', 'PackageCount', IntToStr(Length(Jobs)));

        FileCount := 0;
        for I := 0 to Length(Jobs) - 1 do
        begin
          Job := Jobs[I];
          Existing := Job.PackageFile;
          if umlFileExists(Existing) then
            DeleteFile(Existing);

          Log(Format('[%d/%d] 编码：%s', [I + 1, Length(Jobs), Job.Section]));
          Cipher := nil;
          Encoder := nil;
          Bridge := nil;
          try
            if EncryptMode then
              Cipher := TZDB2_Cipher.Create(TCipherSecurity.csRijndael, Password, 1, True, True);

            if Cipher <> nil then
              Encoder := TZDB2_File_Encoder.CreateFile(Cipher, Job.PackageFile, Options.Threads)
            else
              Encoder := TZDB2_File_Encoder.CreateFile(Job.PackageFile, Options.Threads);

            Bridge := TEncodeProgressBridge.Create(Self, I, Length(Jobs), Job.Section);
            Encoder.OnProgress := Bridge.OnEncodeProgress;

            if Job.IsRoot then
            begin
              for J := 0 to Job.RootFiles.Count - 1 do
                Encoder.EncodeFromFile(Job.RootFiles[J], '', Options.ChunkSize,
                  TSelectCompressionMethod.scmZLIB, Options.BlockSize);
              Inc(FileCount, Job.RootFiles.Count);
            end
            else
            begin
              Encoder.EncodeFromDirectory(Job.SourceDir, True, '', Options.ChunkSize,
                TSelectCompressionMethod.scmZLIB, Options.BlockSize);
              Inc(FileCount, CountFilesInDir(Job.SourceDir));
            end;
            Encoder.Flush;
            if Bridge <> nil then
              Bridge.Free;
            Bridge := nil;
            if Encoder <> nil then
              DisposeObject(Encoder);
            Encoder := nil;
            if Cipher <> nil then
              DisposeObject(Cipher);
            Cipher := nil;
          except
            on E: Exception do
            begin
              if Bridge <> nil then
                Bridge.Free;
              if Encoder <> nil then
                DisposeObject(Encoder);
              if Cipher <> nil then
                DisposeObject(Cipher);
              Summary.ErrorMessage := '打包失败（' + Job.Section + '）：' + E.Message;
              Log(Summary.ErrorMessage);
              Exit;
            end;
          end;

          if not umlFileExists(Job.PackageFile) then
          begin
            Summary.ErrorMessage := '打包后未生成安装包：' + Job.Section;
            Exit;
          end;

          TE.SetDefaultText(Job.Section, 'Directory', Job.OwnerDirectory);
          if EncryptMode then
            TE.SetDefaultText(Job.Section, 'password', Password);
          TE.SetDefaultText(Job.Section, 'md5', FileMD5Hex(Job.PackageFile));
          Log(Format('完成：%s（%s，MD5 %s）', [Job.Section, umlSizeToStr(umlGetFileSize(Job.PackageFile)).Text, FileMD5Hex(Job.PackageFile)]));
        end;

        ConfFile := JoinPath(OutputDir, 'zInstall2.conf');
        TE.SaveToFile(ConfFile);
        Summary.ConfigFile := ConfFile;
        Summary.PackageCount := Length(Jobs);
        Summary.FileCount := FileCount;
        Summary.Success := True;
        Result := True;
        Log(Format('打包完成：%d 个安装包，%d 个文件。', [Summary.PackageCount, Summary.FileCount]));
      finally
        TE.Free;
      end;
    except
      on E: Exception do
      begin
        Summary.ErrorMessage := E.Message;
        Summary.Success := False;
        Log('打包异常：' + E.Message);
      end;
    end;
  finally
    for I := 0 to Length(Jobs) - 1 do
      if Jobs[I].RootFiles <> nil then
        Jobs[I].RootFiles.Free;
    RootFiles.Free;
  end;
end;

end.