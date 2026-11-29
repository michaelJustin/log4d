unit Log4DHTMLLayoutTests;

interface

uses
  {$IFDEF FPC}
  fpcunit, testregistry,
  {$ELSE}
  TestFramework,
  {$ENDIF}
  SysUtils, Log4D;

type

  { TLogHTMLLayoutTests }

  TLogHTMLLayoutTests = class(TTestCase)
  private
    FLogger: TLogLogger;
    FLayout: TLogHTMLLayout;
    FLayoutRef: ILogLayout;
    function FormatEvent(const Logger: TLogLogger; const Msg: string;
      const Err: Exception = nil): string;
  protected
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure TestContentType;
    procedure TestPlainMessageIsUnchanged;
    procedure TestMessageIsEscaped;
    procedure TestAmpersandAndQuotesAreEscaped;
    procedure TestLoggerNameIsEscaped;
    procedure TestNDCIsEscaped;
    procedure TestErrorMessageIsEscaped;
    procedure TestTitleIsEscaped;
  end;

implementation

const
  Payload = '<script>alert(1)</script>';
  EscapedPayload = '&lt;script&gt;alert(1)&lt;/script&gt;';

{ TLogHTMLLayoutTests }

procedure TLogHTMLLayoutTests.SetUp;
begin
  FLogger := TLogLogger.Create('test.html.logger');
  FLayout := TLogHTMLLayout.Create;
  FLayoutRef := FLayout; // reference counted, freed in TearDown
end;

procedure TLogHTMLLayoutTests.TearDown;
begin
  TLogNDC.Clear;
  FLayout := nil;
  FLayoutRef := nil;
  FLogger.Free;
end;

function TLogHTMLLayoutTests.FormatEvent(const Logger: TLogLogger;
  const Msg: string; const Err: Exception): string;
var
  Event: TLogEvent;
begin
  Event := TLogEvent.Create(Logger, Info, Msg, Err);
  try
    Result := FLayout.Format(Event);
  finally
    Event.Free;
  end;
end;

procedure TLogHTMLLayoutTests.TestContentType;
begin
  CheckEquals('text/html', FLayoutRef.ContentType);
end;

procedure TLogHTMLLayoutTests.TestPlainMessageIsUnchanged;
begin
  CheckTrue(Pos('<td>plain text 123</td>',
    FormatEvent(FLogger, 'plain text 123')) > 0,
    'text without special characters should be written as is');
end;

procedure TLogHTMLLayoutTests.TestMessageIsEscaped;
var
  Html: string;
begin
  Html := FormatEvent(FLogger, Payload);
  CheckEquals(0, Pos(Payload, Html), 'raw markup must not reach the output');
  CheckTrue(Pos('<td>' + EscapedPayload + '</td>', Html) > 0,
    'message should be HTML-escaped');
end;

procedure TLogHTMLLayoutTests.TestAmpersandAndQuotesAreEscaped;
begin
  CheckTrue(Pos('<td>a &amp; b &quot;c&quot; &#39;d&#39;</td>',
    FormatEvent(FLogger, 'a & b "c" ''d''')) > 0,
    '&, " and '' should be escaped');
end;

procedure TLogHTMLLayoutTests.TestLoggerNameIsEscaped;
var
  Logger: TLogLogger;
  Html: string;
begin
  Logger := TLogLogger.Create(Payload);
  try
    Html := FormatEvent(Logger, 'msg');
  finally
    Logger.Free;
  end;
  CheckEquals(0, Pos(Payload, Html), 'raw markup must not reach the output');
  CheckTrue(Pos('<td>' + EscapedPayload + '</td>', Html) > 0,
    'logger name should be HTML-escaped');
end;

procedure TLogHTMLLayoutTests.TestNDCIsEscaped;
var
  Html: string;
begin
  TLogNDC.Push(Payload);
  Html := FormatEvent(FLogger, 'msg');
  CheckEquals(0, Pos(Payload, Html), 'raw markup must not reach the output');
  CheckTrue(Pos('<td>' + EscapedPayload + '</td>', Html) > 0,
    'NDC should be HTML-escaped');
end;

procedure TLogHTMLLayoutTests.TestErrorMessageIsEscaped;
var
  Err: Exception;
  Html: string;
begin
  Err := Exception.Create(Payload);
  try
    Html := FormatEvent(FLogger, 'msg', Err);
  finally
    Err.Free;
  end;
  CheckEquals(0, Pos(Payload, Html), 'raw markup must not reach the output');
  CheckTrue(Pos(EscapedPayload + ' (Exception)</td>', Html) > 0,
    'error message should be HTML-escaped');
end;

procedure TLogHTMLLayoutTests.TestTitleIsEscaped;
var
  Header: string;
begin
  FLayout.Options[TitleOpt] := '</title>' + Payload;
  Header := FLayoutRef.Header;
  CheckEquals(0, Pos(Payload, Header), 'raw markup must not reach the header');
  CheckTrue(Pos('<title>&lt;/title&gt;' + EscapedPayload + '</title>',
    Header) > 0, 'title should be HTML-escaped');
end;

initialization
  {$IFDEF FPC}
  RegisterTest(TLogHTMLLayoutTests);
  {$ELSE}
  RegisterTest(TLogHTMLLayoutTests.Suite);
  {$ENDIF}

end.
