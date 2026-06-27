with Ada.Text_IO;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Aged_Diff;

procedure Debug4 is
   LF : constant String := "" & ASCII.LF;
   Diff : constant Unbounded_String :=
      Aged_Diff.Unified_Diff
         ("hello" & LF & "world" & LF,
          "hello" & LF & "WORLD" & LF,
          "test.txt", LF);
   S : constant String := To_String (Diff);
begin
   Ada.Text_IO.Put_Line ("Diff length:" & Natural'Image (S'Length));
   Ada.Text_IO.Put_Line ("Diff: [" & S & "]");
   for I in S'Range loop
      Ada.Text_IO.Put (Natural'Image (Character'Pos (S (I))) & " ");
   end loop;
   Ada.Text_IO.New_Line;
end Debug4;
