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

      --  R-081: Code-point-aware similarity in tier 4
      --  Use 30-char strings with 1 code point diff so
      --  similarity exceeds the 0.95 threshold.
      --  "caf" & U+00E9 + 26 x's vs "cafe" + 26 x's
      --  30 code points, 1 diff => similarity = 1 - 1/30 ~= 0.967
      declare
         Suffix : constant String (1 .. 26) := (others => 'x');
         Cafe_Accent : constant String := "caf"
            & Character'Val (16#C3#) & Character'Val (16#A9#)
            & Suffix;
         Cafe_Plain  : constant String := "cafe" & Suffix;
      begin
         R := Try_Similarity_Match
            (Cafe_Accent & EOL,
             Cafe_Plain & EOL,
             "REPLACED" & EOL,
             EOL);
         Assert (R.Kind = Similarity,
                 "R-081: similarity match with UTF-8 code points");
         Assert (R.Similarity_Score > 0.95,
                 "R-081: high similarity for 1 code point diff");
      end;

      --  R-082: Code-point-aware length limit in tier 4
      --  Build a string with 1001 code points but only 1001 bytes (ASCII)
      --  Should be rejected (No_Match)
      declare
         Big_ASCII : constant String (1 .. 1001) := (others => 'x');
      begin
         R := Try_Similarity_Match
            ("text" & EOL, Big_ASCII, "", EOL);
         Assert (R.Kind = No_Match,
                 "R-082: rejects old_str > 1000 code points (ASCII)");
      end;

      --  R-082: Code-point-aware length limit -- 1000 code points OK
      declare
         Ok_ASCII : constant String (1 .. 1000) := (others => 'x');
      begin
         R := Try_Similarity_Match
            ("text" & EOL, Ok_ASCII, "", EOL);
         Assert (R.Kind = No_Match,
                 "R-082: 1000 code points OK (no match, not rejected)");
      end;

      --  R-082: Code-point-aware length limit -- multi-byte
      --  1001 code points of 2-byte chars = 2002 bytes
      --  Should be rejected because > 1000 code points.
      declare
         Two_Byte_Char : constant String :=
            Character'Val (16#CE#) & Character'Val (16#B1#);  -- U+03B1
         Big_UTF8 : String (1 .. 2002);
      begin
         for I in 0 .. 1000 loop
            Big_UTF8 (I * 2 + 1 .. I * 2 + 2) := Two_Byte_Char;
         end loop;
         R := Try_Similarity_Match
            ("text" & EOL, Big_UTF8, "", EOL);
         Assert (R.Kind = No_Match,
                 "R-082: rejects old_str > 1000 code points (UTF-8)");
      end;

      --  R-083: Lead+Trail >= NO causes B_Len underflow (range check)
      --  When old_str == new_str, all lines are identical => Lead=NO.
      --  If file content is similar enough (>0.95), the similarity
      --  tier enters the B_Len computation and produces a negative
      --  value for Natural.  The guard at Lead+Trail>=NO prevents
      --  this by returning No_Match before the loop.
      declare
         --  30-char lines: file has line of all xs, old/new have
         --  one char diff -> 29/30 = 0.967 similarity > 0.95
         File_Line : constant String (1 .. 30) := (others => 'x');
         Diff_Line : constant String := File_Line (1 .. 29) & "y";
         File_Str  : constant String := File_Line & EOL;
         Same_Str  : constant String := Diff_Line & EOL;
      begin
         R := Try_Similarity_Match
            (File_Str, Same_Str, Same_Str, EOL);
         Assert (R.Kind = No_Match,
                 "R-083: old_str==new_str returns No_Match"
                 & " when file is similar");
      end;
   end Run_Test;

end Aged_Match.Tests;
