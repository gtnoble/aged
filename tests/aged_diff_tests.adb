------------------------------------------------------------------------
--  Unit tests for Aged_Diff.
------------------------------------------------------------------------

with AUnit.Assertions;     use AUnit.Assertions;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;

with Aged_Diff;

package body Aged_Diff_Tests is

   LF : constant String := "" & ASCII.LF;

   overriding function Name (T : Test) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Aged_Diff");
   end Name;

   overriding procedure Run_Test (T : in out Test) is
      Diff : Unbounded_String;
   begin
      --  Basic diff
      Diff := Aged_Diff.Unified_Diff
         ("hello" & LF & "world" & LF,
          "hello" & LF & "WORLD" & LF,
          "test.txt", LF);
      Assert (Length (Diff) > 0, "Diff: non-empty");
      Assert (To_String (Diff) =
              "--- test.txt" & LF
              & "+++ test.txt" & LF
              & "@@ -2,1 +2,1 @@" & LF
              & " " & "hello" & LF
              & "-world" & LF
              & "+WORLD" & LF
              & " " & LF,
              "Diff: basic replacement");

      --  Addition only (new content appended)
      Diff := Aged_Diff.Unified_Diff
         ("line1" & LF,
          "line1" & LF & "line2" & LF,
          "test.txt", LF);
      Assert (Length (Diff) > 0, "Diff: addition non-empty");

      --  Deletion only
      Diff := Aged_Diff.Unified_Diff
         ("line1" & LF & "line2" & LF,
          "line1" & LF,
          "test.txt", LF);
      Assert (Length (Diff) > 0, "Diff: deletion non-empty");

      --  No change should return empty
      Diff := Aged_Diff.Unified_Diff
         ("same" & LF, "same" & LF, "test.txt", LF);
      Assert (To_String (Diff) = "", "Diff: no-change returns empty");

      --  Similarity note
      Diff := Aged_Diff.Unified_Diff
         ("old" & LF, "new" & LF, "test.txt", LF,
          Similarity_Note => "## 95% similar");
      declare
         S : constant String := To_String (Diff);
      begin
         Assert (S'Length > 0, "Diff: similarity note non-empty");
      end;
   end Run_Test;

end Aged_Diff_Tests;
