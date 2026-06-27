with Ada.Text_IO;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Aged_Utilities; use Aged_Utilities;

package body Aged_Match.Debug5 is
   LF : constant String := "" & ASCII.LF;
   Text_Content : constant String := "foo  " & LF & "bar" & ASCII.HT & LF;
   Old_Str : constant String := "foo" & LF & "bar" & LF;
   New_Str : constant String := "FOO" & LF & "BAR" & LF;
   R : constant Match_Result :=
      Try_Whitespace_Match (Text_Content, Old_Str, New_Str, LF);
begin
   Ada.Text_IO.Put_Line ("Kind: " & Match_Kind'Image (R.Kind));
   Ada.Text_IO.Put_Line ("New_Text: [" & To_String (R.New_Text) & "]");
   Ada.Text_IO.Put_Line ("Expected: [FOO\nBAR\t\n]");
end Aged_Match.Debug5;
