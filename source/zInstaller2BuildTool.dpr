{{
  ZInstaller2.0 - modern ZDB2-based installer toolkit.
  Copyright (C) 2026 PassByYou888 (lao zhang)
  Licensed under the GNU General Public License v3.0 or later.
  See LICENSE and THIRD_PARTY_NOTICES.md in the repository root.
}

program zInstaller2BuildTool;

uses
  System.SysUtils,
  Vcl.Forms,
  ZInstaller2.Core in 'ZInstaller2.Core.pas',
  ZInstaller2.Packager in 'ZInstaller2.Packager.pas',
  BuildTool.VCL.Main in 'BuildTool.VCL.Main.pas';

var
  F: TBuildToolVCLForm;
  ExitCode: Integer;
begin
  if HasSwitch('--build') then
  begin
    if TryHandleBuildCommandLine(ExitCode) then
      Halt(ExitCode);
  end;
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.CreateForm(TBuildToolVCLForm, F);
  Application.Run;
end.