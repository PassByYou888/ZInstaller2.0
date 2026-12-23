{
  ZInstaller2.0 - modern ZDB2-based installer toolkit.
  Copyright (C) 2026 PassByYou888 (lao zhang)
  Licensed under the GNU General Public License v3.0 or later.
  See LICENSE and THIRD_PARTY_NOTICES.md in the repository root.
}

{$IFDEF FPC}
  {$MODE DELPHI}{$H+}
{$ENDIF}

unit ZInstaller2.Core;

interface

uses
  SysUtils, Classes;

type
  TZInstallerLogEvent = procedure(const Text: string) of object;
  TZInstallerProgressEvent = procedure(const State: string; Percent: Integer; Total, Current: Int64) of object;
  TZInstallerStageEvent = procedure(const DestDirectory: string) of object;

  TZInstallerPackage = record
    Section: string;
    FileName: string;
    FilePath: string;
    Directory: string;
    Password: string;
    MD5: string;
  end;

  TZInstallerPlan = class
  public
    ConfigFile: string;
    BaseDirectory: string;
    Software: string;
    DefaultFolder: string;
    Packages: array of TZInstallerPackage;
    function PackageCount: Integer;
  end;

  TZInstallerInstallResult = record
    Success: Boolean;
    ErrorMessage: string;
    PackageCount: Integer;
    FileCount: Integer;
    InstalledBytes: Int64;
    LogPath: string;
    UninstallPath: string;
  end;

  TZInstallerEngine = class
  private
    FOnLog: TZInstallerLogEvent;
    FOnProgress: TZInstallerProgressEvent;
    FOnBeforeInstall: TZInstallerStageEvent;
    FOnAfterInstall: TZInstallerStageEvent;
    FThreads: Integer;
    FVerifyMD5: Boolean;
    FWriteUninstall: Boolean;
    procedure DoLog(const Text: string);
  protected
    procedure Log(const Text: string);
    procedure ReportProgress(const State: string; Percent: Integer; Total, Current: Int64);
  public
    constructor Create;
    function LoadPlan(const ConfFile: string; out Plan: TZInstallerPlan; out ErrorMsg: string): Boolean;
    function ResolveDestination(const ConfFile, DestinationText: string; out DestDirectory: string): Boolean;
    function VerifyPackages(Plan: TZInstallerPlan; out ErrorMsg: string): Boolean;
    function Install(const ConfFile, DestinationText: string; out Res: TZInstallerInstallResult): Boolean;

    property Threads: Integer read FThreads write FThreads;
    property VerifyMD5: Boolean read FVerifyMD5 write FVerifyMD5;
    property WriteUninstall: Boolean read FWriteUninstall write FWriteUninstall;
    property OnLog: TZInstallerLogEvent read FOnLog write FOnLog;
    property OnProgress: TZInstallerProgressEvent read FOnProgress write FOnProgress;
    property OnBeforeInstall: TZInstallerStageEvent read FOnBeforeInstall write FOnBeforeInstall;
    property OnAfterInstall: TZInstallerStageEvent read FOnAfterInstall write FOnAfterInstall;
  end;

function ExpandEnvVars(const S: string): string;
function IsAbsolutePath(const P: string): Boolean;
function JoinPath(const A, B: string): string;
function ResolveConfigPath(const ConfFile, PathText: string): string;
function FileMD5Hex(const FileName: string): string;
function SafeRelativeDirectory(const Sub: string; out Clean: string): Boolean;
procedure WriteUTF8NoBOM(const FileName, Text: string);
function HasSwitch(const Switch: string): Boolean;
function GetSwitchValue(const Name: string; out Value: string): Boolean;
function TryHandleSilentCommandLine(out ExitCode: Integer): Boolean;

implementation

uses
  Z.Core, Z.PascalStrings, Z.UnicodeMixedLib, Z.TextDataEngine,
  Z.Cipher, Z.ListEngine, Z.ZDB2, Z.ZDB2.FileEncoder;

