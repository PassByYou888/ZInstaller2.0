{{
  ZInstaller2.0 - modern ZDB2-based installer toolkit.
  Copyright (C) 2026 PassByYou888 (lao zhang)
  Licensed under the GNU General Public License v3.0 or later.
  See LICENSE and THIRD_PARTY_NOTICES.md in the repository root.
}

program zInstaller2FMX;

uses
  System.SysUtils,
  FMX.Forms,
  ZInstaller2.Core in 'ZInstaller2.Core.pas',
  Installer.FMX.Main in 'Installer.FMX.Main.pas';

var
  F: TInstallerFMXForm;
  ExitCode: Integer;
begin
  if HasSwitch('--silent') then
  begin
    if TryHandleSilentCommandLine(ExitCode) then
      Halt(ExitCode);
  end;
  Application.Initialize;
  Application.CreateForm(TInstallerFMXForm, F);
  Application.Run;
end.