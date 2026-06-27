with Ada.Text_IO;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Aged_Utilities; use Aged_Utilities;
with Aged_Match;

procedure Debug3 is
   LF : constant String := "" & ASCII.LF;
   R : Match_Result;
begin
   R := Aged_Match.Find_And_Replace ("hello" & LF & "foo" & LF, "", "xxx", LF);
   Ada.Text_IO.Put_Line ("FAR empty Kind: " & Match_Kind'Image (R.Kind));
   R := Aged_Match.Find_And_Replace ("hello" & LF & "foo" & LF, "world", "earth", LF);
   Ada.Text_IO.Put_Line ("FAR world Kind: " & Match_Kind'Image (R.Kind));
   if R.Kind = Exact then
      Ada.Text_IO.Put_Line ("FAR world New: [" & To_String (R.New_Text) & "]");
   end if;
end Debug3;
