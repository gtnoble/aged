with Ada.Text_IO;
with GNAT.Regpat; use GNAT.Regpat;

procedure Regpat_Test2 is
   LF : constant String := "" & ASCII.LF;
   Text : constant String := "line1  " & LF & "line2" & ASCII.HT & LF;
   --  Use \n \t escape sequences which GNAT.Regpat interprets correctly
   Pattern : constant String := "line1[ \t]*\nline2[ \t]*\n";
   MC : constant Pattern_Matcher := Compile (Pattern);
   MA : Match_Array (0 .. 0);
begin
   Ada.Text_IO.Put_Line ("Pat=[" & Pattern & "]");
   Ada.Text_IO.Put_Line ("Pat length:" & Natural'Image (Pattern'Length));
   Match (MC, Text, MA);
   if MA (0) = No_Match then
      Ada.Text_IO.Put_Line ("NO MATCH");
   else
      Ada.Text_IO.Put_Line ("MATCH " & Natural'Image (MA (0).First)
         & ".." & Natural'Image (MA (0).Last));
   end if;
end Regpat_Test2;
