{
  ZInstaller2.0 - FPC (Lazarus) self-test for core and packager.
  Copyright (C) 2026 PassByYou888 (lao zhang)
  Licensed under the GNU General Public License v3.0 or later.
  See LICENSE and THIRD_PARTY_NOTICES.md in the repository root.
}

program zInstaller2FpcSelfTest;

{$IFDEF FPC}
  {$MODE DELPHI}{$H+}{$CODEPAGE UTF8}
{$ENDIF}

uses
  {$IFDEF UNIX}
  cthreads,
  {$ENDIF}
  {$IFDEF MSWINDOWS}
  Windows,
  {$ELSE}
  BaseUnix, Process,
  {$ENDIF}
  SysUtils, Classes,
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

procedure TSelfTestLogger.Log(const Text: string);
begin
  Writeln('  ' + Text);
end;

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

function JoinP(const A, B: string): string;
begin
  Result := IncludeTrailingPathDelimiter(A) + B;
end;

function ReadTextFileUTF8(const FileName: string): string;
var
  FS: TFileStream;
  U: UTF8String;
begin
  Result := '';
  FS := TFileStream.Create(FileName, fmOpenRead or fmShareDenyWrite);
  try
    SetLength(U, FS.Size);
    if Length(U) > 0 then
      FS.ReadBuffer(U[1], Length(U));
    Result := UTF8Decode(U);
  finally
    FS.Free;
  end;
end;

function CurrentProcessId: LongInt;
begin
  {$IFDEF MSWINDOWS}
  Result := LongInt(GetCurrentProcessId);
  {$ELSE}
  Result := LongInt(fpGetPid);
  {$ENDIF}
end;

function RunProcessAndWait(const FileName, Params: string; out ExitCode: Cardinal): Boolean;
{$IFDEF MSWINDOWS}
var
  SI: TStartupInfoW;
  PI: TProcessInformation;
  Cmd: WideString;
  WaitRes: Cardinal;
begin
  Result := False;
  ExitCode := 0;
  FillChar(SI, SizeOf(SI), 0);
  SI.cb := SizeOf(SI);
  FillChar(PI, SizeOf(PI), 0);
  if Params <> '' then
    Cmd := WideString('"' + FileName + '" ' + Params)
  else
    Cmd := WideString('"' + FileName + '"');
  if not CreateProcessW(nil, PWideChar(Cmd), nil, nil, False, CREATE_NO_WINDOW,
    nil, nil, SI, PI) then
    Exit;
  try
    WaitRes := WaitForSingleObject(PI.hProcess, 120000);
    if WaitRes = WAIT_OBJECT_0 then
    begin
      GetExitCodeProcess(PI.hProcess, @ExitCode);
      Result := True;
    end;
  finally
    CloseHandle(PI.hThread);
    CloseHandle(PI.hProcess);
  end;
end;
{$ELSE}
var
  Pr: TProcess;
begin
  Result := False;
  ExitCode := 0;
  Pr := TProcess.Create(nil);
  try
    try
      Pr.Executable := FileName;
      if Params <> '' then
        Pr.Parameters.Add(Params);
      Pr.Options := [poWaitOnExit];
      Pr.Execute;
      ExitCode := Cardinal(Pr.ExitStatus);
      Result := True;
    except
      Result := False;
    end;
  finally
    Pr.Free;
  end;
end;
{$ENDIF}

procedure DeleteTree(const Dir: string);
var
  SR: TSearchRec;
  P: string;
begin
  if not DirectoryExists(Dir) then
    Exit;
  if FindFirst(IncludeTrailingPathDelimiter(Dir) + '*.*', faAnyFile, SR) = 0 then
  begin
    try
      repeat
        if (SR.Name <> '.') and (SR.Name <> '..') then
        begin
          P := IncludeTrailingPathDelimiter(Dir) + SR.Name;
          if (SR.Attr and faDirectory) <> 0 then
            DeleteTree(P)
          else
            DeleteFile(P);
        end;
      until FindNext(SR) <> 0;
    finally
      FindClose(SR);
    end;
  end;
  RemoveDir(Dir);
end;

procedure CreateFixture(const Src: string);
begin
  ForceDirectories(JoinP(Src, 'docs'));
  ForceDirectories(JoinP(Src, 'bin'));
  WriteUTF8NoBOM(JoinP(Src, 'readme.txt'), 'ZInstaller2 FPC self-test');
  WriteUTF8NoBOM(JoinP(JoinP(Src, 'docs'), '说明.txt'), '中文内容：极光晨光');
  WriteUTF8NoBOM(JoinP(JoinP(Src, 'bin'), 'tool.bin'), 'FPC payload 0123456789');
