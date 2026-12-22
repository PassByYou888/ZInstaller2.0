{{
  ZInstaller2.0 - modern ZDB2-based installer toolkit.
  Copyright (C) 2026 PassByYou888 (lao zhang)
  Licensed under the GNU General Public License v3.0 or later.
  See LICENSE and THIRD_PARTY_NOTICES.md in the repository root.
}

program zInstaller2SelfTest;

{$APPTYPE CONSOLE}

uses
  System.SysUtils, System.Classes, System.IOUtils, System.Types,
  Winapi.Windows, Winapi.ShellAPI,
  Z.Core, Z.PascalStrings, Z.TextDataEngine, Z.Cipher, Z.ListEngine,
  ZInstaller2.Core, ZInstaller2.Packager;

type
  TSelfTestLogger = class
  public
    procedure Log(const Text: string);
  end;

var
  Logger: TSelfTestLogger;
  Passed: Integer = 0;
  Failed: Integer = 0;

procedure Check(Condition: Boolean; const Name: string);
begin
  if Condition then
  begin
    Inc(Passed);
    Writeln('PASS: ' + Name);
  end
  else
  begin
    Inc(Failed);
    Writeln('FAIL: ' + Name);
  end;
end;

procedure TSelfTestLogger.Log(const Text: string);
begin
  Writeln('  ' + Text);
end;

function RunProcessAndWait(const FileName, Params: string; out ExitCode: DWORD): Boolean;
var
  SI: TStartupInfoW;
  PI: TProcessInformation;
  Cmd: string;
  WaitRes: DWORD;
begin
  Result := False;
  ExitCode := 0;
  FillChar(SI, SizeOf(SI), 0);
  SI.cb := SizeOf(SI);
  FillChar(PI, SizeOf(PI), 0);
  if Params <> '' then
    Cmd := '"' + FileName + '" ' + Params
  else
    Cmd := '"' + FileName + '"';
  if not CreateProcessW(nil, PWideChar(Cmd), nil, nil, False, CREATE_NO_WINDOW, nil, nil, SI, PI) then
    Exit;
  try
    WaitRes := WaitForSingleObject(PI.hProcess, 120000);
    if WaitRes = WAIT_OBJECT_0 then
    begin
      GetExitCodeProcess(PI.hProcess, ExitCode);
      Result := True;
    end;
  finally
    CloseHandle(PI.hThread);
    CloseHandle(PI.hProcess);
  end;
end;

procedure SnapshotFiles(const Root: string; var List: TStringList);
var
  Files: TArray<string>;
  I: Integer;
  Rel: string;
begin
  if not TDirectory.Exists(Root) then
    Exit;
  Files := TDirectory.GetFiles(Root, '*', TSearchOption.soAllDirectories);
  for I := 0 to Length(Files) - 1 do
  begin
    Rel := Files[I].Substring(Length(Root));
    if (Length(Rel) > 0) and (Rel[1] = PathDelim) then
      Delete(Rel, 1, 1);
    List.Add(Rel + '|' + FileMD5Hex(Files[I]));
  end;
  List.Sort;
end;

function CompareFixtures(const SourceRoot, DestRoot: string): Boolean;
var
  Src, Dst: TStringList;
  I: Integer;
  Rel: string;
begin
  Result := False;
  Src := TStringList.Create;
  Dst := TStringList.Create;
  try
    SnapshotFiles(SourceRoot, Src);
    SnapshotFiles(DestRoot, Dst);
    // Dest may include install.log/uninstall.bat; inspect every source entry by path+hash.
    for I := 0 to Src.Count - 1 do
    begin
      Rel := Src[I];
      if Dst.IndexOf(Rel) < 0 then
        Exit;
    end;
    Result := True;
  finally
    Src.Free;
    Dst.Free;
  end;
end;

procedure WriteFixtureFile(const FileName, Text: string);
begin
  ForceDirectories(ExtractFileDir(FileName));
  TFile.WriteAllText(FileName, Text, TEncoding.UTF8);
end;

function MakeOptions(const SrcDir, OutDir, Folder: string; Encrypt: Boolean; const Password: string): TZInstallerBuildOptions;
begin
  Result.SourceDir := SrcDir;
  Result.OutputDir := OutDir;
  Result.Software := '演示安装应用';
  Result.DefaultFolder := Folder;
  Result.Password := Password;
  Result.Encrypt := Encrypt;
  Result.Threads := 2;
  Result.ChunkSize := 1024 * 1024;
  Result.BlockSize := 64;
end;

procedure RewriteConfPassword(const SrcConf, DstConf, NewPassword: string);
var
  TE: THashTextEngine;
  SL: TPascalStringList;
  I: Integer;
begin
  TE := THashTextEngine.Create;
  SL := TPascalStringList.Create;
  try
    TE.LoadFromFile(SrcConf);
    TE.GetSectionList(SL);
    for I := 0 to SL.Count - 1 do
      if not SameText(SL[I].Text, 'Main___') then
        TE.SetDefaultText(SL[I].Text, 'password', NewPassword);
    TE.SaveToFile(DstConf);
  finally
    SL.Free;
    TE.Free;
  end;
end;

procedure RewriteConfBadMD5(const SrcConf, DstConf: string);
var
  TE: THashTextEngine;
  SL: TPascalStringList;
  I: Integer;
begin
  TE := THashTextEngine.Create;
  SL := TPascalStringList.Create;
  try
    TE.LoadFromFile(SrcConf);
    TE.GetSectionList(SL);
    for I := 0 to SL.Count - 1 do
      if not SameText(SL[I].Text, 'Main___') then
      begin
        TE.SetDefaultText(SL[I].Text, 'md5', '00000000000000000000000000000000');
        Break;
      end;
    TE.SaveToFile(DstConf);
  finally
    SL.Free;
    TE.Free;
  end;
end;

var
  BaseDir, SrcDir, OutPlain, OutEnc, DestPlain, DestEnc, DestWrong, DestBad, DestGui, LogFile: string;
  Opt: TZInstallerBuildOptions;
  Sum: TZInstallerBuildSummary;
  Engine: TZInstallerEngine;
  Res: TZInstallerInstallResult;
  ExeFMX, ExeVCL: string;
  Code: DWORD;
  Files: TArray<string>;
begin
  Logger := TSelfTestLogger.Create;
  BaseDir := TPath.Combine(GetEnvironmentVariable('TEMP'), 'ZInstaller2SelfTest');
  if TDirectory.Exists(BaseDir) then
    TDirectory.Delete(BaseDir, True);
  TDirectory.CreateDirectory(BaseDir);

  SrcDir := TPath.Combine(BaseDir, 'source_fixture');
  OutPlain := TPath.Combine(BaseDir, 'pack_plain');
  OutEnc := TPath.Combine(BaseDir, 'pack_enc');
  DestPlain := TPath.Combine(BaseDir, 'installed_plain');
  DestEnc := TPath.Combine(BaseDir, 'installed_enc');
  DestWrong := TPath.Combine(BaseDir, 'installed_wrong');
  DestBad := TPath.Combine(BaseDir, 'installed_bad');
  DestGui := TPath.Combine(BaseDir, 'installed_gui');
  LogFile := TPath.Combine(BaseDir, 'gui_silent.log');

  WriteFixtureFile(TPath.Combine(SrcDir, 'readme.txt'), 'ZInstaller2 根目录文件'#13#10);
  WriteFixtureFile(TPath.Combine(SrcDir, 'app\bin\启动器.txt'), 'exe placeholder'#13#10);
  WriteFixtureFile(TPath.Combine(SrcDir, 'app\config\设置.ini'), '[ui]'#13#10'lang=zh-CN'#13#10);
  WriteFixtureFile(TPath.Combine(SrcDir, 'data\zh\示例 文件.txt'), '中文内容 1234567890'#13#10);
  WriteFixtureFile(TPath.Combine(SrcDir, 'data\empty\placeholder.txt'), '');

  // 1) Plain build
  Opt := MakeOptions(SrcDir, OutPlain, TPath.Combine(OutPlain, 'default_install'), False, '');
  // build and install tests follow
  with TZInstallerPackager.Create do
  try
    OnLog := Logger.Log;
    Check(Build(Opt, Sum), 'plain build succeeds');
    Check(Sum.PackageCount = 3, 'plain package count = 3');
    Check(FileExists(TPath.Combine(OutPlain, 'zInstall2.conf')), 'plain config exists');
  finally
    Free;
  end;

  // 2) Plain install
  Engine := TZInstallerEngine.Create;
  try
    Engine.OnLog := Logger.Log;
    Check(Engine.Install(TPath.Combine(OutPlain, 'zInstall2.conf'), DestPlain, Res), 'plain install succeeds');
    Check(Res.Success and (Res.FileCount = 5), 'plain install file count = 5');
    Check(CompareFixtures(SrcDir, DestPlain), 'plain installed tree matches fixture');
    Check(FileExists(TPath.Combine(DestPlain, 'install.log')), 'install.log exists');
    Check(FileExists(TPath.Combine(DestPlain, 'uninstall.bat')), 'uninstall.bat exists');
  finally
    Engine.Free;
  end;

  // 3) Uninstall script
  Check(RunProcessAndWait('cmd.exe', '/c ""' + TPath.Combine(DestPlain, 'uninstall.bat') + '""', Code), 'uninstall script runs');
  Check(Code = 0, 'uninstall exit code = 0');
  Files := TDirectory.GetFiles(DestPlain, '*', TSearchOption.soAllDirectories);
  Check(Length(Files) = 0, 'uninstall removes installed files');

  // 4) Encrypted build + install + wrong password
  Opt := MakeOptions(SrcDir, OutEnc, TPath.Combine(OutEnc, 'default_install'), True, '测试密钥123');
  with TZInstallerPackager.Create do
  try
    Check(Build(Opt, Sum), 'encrypted build succeeds');
  finally
    Free;
  end;

  Engine := TZInstallerEngine.Create;
  try
    Check(Engine.Install(TPath.Combine(OutEnc, 'zInstall2.conf'), DestEnc, Res), 'encrypted install succeeds');
    Check(CompareFixtures(SrcDir, DestEnc), 'encrypted installed tree matches fixture');
  finally
    Engine.Free;
  end;

  RewriteConfPassword(TPath.Combine(OutEnc, 'zInstall2.conf'), TPath.Combine(OutEnc, 'wrong_password.conf'), '错误密码');
  Engine := TZInstallerEngine.Create;
  try
    Check(not Engine.Install(TPath.Combine(OutEnc, 'wrong_password.conf'), DestWrong, Res), 'wrong password fails');
    Check(not Res.Success and (Res.ErrorMessage <> ''), 'wrong password has error message');
  finally
    Engine.Free;
  end;

  // 5) Bad MD5
  RewriteConfBadMD5(TPath.Combine(OutPlain, 'zInstall2.conf'), TPath.Combine(OutPlain, 'bad_md5.conf'));
  Engine := TZInstallerEngine.Create;
  try
    Check(not Engine.Install(TPath.Combine(OutPlain, 'bad_md5.conf'), DestBad, Res), 'bad MD5 fails');
    Check(not Res.Success and (Pos('MD5', Res.ErrorMessage) > 0), 'bad MD5 reports MD5 error');
  finally
    Engine.Free;
  end;

  // 6) Silent install via actual GUI executables (when built).
  ExeFMX := TPath.Combine(ExtractFilePath(ParamStr(0)), 'zInstaller2FMX.exe');
  ExeVCL := TPath.Combine(ExtractFilePath(ParamStr(0)), 'zInstaller2VCL.exe');
  if FileExists(ExeFMX) then
  begin
    Check(RunProcessAndWait(ExeFMX, '--silent --config "' + TPath.Combine(OutPlain, 'zInstall2.conf') + '" --dest "' + DestGui + '_fmx" --log "' + LogFile + '_fmx"', Code), 'FMX silent process runs');
    Check(Code = 0, 'FMX silent exit code = 0');
    Check(CompareFixtures(SrcDir, DestGui + '_fmx'), 'FMX silent installed tree matches');
  end;
  if FileExists(ExeVCL) then
  begin
    Check(RunProcessAndWait(ExeVCL, '--silent --config "' + TPath.Combine(OutPlain, 'zInstall2.conf') + '" --dest "' + DestGui + '_vcl" --log "' + LogFile + '_vcl"', Code), 'VCL silent process runs');
    Check(Code = 0, 'VCL silent exit code = 0');
    Check(CompareFixtures(SrcDir, DestGui + '_vcl'), 'VCL silent installed tree matches');
  end;

  Logger.Free;
  Writeln(Format('SUMMARY: passed=%d failed=%d', [Passed, Failed]));
  if Failed > 0 then
    Halt(1);
end.