# mkhostreg-fpc: host commands for mkbasic and mkpascal

`src/HostReg.pas` is a registry of **host commands** shared by the two embedded interpreters, [mkbasic-fpc](../mkbasic-fpc) (`HOST$("...")`) and [mkpascal-fpc](../mkpascal-fpc) (`HostCall('...')`).  A program that embeds an interpreter
(a BBS, a game server, a tool) adds commands that its scripts can call; several providers can live in one interpreter, each under its own prefix.  The unit needs only the Free Pascal RTL and knows nothing of any BBS.

**How a script calls.**  One string in, one string out.  Both languages keep strings to 255 characters, so a command keeps its answer in the registry and returns **the number of lines** it has; the script asks for the lines:

```
n = HOST$("weather.now")          'BASIC: 2 records
HOST$("line 0")                   the names of the fields, separated by TAB      (a table)
HOST$("line 1")                   record 1
HOST$("field 1 city")             one value of record 1, by the name of the field
HOST$("meta source")              a value of the whole answer
HOST$("=weather.now")             with = in front: the first record comes back directly
HOST$("arg 1") HOST$("argc")      the arguments of the script
HOST$("help")  HOST$("host.list") every command, the providers
```

**How a provider adds commands.**

```pascal
type TMine = class
  function Handle(const Verb: string; Args: TStrings; Res: THostResult; out Err: string): Boolean;
end;

function TMine.Handle(const Verb: string; Args: TStrings; Res: THostResult; out Err: string): Boolean;
begin
  Result := True;
  if Verb = 'weather.now' then
  begin
    Res.Table(['city', 'temp']);          // or Res.Text(...) for lines of text
    Res.Row(['Oslo', '3']);
  end
  else begin Err := 'unknown command ' + Verb; Result := False; end;
end;

// with the interpreter's terminal object (Term.Hosts is made when it is first used):
Term.Hosts.Add('weather', 'the weather', 'now text', @Mine.Handle);
```

`Add` takes a prefix (lower case letters, digits, `_`; once only; not `host`), a description and the names of the commands (for `help` and `host.list`).  `SetDefault` takes the commands that no prefix matches (a host that already has its own names, like the BBS of
`mk-fpc`).  A handler fills `Res` (`Table` + `Row`, or `Text`, and `SetMeta`) and returns True, or returns False with the text of the error in `Err`: the script gets a BASIC error / Pascal run-time error 300 with that text.

**Not in the unit:** which commands a script may use (a host checks that in its handler: `mk-fpc` has capabilities), and the pretty names in the script's language (a unit for Pascal, `DEF FN` lines for BASIC: see `mk-fpc/ext`).

`make test` builds and runs `tests/hostregtest.pas`.  The interpreters find the unit with `-Fu../mkhostreg-fpc/src`.

## License

GPL-3.0-or-later, see [`LICENSE`](LICENSE).  Part of the Mythical Kingdom software.
