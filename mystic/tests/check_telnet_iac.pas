// SPDX-License-Identifier: GPL-3.0-or-later
Program Check_Telnet_IAC;

{$MODE DELPHI}

Uses
  m_io_Base, m_io_Sockets;

Type
  TCapture = Class(TIOSocket)
    Wire : AnsiString;
    Limit : LongInt;
    Function WriteBuf (Var Buf; Len: LongInt) : LongInt; Override;
  End;

Function TCapture.WriteBuf (Var Buf; Len: LongInt) : LongInt;
Var
  Start : LongInt;
Begin
  Result := Len;
  If Result > Limit Then Result := Limit;
  If Result <= 0 Then Exit;

  Start := Length(Wire);
  SetLength(Wire, Start + Result);
  Move(Buf, Wire[Start + 1], Result);
End;

Const
  Data = #0#255#253#95#255#250#255#255#13#0#255;
  Expected = #0#255#255#253#95#255#255#250#255#255#255#255#13#0#255#255;

Var
  Client : TCapture;
  Buffer : Array[1..8192] of Char;
  I      : LongInt;
Begin
  Client := TCapture.Create;
  Client.FDisconnect := False;
  Client.FTelnetServer := True;

  { One-based PTY reads can leave an IAC just past the current payload. }
  FillChar(Buffer, SizeOf(Buffer), 255);
  Move(Data[1], Buffer[1], Length(Data));
  Client.Limit := 2;
  If Client.WriteBufEscaped(Buffer, Length(Data)) <> Length(Expected) Then Halt(1);
  If Client.Wire <> Expected Then Halt(2);

  Client.Limit := 0;
  If Client.WriteBufEscaped(Buffer, 1) <> -1 Then Halt(3);

  Client.Limit := 8192;
  Client.Wire := '';
  For I := 0 to TIOBufferSize Do Client.BufWriteChar(#255);
  Client.BufFlush;
  If Length(Client.Wire) <> 2 * SizeOf(TIOBuffer) Then Halt(4);
  For I := 1 to Length(Client.Wire) Do
    If Client.Wire[I] <> #255 Then Halt(5);

  Client.FTelnetServer := False;
  Client.Wire := '';
  Client.BufWriteStr(Data);
  Client.BufFlush;
  If Client.Wire <> Data Then Halt(6);
  Client.Free;
  WriteLn('Telnet IAC checks passed');
End.
