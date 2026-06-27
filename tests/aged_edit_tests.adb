------------------------------------------------------------------------
--  Integration tests for Aged_Edit.
--  These test the internal pipeline (file read, match, diff) through
--  the public packages without spawning a subprocess.
------------------------------------------------------------------------

with AUnit.Assertions;     use AUnit.Assertions;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;

with Aged_Utilities;       use Aged_Utilities;
with Aged_Match;
with Aged_Diff;

package body Aged_Edit_Tests is

   LF : constant String := "" & ASCII.LF;

   overriding function Name (T : Test) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Aged_Edit (integration)");
   end Name;

   overriding procedure Run_Test (T : in out Test) is
      Content  : constant String := "hello world" & LF
                                    & "this is line 2" & LF
                                    & "this is line 3" & LF;
      Old_Str  : constant String := "line 2";
      New_Str  : constant String := "replaced line";
      EOL      : constant String := LF;
      R        : Match_Result;
      Diff     : Unbounded_String;
   begin
      --  Detect EOL
      Assert (Detect_EOL (Content) = LF, "Integration: EOL detection");

      --  Not binary
      Assert (not Is_Binary (Content), "Integration: not binary");

      --  Normalise EOL (should be no-op for LF→LF)
      declare
         Norm_Old : constant String := Normalise_EOL (Old_Str, LF);
      begin
         Assert (Norm_Old = Old_Str, "Integration: EOL normalise no-op");
      end;

      --  Match engine
      R := Aged_Match.Find_And_Replace (Content, Old_Str, New_Str, EOL);
      Assert (R.Kind = Exact, "Integration: exact match");

      --  Diff generation on full file
      declare
         New_Content : constant String := To_String (R.New_Text);
      begin
         Assert (New_Content'Length > 0, "Integration: new content non-empty");

         Diff := Aged_Diff.Unified_Diff (Content, New_Content,
                                          "test.txt", EOL);
         Assert (Length (Diff) > 0, "Integration: diff non-empty");
      end;

      --  Empty old_str rejection
      R := Aged_Match.Find_And_Replace (Content, "", "something", EOL);
      Assert (R.Kind = No_Match, "Integration: empty old_str rejected");

      --  Multiple matches
      R := Aged_Match.Find_And_Replace
         ("x x", "x", "y", EOL);
      Assert (R.Kind = Multiple, "Integration: multiple matches");
   end Run_Test;

end Aged_Edit_Tests;
