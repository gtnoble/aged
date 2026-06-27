with Ada.Text_IO;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Aged_Utilities; use Aged_Utilities;

package body Aged_Match is
   procedure Debug_WS is
      LF : constant String := "" & ASCII.LF;
      Text_Content : constant String := "foo  " & LF & "bar" & ASCII.HT & LF;
      Old_Str : constant String := "foo" & LF & "bar" & LF;
      New_Str : constant String := "FOO" & LF & "BAR" & LF;
      R : constant Match_Result :=
         Try_Whitespace_Match (Text_Content, Old_Str, New_Str, LF);
   begin
      Ada.Text_IO.Put_Line ("Kind: " & Match_Kind'Image (R.Kind));
      Ada.Text_IO.Put_Line ("New_Text: [" & To_String (R.New_Text) & "]");
      for I in To_String (R.New_Text)'Range loop
         Ada.Text_IO.Put (Natural'Image (Character'Pos (To_String (R.New_Text)(I))) & " ");
      end loop;
      Ada.Text_IO.New_Line;
   end Debug_WS;
end Aged_Match;
