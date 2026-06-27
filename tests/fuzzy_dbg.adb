with Ada.Text_IO;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with GNAT.Regpat;

with Aged_Utilities; use Aged_Utilities;

procedure Fuzzy_Dbg is
   EOL : constant String := "" & ASCII.LF;
   Text_Content : constant String :=
      "line1  " & EOL & "line2" & ASCII.HT & EOL;
   Old_Str : constant String := "line1" & EOL & "line2" & EOL;

   OT_Trim : constant String := Old_Str;
   HTE : constant Boolean := False;
   OL : constant Line_Vector := Split_Lines (OT_Trim, EOL);
   NL : constant Natural := LV_Length (OL);
   Ptn : Unbounded_String;
   use type GNAT.Regpat.Match_Location;
begin
   for I in 0 .. NL - 1 loop
      declare
         Esc : constant String :=
            Escape_Regex (To_String (LV_Element (OL, I)));
      begin
         Append (Ptn, Esc);
         if I < NL - 1 or else HTE then
            Append (Ptn, "[ \t]*\r?\n");
         else
            Append (Ptn, "[ \t]*");
         end if;
      end;
   end loop;

   declare
      Ptn_Str : constant String := To_String (Ptn);
      MC : constant GNAT.Regpat.Pattern_Matcher
         := GNAT.Regpat.Compile (Ptn_Str);
      MA : GNAT.Regpat.Match_Array (0 .. 0);
      SO : Natural := Text_Content'First;
   begin
      Ada.Text_IO.Put_Line ("Pattern=[" & Ptn_Str & "]");
      Ada.Text_IO.Put ("Pat bytes:");
      for K in Ptn_Str'Range loop
         Ada.Text_IO.Put
            (Natural'Image (Character'Pos (Ptn_Str (K))) & " ");
      end loop;
      Ada.Text_IO.New_Line;
      GNAT.Regpat.Match (MC, Text_Content, MA, SO);
      if MA (0) = GNAT.Regpat.No_Match then
         Ada.Text_IO.Put_Line ("NO MATCH");
      else
         Ada.Text_IO.Put_Line ("MATCH at "
            & Natural'Image (MA (0).First)
            & ".." & Natural'Image (MA (0).Last));
      end if;
   end;
end Fuzzy_Dbg;
