with Ada.Text_IO;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Aged_Utilities;       use Aged_Utilities;

package body Aged_Match is
   procedure Fuzzy_Debug is
      EOL : constant String := "" & ASCII.LF;
      Text : constant String := "line1  " & EOL & "line2" & ASCII.HT & EOL;
      Old  : constant String := "line1" & EOL & "line2" & EOL;
      New  : constant String := "L1" & EOL & "L2" & EOL;
      OT_Trim : constant String := Old;
      HTE : constant Boolean := False;
      OL : constant Line_Vector := Split_Lines (OT_Trim, EOL);
      NL : constant Natural     := LV_Length (OL);
      Ptn : Unbounded_String;
   begin
      Ada.Text_IO.Put_Line ("Old: [" & Old & "] len=" & Natural'Image (Old'Length));
      Ada.Text_IO.Put_Line ("Text: [" & Text & "] len=" & Natural'Image (Text'Length));
      for I in 0 .. NL - 1 loop
         declare
            Esc : constant String := Escape_Regex (To_String (LV_Element (OL, I)));
         begin
            Append (Ptn, Esc);
            if I < NL - 1 or else False then
               Append (Ptn, "[ \t]*\r?\n");
            else
               Append (Ptn, "[ \t]*");
            end if;
         end;
      end loop;
      Ada.Text_IO.Put_Line ("Pattern: [" & To_String (Ptn) & "]");
      declare
         R : constant Match_Result := Try_Fuzzy_Match (Text, Old, New, EOL);
      begin
         Ada.Text_IO.Put_Line ("Result: " & Match_Kind'Image (R.Kind));
      end;
   end Fuzzy_Debug;
end Aged_Match;
