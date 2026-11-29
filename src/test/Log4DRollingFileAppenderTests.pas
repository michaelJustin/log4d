unit Log4DRollingFileAppenderTests;

interface

uses
  {$IFDEF FPC}
  fpcunit, testregistry,
  {$ELSE}
  TestFramework,
  {$ENDIF}
  Log4D;

type

  { TLogRollingFileAppenderTests }

  TLogRollingFileAppenderTests = class(TTestCase)
  private
    FLogger: TLogLogger;
    FTestDir: string;
    FLogFile: string;
    function CreateAppender: TLogRollingFileAppender;
    procedure AppendMessage(const Appender: TLogRollingFileAppender;
      const Msg: string);
    function ReadFileContent(const FileName: string): string;
  protected
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure TestDefaults;
    procedure TestMaxFileSizeInBytes;
    procedure TestMaxFileSizeWithSuffix;
    procedure TestInvalidMaxFileSizeFallsBackToDefault;
    procedure TestMaxBackupIndexOption;
    procedure TestRollsOverWhenMaxFileSizeIsExceeded;
    procedure TestBackupsAreShiftedAndCapped;
    procedure TestZeroMaxBackupIndexDoesNotRollOver;
  end;

implementation

uses
  {$IFNDEF FPC}
  Windows,
  {$ENDIF}
  SysUtils, Classes;

var
  TestDirCounter: Integer;

function TempDir: string;
{$IFNDEF FPC}
var
  Buffer: array[0..MAX_PATH] of Char;
{$ENDIF}
begin
  {$IFDEF FPC}
  Result := GetTempDir;
  {$ELSE}
  SetString(Result, Buffer, GetTempPath(MAX_PATH, Buffer));
  {$ENDIF}
end;

{ TLogRollingFileAppenderTests }

procedure TLogRollingFileAppenderTests.SetUp;
begin
  Inc(TestDirCounter);
  FLogger  := TLogLogger.Create('test.rollingfileappender.logger');
  FTestDir := IncludeTrailingPathDelimiter(TempDir) +
    'log4d-rolling-test-' + IntToStr(TestDirCounter) + '-' +
    IntToStr(Random(MaxInt));
  ForceDirectories(FTestDir);
  FLogFile := IncludeTrailingPathDelimiter(FTestDir) + 'test.log';
end;

procedure TLogRollingFileAppenderTests.TearDown;
var
  I: Integer;
begin
  FLogger.Free;
  DeleteFile(FLogFile);
  for I := 1 to 5 do
    DeleteFile(FLogFile + '.' + IntToStr(I));
  RemoveDir(FTestDir);
end;

function TLogRollingFileAppenderTests.CreateAppender: TLogRollingFileAppender;
begin
  Result := TLogRollingFileAppender.Create('test-rolling-appender', FLogFile,
    TLogSimpleLayout.Create);
end;

procedure TLogRollingFileAppenderTests.AppendMessage(
  const Appender: TLogRollingFileAppender; const Msg: string);
var
  Event: TLogEvent;
begin
  Event := TLogEvent.Create(FLogger, Info, Msg, nil);
  try
    Appender.Append(Event);
  finally
    Event.Free;
  end;
end;

function TLogRollingFileAppenderTests.ReadFileContent(
  const FileName: string): string;
var
  Stream: TFileStream;
  Bytes: AnsiString;
begin
  // read the raw bytes, so that the result is the same on Delphi
  // (UnicodeString) and Free Pascal (AnsiString)
  Bytes := '';
  Stream := TFileStream.Create(FileName, fmOpenRead or fmShareDenyNone);
  try
    SetLength(Bytes, Stream.Size);
    if Stream.Size > 0 then
      Stream.ReadBuffer(Bytes[1], Stream.Size);
  finally
    Stream.Free;
  end;
  Result := string(Bytes);
end;

procedure TLogRollingFileAppenderTests.TestDefaults;
var
  Appender: TLogRollingFileAppender;
begin
  Appender := CreateAppender;
  try
    CheckEquals(DEFAULT_MAX_FILE_SIZE, Appender.MaxFileSize);
    CheckEquals(DEFAULT_MAX_BACKUP_INDEX, Appender.MaxBackupIndex);
  finally
    Appender.Free;
  end;
end;

procedure TLogRollingFileAppenderTests.TestMaxFileSizeInBytes;
var
  Appender: TLogRollingFileAppender;
begin
  Appender := CreateAppender;
  try
    Appender.Options[MaxFileSizeOpt] := '500';
    CheckEquals(500, Appender.MaxFileSize);
  finally
    Appender.Free;
  end;
end;

