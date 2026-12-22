{{
  ZInstaller2.0 - modern ZDB2-based installer toolkit.
  Copyright (C) 2026 PassByYou888 (lao zhang)
  Licensed under the GNU General Public License v3.0 or later.
  See LICENSE and THIRD_PARTY_NOTICES.md in the repository root.
}

program zInstaller2VCL;

uses
  System.SysUtils,
  Vcl.Forms,
  ZInstaller2.Core in 'ZInstaller2.Core.pas',
  Installer.VCL.Main in 'Installer.VCL.Main.pas';

var
  F: TInstallerVCLForm;
  ExitCode: Integer;
begin
  if HasSwitch('--silent') then
  begin
    if TryHandleSilentCommandLine(ExitCode) then
      Halt(ExitCode);
  end;
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.CreateForm(TInstallerVCLForm, F);
  Application.Run;
end.