end;

function SameFileHash(const A, B: string): Boolean;
begin
  Result := FileExists(A) and FileExists(B) and (FileMD5Hex(A) = FileMD5Hex(B));
end;

function CompareInstalled(const Src, Dest: string): Boolean;
begin
  Result := SameFileHash(JoinP(Src, 'readme.txt'), JoinP(Dest, 'readme.txt')) and
    SameFileHash(JoinP(JoinP(Src, 'docs'), '说明.txt'), JoinP(JoinP(Dest, 'docs'), '说明.txt')) and
    SameFileHash(JoinP(JoinP(Src, 'bin'), 'tool.bin'), JoinP(JoinP(Dest, 'bin'), 'tool.bin'));
end;

function ReplaceTextFile(const Src, Dst, OldStr, NewStr: string): Boolean;
var
  Text: string;
begin
  Text := ReadTextFileUTF8(Src);
  if Pos(OldStr, Text) = 0 then
    Exit(False);
  Text := StringReplace(Text, OldStr, NewStr, [rfReplaceAll]);
  WriteUTF8NoBOM(Dst, Text);
  Result := True;
end;

var
  Root, Src, OutPlain, OutEnc, InstPlain, InstEnc, InstBadPwd, InstBadMD5: string;
  Opt: TZInstallerBuildOptions;
  Sum: TZInstallerBuildSummary;
  P: TZInstallerPackager;
  Engine: TZInstallerEngine;
  Plan: TZInstallerPlan;
  Res: TZInstallerInstallResult;
  Err, ConfPlain, ConfEnc, CmdExe: string;
  Ok: Boolean;
  Code: Cardinal;
  i: Integer;
