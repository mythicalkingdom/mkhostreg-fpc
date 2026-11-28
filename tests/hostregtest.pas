{ SPDX-License-Identifier: GPL-3.0-or-later }
program hostregtest;
{ the registry on its own: providers, prefixes, the default, tables, text, direct answers, errors, help }
{$mode objfpc}{$H+}
uses SysUtils, Classes, HostReg;

type
  TWeather = class
    function Handle(const Verb: string; Args: TStrings; Res: THostResult; out Err: string): Boolean;
  end;
  TBase = class
    function Handle(const Verb: string; Args: TStrings; Res: THostResult; out Err: string): Boolean;
  end;

var
  Fails: Integer = 0;
  R: THostRegistry;
  W: TWeather;
  B: TBase;

procedure Check(const Name: string; Ok: Boolean; const Info: string = '');
begin
  if Ok then WriteLn('ok   ', Name) else begin WriteLn('FAIL ', Name, '  ', Info); Inc(Fails); end;
end;

function TWeather.Handle(const Verb: string; Args: TStrings; Res: THostResult; out Err: string): Boolean;
begin
  Result := True;
  if Verb = 'weather.now' then
  begin
    Res.Table(['city', 'temp', 'sky']);
    Res.Row(['Oslo', '3', 'clear' + #9 + 'with a tab']);
    Res.Row(['Rome', '14', 'rain']);
    Res.SetMeta('source', 'test');
  end
  else if Verb = 'weather.text' then
    Res.Text('line one'#10'line two ' + StringOfChar('x', 300))
  else if Verb = 'weather.arg' then
  begin
    if Args.Count = 0 then begin Err := 'a city is needed'; Result := False; end
    else begin Res.Table(['city']); Res.Row([Args[0]]); end;
  end
  else
  begin
    Err := 'unknown command ' + Verb;
    Result := False;
  end;
end;

function TBase.Handle(const Verb: string; Args: TStrings; Res: THostResult; out Err: string): Boolean;
begin
  Result := True;
  if Verb = 'time.now' then
  begin
    Res.Table(['hour']);
    Res.Row(['12']);
  end
  else begin Err := 'unknown command ' + Verb; Result := False; end;
end;

var
  E, S: AnsiString;
  i: Integer;
begin
  R := THostRegistry.Create;
  W := TWeather.Create;
  B := TBase.Create;
  Check('Add: a prefix is taken', R.Add('weather', 'the weather', 'now text arg', @W.Handle));
  Check('Add: the same prefix twice is refused', not R.Add('weather', 'again', '', @W.Handle));
  Check('Add: a prefix of capital letters or with a dot is refused, and "host"', (not R.Add('Weather', '', '', @W.Handle)) and (not R.Add('a.b', '', '', @W.Handle)) and (not R.Add('host', '', '', @W.Handle)));
  S := R.Call('weather.now', E);
  Check('a table: the call returns the number of records', (S = '2') and (E = ''), S + '/' + E);
  Check('line 0 is the names of the fields, line 1 a record', (R.Call('line 0', E) = 'city'#9'temp'#9'sky') and (R.Call('line 1', E) = 'Oslo'#9'3'#9'clear with a tab'), R.Call('line 1', E));
  Check('field by name, any case', (R.Call('field 2 TEMP', E) = '14') and (R.Call('field 1 sky', E) = 'clear with a tab'));
  Check('meta', R.Call('meta source', E) = 'test');
  Check('count', R.Call('count', E) = '2');
  R.Call('field 1 nosuch', E);
  Check('a field that is not there is an error', E = 'no such field nosuch', E);
  R.Call('line 9', E);
  Check('a line that is not there is an error', E = 'no such line', E);
  Check('= gives the first record directly', R.Call('=weather.now', E) = 'Oslo'#9'3'#9'clear with a tab');
  Check('text: lines, long lines cut at 250', (R.Call('weather.text', E) = '3') and (R.Call('line 1', E) = 'line one') and (Length(R.Call('line 2', E)) = 250) and (Length(R.Call('line 3', E)) = 59) , R.Call('line 3', E));
  Check('an argument, a quoted word is one word', (R.Call('weather.arg "New York"', E) = '1') and (R.Call('field 1 city', E) = 'New York'));
  S := R.Call('weather.arg', E);
  Check('an error of the handler is the error, the answer is empty', (E = 'a city is needed') and (R.Call('count', E) = '0'));
  R.Call('nonsense', E);
  Check('no default and no prefix: unknown command', E = 'unknown command nonsense', E);
  R.Call('other.thing', E);
  Check('an unknown prefix is unknown too', E = 'unknown command other.thing', E);
  R.SetDefault('the base', 'time.now', @B.Handle);
  Check('the default takes what no prefix matches', R.Call('=time.now', E) = '12');
  Check('a registered prefix wins over the default', R.Call('weather.now', E) = '2');
  R.ScriptArgs.Add('s.bas'); R.ScriptArgs.Add('one'); R.ScriptArgs.Add('two');
  Check('arg and argc come from ScriptArgs', (R.Call('argc', E) = '2') and (R.Call('arg 0', E) = 's.bas') and (R.Call('arg 2', E) = 'two') and (R.Call('arg 5', E) = ''));
  S := R.Call('help', E);
  Check('help lists the commands of every provider with their prefix', (S = '4') and (R.Call('line 1', E) = 'weather.now') and (R.Call('line 4', E) = 'time.now'), S);
  S := R.Call('host.list', E);
  Check('host.list: the providers (prefix, description, commands), the default with an empty prefix', (S = '2') and (R.Call('field 1 prefix', E) = 'weather') and (R.Call('field 2 description', E) = 'the base'), S);
  Check('an empty command is an error', (R.Call('  ', E) = '') and (E = 'empty command'));
  Check('a command of capitals is the same command', R.Call('WEATHER.NOW', E) = '2');
  R.Free;
  W.Free;
  B.Free;
  WriteLn('failures: ', Fails);
  if Fails > 0 then Halt(1);
end.
