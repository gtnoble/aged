------------------------------------------------------------------------
--  Unit tests for Aged_Utilities.
------------------------------------------------------------------------

with AUnit.Assertions;     use AUnit.Assertions;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;

with Aged_Utilities;       use Aged_Utilities;

package body Aged_Utilities_Tests is

   overriding function Name (T : Test) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Aged_Utilities");
   end Name;

   --  Sub-test helpers renamed to avoid GNAT subprog-layout warnings

   procedure Test_Detect_EOL_LF (T : in out Test) is
      pragma Unreferenced (T);
      Content : constant String := "hello" & ASCII.LF & "world";
   begin
      Assert (Detect_EOL (Content) = "" & ASCII.LF,
              "Detect_EOL: should detect LF");
   end Test_Detect_EOL_LF;

   procedure Test_Detect_EOL_CRLF (T : in out Test) is
      pragma Unreferenced (T);
      Content : constant String := "hello" & ASCII.CR & ASCII.LF & "world";
   begin
      Assert (Detect_EOL (Content) = "" & ASCII.CR & ASCII.LF,
              "Detect_EOL: should detect CRLF");
   end Test_Detect_EOL_CRLF;

   procedure Test_Detect_EOL_Empty (T : in out Test) is
      pragma Unreferenced (T);
   begin
      Assert (Detect_EOL ("") = "" & ASCII.LF,
              "Detect_EOL: empty defaults to LF");
   end Test_Detect_EOL_Empty;

   procedure Test_Is_Binary_No (T : in out Test) is
      pragma Unreferenced (T);
   begin
      Assert (not Is_Binary ("hello world"),
              "Is_Binary: plain text is not binary");
   end Test_Is_Binary_No;

   procedure Test_Is_Binary_Yes (T : in out Test) is
      pragma Unreferenced (T);
   begin
      Assert (Is_Binary ("abc" & ASCII.NUL & "def"),
              "Is_Binary: NUL byte should be detected");
   end Test_Is_Binary_Yes;

   procedure Test_Similarity_Identical (T : in out Test) is
      pragma Unreferenced (T);
   begin
      Assert (Similarity ("abc", "abc") = 1.0,
              "Similarity: identical strings");
   end Test_Similarity_Identical;

   procedure Test_Similarity_Empty (T : in out Test) is
      pragma Unreferenced (T);
   begin
      Assert (Similarity ("", "abc") = 0.0,
              "Similarity: one empty = 0.0");
   end Test_Similarity_Empty;

   procedure Test_Similarity_Partial (T : in out Test) is
      pragma Unreferenced (T);
      Sim : constant Float := Similarity ("kitten", "sitting");
   begin
      Assert (Sim > 0.3 and then Sim < 0.8,
              "Similarity: kitten vs sitting should be partial");
   end Test_Similarity_Partial;

   procedure Test_Split_Lines_LF (T : in out Test) is
      pragma Unreferenced (T);
      LV : constant Line_Vector := Split_Lines ("a" & ASCII.LF & "b",
                                                 "" & ASCII.LF);
   begin
      Assert (LV_Length (LV) = 2, "Split_Lines: 2 lines");
      Assert (To_String (LV_Element (LV, 0)) = "a", "Split_Lines: first");
      Assert (To_String (LV_Element (LV, 1)) = "b", "Split_Lines: second");
   end Test_Split_Lines_LF;

   procedure Test_Split_Lines_Empty (T : in out Test) is
      pragma Unreferenced (T);
      LV : constant Line_Vector := Split_Lines ("", "" & ASCII.LF);
   begin
      Assert (LV_Length (LV) = 1, "Split_Lines: empty yields one empty line");
      Assert (To_String (LV_Element (LV, 0)) = "",
              "Split_Lines: empty line is empty");
   end Test_Split_Lines_Empty;

   procedure Test_Join_Lines (T : in out Test) is
      pragma Unreferenced (T);
      LV : Line_Vector;
      EOL : constant String := "" & ASCII.LF;
   begin
      LV_Append (LV, To_Unbounded_String ("a"));
      LV_Append (LV, To_Unbounded_String ("b"));
      Assert (To_String (Join_Lines (LV, EOL)) = "a" & ASCII.LF & "b",
              "Join_Lines: LF join");
   end Test_Join_Lines;

   procedure Test_Trim_Trailing (T : in out Test) is
      pragma Unreferenced (T);
   begin
      Assert (Trim_Trailing_Whitespace ("abc   ") = "abc",
              "Trim_Trailing: spaces");
      Assert (Trim_Trailing_Whitespace ("abc" & ASCII.HT & ASCII.HT) = "abc",
              "Trim_Trailing: tabs");
      Assert (Trim_Trailing_Whitespace ("   abc") = "   abc",
              "Trim_Trailing: leading preserved");
   end Test_Trim_Trailing;

   procedure Test_Identical_Lines (T : in out Test) is
      pragma Unreferenced (T);
      A, B : Line_Vector;
      Lead, Trail : Natural;
   begin
      LV_Append (A, To_Unbounded_String ("line1"));
      LV_Append (A, To_Unbounded_String ("line2"));
      LV_Append (A, To_Unbounded_String ("line3"));
      LV_Append (B, To_Unbounded_String ("line1"));
      LV_Append (B, To_Unbounded_String ("CHANGED"));
      LV_Append (B, To_Unbounded_String ("line3"));
      Identical_Lines (A, B, Lead, Trail);
      Assert (Lead = 1, "Identical_Lines: 1 leading identical");
      Assert (Trail = 1, "Identical_Lines: 1 trailing identical");
   end Test_Identical_Lines;

   procedure Test_Identical_Chars (T : in out Test) is
      pragma Unreferenced (T);
      Lead, Trail : Natural;
   begin
      Identical_Chars ("abcXYZdef", "abc123def", Lead, Trail);
      Assert (Lead = 3, "Identical_Chars: 3 leading");
      Assert (Trail = 3, "Identical_Chars: 3 trailing");
   end Test_Identical_Chars;

   procedure Test_Normalise_EOL (T : in out Test) is
      pragma Unreferenced (T);
   begin
      Assert (Normalise_EOL ("a" & ASCII.CR & ASCII.LF & "b",
                             "" & ASCII.LF)
              = "a" & ASCII.LF & "b",
              "Normalise_EOL: CRLF to LF");
   end Test_Normalise_EOL;

   procedure Test_Escape_Regex (T : in out Test) is
      pragma Unreferenced (T);
   begin
      Assert (Escape_Regex ("a.b") = "a\.b",
              "Escape_Regex: dot");
      Assert (Escape_Regex ("a*b") = "a\*b",
              "Escape_Regex: star");
      Assert (Escape_Regex ("a(b") = "a\(b",
              "Escape_Regex: paren");
   end Test_Escape_Regex;

   --  Main dispatch

   overriding procedure Run_Test (T : in out Test) is
   begin
      Test_Detect_EOL_LF (T);
      Test_Detect_EOL_CRLF (T);
      Test_Detect_EOL_Empty (T);
      Test_Is_Binary_No (T);
      Test_Is_Binary_Yes (T);
      Test_Similarity_Identical (T);
      Test_Similarity_Empty (T);
      Test_Similarity_Partial (T);
      Test_Split_Lines_LF (T);
      Test_Split_Lines_Empty (T);
      Test_Join_Lines (T);
      Test_Trim_Trailing (T);
      Test_Identical_Lines (T);
      Test_Identical_Chars (T);
      Test_Normalise_EOL (T);
      Test_Escape_Regex (T);
   end Run_Test;

end Aged_Utilities_Tests;
