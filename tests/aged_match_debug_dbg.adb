with Ada.Text_IO;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Aged_Utilities; use Aged_Utilities;

package body Aged_Match is
   procedure Debug_Dbg is
      LF : constant String := "" & ASCII.LF;
      Text : constant String := "line1  " & LF & "line2" & ASCII.HT & LF;
      Old  : constant String := "line1" & LF & "line2" & LF;
      New  : constant String := "L1" & LF & "L2" & LF;
      OT  : String := Old;
   begin
      Ada.Text_IO.Put_Line ("Fuzzy Debug:");
      Ada.Text_IO.Put_Line ("  OT'Length:" & Natural'Image (OT'Length));
      Ada.Text_IO.Put_Line ("  EOL'Length:" & Natural'Image (LF'Length));
      if OT'Length > LF'Length
        and then OT (OT'Last - LF'Length + 1 .. OT'Last) = LF
      then
         Ada.Text_IO.Put_Line ("  stripping trailing EOL");
         OT  := OT (OT'First .. OT'Last - LF'Length);
      end if;
      Ada.Text_IO.Put_Line ("  OT after: [" & OT & "]");
      declare
         R : constant Match_Result :=
            Try_Fuzzy_Match (Text, Old, New, LF);
      begin
         Ada.Text_IO.Put_Line ("  Result:" & Match_Kind'Image (R.Kind));
      end;
   end Debug_Dbg;
end Aged_Match;