begin
  {$IFDEF MSWINDOWS}
  SetMultiByteConversionCodePage(CP_UTF8);
  SetMultiByteRTLFileSystemCodePage(CP_UTF8);
  {$ENDIF}
  Logger := TSelfTestLogger.Create;
  Root := JoinP(GetTempDir, 'zinst2_fpctest_' + IntToStr(CurrentProcessId));
  DeleteTree(Root);
  ForceDirectories(Root);
  Src := JoinP(Root, 'src');
  OutPlain := JoinP(Root, 'out_plain');
  OutEnc := JoinP(Root, 'out_enc');
  InstPlain := JoinP(Root, 'installed_plain');
  InstEnc := JoinP(Root, 'installed_enc');
  InstBadPwd := JoinP(Root, 'installed_badpwd');
  InstBadMD5 := JoinP(Root, 'installed_badmd5');
  CreateFixture(Src);

  try
    // 1. Plain build.
    FillChar(Opt, SizeOf(Opt), 0);
    Opt.SourceDir := Src;
    Opt.OutputDir := OutPlain;
    Opt.Software := 'FPC SelfTest';
    Opt.DefaultFolder := 'FPC SelfTest Dest';
    Opt.Encrypt := False;
    Opt.Threads := 2;
    Opt.ChunkSize := 1024 * 1024;
    Opt.BlockSize := 64;
    P := TZInstallerPackager.Create;
    try
      P.OnLog := Logger.Log;
      Ok := P.Build(Opt, Sum);
    finally
      P.Free;
    end;
    Check(Ok, 'build plain packages');
    Check(Sum.PackageCount = 3, 'plain package count = 3');
    Check(Sum.FileCount = 3, 'plain file count = 3');
    ConfPlain := JoinP(OutPlain, 'zInstall2.conf');
    Check(FileExists(ConfPlain), 'plain config exists');
    Check(FileExists(JoinP(OutPlain, 'docs.OX2')), 'plain encrypted-free package docs.OX2');

    // 2. LoadPlan and plain install.
    Engine := TZInstallerEngine.Create;
    try
      Engine.OnLog := Logger.Log;
      Plan := nil;
      Check(Engine.LoadPlan(ConfPlain, Plan, Err), 'load plain plan');
      Check((Plan <> nil) and (Plan.Software = 'FPC SelfTest'), 'plain software name');
      Check((Plan <> nil) and (Plan.PackageCount = 3), 'loaded package count = 3');
      Plan.Free;

      Ok := Engine.Install(ConfPlain, InstPlain, Res);
      Check(Ok and Res.Success, 'plain install succeeds');
      Check(Res.PackageCount = 3, 'plain install result packages');
      Check(Res.FileCount = 3, 'plain install result files');
      Check(CompareInstalled(Src, InstPlain), 'plain installed files match source');
      Check(FileExists(JoinP(InstPlain, 'install.log')), 'plain install.log exists');
      {$IFDEF MSWINDOWS}
      Check(FileExists(JoinP(InstPlain, 'uninstall.bat')), 'plain uninstall.bat exists');
      {$ELSE}
      Check(FileExists(JoinP(InstPlain, 'uninstall.sh')), 'plain uninstall.sh exists');
      {$ENDIF}
    finally
      Engine.Free;
    end;

    // 3. Encrypted build.
    FillChar(Opt, SizeOf(Opt), 0);
    Opt.SourceDir := Src;
    Opt.OutputDir := OutEnc;
    Opt.Software := 'FPC Encrypted';
    Opt.DefaultFolder := 'FPC Encrypted Dest';
    Opt.Password := 'secret-2026';
    Opt.Encrypt := True;
    Opt.Threads := 2;
    Opt.ChunkSize := 1024 * 1024;
    Opt.BlockSize := 64;
    P := TZInstallerPackager.Create;
    try
      P.OnLog := Logger.Log;
      Ok := P.Build(Opt, Sum);
    finally
      P.Free;
    end;
    Check(Ok, 'build encrypted packages');
    ConfEnc := JoinP(OutEnc, 'zInstall2.conf');
    Check(FileExists(JoinP(OutEnc, 'docs.POX2')), 'encrypted package docs.POX2 exists');

    // 4. Encrypted install with the correct password.
    Engine := TZInstallerEngine.Create;
    try
      Engine.OnLog := Logger.Log;
      Ok := Engine.Install(ConfEnc, InstEnc, Res);
      Check(Ok and Res.Success, 'encrypted install succeeds');
      Check(CompareInstalled(Src, InstEnc), 'encrypted installed files match source');
    finally
      Engine.Free;
    end;

    // 5. Encrypted install must fail with a wrong password.
    Check(ReplaceTextFile(ConfEnc, JoinP(OutEnc, 'badpwd.conf'),
      'password=secret-2026', 'password=wrong-password'), 'create wrong-password config');
    Engine := TZInstallerEngine.Create;
    try
      Engine.OnLog := Logger.Log;
      Ok := Engine.Install(JoinP(OutEnc, 'badpwd.conf'), InstBadPwd, Res);
      Check((not Ok) and (not Res.Success), 'wrong password is rejected');
      Check(Res.ErrorMessage <> '', 'wrong password reports an error');
    finally
      Engine.Free;
    end;

    // 6. Bad MD5 must fail verification.
    Engine := TZInstallerEngine.Create;
    try
      Engine.OnLog := Logger.Log;
      Plan := nil;
      Engine.LoadPlan(ConfPlain, Plan, Err);
      if Assigned(Plan) and (Plan.PackageCount > 0) then
      begin
        if Plan.Packages[0].MD5 <> '' then
          ReplaceTextFile(ConfPlain, JoinP(OutPlain, 'badmd5.conf'),
            Plan.Packages[0].MD5, '00000000000000000000000000000000');
      end;
      Plan.Free;
      Ok := Engine.Install(JoinP(OutPlain, 'badmd5.conf'), InstBadMD5, Res);
      Check((not Ok) and (not Res.Success), 'bad MD5 is rejected');
      Check(Pos('MD5', Res.ErrorMessage) > 0, 'bad MD5 error mentions MD5');
    finally
      Engine.Free;
    end;

    // 7. Run the generated uninstall script for the plain install.
    {$IFDEF MSWINDOWS}
    CmdExe := GetEnvironmentVariable('ComSpec');
    if CmdExe = '' then
      CmdExe := 'cmd.exe';
    Ok := RunProcessAndWait(CmdExe, '/c "' + JoinP(InstPlain, 'uninstall.bat') + '"', Code);
    {$ELSE}
    Ok := RunProcessAndWait('/bin/sh', JoinP(InstPlain, 'uninstall.sh'), Code);
    {$ENDIF}
    Check(Ok and (Code = 0), 'uninstall script exits successfully');
    Check(not FileExists(JoinP(InstPlain, 'readme.txt')), 'uninstall removes readme.txt');
    Check(not FileExists(JoinP(JoinP(InstPlain, 'docs'), '说明.txt')), 'uninstall removes Chinese-named file');
  finally
    DeleteTree(Root);
  end;

  Writeln(Format('SUMMARY: passed=%d failed=%d', [Passed, Failed]));
  Logger.Free;
  if Failed > 0 then
    Halt(1);
end.