procedure TLogRollingFileAppenderTests.TestMaxFileSizeWithSuffix;
var
  Appender: TLogRollingFileAppender;
begin
  Appender := CreateAppender;
  try
    Appender.Options[MaxFileSizeOpt] := '2KB';
    CheckEquals(2 * 1024, Appender.MaxFileSize);
    Appender.Options[MaxFileSizeOpt] := '3MB';
    CheckEquals(3 * 1024 * 1024, Appender.MaxFileSize);
    Appender.Options[MaxFileSizeOpt] := '1GB';
    CheckEquals(1024 * 1024 * 1024, Appender.MaxFileSize);
  finally
    Appender.Free;
  end;
end;

procedure TLogRollingFileAppenderTests.TestInvalidMaxFileSizeFallsBackToDefault;
var
  Appender: TLogRollingFileAppender;
begin
  Appender := CreateAppender;
  try
    Appender.Options[MaxFileSizeOpt] := '500';
    Appender.Options[MaxFileSizeOpt] := 'not a size';
    CheckEquals(DEFAULT_MAX_FILE_SIZE, Appender.MaxFileSize);
  finally
    Appender.Free;
  end;
end;

procedure TLogRollingFileAppenderTests.TestMaxBackupIndexOption;
var
  Appender: TLogRollingFileAppender;
begin
  Appender := CreateAppender;
  try
    Appender.Options[MaxBackupIndexOpt] := '4';
    CheckEquals(4, Appender.MaxBackupIndex);
    Appender.Options[MaxBackupIndexOpt] := 'x';
    CheckEquals(DEFAULT_MAX_BACKUP_INDEX, Appender.MaxBackupIndex);
  finally
    Appender.Free;
  end;
end;

procedure TLogRollingFileAppenderTests.TestRollsOverWhenMaxFileSizeIsExceeded;
var
  Appender: TLogRollingFileAppender;
  I: Integer;
begin
  Appender := CreateAppender;
  try
    Appender.Options[MaxFileSizeOpt] := '100';
    // each line is "info - message-N" + CRLF, about 20 bytes
    for I := 1 to 10 do
      AppendMessage(Appender, 'message-' + IntToStr(I));
  finally
    Appender.Free;
  end;
  CheckTrue(FileExists(FLogFile + '.1'), 'a backup file should exist');
  CheckFalse(FileExists(FLogFile + '.2'),
    'only one backup is kept by default');
  CheckTrue(Pos('message-10', ReadFileContent(FLogFile)) > 0,
    'the latest message should be in the current file');
  CheckEquals(0, Pos('message-1' + #13#10, ReadFileContent(FLogFile)),
    'the first message should have been rolled out of the current file');
  CheckTrue(Length(ReadFileContent(FLogFile)) <= 100,
    'the current file should not exceed maxFileSize');
end;

procedure TLogRollingFileAppenderTests.TestBackupsAreShiftedAndCapped;
var
  Appender: TLogRollingFileAppender;
begin
  Appender := CreateAppender;
  try
    Appender.Options[MaxBackupIndexOpt] := '2';
    AppendMessage(Appender, 'first');
    Appender.RollOver;
    AppendMessage(Appender, 'second');
    Appender.RollOver;
    AppendMessage(Appender, 'third');
    Appender.RollOver;
    AppendMessage(Appender, 'fourth');
  finally
    Appender.Free;
  end;
  CheckTrue(Pos('fourth', ReadFileContent(FLogFile)) > 0, 'current file');
  CheckTrue(Pos('third', ReadFileContent(FLogFile + '.1')) > 0, 'backup 1');
  CheckTrue(Pos('second', ReadFileContent(FLogFile + '.2')) > 0, 'backup 2');
  CheckFalse(FileExists(FLogFile + '.3'),
    'no more than maxBackupIndex backups should be kept');
end;

procedure TLogRollingFileAppenderTests.TestZeroMaxBackupIndexDoesNotRollOver;
var
  Appender: TLogRollingFileAppender;
begin
  Appender := CreateAppender;
  try
    Appender.Options[MaxBackupIndexOpt] := '0';
    AppendMessage(Appender, 'first');
    Appender.RollOver;
    AppendMessage(Appender, 'second');
  finally
    Appender.Free;
  end;
  CheckFalse(FileExists(FLogFile + '.1'), 'no backup should be created');
  CheckTrue(Pos('first', ReadFileContent(FLogFile)) > 0,
    'the current file should keep its content');
end;

initialization
  {$IFDEF FPC}
  RegisterTest(TLogRollingFileAppenderTests);
  {$ELSE}
  RegisterTest(TLogRollingFileAppenderTests.Suite);
  {$ENDIF}

end.
