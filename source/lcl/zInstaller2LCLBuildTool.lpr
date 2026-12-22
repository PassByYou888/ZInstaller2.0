{
  ZInstaller2.0 - Lazarus / FPC (LCL) packager builder entry point.
  Copyright (C) 2026 PassByYou888 (lao zhang)
  Licensed under the GNU General Public License v3.0 or later.
  See LICENSE and THIRD_PARTY_NOTICES.md in the repository root.
}

program zInstaller2LCLBuildTool;

{$IFDEF FPC}
  {$MODE DELPHI}{$H+}{$CODEPAGE UTF8}
{$ENDIF}

uses
  {$IFDEF UNIX}
  {$IFDEF UseCThreads}
  cthreads,
  {$ENDIF}
  {$ENDIF}
  Interfaces, Forms, SysUtils, ZInstaller2.Core, BuildTool.LCL.Main;

var
  BuildLclForm: TBuildLclForm;
  ExitCode: Integer;
begin
  SetMultiByteConversionCodePage(CP_UTF8);
  SetMultiByteRTLFileSystemCodePage(CP_UTF8);
  if HasSwitch('--build') then
    if TryHandleBuildCommandLine(ExitCode) then
    begin
      Halt(ExitCode);
    end;

  RequireDerivedFormResource := False;
  Application.Initialize;
  Application.Title := 'ZInstaller2 Builder · Lazarus + FPC';
  Application.CreateForm(TBuildLclForm, BuildLclForm);
  Application.Run;
end.