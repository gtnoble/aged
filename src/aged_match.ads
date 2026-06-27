------------------------------------------------------------------------
--  Four-tier string-matching engine for the aged edit subcommand.
--  Tries, in order: exact match, whitespace-flexible match, line-by-line
--  fuzzy regex match, sliding-window Levenshtein similarity match.
--  Falls through on no match; stops on first success or on
--  multiple-match error.
--
--  Reference: [VCC] editFileToolUtils.tsx, findAndReplaceOne()
------------------------------------------------------------------------

with Aged_Utilities;

package Aged_Match is

   --  Main entry point.  File_Content and Old_Str/New_Str must already
   --  be normalised to the same EOL (LF).  File_EOL is passed only
   --  for constructing the replacement text — the caller normalises
   --  before calling.
   function Find_And_Replace
      (File_Content : String;
       Old_Str      : String;
       New_Str      : String;
       File_EOL     : String) return Aged_Utilities.Match_Result;

private -- .................................................................

   function Try_Exact_Match
      (Text    : String;
       Old_Str : String;
       New_Str : String) return Aged_Utilities.Match_Result;

   function Try_Whitespace_Match
      (Text    : String;
       Old_Str : String;
       New_Str : String;
       EOL     : String) return Aged_Utilities.Match_Result;

   function Try_Fuzzy_Match
      (Text    : String;
       Old_Str : String;
       New_Str : String;
       EOL     : String) return Aged_Utilities.Match_Result;

   function Try_Similarity_Match
      (Text    : String;
       Old_Str : String;
       New_Str : String;
       EOL     : String) return Aged_Utilities.Match_Result;

end Aged_Match;
