with Ada.Text_IO;
with GNAT.Regpat; use GNAT.Regpat;

procedure Regpat_Test is
   LF : constant String := "" & ASCII.LF;
   CR : constant Character := ASCII.CR;
   HT : constant Character := ASCII.HT;
   Text : constant String := "line1  " & LF & "line2" & HT & LF;
   Pattern : constant String := "line1[ \t]*" & LF & "line2[ \t]*" & LF;
   MC : constant Pattern_Matcher := Compile (Pattern);
   MA : Match_Array (0 .. 0);
begin
   Ada.Text_IO.Put_Line ("Pat: [" & Pattern & "]");
   Match (MC, Text, MA);
   if MA (0) = No_Match then
      Ada.Text_IO.Put_Line ("NO MATCH with embedded LF");
   else
      Ada.Text_IO.Put_Line ("MATCH " & Natural'Image (MA (0).First)
         & ".." & Natural'Image (MA (0).Last));
   end if;
end Regpat_Test;
