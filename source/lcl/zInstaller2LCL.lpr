{
  ZInstaller2.0 - Lazarus / FPC (LCL) installer entry point.
  Copyright (C) 2026 PassByYou888 (lao zhang)
  Licensed under the GNU General Public License v3.0 or later.
  See LICENSE and THIRD_PARTY_NOTICES.md in the repository root.
}

program zInstaller2LCL;

{$IFDEF FPC}
  {$MODE DELPHI}{$H+}{$CODEPAGE UTF8}
{$ENDIF}

uses
  {$IFDEF UNIX}
  {$IFDEF UseCThreads}
  cthreads,
  {$ENDIF}
  {$ENDIF}
  Interfaces, Forms, SysUtils, ZInstaller2.Core, Installer.LCL.Main;

var
  InstallerLclForm: TInstallerLclForm;
  ExitCode: Integer;
begin
  SetMultiByteConversionCodePage(CP_UTF8);
  SetMultiByteRTLFileSystemCodePage(CP_UTF8);
  if HasSwitch('--silent') then
    if TryHandleSilentCommandLine(ExitCode) then
    begin
      Halt(ExitCode);
    end;

  RequireDerivedFormResource := False;
  Application.Initialize;
  Application.Title := 'ZInstaller2 · Lazarus + FPC';
  Application.CreateForm(TInstallerLclForm, InstallerLclForm);
  Application.Run;
end.