const
  CONF_MAIN_SECTION = 'Main___';
  CONF_FILE_NAME = 'zInstall2.conf';

procedure MergeSortStrings(var A, Tmp: array of string; L, R: Integer);
var
  M, I, J, K: Integer;
begin
  if L >= R then
    Exit;
  M := (L + R) div 2;
  MergeSortStrings(A, Tmp, L, M);
  MergeSortStrings(A, Tmp, M + 1, R);
  I := L;
  J := M + 1;
  K := L;
  while (I <= M) and (J <= R) do
  begin
    if A[I] <= A[J] then
    begin
      Tmp[K] := A[I];
      Inc(I);
    end
    else
    begin
      Tmp[K] := A[J];
      Inc(J);
    end;
    Inc(K);
  end;
  while I <= M do
  begin
    Tmp[K] := A[I];
    Inc(I);
    Inc(K);
  end;
  while J <= R do
  begin
    Tmp[K] := A[J];
    Inc(J);
    Inc(K);
  end;
  for I := L to R do
    A[I] := Tmp[I];
end;

function StringListContainsExact(List: TStringList; const Value: string): Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 0 to List.Count - 1 do
    if List[I] = Value then
      Exit(True);
end;

procedure SortStringListSimple(List: TStringList);
var
  A, Tmp: array of string;
  I, N: Integer;
begin
  N := List.Count;
  if N <= 1 then
    Exit;
  SetLength(A, N);
  SetLength(Tmp, N);
  for I := 0 to N - 1 do
    A[I] := List[I];
  MergeSortStrings(A, Tmp, 0, N - 1);
  for I := 0 to N - 1 do
    List[I] := A[I];
end;

function TZInstallerPlan.PackageCount: Integer;
begin
  Result := Length(Packages);
end;


function ExpandEnvVars(const S: string): string;
var
  i, j: Integer;
  Name, Value: string;
begin
  Result := S;
  i := 1;
  while i <= Length(Result) do
  begin
    if Result[i] = '%' then
    begin
      j := i + 1;
      while (j <= Length(Result)) and (Result[j] <> '%') do
        Inc(j);
      if j <= Length(Result) then
      begin
        Name := Copy(Result, i + 1, j - i - 1);
        Value := GetEnvironmentVariable(Name);
        if Value <> '' then
        begin
          Result := Copy(Result, 1, i - 1) + Value + Copy(Result, j + 1, MaxInt);
          Inc(i, Length(Value));
        end
        else
          Inc(i);
      end
      else
        Break;
    end
    else
      Inc(i);
  end;
end;

