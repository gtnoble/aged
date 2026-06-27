separate (Aged_Match)
procedure Debug_DB is
   LF : constant String := "" & ASCII.LF;
   Text : constant String := "line1  " & LF & "line2" & ASCII.HT & LF;
   Old  : constant String := "line1" & LF & "line2" & LF;
   New  : constant String := "L1" & LF & "L2" & LF;
   R    : Match_Result;
begin
   Ada.Text_IO.Put_Line ("Fuzzy Test:");
   Ada.Text_IO.Put_Line ("  Text length:" & Natural'Image (Text'Length));
   Ada.Text_IO.Put_Line ("  Old length:" & Natural'Image (Old'Length));
   R := Try_Fuzzy_Match (Text, Old, New, LF);
   Ada.Text_IO.Put_Line ("  Kind: " & Match_Kind'Image (R.Kind));
end Debug_DB;
