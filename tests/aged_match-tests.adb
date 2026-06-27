------------------------------------------------------------------------
--  Unit tests for Aged_Match.
------------------------------------------------------------------------

with AUnit.Assertions;     use AUnit.Assertions;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;

with Aged_Utilities;       use Aged_Utilities;

package body Aged_Match.Tests is

   EOL : constant String := "" & ASCII.LF;

   overriding function Name (T : Test) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Aged_Match");
   end Name;

   overriding procedure Run_Test (T : in out Test) is
      R : Match_Result;
   begin
      --  Tier 1: exact match success
      R := Try_Exact_Match ("hello world", "hello", "HELLO");
      Assert (R.Kind = Exact, "Exact: should match 'hello'");
      Assert (To_String (R.New_Text) = "HELLO world",
              "Exact: replacement text correct");

      --  Tier 1: no match
      R := Try_Exact_Match ("hello", "world", "XXX");
      Assert (R.Kind = No_Match, "Exact: no match");

      --  Tier 1: multiple matches
      R := Try_Exact_Match ("aaa bbb aaa", "aaa", "XXX");
      Assert (R.Kind = Multiple, "Exact: multiple matches detected");

      --  Tier 1: empty old_str rejected
      R := Try_Exact_Match ("text", "", "XXX");
      Assert (R.Kind = No_Match, "Exact: empty old_str rejected");

      --  Tier 2: whitespace-flexible match
      R := Try_Whitespace_Match
         ("foo  " & EOL & "bar" & ASCII.HT & EOL,
          "foo" & EOL & "bar" & EOL,
          "FOO" & EOL & "BAR" & EOL,
          EOL);
      Assert (R.Kind = Whitespace, "WS: match found");
      Assert (To_String (R.New_Text)
              = "FOO" & EOL & "BAR",
              "WS: replacement correct");

      --  Tier 2: no match
      R := Try_Whitespace_Match
         ("aaa" & EOL & "bbb" & EOL, "ccc" & EOL, "", EOL);
      Assert (R.Kind = No_Match, "WS: no match");

      --  Tier 3: fuzzy regex match
      R := Try_Fuzzy_Match
         ("line1  " & EOL & "line2" & ASCII.HT & EOL,
          "line1" & EOL & "line2" & EOL,
          "L1" & EOL & "L2" & EOL,
          EOL);
      Assert (R.Kind = Fuzzy, "Fuzzy: match found");
      Assert (To_String (R.New_Text)
              = "L1" & EOL & "L2" & EOL,
              "Fuzzy: replacement correct");

      --  Tier 3: no match
      R := Try_Fuzzy_Match
         ("aaa" & EOL & "bbb" & EOL, "ccc" & EOL, "", EOL);
      Assert (R.Kind = No_Match, "Fuzzy: no match");
      --  Tier 4: similarity match (use strings within 1 char diff)
      R := Try_Similarity_Match
         ("zzzzzzzzzzzzzzzzzzzzzzzzzzzzzz" & EOL &
          "yyyyyyyyyyyyyyyyyyyyyyyyyyyyyy" & EOL,
          "zzzzzzzzzzzzzzzzzzzzzzzzzzzzzz" & EOL &
          "yyyyyyyyyyyyyyyyyyyyyyyyyyyyp" & EOL,
          "CCCCCCCCCCCCCCCCCCCCCCCCCCCCCC" & EOL &
          "DDDDDDDDDDDDDDDDDDDDDDDDDDDDDD" & EOL,
          EOL);
      Assert (R.Kind = Similarity, "Sim: match found");
      Assert (R.Similarity_Score > 0.95, "Sim: high similarity");
      declare
         Big : constant String (1 .. 1001) := (others => 'x');
      begin
         R := Try_Similarity_Match ("text", Big, "", EOL);
         Assert (R.Kind = No_Match, "Sim: rejects old > 1000 chars");
      end;

      --  Full pipeline: chooses tier 1 exact
      R := Find_And_Replace ("hello world", "world", "earth", EOL);
      Assert (R.Kind = Exact, "FAR: chooses tier 1");

      --  Full pipeline: falls back to tier 2
      R := Find_And_Replace
         ("foo   " & EOL & "bar" & ASCII.HT & EOL,
          "foo" & EOL & "bar" & EOL,
          "F" & EOL & "B" & EOL,
          EOL);
      Assert (R.Kind = Whitespace, "FAR: falls back to tier 2");

      --  Full pipeline: no match across all tiers
      R := Find_And_Replace ("hello", "xyznonexistent", "XXX", EOL);
      Assert (R.Kind = No_Match, "FAR: no match all tiers");
   end Run_Test;

end Aged_Match.Tests;