function IsAbsolutePath(const P: string): Boolean;
begin
  Result := False;
  if P = '' then
    Exit;
  if (P[1] = '\') or (P[1] = '/') then
    Exit(True);
  Result := (Length(P) >= 2) and (P[2] = ':');
end;

function NormalizePath(const S: string): string;
begin
  Result := StringReplace(S, '/', PathDelim, [rfReplaceAll]);
  {$IFDEF UNIX}
  Result := StringReplace(Result, '\', PathDelim, [rfReplaceAll]);
  {$ENDIF}
end;

function JoinPath(const A, B: string): string;
var
  LeftPart, RightPart: string;
begin
  LeftPart := Trim(A);
  RightPart := Trim(B);
  while (Length(RightPart) > 0) and ((RightPart[1] = '\') or (RightPart[1] = '/')) do
    Delete(RightPart, 1, 1);
  if LeftPart = '' then
    Result := RightPart
  else if RightPart = '' then
    Result := LeftPart
  else
    Result := IncludeTrailingPathDelimiter(LeftPart) + RightPart;
end;

function ResolveConfigPath(const ConfFile, PathText: string): string;
var
  Text: string;
begin
  Text := Trim(ExpandEnvVars(PathText));
  Text := NormalizePath(Text);
  if Text = '' then
    Result := ''
  else if IsAbsolutePath(Text) then
    Result := Text
  else
    Result := JoinPath(ExtractFileDir(ExpandFileName(ConfFile)), Text);
  Result := ExcludeTrailingPathDelimiter(Result);
end;

function SafeRelativeDirectory(const Sub: string; out Clean: string): Boolean;
var
  S, Part: string;
  i: Integer;
begin
  Clean := '';
  S := Trim(NormalizePath(Sub));
  while (Length(S) > 0) and (S[1] = PathDelim) do
    Delete(S, 1, 1);
  while (Length(S) > 0) and (S[Length(S)] = PathDelim) do
    Delete(S, Length(S), 1);
  if (S = '') or (S = '.') then
    Exit(True);
  if (Length(S) >= 2) and (S[2] = ':') then
    Exit(False);
  i := 1;
  while i <= Length(S) do
  begin
    Part := '';
    while (i <= Length(S)) and (S[i] <> PathDelim) do
    begin
      Part := Part + S[i];
      Inc(i);
    end;
    if (Part = '..') or (Part = '') then
      Exit(False);
    if Part = '.' then
      Exit(False);
    if Clean = '' then
      Clean := Part
    else
      Clean := Clean + PathDelim + Part;
    Inc(i);
  end;
  Result := True;
end;

function FileMD5Hex(const FileName: string): string;
begin
  Result := LowerCase(umlMD5ToStr(umlFileMD5___(FileName)).Text);
end;

procedure WriteUTF8NoBOM(const FileName, Text: string);
var
  FS: TFileStream;
  U: UTF8String;
  Buf: TBytes;
begin
  FS := TFileStream.Create(FileName, fmCreate);
  try
    {$IFDEF FPC}
    // In FPC mode a string is a byte string. Text tagged as UTF-8 already holds
    // the exact bytes to write; calling UTF8Encode again would double-encode it
    // on Unix when the RTL system codepage is UTF-8 (for example in a console
    // self-test that does not initialise LCL).
    if StringCodePage(Text) = CP_UTF8 then
    begin
      SetLength(U, Length(Text));
      if Length(Text) > 0 then
        Move(PAnsiChar(Text)^, PAnsiChar(U)^, Length(Text));
    end
    else
      U := UTF8Encode(Text);
    {$ELSE}
    U := UTF8Encode(Text);
    {$ENDIF}
    if Length(U) > 0 then
    begin
      SetLength(Buf, Length(U));
      Move(PAnsiChar(U)^, Buf[0], Length(U));
      FS.WriteBuffer(Buf[0], Length(Buf));
    end;
  finally
    FS.Free;
  end;
end;

function GetParamString(Index: Integer): string;
begin
  if (Index >= 0) and (Index <= ParamCount) then
    Result := ParamStr(Index)
  else
    Result := '';
end;

function HasSwitch(const Switch: string): Boolean;
var
  i: Integer;
begin
  Result := False;
  for i := 1 to ParamCount do
    if SameText(GetParamString(i), Switch) then
      Exit(True);
end;

function GetSwitchValue(const Name: string; out Value: string): Boolean;
var
  i: Integer;
  P, Prefix: string;
begin
  Result := False;
  Value := '';
  Prefix := '--' + Name;
  for i := 1 to ParamCount do
  begin
    P := GetParamString(i);
    if SameText(P, '--' + Name) then
    begin
      if i < ParamCount then
      begin
        Value := GetParamString(i + 1);
        Exit(True);
      end;
    end
    else if SameText(Copy(P, 1, Length(Prefix) + 1), Prefix + '=') then
    begin
      Value := Copy(P, Length(Prefix) + 2, MaxInt);
      Exit(True);
    end;
  end;
end;

procedure TZInstallerEngine.DoLog(const Text: string);
begin
  if Assigned(FOnLog) then
    FOnLog(Text);
end;

procedure TZInstallerEngine.Log(const Text: string);
begin
  DoLog(Text);
end;

procedure TZInstallerEngine.ReportProgress(const State: string; Percent: Integer; Total, Current: Int64);
begin
  if Assigned(FOnProgress) then
    FOnProgress(State, Percent, Total, Current);
end;

constructor TZInstallerEngine.Create;
begin
  inherited Create;
  FThreads := 2;
  FVerifyMD5 := True;
  FWriteUninstall := True;
end;

function TZInstallerEngine.LoadPlan(const ConfFile: string; out Plan: TZInstallerPlan;
  out ErrorMsg: string): Boolean;
var
  TE: THashTextEngine;
  SL: TPascalStringList;
  I: Integer;
  Section, DirText, CleanDir, PkgFile: string;
  Pkg: TZInstallerPackage;
begin
  Result := False;
  Plan := nil;
  ErrorMsg := '';
  if not umlFileExists(ConfFile) then
  begin
    ErrorMsg := '配置文件不存在：' + ConfFile;
    Exit;
  end;

  TE := THashTextEngine.Create;
  SL := TPascalStringList.Create;
  try
    try
      TE.LoadFromFile(ConfFile);
    except
      on E: Exception do
      begin
        ErrorMsg := '配置文件读取失败：' + E.Message;
        Exit;
      end;
    end;

    Plan := TZInstallerPlan.Create;
    Plan.ConfigFile := ExpandFileName(ConfFile);
    Plan.BaseDirectory := ExtractFileDir(Plan.ConfigFile);
    Plan.Software := Trim(string(TE.GetDefaultText(CONF_MAIN_SECTION, 'Software', '')));
    if Plan.Software = '' then
      Plan.Software := 'ZInstaller2 Package';
    Plan.DefaultFolder := Trim(string(TE.GetDefaultText(CONF_MAIN_SECTION, 'Folder', Plan.Software)));

    TE.GetSectionList(SL);
    SL.DeleteString(CONF_MAIN_SECTION);
    for I := 0 to SL.Count - 1 do
    begin
      Section := Trim(SL[I].Text);
      if Section = '' then
        Continue;
      if ExtractFileName(Section) <> Section then
      begin
        ErrorMsg := '配置中存在非法包章节名：' + Section;
        FreeAndNil(Plan);
        Exit;
      end;

      PkgFile := JoinPath(Plan.BaseDirectory, Section);
      DirText := Trim(string(TE.GetDefaultText(Section, 'Directory', ChangeFileExt(Section, ''))));
      if not SafeRelativeDirectory(DirText, CleanDir) then
      begin
        ErrorMsg := '包目录不安全：' + DirText;
        FreeAndNil(Plan);
        Exit;
      end;

      Pkg.Section := Section;
      Pkg.FileName := Section;
      Pkg.FilePath := PkgFile;
      Pkg.Directory := CleanDir;
      Pkg.Password := string(TE.GetDefaultText(Section, 'password', ''));
      Pkg.MD5 := LowerCase(Trim(string(TE.GetDefaultText(Section, 'md5', ''))));
      SetLength(Plan.Packages, Length(Plan.Packages) + 1);
      Plan.Packages[High(Plan.Packages)] := Pkg;
    end;

    if Length(Plan.Packages) = 0 then
    begin
      ErrorMsg := '配置中没有任何安装包。';
      FreeAndNil(Plan);
      Exit;
    end;
    Result := True;
  finally
    SL.Free;
    TE.Free;
  end;
end;

function TZInstallerEngine.ResolveDestination(const ConfFile, DestinationText: string;
  out DestDirectory: string): Boolean;
var
  TE: THashTextEngine;
  Software, Folder: string;
begin
  Result := False;
  DestDirectory := '';
  if Trim(DestinationText) <> '' then
  begin
    DestDirectory := ExcludeTrailingPathDelimiter(ResolveConfigPath(ConfFile, DestinationText));
    Exit(DestDirectory <> '');
  end;

  if not umlFileExists(ConfFile) then
    Exit;
  TE := THashTextEngine.Create;
  try
    TE.LoadFromFile(ConfFile);
    Software := Trim(string(TE.GetDefaultText(CONF_MAIN_SECTION, 'Software', '')));
    if Software = '' then
      Software := 'ZInstaller2 Package';
    Folder := Trim(string(TE.GetDefaultText(CONF_MAIN_SECTION, 'Folder', Software)));
    if Folder = '' then
      Folder := Software;
    DestDirectory := ResolveConfigPath(ConfFile, Folder);
    if DestDirectory = '' then
      DestDirectory := JoinPath(ExtractFileDir(ExpandFileName(ConfFile)), Software);
  finally
    TE.Free;
  end;
  Result := DestDirectory <> '';
end;

function TZInstallerEngine.VerifyPackages(Plan: TZInstallerPlan; out ErrorMsg: string): Boolean;
var
  I: Integer;
  Pkg: TZInstallerPackage;
  ActualMD5: string;
  Cipher: TZDB2_Cipher;
begin
  Result := False;
  ErrorMsg := '';
  if Plan = nil then
  begin
    ErrorMsg := '安装计划为空。';
    Exit;
  end;

  for I := 0 to Length(Plan.Packages) - 1 do
  begin
    Pkg := Plan.Packages[I];
    if not umlFileExists(Pkg.FilePath) then
    begin
      ErrorMsg := '安装包不存在：' + Pkg.FileName;
      Log(ErrorMsg);
      Exit;
    end;

    if FVerifyMD5 and (Pkg.MD5 <> '') then
    begin
      ActualMD5 := FileMD5Hex(Pkg.FilePath);
      if not SameText(ActualMD5, Pkg.MD5) then
      begin
        ErrorMsg := Format('安装包校验失败（MD5 不匹配）：%s', [Pkg.FileName]);
        Log(ErrorMsg);
        Exit;
      end;
      Log(Format('校验通过：%s', [Pkg.FileName]));
    end
    else
      Log(Format('跳过 MD5 校验：%s', [Pkg.FileName]));

    if Pkg.Password <> '' then
    begin
      Cipher := TZDB2_Cipher.Create(TCipherSecurity.csRijndael, Pkg.Password, 1, True, True);
      try
        if not TZDB2_File_Decoder.CheckFile(Cipher, Pkg.FilePath) then
        begin
          ErrorMsg := '安装包密码或格式错误：' + Pkg.FileName;
          Log(ErrorMsg);
          Exit;
        end;
      finally
        DisposeObject(Cipher);
      end;
    end
    else
    begin
      if not TZDB2_File_Decoder.CheckFile(Pkg.FilePath) then
      begin
        ErrorMsg := '安装包格式错误：' + Pkg.FileName;
        Log(ErrorMsg);
        Exit;
      end;
    end;
  end;
  Result := True;
end;

type
  TDecodeProgressBridge = class
  private
    FOwner: TZInstallerEngine;
    FPackageIndex: Integer;
    FPackageCount: Integer;
  public
    constructor Create(AOwner: TZInstallerEngine; AIndex, ACount: Integer);
    procedure OnDecodeProgress(State_: SystemString; Total, Current1, Current2: Int64);
  end;

constructor TDecodeProgressBridge.Create(AOwner: TZInstallerEngine; AIndex, ACount: Integer);
begin
  inherited Create;
  FOwner := AOwner;
  FPackageIndex := AIndex;
  FPackageCount := ACount;
end;

procedure TDecodeProgressBridge.OnDecodeProgress(State_: SystemString; Total, Current1, Current2: Int64);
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
  if FPackageCount > 0 then
    Overall := ((FPackageIndex * 100) + PkgPercent) div FPackageCount
  else
    Overall := PkgPercent;
  FOwner.ReportProgress(string(State_), Overall, Total, Current1);
end;

function TZInstallerEngine.Install(const ConfFile, DestinationText: string;
  out Res: TZInstallerInstallResult): Boolean;
var
  Plan: TZInstallerPlan;
  ErrorMsg, PkgDest, Line: string;
  I, J, PkgPercent, Overall: Integer;
  InstalledFiles, BatchLines, DirList: TStringList;
  Cipher: TZDB2_Cipher;
  Dec: TZDB2_File_Decoder;
  Bridge: TDecodeProgressBridge;
  Pkg: TZInstallerPackage;
  DestDirectory, BatchText: string;
  HasError: Boolean;
begin
  Result := False;
  Res.Success := False;
  Res.ErrorMessage := '';
  Res.PackageCount := 0;
  Res.FileCount := 0;
  Res.InstalledBytes := 0;
  Res.LogPath := '';
  Res.UninstallPath := '';
  InstalledFiles := TStringList.Create;
  BatchLines := TStringList.Create;
  DirList := TStringList.Create;
  try
    try
      Log('正在读取安装配置...');
      if not LoadPlan(ConfFile, Plan, ErrorMsg) then
      begin
        Res.ErrorMessage := ErrorMsg;
        Exit;
      end;
      try
        Res.PackageCount := Plan.PackageCount;

        if not ResolveDestination(ConfFile, DestinationText, DestDirectory) then
        begin
          Res.ErrorMessage := '无法确定安装目录。';
          Exit;
        end;
        Res.LogPath := JoinPath(DestDirectory, 'install.log');
        {$IFDEF MSWINDOWS}
        Res.UninstallPath := JoinPath(DestDirectory, 'uninstall.bat');
        {$ELSE}
        Res.UninstallPath := JoinPath(DestDirectory, 'uninstall.sh');
        {$ENDIF}
        Log(Format('软件：%s', [Plan.Software]));
        Log(Format('安装目录：%s', [DestDirectory]));
        Log(Format('安装包数量：%d', [Plan.PackageCount]));

        Log('正在校验安装包...');
        if not VerifyPackages(Plan, ErrorMsg) then
        begin
          Res.ErrorMessage := ErrorMsg;
          Exit;
        end;

        if not umlDirectoryExists(DestDirectory) then
          umlCreateDirectory(DestDirectory);
        if not umlDirectoryExists(DestDirectory) then
        begin
          Res.ErrorMessage := '无法创建安装目录：' + DestDirectory;
          Exit;
        end;

        if Assigned(FOnBeforeInstall) then
          FOnBeforeInstall(DestDirectory);

        HasError := False;
        InstalledFiles.Clear;
        DirList.Clear;
        for I := 0 to Plan.PackageCount - 1 do
        begin
          Pkg := Plan.Packages[I];
          PkgDest := DestDirectory;
          if Pkg.Directory <> '' then
            PkgDest := JoinPath(DestDirectory, Pkg.Directory);

          Log(Format('[%d/%d] 安装包：%s', [I + 1, Plan.PackageCount, Pkg.FileName]));
          Cipher := nil;
          Dec := nil;
          Bridge := nil;
          try
            if Pkg.Password <> '' then
              Cipher := TZDB2_Cipher.Create(TCipherSecurity.csRijndael, Pkg.Password, 1, True, True);

            if Cipher <> nil then
            begin
              if not TZDB2_File_Decoder.CheckFile(Cipher, Pkg.FilePath) then
                raise Exception.Create('安装包密码或格式错误：' + Pkg.FileName);
              Dec := TZDB2_File_Decoder.CreateFile(Cipher, Pkg.FilePath, FThreads);
            end
            else
            begin
              if not TZDB2_File_Decoder.CheckFile(Pkg.FilePath) then
                raise Exception.Create('安装包格式错误：' + Pkg.FileName);
              Dec := TZDB2_File_Decoder.CreateFile(Pkg.FilePath, FThreads);
            end;

            Bridge := TDecodeProgressBridge.Create(Self, I, Plan.PackageCount);
            Dec.OnProgress := Bridge.OnDecodeProgress;

            if Dec.Files.Num > 0 then
              with Dec.Files.Repeat_ do
                repeat
                  if not Dec.DecodeToDirectory(Queue^.Data, PkgDest) then
                    raise Exception.Create('解包失败：' + Pkg.FileName);
                until not Next;

            for J := 0 to Dec.FileLog.Count - 1 do
            begin
              Line := string(Dec.FileLog[J].Text);
              InstalledFiles.Add(Line);
              Res.InstalledBytes := Res.InstalledBytes + umlGetFileSize(Line);
              Log('  解包：' + Line);
            end;
            PkgPercent := 100;
            Overall := ((I + 1) * 100) div Plan.PackageCount;
            ReportProgress('安装完成：' + Pkg.FileName, Overall, 100, PkgPercent);
          except
            on E: Exception do
            begin
              HasError := True;
              Res.ErrorMessage := E.Message;
              Log('安装失败：' + E.Message);
            end;
          end;

          if Bridge <> nil then
            Bridge.Free;
          if Dec <> nil then
            DisposeObject(Dec);
          if Cipher <> nil then
            DisposeObject(Cipher);

          if HasError then
            Exit;
        end;

        SortStringListSimple(InstalledFiles);

        if FWriteUninstall then
        begin
          {$IFDEF MSWINDOWS}
          BatchLines.Add('@echo off');
          BatchLines.Add('chcp 65001 >nul');
          BatchLines.Add('echo Uninstalling ' + Plan.Software + ' ...');
          for I := 0 to InstalledFiles.Count - 1 do
            BatchLines.Add(Format('del /f /q "%s" >nul 2>nul', [InstalledFiles[I]]));
          // Collect unique directories for safe empty-directory cleanup.
          for I := 0 to InstalledFiles.Count - 1 do
          begin
            Line := ExtractFileDir(InstalledFiles[I]);
            if (Line <> '') and (not StringListContainsExact(DirList, Line)) then
              DirList.Add(Line);
          end;
          SortStringListSimple(DirList);
          for I := DirList.Count - 1 downto 0 do
            BatchLines.Add(Format('rd /q "%s" >nul 2>nul', [DirList[I]]));
          BatchLines.Add(Format('del /f /q "%s" >nul 2>nul', [Res.LogPath]));
          BatchLines.Add('echo Uninstall finished.');
          BatchLines.Add('(goto) 2>nul & del /f /q "%~f0" >nul 2>nul');
          BatchText := '';
          for I := 0 to BatchLines.Count - 1 do
            BatchText := BatchText + BatchLines[I] + #13#10;
          WriteUTF8NoBOM(Res.UninstallPath, BatchText);
          {$ELSE}
          BatchLines.Add('#!/bin/sh');
          BatchLines.Add('echo "Uninstalling ' + StringReplace(Plan.Software, '"', '\"', [rfReplaceAll]) + ' ..."');
          for I := 0 to InstalledFiles.Count - 1 do
            BatchLines.Add(Format('rm -f -- "%s"', [StringReplace(InstalledFiles[I], '"', '\"', [rfReplaceAll])]));
          for I := 0 to InstalledFiles.Count - 1 do
          begin
            Line := ExtractFileDir(InstalledFiles[I]);
            if (Line <> '') and (not StringListContainsExact(DirList, Line)) then
              DirList.Add(Line);
          end;
          SortStringListSimple(DirList);
          for I := DirList.Count - 1 downto 0 do
            BatchLines.Add(Format('rmdir -- "%s" 2>/dev/null || true', [StringReplace(DirList[I], '"', '\"', [rfReplaceAll])]));
          BatchLines.Add(Format('rm -f -- "%s"', [StringReplace(Res.LogPath, '"', '\"', [rfReplaceAll])]));
          BatchLines.Add('echo "Uninstall finished."');
          BatchLines.Add('rm -f -- "$0"');
          BatchText := '';
          for I := 0 to BatchLines.Count - 1 do
            BatchText := BatchText + BatchLines[I] + #10;
          WriteUTF8NoBOM(Res.UninstallPath, BatchText);
          {$ENDIF}
        end;

        // The uninstall script and install.log are generated after the file list is recorded.
        BatchText := '';
        for I := 0 to InstalledFiles.Count - 1 do
          BatchText := BatchText + InstalledFiles[I] + #13#10;
        WriteUTF8NoBOM(Res.LogPath, BatchText);

        Res.FileCount := InstalledFiles.Count;
        if Assigned(FOnAfterInstall) then
          FOnAfterInstall(DestDirectory);

        ReportProgress('安装完成', 100, 100, 100);
        Res.Success := True;
        Result := True;
        Log(Format('安装完成。共释放 %d 个文件。', [Res.FileCount]));
      finally
        Plan.Free;
      end;
    except
      on E: Exception do
      begin
        Res.ErrorMessage := E.Message;
        Res.Success := False;
        Log('安装异常：' + E.Message);
      end;
    end;
  finally
    DirList.Free;
    BatchLines.Free;
    InstalledFiles.Free;
  end;
end;

type
  TSilentLogCollector = class
  public
    Lines: TStringList;
    constructor Create;
    destructor Destroy; override;
    procedure Add(const Text: string);
  end;

constructor TSilentLogCollector.Create;
begin
  inherited Create;
  Lines := TStringList.Create;
end;

destructor TSilentLogCollector.Destroy;
begin
  Lines.Free;
  inherited Destroy;
end;

procedure TSilentLogCollector.Add(const Text: string);
begin
  Lines.Add(Text);
end;

function TryHandleSilentCommandLine(out ExitCode: Integer): Boolean;
var
  ConfFile, DestDir, LogFile: string;
  Engine: TZInstallerEngine;
  Res: TZInstallerInstallResult;
  Log: TSilentLogCollector;
  Ok: Boolean;
begin
  Result := False;
  ExitCode := 0;
  if not HasSwitch('--silent') then
    Exit;
  Result := True;

  if not GetSwitchValue('config', ConfFile) then
  begin
    ExitCode := 2;
    if GetSwitchValue('log', LogFile) then
      WriteUTF8NoBOM(LogFile, 'missing --config');
    Exit;
  end;
  if not GetSwitchValue('dest', DestDir) then
    DestDir := '';

  Log := TSilentLogCollector.Create;
  try
    Engine := TZInstallerEngine.Create;
    try
      Engine.OnLog := Log.Add;
      Ok := Engine.Install(ConfFile, DestDir, Res);
      if not Ok then
      begin
        Log.Add('RESULT: FAIL');
        Log.Add('ERROR: ' + Res.ErrorMessage);
        ExitCode := 1;
      end
      else
      begin
        Log.Add(Format('RESULT: PASS packages=%d files=%d', [Res.PackageCount, Res.FileCount]));
        ExitCode := 0;
      end;
    finally
      Engine.Free;
    end;

    if GetSwitchValue('log', LogFile) then
      WriteUTF8NoBOM(LogFile, Log.Lines.Text);
  finally
    Log.Free;
  end;
end;
initialization
  {$IFDEF UNIX}
  // Console programs (for example the FPC self-test) do not load LCL, so the
  // default codepage is not UTF-8. Align RTL conversions with the UTF-8 Linux
  // file system before paths or configuration text pass through AnsiString.
  SetMultiByteConversionCodePage(CP_UTF8);
  SetMultiByteRTLFileSystemCodePage(CP_UTF8);
  {$ENDIF}
  end.
