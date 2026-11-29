program Unittests;

{ Delphi / DUnit project for the Log4D unit tests. The test units are the
  same ones used by the Free Pascal / FPCUnit project (Unittests.lpi), they
  switch between the two frameworks with IFDEF FPC.

  Without parameters the DUnit GUI test runner opens. With any parameter
  (e.g. "Unittests.exe --all") the tests run in the console with the DUnit
  text runner, and the exit code is non-zero when a test fails, so scripts
  and CI can detect a red run. See UNIT-TESTS.md. }

{$APPTYPE CONSOLE}

uses
  Forms,
  TestFramework,
  GUITestRunner,
  TextTestRunner,
  Log4D in '..\main\Log4D.pas',
  Log4DLevelTests in 'Log4DLevelTests.pas',
  Log4DEventTests in 'Log4DEventTests.pas',
  Log4DLoggerTests in 'Log4DLoggerTests.pas',
  Log4DPatternLayoutTests in 'Log4DPatternLayoutTests.pas',
  Log4DHTMLLayoutTests in 'Log4DHTMLLayoutTests.pas',
  Log4DFilterTests in 'Log4DFilterTests.pas',
  Log4DFileAppenderTests in 'Log4DFileAppenderTests.pas',
  Log4DRollingFileAppenderTests in 'Log4DRollingFileAppenderTests.pas',
  Log4DConfiguratorTests in 'Log4DConfiguratorTests.pas';

begin
  if ParamCount > 0 then
  begin
    { rxbHaltOnFailures makes the runner exit with a non-zero code
      when there are failures or errors. }
    TextTestRunner.RunRegisteredTests(rxbHaltOnFailures);
  end
  else
  begin
    Application.Initialize;
    GUITestRunner.RunRegisteredTests;
  end;
end.
