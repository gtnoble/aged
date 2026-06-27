with Ada.Text_IO;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Aged_Utilities; use Aged_Utilities;

procedure Debug2 is
   LF : constant String := "" & ASCII.LF;
   Text_Content : constant String := "foo  " & LF & "bar" & ASCII.HT & LF;
   Old_Str : constant String := "foo" & LF & "bar" & LF;
   New_Str : constant String := "FOO" & LF & "BAR" & LF;
   HT : constant Line_Vector := Split_Lines (Text_Content, LF);
   OL : constant Line_Vector := Split_Lines (Old_Str, LF);
begin
   Ada.Text_IO.Put_Line ("Text lines:" & Natural'Image (LV_Length (HT)));
   for I in 0 .. LV_Length (HT) - 1 loop
      declare
         S : constant String := To_String (LV_Element (HT, I));
      begin
         Ada.Text_IO.Put_Line ("  " & Natural'Image (I) & ":" & Natural'Image (S'Length) & " [" & S & "]");
         for J in S'Range loop
            Ada.Text_IO.Put (Natural'Image (Character'Pos (S (J))) & " ");
         end loop;
         Ada.Text_IO.New_Line;
      end;
   end loop;
   Ada.Text_IO.Put_Line ("Old lines:" & Natural'Image (LV_Length (OL)));
   for I in 0 .. LV_Length (OL) - 1 loop
      declare
         S : constant String := To_String (LV_Element (OL, I));
      begin
         Ada.Text_IO.Put_Line ("  " & Natural'Image (I) & ":" & Natural'Image (S'Length) & " [" & S & "]");
      end;
   end loop;
end Debug2;
